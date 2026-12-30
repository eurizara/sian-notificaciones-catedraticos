/**
 * SIAN — Envío inmediato (RF-PRG-01, RF-ENT-01..06, RF-ENT-10, RF-ENT-11).
 *
 * ─────────────────────────────────────────────────────────────────────────────
 * Aquí el sistema deja de prometer y entrega.
 * ─────────────────────────────────────────────────────────────────────────────
 *
 * Todo pasa por el servidor y nada por el cliente. No es ceremonia: RN-03 dice
 * que un mensaje enviado no se edita ni se borra, y eso no puede quedar a
 * criterio de quien tiene abierta la consola del navegador. El cliente propone;
 * aquí se valida, se resuelve a quién, se despacha y se deja constancia.
 *
 * El orden de las escrituras está elegido, no es casual:
 *
 *   1. Se crea el mensaje y sus entregas ANTES de tocar FCM. Si el proceso
 *      muriera a mitad, queda un mensaje con entregas pendientes —recuperable—
 *      y no un aviso entregado del que no hay rastro.
 *   2. Se despacha por lotes.
 *   3. Se anota el resultado de cada entrega y el resumen del mensaje.
 *
 * Un fallo de FCM para una persona no cancela el envío a las demás: en una
 * emergencia, que a uno no le llegue no puede impedir que le llegue al resto
 * (RF-ENT-11).
 */

import { randomUUID } from 'node:crypto';

import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { logger } from 'firebase-functions/v2';
import type { DocumentReference } from 'firebase-admin/firestore';
import { getMessaging, type TokenMessage } from 'firebase-admin/messaging';

import {
  type CandidatoDestinatario,
  type FacultadResuelta,
  type GrupoResuelto,
  personasElegibles,
  resolverDestinatarios,
} from '../application/resolverDestinatarios';
import { SEDE_INICIAL, enVariasSedes, sedeDelDocumento, tituloConSede } from '../domain/sede';
import { leerFacultades, nombreDeSede } from '../infrastructure/sedes';
import { LARGO_DE_ACUSE, armarSeña, cabecerasDeEnvio } from '../domain/acuse';
import {
  type SuscripcionWeb,
  enviarPorWebPush,
} from '../infrastructure/webpush';
import { actorSistema, crearAsiento } from '../domain/bitacora';
import { esIdentificadorDeInstalacion, esTokenMuerto } from '../domain/dispositivo';
import { exigirPermiso } from '../domain/autorizacion';
import { ambitosDelAviso, type SujetoConAmbito } from '../domain/coordinacionDeFacultad';
import { quienPide, rolDelActor } from '../infrastructure/quienPide';
import { ErrorAutorizacion, ErrorDominio, esDocumentoYaExistente } from '../domain/errores';
import {
  type Mensaje,
  MensajeFactory,
  resumenParaNotificacion,
} from '../domain/mensaje';
import { normalizarAdjuntos } from '../domain/tipos';
import type { Adjuntos, Destinatarios, Rol, TipoMensaje } from '../domain/tipos';
import { FieldValue, OPCIONES_LLAMABLE, RUTAS, aTimestamp, db } from '../infrastructure/firebase';
import { escribirAsiento, escribirAsientos, nombreDe } from '../infrastructure/repositorios';
import { versionMasAlta } from '../domain/version';

/** FCM admite 500 mensajes por lote. Se deja margen. */
const TAMANO_LOTE = 400;

/** Identificador de la ocurrencia de un envío inmediato: solo hay una. */
const OCURRENCIA_INMEDIATA = 'inmediata';

interface PeticionEnvio {
  /** La sede desde la que se envía (2.0). Sin ella, la única de quien envía. */
  sedeId?: string;
  titulo?: string;
  cuerpo?: string;
  tipo?: TipoMensaje;
  requiereConfirmacion?: boolean;
  destinatarios?: Destinatarios;
  confirmacionUrgente?: boolean;
  /**
   * Identificador reservado por el cliente ANTES de subir los adjuntos.
   *
   * Los adjuntos viven en `mensajes/{id}/…` y las reglas de Storage dependen
   * de esa ruta, pero el mensaje se crea aquí, después. Por eso el cliente lo
   * reserva y lo declara. Se escribe con `create`, que falla si el documento
   * ya existe: sin eso, pasar el identificador de un mensaje ajeno lo pisaría.
   */
  mensajeId?: string;
  adjuntos?: Adjuntos;
}

/**
 * Quién pide, en qué sede y hasta dónde alcanza, o el error traducido para el
 * cliente. La fuente de verdad son los custom claims (RN-01); quien coordina
 * solo una facultad llega con `soloFacultades` (RF-FAC-06).
 */
async function sujetoOError(
  peticion: { auth?: { uid: string; token: Record<string, unknown> }; data?: unknown },
): Promise<SujetoConAmbito> {
  if (!peticion.auth) {
    throw new HttpsError('unauthenticated', 'Hay que iniciar sesión.');
  }
  try {
    return await quienPide(peticion.auth, (peticion.data as { sedeId?: unknown } | undefined)?.sedeId);
  } catch (e) {
    throw traducirError(e);
  }
}

/** Los grupos pedidos que existen, con su sede y su facultad. */
export async function leerGrupos(ids: readonly string[]): Promise<GrupoResuelto[]> {
  const documentos = await Promise.all(ids.map((id) => db.collection(RUTAS.grupos).doc(id).get()));
  return documentos
    .filter((d) => d.exists)
    .map((d) => ({
      id: d.id,
      activo: d.get('activo') === true,
      miembros: (d.get('miembros') as string[] | undefined) ?? [],
      sedeId: sedeDelDocumento(d.data()),
      facultadId: (d.get('facultadId') as string | null | undefined) ?? null,
    }));
}

/** Lee de Firestore lo que la resolución pura necesita para decidir. */
export async function leerPadron(
  destinatarios: Destinatarios,
  sedeId: string,
): Promise<{
  usuarios: CandidatoDestinatario[];
  grupos: GrupoResuelto[];
  facultades: FacultadResuelta[];
}> {
  const instantanea = await db.collection(RUTAS.usuarios).get();

  const usuarios: CandidatoDestinatario[] = instantanea.docs.map((d) => ({
    uid: d.id,
    activo: d.get('activo') === true,
    rol: (d.get('rol') as Rol | undefined) ?? 'CATEDRATICO',
    recibeAvisos: d.get('recibeAvisos') as boolean | undefined,
    membresias: d.get('membresias') as unknown,
  }));

  if (destinatarios.modo === 'FACULTAD') {
    return { usuarios, grupos: [], facultades: await leerFacultades(sedeId) };
  }

  if (destinatarios.modo !== 'GRUPOS') {
    return { usuarios, grupos: [], facultades: [] };
  }

  return { usuarios, grupos: await leerGrupos(destinatarios.gruposIds ?? []), facultades: [] };
}

/**
 * Cuenta destinatarios sin enviar nada (RF-USR-07).
 *
 * Existe porque enseñar «esto va a 47 personas» **antes** de pulsar enviar es
 * la única oportunidad de detectar que el grupo elegido no era el que se creía.
 * Después ya no hay vuelta atrás: RN-03 lo impide.
 */
export const contarDestinatarios = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const sujeto = await sujetoOError(peticion);

  try {
    exigirPermiso(sujeto, 'CREAR_AVISO_INFORMATIVO');

    const destinatarios = (peticion.data as { destinatarios?: Destinatarios }).destinatarios;
    if (!destinatarios) {
      throw new HttpsError('invalid-argument', 'Faltan los destinatarios.');
    }

    const { usuarios, grupos, facultades } = await leerPadron(destinatarios, sujeto.sedeId);
    // Se pasa el autor para que el conteo coincida exactamente con el envío:
    // si aquí saliera uno más que allí, el número mentiría. Y la sede, por lo
    // mismo.
    const resultado = resolverDestinatarios(
      destinatarios,
      usuarios,
      grupos,
      sujeto.uid,
      sujeto.sedeId,
      facultades,
      sujeto.soloFacultades,
    );

    return {
      total: resultado.uids.length,
      excluidos: resultado.excluidos.length,
      // Se detallan los motivos: «43 de 45» sin decir por qué no ayuda a nadie.
      motivos: resultado.excluidos.reduce<Record<string, number>>((acc, e) => {
        acc[e.motivo] = (acc[e.motivo] ?? 0) + 1;
        return acc;
      }, {}),
    };
  } catch (e) {
    throw traducirError(e);
  }
});

/**
 * Las personas que se pueden elegir en un envío individual (U-6, RF-USR-06).
 *
 * Por función y no leyendo `usuarios` desde la app: las reglas solo dejan leer
 * la lista a coordinación y auditoría, y la administradora también redacta.
 * Abrir las reglas le daría el perfil entero de todos; esto le da solo nombre y
 * correo de quien puede recibir, con el mismo permiso que redactar.
 */
export const personasDestinatarias = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const sujeto = await sujetoOError(peticion);
  try {
    exigirPermiso(sujeto, 'CREAR_AVISO_INFORMATIVO');
    const instantanea = await db.collection(RUTAS.usuarios).get();
    return {
      personas: personasElegibles(
        instantanea.docs.map((d) => ({
          uid: d.id,
          nombre: (d.get('nombre') as string | undefined) ?? '',
          correo: (d.get('correo') as string | undefined) ?? '',
          activo: d.get('activo') === true,
          rol: (d.get('rol') as Rol | undefined) ?? 'CATEDRATICO',
          recibeAvisos: d.get('recibeAvisos') as boolean | undefined,
          membresias: d.get('membresias') as unknown,
        })),
        sujeto.uid,
        sujeto.sedeId,
        sujeto.soloFacultades,
      ),
    };
  } catch (e) {
    throw traducirError(e);
  }
});

/**
 * Redacta, despacha y deja constancia, en una sola llamada.
 *
 * No se parte en «crear» y «enviar» a propósito: un mensaje creado y no
 * despachado por un fallo intermedio es exactamente el estado ambiguo que
 * RN-03 quiere evitar. Aquí, o hay mensaje con entregas, o no hay nada.
 */
export const enviarInmediato = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const sujeto = await sujetoOError(peticion);
  const datos = peticion.data as PeticionEnvio;
  const correo = (peticion.auth?.token.email as string | undefined) ?? '';

  try {
    const tipo = datos.tipo ?? 'INFORMATIVO';

    // La autorización se comprueba aquí aunque la interfaz ya la respete: una
    // comprobación hecha solo en la interfaz es un defecto de seguridad.
    exigirPermiso(
      sujeto,
      tipo === 'URGENTE' ? 'CREAR_ALERTA_URGENTE' : 'CREAR_AVISO_INFORMATIVO',
    );

    if (datos.requiereConfirmacion === true) {
      exigirPermiso(sujeto, 'EXIGIR_CONFIRMACION');
    }

    if (normalizarAdjuntos(datos.adjuntos).length > 0) {
      exigirPermiso(sujeto, 'ADJUNTAR_MULTIMEDIA');
    }

    // RN-06 / RF-MSG-13. El diálogo de la interfaz no basta: quien llame a la
    // Function directamente tiene que pasar por lo mismo.
    if (tipo === 'URGENTE' && datos.confirmacionUrgente !== true) {
      throw new ErrorAutorizacion(
        'FALTA_CONFIRMACION_URGENTE',
        'Una alerta urgente exige una segunda confirmación explícita (RN-06).',
      );
    }

    const destinatarios = datos.destinatarios;
    if (!destinatarios) {
      throw new HttpsError('invalid-argument', 'Faltan los destinatarios.');
    }

    // La fábrica valida longitudes y coherencia. Si algo está mal, lanza aquí
    // y no se escribe nada.
    const mensaje: Mensaje = MensajeFactory.crear({
      titulo: datos.titulo ?? '',
      cuerpo: datos.cuerpo ?? '',
      tipo,
      // La fábrica valida peso, duración y formato (RF-MSG-07, RF-MSG-08) y
      // deduce el `formato` de lo que haya: es imposible declarar «lleva voz»
      // y no adjuntarla.
      adjuntos: datos.adjuntos,
      requiereConfirmacion: datos.requiereConfirmacion ?? false,
      destinatarios,
      programacion: { modo: 'INMEDIATO', zonaHoraria: 'America/Guatemala' },
      creadoPor: sujeto.uid,
    });

    const { usuarios, grupos, facultades } = await leerPadron(destinatarios, sujeto.sedeId);
    const resolucion = resolverDestinatarios(
      destinatarios,
      usuarios,
      grupos,
      sujeto.uid,
      sujeto.sedeId,
      facultades,
      sujeto.soloFacultades,
    );

    if (resolucion.uids.length === 0) {
      throw new ErrorAutorizacion(
        'SIN_DESTINATARIOS',
        'Nadie recibiría este mensaje. Revisa los destinatarios antes de enviarlo.',
      );
    }

    // Si el cliente reservó identificador para subir adjuntos, se respeta.
    const refMensaje = datos.mensajeId
      ? db.collection(RUTAS.mensajes).doc(datos.mensajeId)
      : db.collection(RUTAS.mensajes).doc();

    // Primero el mensaje y sus entregas; después FCM. Si esto muriera a mitad,
    // queda algo recuperable en vez de un aviso entregado sin rastro.
    //
    // `create` y no `set`: falla si el documento ya existe, que es lo que
    // impide pisar un mensaje ajeno pasando su identificador.
    await refMensaje.create({
      ...mensaje,
      // La sede del aviso es la de quien lo envía (RF-SED-01).
      sedeId: sujeto.sedeId,
      // De qué facultades es, para quien coordina una (RF-FAC-06).
      ambitos: ambitosDelAviso({
        sedeId: sujeto.sedeId,
        destinatarios,
        facultadesDeLosGrupos: grupos.map((g) => g.facultadId),
        soloFacultades: sujeto.soloFacultades,
      }),
      creadoEn: aTimestamp(mensaje.creadoEn),
      estado: 'EN_ENVIO',
      // El nombre viaja CON el mensaje: el receptor no puede leer `usuarios`,
      // así que sin esto vería un identificador aleatorio donde debería decir
      // quién le está avisando.
      creadoPorNombre: await nombreDe(sujeto.uid),
      // Lista plana para que las reglas puedan decidir si quien lee es
      // destinatario, cosa que no pueden hacer consultando otra colección
      // (documento 05, sección 2.4).
      destinatariosUids: resolucion.uids,
      totalDestinatarios: resolucion.uids.length,
      resumenEntrega: {
        entregados: 0,
        fallidos: 0,
        abiertos: 0,
        confirmados: 0,
        // Cuántos aparatos llegaron a MOSTRAR la notificación (DT-31). Distinto
        // de `entregados`, que solo dice que FCM aceptó el mensaje.
        mostrados: 0,
      },
      // Marca que este aviso sí sabe pedir acuse. Los enviados antes de C-5 no
      // lo llevan, y sin ella la pantalla los daría a todos por «no mostrados».
      acuseEsperado: true,
      enviadoEn: null,
    });

    // Se anota la creación ANTES de despachar. Si el envío fallara entero,
    // sigue constando quién quiso mandar qué y a cuántos: una bitácora que
    // solo registra lo que salió bien no sirve para investigar nada.
    await escribirAsiento(
      crearAsiento({
        tipo: 'MENSAJE_CREADO',
        actor: { uid: sujeto.uid, correo, rol: rolDelActor(sujeto) },
        entidad: 'MENSAJE',
        entidadId: refMensaje.id,
        resumen: `${tipo === 'URGENTE' ? 'Alerta urgente' : 'Aviso'} «${mensaje.titulo}» para ${resolucion.uids.length} destinatarios`,
        datos: {
          tipo,
          totalDestinatarios: resolucion.uids.length,
          excluidos: resolucion.excluidos.length,
          requiereConfirmacion: mensaje.requiereConfirmacion,
          modoDestinatarios: destinatarios.modo,
        },
        origen: 'PANEL_WEB',
        sedeId: sujeto.sedeId,
      }),
    );

    const { entregados, fallidos, estadoFinal } = await ejecutarDespacho(
      refMensaje,
      OCURRENCIA_INMEDIATA,
      mensaje,
      resolucion.uids,
      sujeto.sedeId,
      enVariasSedes(usuarios),
    );

    await escribirAsiento(
      crearAsiento({
        tipo: 'ENVIO_COMPLETADO',
        actor: { uid: sujeto.uid, correo, rol: rolDelActor(sujeto) },
        entidad: 'MENSAJE',
        entidadId: refMensaje.id,
        resumen: `«${mensaje.titulo}» entregado a ${entregados} de ${resolucion.uids.length}${fallidos > 0 ? `, ${fallidos} sin entregar` : ''}`,
        datos: {
          tipo,
          totalDestinatarios: resolucion.uids.length,
          entregados,
          fallidos,
          excluidos: resolucion.excluidos.length,
          estadoFinal,
        },
        origen: 'PANEL_WEB',
        sedeId: sujeto.sedeId,
      }),
    );

    return {
      mensajeId: refMensaje.id,
      estado: estadoFinal,
      total: resolucion.uids.length,
      entregados,
      fallidos,
      excluidos: resolucion.excluidos.length,
    };
  } catch (e) {
    throw traducirError(e);
  }
});

/**
 * Crea todas las entregas en estado PENDIENTE antes de tocar FCM.
 *
 * El identificador del documento es el UID: así es imposible por construcción
 * que exista una entrega duplicada para el mismo destinatario.
 */
async function escribirEntregasPendientes(
  refOcurrencia: DocumentReference,
  mensajeId: string,
  uids: readonly string[],
  sedeId: string,
): Promise<Map<string, string>> {
  // El identificador que viajará en el push y volverá con el acuse (DT-31).
  const acuses = new Map<string, string>(
    uids.map((uid) => [uid, randomUUID().replace(/-/g, '').slice(0, LARGO_DE_ACUSE)]),
  );
  // Firestore admite 500 operaciones por lote.
  for (let i = 0; i < uids.length; i += TAMANO_LOTE) {
    const lote = db.batch();
    for (const uid of uids.slice(i, i + TAMANO_LOTE)) {
      lote.set(refOcurrencia.collection('entregas').doc(uid), {
        // Duplica el identificador del documento a propósito: las consultas
        // por grupo de colección no pueden filtrar por id, y el historial del
        // catedrático es exactamente esa consulta (documento 05, 2.7).
        uid,
        mensajeId,
        // La sede del aviso (2.0.8): la bandeja de quien está en varias sedes
        // muestra la de trabajo, y las reglas podrán exigirla (2.0-f).
        sedeId,
        estado: 'PENDIENTE',
        intentos: 0,
        creadaEn: FieldValue.serverTimestamp(),
        // Explícitamente nulo, no ausente: Firestore solo encuentra con
        // `== null` los documentos donde el campo existe, y de esa consulta
        // depende el reintento por falta de acuse.
        mostradaEn: null,
        reintentosPorAcuse: 0,
        acuseId: acuses.get(uid),
      });
    }
    await lote.commit();
  }
  return acuses;
}

/** Lo que hace falta para poner la sede en el título (2.0.10). */
interface SedeEnLaNotificacion {
  /** La sede del aviso: también la de los asientos que deja el envío. */
  readonly id: string;
  readonly nombre: string;
  /** Quienes están en más de una sede: solo a ellos se les dice. */
  readonly variasSedes: ReadonlySet<string>;
}

const SIN_SEDE_EN_LA_NOTIFICACION: SedeEnLaNotificacion = { id: SEDE_INICIAL, nombre: '', variasSedes: new Set() };

/**
 * Manda el aviso a todos los dispositivos de cada destinatario.
 *
 * Va por lotes de FCM, no de uno en uno: con 200 catedráticos la diferencia
 * entre un envío y doscientos es la diferencia entre cumplir RNF-01 —30
 * segundos— y no cumplirlo.
 */
async function despachar(
  refOcurrencia: DocumentReference,
  mensajeId: string,
  acuses: ReadonlyMap<string, string>,
  mensaje: {
    titulo: string;
    cuerpo: string;
    tipo: TipoMensaje;
    formato: readonly string[];
  },
  uids: readonly string[],
  sede: SedeEnLaNotificacion = SIN_SEDE_EN_LA_NOTIFICACION,
): Promise<{ entregados: number; fallidos: number }> {
  const esUrgente = mensaje.tipo === 'URGENTE';

  // Solo datos: así el prefijo «URGENTE» y el `requireInteraction` los decide
  // el service worker y no el navegador. Es lo que hace que una alerta se
  // distinga en iOS, donde no se puede definir sonido propio (DT-02).
  const carga: Record<string, string> = {
    tipo: mensaje.tipo,
    titulo: mensaje.titulo,
    // Un resumen: el texto completo, hasta 1000 caracteres, se lee en la
    // bandeja.
    cuerpo: resumenParaNotificacion(mensaje.cuerpo),
    mensajeId,
    // Para que la notificación pueda decir «lleva nota de voz» sin abrir nada.
    formato: mensaje.formato.join(','),
  };

  // 2.0.10: a quien está en varias sedes, el título dice de cuál es el aviso.
  // Lo arma el servidor, no el worker: así llega igual a los aparatos que
  // todavía no se actualizaron.
  const cargaDe = (uid: string): Record<string, string> =>
    sede.variasSedes.has(uid) ? { ...carga, titulo: tituloConSede(mensaje.titulo, sede.nombre) } : carga;

  let entregados = 0;
  let fallidos = 0;

  for (let i = 0; i < uids.length; i += TAMANO_LOTE) {
    const tanda = uids.slice(i, i + TAMANO_LOTE);

    const conTokens = await Promise.all(
      tanda.map(async (uid) => ({ uid, ...(await canalDe(uid)) })),
    );

    // Lo que va por la vía propia, que no pasa por FCM.
    const porWebPush = new Map<string, { ok: boolean; error?: string }>();
    const muertasWeb: { uid: string; endpoint: string }[] = [];
    await Promise.all(
      conTokens.flatMap(({ uid, suscripciones }) =>
        suscripciones.map(async (s) => {
          const acuseId = acuses.get(uid);
          const datos: Record<string, string> = acuseId
            ? { ...cargaDe(uid), ac: armarSeña(refOcurrencia.id, uid, acuseId) }
            : cargaDe(uid);
          const r = await enviarPorWebPush(s, datos);
          const previo = porWebPush.get(uid);
          porWebPush.set(uid, {
            ok: (previo?.ok ?? false) || r.ok,
            error: r.ok ? previo?.error : (r.codigo ?? 'webpush/desconocido'),
          });
          if (r.muerta) {
            muertasWeb.push({ uid, endpoint: s.endpoint });
          }
        }),
      ),
    );
    await retirarSuscripcionesMuertas(muertasWeb);

    const envios: { uid: string; mensaje: TokenMessage }[] = [];
    const sinDispositivo: string[] = [];

    const versionPorUid = new Map(conTokens.map((c) => [c.uid, c.version]));

    for (const { uid, tokens, suscripciones } of conTokens) {
      if (tokens.length === 0 && suscripciones.length === 0) {
        // No tiene dónde recibir. Se marca como fallido con motivo, que es lo
        // que el emisor necesita ver en el reporte: no es que FCM fallara, es
        // que esa persona nunca registró un dispositivo (RN-02).
        sinDispositivo.push(uid);
        continue;
      }
      // La seña del acuse es de esta persona y de esta entrega: identifica
      // cuál es la que se mostró cuando el worker conteste (DT-31).
      const acuseId = acuses.get(uid);
      const datos: Record<string, string> = acuseId
        ? { ...cargaDe(uid), ac: armarSeña(refOcurrencia.id, uid, acuseId) }
        : cargaDe(uid);

      for (const token of tokens) {
        envios.push({
          uid,
          mensaje: {
            token,
            data: datos,
            webpush: {
              headers: cabecerasDeEnvio(esUrgente),
              fcmOptions: { link: '/' },
            },
          },
        });
      }
    }

    await marcarSinDispositivo(refOcurrencia, sinDispositivo);
    fallidos += sinDispositivo.length;

    if (envios.length === 0 && porWebPush.size === 0) {
      continue;
    }

    const respuesta =
      envios.length > 0
        ? await getMessaging().sendEach(envios.map((e) => e.mensaje))
        : { responses: [] as { success: boolean; error?: { code?: string } }[] };

    // Un destinatario puede tener varios dispositivos: le basta con que uno
    // reciba. Se agrupa por persona antes de decidir si le llegó, y la vía
    // propia cuenta igual que la de FCM.
    const porUid = new Map<string, { ok: boolean; error?: string }>(porWebPush);
    const muertos: { uid: string; token: string }[] = [];

    respuesta.responses.forEach((r, indice) => {
      const envio = envios[indice];
      /* istanbul ignore next — sendEach devuelve una respuesta por mensaje */
      if (envio === undefined) {
        return;
      }
      const uid = envio.uid;
      const previo = porUid.get(uid);
      porUid.set(uid, {
        ok: (previo?.ok ?? false) || r.success,
        error: r.success ? previo?.error : (r.error?.code ?? 'desconocido'),
      });

      if (!r.success && esTokenMuerto(r.error?.code)) {
        muertos.push({ uid, token: envio.mensaje.token });
      }
    });

    await retirarTokensMuertos(muertos, sede.id);

    const lote = db.batch();
    for (const [uid, resultado] of porUid) {
      if (resultado.ok) {
        entregados += 1;
      } else {
        fallidos += 1;
      }
      lote.update(refOcurrencia.collection('entregas').doc(uid), {
        estado: resultado.ok ? 'ENTREGADO' : 'FALLIDO',
        // Con qué versión corría su aparato al mandárselo. Sin esto, el panel
        // diría «su aparato no lo mostró» de un teléfono que ni siquiera sabía
        // cómo decir que sí (DT-31).
        versionAparato: versionPorUid.get(uid) ?? '',
        enviadoAFcmEn: FieldValue.serverTimestamp(),
        ...(resultado.ok ? { entregadoEn: FieldValue.serverTimestamp() } : {}),
        intentos: FieldValue.increment(1),
        ...(resultado.ok ? {} : { ultimoError: resultado.error ?? 'desconocido' }),
      });
    }
    await lote.commit();
  }

  return { entregados, fallidos };
}

/**
 * Retira los tokens que el servicio de push declaró muertos (RF-USR-10).
 *
 * ────────────────────────────────────────────────────────────────────────────
 * Sin esto, un token muerto se queda para siempre y sigue contando como fallo.
 * ────────────────────────────────────────────────────────────────────────────
 *
 * El registro de dispositivos llevaba escrito «se limpia cualquier registro
 * anterior que el servicio de push ya haya rechazado (RF-USR-10)» y **debajo no
 * había ninguna limpieza**. El comentario describía la intención; nadie la
 * implementó.
 *
 * El efecto se midió en producción el 28 de agosto de 2026: una persona con
 * nueve tokens de un mismo iPhone, todos muertos, con la aplicación instalada y
 * el permiso concedido. Sus avisos constaban como **no entregados** porque no
 * quedaba un solo token vivo al que mandarlos, y los muertos no se iban a
 * retirar solos jamás.
 *
 * Se borra por token y no por documento porque, mientras convivan el esquema
 * viejo —documento identificado por el token— y el nuevo —por instalación—, el
 * mismo token puede estar en cualquiera de los dos.
 */
export async function retirarTokensMuertos(
  muertos: readonly { uid: string; token: string }[],
  /** La sede del aviso que destapó los registros muertos (2.0-f). */
  sedeId: string = SEDE_INICIAL,
): Promise<void> {
  if (muertos.length === 0) {
    return;
  }

  await Promise.all(
    muertos.map(async ({ uid, token }) => {
      try {
        const coleccion = db.collection(RUTAS.usuarios).doc(uid).collection('dispositivos');

        const lote = db.batch();

        // Esquema nuevo: el token es un campo.
        const porCampo = await coleccion.where('tokenFCM', '==', token).get();
        porCampo.docs.forEach((d) => lote.delete(d.ref));

        // Esquema viejo: el token ERA el identificador del documento. Se borra
        // por identificador solo si lo que se recibió tiene forma de token y no
        // de instalación.
        //
        // La guarda no es paranoia: mientras el envío mandó por error el
        // identificador de instalación, esta línea borró dispositivos vivos en
        // cada envío. Una limpieza que puede borrar lo bueno tiene que decir
        // explícitamente qué está autorizada a tocar.
        if (!esIdentificadorDeInstalacion(token)) {
          lote.delete(coleccion.doc(token));
        }

        await lote.commit();
      } catch (e) {
        // Que no se pueda limpiar no puede tumbar un envío en curso.
        logger.warn('No se pudo retirar un token muerto', { uid, error: String(e) });
      }
    }),
  );

  logger.info('Tokens muertos retirados', { cuantos: muertos.length });

  // ──────────────────────────────────────────────────────────────────────────
  // Y queda dicho en la bitácora, no solo en los registros técnicos.
  // ──────────────────────────────────────────────────────────────────────────
  //
  // El 12 de septiembre de 2026 hubo que reconstruir a mano por qué una
  // persona se había quedado sin dispositivo: el retiro solo existía en los
  // registros del servidor. Con el asiento, la próxima vez se lee en pantalla
  // —qué aparato, cuándo y por qué— igual que cuando lo retira la sonda.
  await escribirAsientos(
    muertos.map(({ uid }) =>
      crearAsiento({
        tipo: 'DISPOSITIVO_RETIRADO',
        actor: actorSistema,
        entidad: 'DISPOSITIVO',
        entidadId: uid,
        resumen: 'Su registro de notificaciones ya no existía al enviar un aviso',
        datos: { motivo: 'TOKEN_RECHAZADO_AL_ENVIAR' },
        origen: 'PLANIFICADOR',
        sedeId,
      }),
    ),
  );
}

/**
 * Retira las suscripciones que el servicio de push declaró inexistentes.
 *
 * `404` y `410` son su forma de decir «esto ya no está», igual que
 * `UNREGISTERED` en FCM. Se borra el registro entero, no solo la suscripción:
 * un aparato sin a dónde enviar no es un canal.
 */
export async function retirarSuscripcionesMuertas(
  muertas: readonly { uid: string; endpoint: string }[],
): Promise<void> {
  if (muertas.length === 0) {
    return;
  }
  await Promise.all(
    muertas.map(async ({ uid, endpoint }) => {
      try {
        const coleccion = db.collection(RUTAS.usuarios).doc(uid).collection('dispositivos');
        const suyos = await coleccion.where('webPush.endpoint', '==', endpoint).get();
        await Promise.all(suyos.docs.map((d) => d.ref.delete()));
      } catch (e) {
        logger.warn('No se pudo retirar una suscripción muerta', { uid, error: String(e) });
      }
    }),
  );
  logger.info('Suscripciones retiradas', { cuantas: muertas.length });
}

async function marcarSinDispositivo(
  refOcurrencia: DocumentReference,
  uids: readonly string[],
): Promise<void> {
  if (uids.length === 0) {
    return;
  }
  const lote = db.batch();
  for (const uid of uids) {
    lote.update(refOcurrencia.collection('entregas').doc(uid), {
      estado: 'FALLIDO',
      ultimoError: 'SIN_DISPOSITIVO_REGISTRADO',
      intentos: FieldValue.increment(1),
    });
  }
  await lote.commit();
}

/**
 * Identificadores de notificación activos de un usuario (RF-USR-10).
 *
 * Exportada para las respuestas (DT-27), que notifican con el mismo criterio
 * que los avisos: tener dos formas de leer los tokens es cómo se llegó a que
 * una leyera el campo y la otra el identificador del documento.
 */
export async function tokensDe(uid: string): Promise<string[]> {
  return (await canalDe(uid)).tokens;
}

/**
 * Los tokens de una persona **y la versión de la aplicación** que corren.
 *
 * Van juntos porque salen de la misma lectura y se necesitan a la vez: la
 * versión decide si de ese aparato se puede afirmar que no mostró el aviso
 * (DT-31). Se queda con la versión más alta de sus aparatos: si uno de ellos
 * sabe acusar, el silencio ya significa algo.
 */
export async function canalDe(
  uid: string,
): Promise<{ tokens: string[]; suscripciones: SuscripcionWeb[]; version: string }> {
  const instantanea = await db
    .collection(RUTAS.usuarios)
    .doc(uid)
    .collection('dispositivos')
    .where('activo', '==', true)
    .get();

  // ──────────────────────────────────────────────────────────────────────────
  // EL TOKEN ES UN CAMPO. El identificador del documento YA NO lo es.
  // ──────────────────────────────────────────────────────────────────────────
  //
  // Aquí se devolvía `d.id`, y era correcto mientras el documento se
  // identificaba por el token. Al pasar a identificarlo por instalación
  // (DT-18) se cambió el lado que ESCRIBE y se olvidó este, que LEE.
  //
  // El efecto fue peor que el problema que DT-18 venía a resolver: se enviaba
  // a `ins_vg7tmesv…` como si fuera un token, Firebase lo rechazaba por
  // inválido, y la limpieza de tokens muertos —que borra por identificador de
  // documento para retirar los del esquema viejo— **borraba el dispositivo**.
  // Reinstalar no servía de nada: al primer envío volvía a desaparecer. Y
  // empeoraba solo, porque cada persona que reabría la aplicación migraba al
  // esquema nuevo y dejaba de recibir.
  //
  // El respaldo a `d.id` cubre un documento del esquema viejo al que le
  // faltara el campo. No debería haber ninguno —`crearDispositivo` siempre lo
  // incluye— pero equivocarse aquí deja a alguien sin avisos sin decirlo.
  // Por tramos numéricos: como texto, «1.5.10» quedaba antes que «1.5.9».
  const version = versionMasAlta(
    instantanea.docs.map((d) => (d.get('versionApp') as string | undefined) ?? ''),
  );

  // ──────────────────────────────────────────────────────────────────────────
  // Una sola vía por aparato, y se prefiere la propia.
  // ──────────────────────────────────────────────────────────────────────────
  //
  // Un aparato puede tener las dos cosas: el token de FCM de cuando se
  // registró y la suscripción propia que reportó después. Mandar por las dos
  // le enseñaría la misma notificación dos veces —en iPhone no se funden
  // aunque lleven la misma etiqueta—, así que se elige una.
  //
  // Se prefiere Web Push directo porque es la que el propio aparato sabe
  // renovar sin que nadie abra la aplicación, que es el problema que se estaba
  // resolviendo (DT-23).
  const tokens: string[] = [];
  const suscripciones: SuscripcionWeb[] = [];

  for (const d of instantanea.docs) {
    const web = d.get('webPush') as
      | { endpoint?: string; p256dh?: string; auth?: string }
      | undefined;
    if (web?.endpoint && web.p256dh && web.auth) {
      suscripciones.push({ endpoint: web.endpoint, p256dh: web.p256dh, auth: web.auth });
      continue;
    }
    const token = ((d.get('tokenFCM') as string | undefined) ?? d.id).trim();
    if (token.length > 0) {
      tokens.push(token);
    }
  }

  return { tokens, suscripciones, version };
}

/**
 * Manda una notificación suelta a todos los aparatos de una persona.
 *
 * Lo usan la insistencia (DT-31), las respuestas (DT-27) y la notificación de
 * prueba del registro. Cada aparato recibe por **su** vía —la propia si la
 * tiene, FCM si no— y lo muerto se retira, igual que en un envío normal.
 */
export async function avisarAPersona(
  uid: string,
  datos: Record<string, string>,
  esUrgente = false,
): Promise<{ entregado: boolean }> {
  const { tokens, suscripciones } = await canalDe(uid);
  let entregado = false;

  const muertasWeb: { uid: string; endpoint: string }[] = [];
  for (const s of suscripciones) {
    const r = await enviarPorWebPush(s, datos);
    entregado = entregado || r.ok;
    if (r.muerta) {
      muertasWeb.push({ uid, endpoint: s.endpoint });
    }
  }
  await retirarSuscripcionesMuertas(muertasWeb);

  if (tokens.length > 0) {
    const mensajes: TokenMessage[] = tokens.map((token) => ({
      token,
      data: datos,
      webpush: { headers: cabecerasDeEnvio(esUrgente), fcmOptions: { link: '/' } },
    }));
    const respuesta = await getMessaging().sendEach(mensajes);
    const muertos: { uid: string; token: string }[] = [];
    respuesta.responses.forEach((r, i) => {
      const token = tokens[i];
      entregado = entregado || r.success;
      if (!r.success && token !== undefined && esTokenMuerto(r.error?.code)) {
        muertos.push({ uid, token });
      }
    });
    await retirarTokensMuertos(muertos);
  }

  return { entregado };
}

/** Traduce los errores del dominio a los que entiende el cliente. */
function traducirError(e: unknown): HttpsError {
  if (e instanceof HttpsError) {
    return e;
  }
  if (e instanceof ErrorAutorizacion) {
    return new HttpsError('permission-denied', e.message, { codigo: e.codigo });
  }
  if (e instanceof ErrorDominio) {
    return new HttpsError('invalid-argument', e.message, { codigo: e.codigo });
  }
  // Firestore devuelve ALREADY_EXISTS —código 6— cuando el `create` del mensaje
  // choca con uno que ya está. Solo puede ocurrir si llega dos veces el mismo
  // identificador reservado, o sea un segundo envío del mismo formulario. Es
  // exactamente lo que hay que impedir (DT-24), y merece decirse con esas
  // palabras: dicho como «fallo interno» invita a volver a pulsar, que es
  // justamente lo que no debe hacerse.
  if (esDocumentoYaExistente(e)) {
    return new HttpsError('already-exists', 'Este aviso ya se envió. No se mandó de nuevo.', {
      codigo: 'MENSAJE_YA_ENVIADO',
    });
  }
  logger.error('Fallo enviando el mensaje', { error: String(e) });
  return new HttpsError('internal', 'No se pudo enviar el mensaje.');
}

/**
 * Despacha una ocurrencia concreta de un mensaje que ya existe.
 *
 * ───────────────────────────────────────────────────────────────────────────
 * Los destinatarios se resuelven AHORA, no cuando se programó.
 * ───────────────────────────────────────────────────────────────────────────
 *
 * Entre programar un simulacro y el día del simulacro puede entrar personal
 * nuevo o desactivarse una cuenta. Lo que importa es quién está cuando el
 * aviso sale, no quién estaba cuando alguien lo escribió.
 *
 * La usa el despachador programado (RF-PRG-12) y la comparte con el envío
 * inmediato, para que una alerta programada y una inmediata lleguen
 * exactamente igual.
 */
export async function despacharMensaje(
  refMensaje: DocumentReference,
  ocurrenciaId: string,
): Promise<{ total: number; entregados: number; fallidos: number }> {
  const doc = await refMensaje.get();

  const mensaje = {
    titulo: doc.get('titulo') as string,
    cuerpo: doc.get('cuerpo') as string,
    tipo: doc.get('tipo') as TipoMensaje,
    formato: (doc.get('formato') as string[] | undefined) ?? ['TEXTO'],
  };

  const destinatarios = doc.get('destinatarios') as Destinatarios;
  // La sede es la del mensaje, la de quien lo programó. Sin el campo, de
  // antes de la 2.0: la inicial.
  const sedeId = sedeDelDocumento(doc.data());
  const { usuarios, grupos, facultades } = await leerPadron(destinatarios, sedeId);
  const resolucion = resolverDestinatarios(
    destinatarios,
    usuarios,
    grupos,
    doc.get('creadoPor') as string | undefined ?? null,
    sedeId,
    facultades,
    // Lo programó quien coordina una facultad: el límite sigue al salir.
    (doc.get('soloFacultades') as string[] | undefined) ?? null,
  );

  if (resolucion.uids.length === 0) {
    await refMensaje.update({ estado: 'FALLIDO' });
    return { total: 0, entregados: 0, fallidos: 0 };
  }

  // La lista plana se actualiza en cada ocurrencia: es lo que permite a las
  // reglas decidir si quien lee es destinatario (documento 05, 2.4).
  await refMensaje.update({
    destinatariosUids: resolucion.uids,
    totalDestinatarios: resolucion.uids.length,
  });

  const { entregados, fallidos } = await ejecutarDespacho(
    refMensaje,
    ocurrenciaId,
    mensaje,
    resolucion.uids,
    sedeId,
    enVariasSedes(usuarios),
  );

  return { total: resolucion.uids.length, entregados, fallidos };
}

/** Crea la ocurrencia, sus entregas, despacha y deja el resultado escrito. */
async function ejecutarDespacho(
  refMensaje: DocumentReference,
  ocurrenciaId: string,
  mensaje: {
    titulo: string;
    cuerpo: string;
    tipo: TipoMensaje;
    formato: readonly string[];
  },
  uids: readonly string[],
  sedeId: string,
  variasSedes: ReadonlySet<string> = new Set(),
): Promise<{ entregados: number; fallidos: number; estadoFinal: string }> {
  const refOcurrencia = refMensaje.collection('ocurrencias').doc(ocurrenciaId);

  await refOcurrencia.set({
    estado: 'EN_ENVIO',
    programadaPara: FieldValue.serverTimestamp(),
    totalDestinatarios: uids.length,
  });

  const acuses = await escribirEntregasPendientes(refOcurrencia, refMensaje.id, uids, sedeId);

  // Solo se lee el nombre de la sede si alguien lo va a ver.
  const sede: SedeEnLaNotificacion = {
    id: sedeId,
    nombre: variasSedes.size > 0 ? await nombreDeSede(sedeId) : '',
    variasSedes,
  };
  const { entregados, fallidos } = await despachar(
    refOcurrencia,
    refMensaje.id,
    acuses,
    mensaje,
    uids,
    sede,
  );

  const estadoFinal = fallidos === 0 ? 'ENVIADO' : 'ENVIADO_CON_FALLOS';

  await refMensaje.update({
    estado: estadoFinal,
    enviadoEn: FieldValue.serverTimestamp(),
    'resumenEntrega.entregados': FieldValue.increment(entregados),
    'resumenEntrega.fallidos': FieldValue.increment(fallidos),
  });
  await refOcurrencia.update({
    estado: fallidos === 0 ? 'COMPLETADA' : 'COMPLETADA_CON_FALLOS',
  });

  return { entregados, fallidos, estadoFinal };
}
