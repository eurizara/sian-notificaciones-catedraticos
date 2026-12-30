/**
 * SIAN — Functions de administración: invitaciones, usuarios y grupos.
 *
 * Todas comparten la misma disciplina, que es la del patrón Command auditable
 * del documento 02, sección 4:
 *
 *   1. Comprobar el permiso **en el servidor**, contra los custom claims. La
 *      interfaz ya oculta lo que no corresponde, pero ocultar no es impedir
 *      (RN-01).
 *   2. Validar con el dominio.
 *   3. Aplicar el efecto.
 *   4. Dejar asiento en bitácora, sin excepción (RNF-17).
 */

import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

import { crearAsiento, type Actor, type TipoEvento } from '../domain/bitacora';
import { ErrorDominio } from '../domain/errores';
import { crearGrupo, normalizarMiembros, rozaElLimite } from '../domain/grupo';
import { crearInvitacion, interpretarCsv, type Invitacion } from '../domain/invitacion';
import { exigirPermiso, type Permiso , recibeAvisos } from '../domain/autorizacion';
import { ROLES, type Rol } from '../domain/tipos';
import { claimsDe, type PerfilUsuario } from '../application/activarSesion';
import {
  SEDE_INICIAL,
  ambito,
  conCoordinacionEnSede,
  conFacultadesEnSede,
  conRolEnSede,
  esIdDeFacultad,
  exigirMiembrosEnLugar,
  membresiasDe,
  miembrosFueraDeLugar,
  motivoParaNoTocarLaCuenta,
  perteneceASede,
  rolEnSede,
  sedeDelDocumento,
  sedePrincipal,
  sedesDeMembresias,
  sedesDelToken,
} from '../domain/sede';
import {
  esDeSuGente,
  esSoloSuyo,
  exigirSoloSuyo,
  facultadesTrasElCambio,
  type SujetoConAmbito,
} from '../domain/coordinacionDeFacultad';
import { quienPide, rolDelActor } from '../infrastructure/quienPide';
import { rolDeLaSedePrincipal, rolDelPerfilEnSede, sujetoEnSede } from '../application/sedeDeLaPeticion';
import { leerFacultades } from '../infrastructure/sedes';
import { FieldValue, OPCIONES_LLAMABLE, RUTAS, auth, db } from '../infrastructure/firebase';
import {
  actualizarPerfil,
  buscarPerfil,
  eliminarInvitacion,
  escribirAsiento,
  escribirAsientos,
  buscarPerfilPorCorreo,
  guardarInvitaciones,
  lugarDeLaInvitacion,
  reemplazarMembresias,
} from '../infrastructure/repositorios';

// ---------------------------------------------------------------------------
// Comprobación de permisos, del lado del servidor
// ---------------------------------------------------------------------------

interface Solicitante {
  readonly actor: Actor;
  /** El rol EN la sede donde actúa (2.0). */
  readonly rol: Rol;
  /** La sede donde actúa: solo administra gente y grupos de ella (RF-SED-05). */
  readonly sedeId: string;
  /** Coordina solo estas facultades (RF-FAC-06). `null`: toda la sede. */
  readonly soloFacultades: readonly string[] | null;
}

/**
 * Verifica que quien llama esté autenticado, activo y tenga el permiso.
 *
 * Lee el rol de los **custom claims**, no de lo que mande el cliente: el
 * cliente puede decir lo que quiera, el token lo firma el servidor.
 */
async function exigir(
  peticion: CallableRequest,
  permiso: Permiso,
  /**
   * La función está preparada para quien coordina solo una facultad y mira
   * `soloFacultades`. Sin decirlo, esa persona se rechaza: es catedrática.
   */
  { porFacultad = false }: { porFacultad?: boolean } = {},
): Promise<Solicitante> {
  if (!peticion.auth) {
    throw new HttpsError('unauthenticated', 'Hay que iniciar sesión.');
  }

  const uid = peticion.auth.uid;
  const correo = (peticion.auth.token.email as string | undefined) ?? '';

  // El permiso se mira con el rol en la sede donde actúa (2.0).
  let sujeto: SujetoConAmbito;
  try {
    const pedida = (peticion.data as { sedeId?: unknown } | undefined)?.sedeId;
    sujeto = porFacultad
      ? await quienPide(peticion.auth, pedida)
      : { ...sujetoEnSede(peticion.auth, pedida), soloFacultades: null };
    exigirPermiso(sujeto, permiso);
  } catch (e) {
    throw new HttpsError(
      'permission-denied',
      e instanceof ErrorDominio ? e.message : 'No tienes permiso para esta operación.',
    );
  }
  const { rol, sedeId, soloFacultades } = sujeto;
  return { actor: { uid, correo, rol: rolDelActor(sujeto) }, rol, sedeId, soloFacultades };
}

/**
 * Un coordinador solo administra a gente de su sede (RF-SED-05). Para quien no
 * es de ella se responde lo mismo que si no existiera: no se confirma ni que
 * esa persona exista en otra sede.
 */
function exigirDeLaSede(perfil: PerfilUsuario | null, solicitante: Solicitante): PerfilUsuario {
  if (
    !perfil ||
    !perteneceASede(perfil, solicitante.sedeId) ||
    !esDeSuGente(solicitante.soloFacultades, { rol: perfil.rol, membresias: perfil.membresias }, solicitante.sedeId)
  ) {
    throw new HttpsError('not-found', 'Ese usuario no existe.');
  }
  return perfil;
}

/**
 * Lo que vale para la cuenta entera —desactivarla, autorizaciones— exige
 * coordinar todas las sedes de la persona, o ser superadministrador (2.0.15).
 */
function exigirPoderSobreLaCuenta(peticion: CallableRequest, perfil: PerfilUsuario, solicitante: Solicitante): void {
  const token = peticion.auth?.token ?? {};
  const motivo = motivoParaNoTocarLaCuenta({
    sedesDelActor: sedesDelToken(token, solicitante.rol),
    actorEsSuperadministrador: (token as Record<string, unknown>).adminGeneral === true,
    objetivo: perfil,
  });
  if (motivo !== null) {
    throw new HttpsError('failed-precondition', motivo);
  }
}

/** Traduce un error del dominio a algo que el cliente pueda mostrar. */
function comoHttps(e: unknown): HttpsError {
  if (e instanceof HttpsError) {
    return e;
  }
  if (e instanceof ErrorDominio) {
    return new HttpsError('invalid-argument', e.message, { codigo: e.codigo });
  }
  return new HttpsError('internal', 'Ocurrió un error inesperado.');
}

function asiento(
  tipo: TipoEvento,
  solicitante: Solicitante,
  entidad: 'USUARIO' | 'GRUPO' | 'INVITACION',
  entidadId: string,
  resumen: string,
  datos: Record<string, unknown> = {},
) {
  return crearAsiento({
    tipo,
    actor: solicitante.actor,
    entidad,
    entidadId,
    resumen,
    datos,
    origen: 'PANEL_WEB',
    // La sede donde actúa quien lo hace (2.0-f): sin ella, el asiento no se
    // veía en la bitácora de ninguna sede.
    sedeId: solicitante.sedeId,
  });
}

// ---------------------------------------------------------------------------
// Invitaciones — RF-USR-01, RF-AUT-03
// ---------------------------------------------------------------------------

export const crearInvitaciones = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS', { porFacultad: true });

  try {
    const datos = peticion.data as {
      correo?: string;
      rol?: string;
      nombre?: string;
      csv?: string;
      /** 2.0.1: facultades de la sede con que entra. Opcional. */
      facultades?: unknown;
    };
    // La persona entra en la sede de quien la invita (2.0.1).
    const conSede = (i: Invitacion): Invitacion => ({ ...i, sedeId: solicitante.sedeId });

    if (solicitante.soloFacultades !== null) {
      return await invitarAMiFacultad(datos, solicitante, solicitante.soloFacultades);
    }

    // Dos formas de entrada, un solo camino de validación: una invitación
    // suelta es una carga masiva de una línea.
    if (typeof datos.csv === 'string' && datos.csv.trim().length > 0) {
      const resultado = interpretarCsv(datos.csv, solicitante.actor.uid);
      const guardado = await guardarInvitaciones(resultado.validas.map(conSede));
      const rolDe = new Map(resultado.validas.map((i) => [i.correo, i.rolAsignado]));

      // Cada asiento dice lo que de verdad ocurrió con ese correo. Antes se
      // escribía «INVITACION_CREADA» para los tres casos, así que una carga
      // repetida dejaba en la bitácora doscientas altas de gente que ya estaba.
      await escribirAsientos([
        ...guardado.creadas.map((correo) =>
          asiento(
            'INVITACION_CREADA',
            solicitante,
            'INVITACION',
            correo,
            `Invitación por carga masiva: ${correo} como ${rolDe.get(correo)}`,
            { rolAsignado: rolDe.get(correo), origenCarga: 'CSV' },
          ),
        ),
        ...guardado.actualizadas.map((correo) =>
          asiento(
            'INVITACION_ACTUALIZADA',
            solicitante,
            'INVITACION',
            correo,
            `Invitación ya existente, actualizada a ${rolDe.get(correo)}: ${correo}`,
            { rolAsignado: rolDe.get(correo), origenCarga: 'CSV' },
          ),
        ),
      ]);

      return {
        creadas: guardado.creadas.length,
        actualizadas: guardado.actualizadas.length,
        yaEntraron: guardado.yaEntraron,
        deOtraSede: guardado.deOtraSede,
        rechazadas: resultado.rechazadas,
      };
    }

    const invitacion = crearInvitacion({
      correo: datos.correo ?? '',
      rolAsignado: datos.rol ?? '',
      nombre: datos.nombre ?? '',
      creadaPor: solicitante.actor.uid,
    });

    // Las facultades, solo activas del catálogo de la sede (RF-FAC-01).
    let facultades: string[] = [];
    if (datos.facultades !== undefined) {
      facultades = [
        ...(conFacultadesEnSede(
          { rol: invitacion.rolAsignado },
          SEDE_INICIAL,
          datos.facultades,
          await leerFacultades(solicitante.sedeId),
        )[SEDE_INICIAL]?.facultades ?? []),
      ];
    }
    const guardado = await guardarInvitaciones([
      { ...conSede(invitacion), ...(facultades.length > 0 ? { facultades } : {}) },
    ]);

    if (guardado.creadas.length + guardado.actualizadas.length > 0) {
      const nueva = guardado.creadas.length === 1;
      await escribirAsiento(
        asiento(
          nueva ? 'INVITACION_CREADA' : 'INVITACION_ACTUALIZADA',
          solicitante,
          'INVITACION',
          invitacion.correo,
          nueva
            ? `Invitación creada para ${invitacion.correo} como ${invitacion.rolAsignado}`
            : `Invitación ya existente, actualizada a ${invitacion.rolAsignado}: ${invitacion.correo}`,
          { rolAsignado: invitacion.rolAsignado },
        ),
      );
    }

    return {
      creadas: guardado.creadas.length,
      actualizadas: guardado.actualizadas.length,
      yaEntraron: guardado.yaEntraron,
      deOtraSede: guardado.deOtraSede,
      rechazadas: [],
    };
  } catch (e) {
    throw comoHttps(e);
  }
});

/**
 * Invitar —o agregar— a la facultad de quien la coordina (RF-FAC-06).
 *
 * Solo catedráticos, y siempre a una facultad suya. Si la persona ya está en la
 * sede no hay a quién invitar: se la agrega a la facultad. Es la forma de
 * sumar a alguien sin enseñarle a quien coordina una facultad la lista de toda
 * la sede.
 */
async function invitarAMiFacultad(
  datos: { correo?: string; rol?: string; nombre?: string; csv?: string; facultades?: unknown },
  solicitante: Solicitante,
  solo: readonly string[],
): Promise<Record<string, unknown>> {
  const { sedeId } = solicitante;
  const pedidas = Array.isArray(datos.facultades) && datos.facultades.length > 0
    ? datos.facultades.map(String)
    : solo.length === 1 ? [...solo] : [];
  exigirSoloSuyo(solo, pedidas, 'La facultad');
  // Que se ofrezca en la sede, como cualquier invitación (RF-FAC-01).
  const facultades = conFacultadesEnSede({ rol: 'CATEDRATICO' }, SEDE_INICIAL, pedidas, await leerFacultades(sedeId))[
    SEDE_INICIAL
  ]!.facultades;

  const porCsv = typeof datos.csv === 'string' && datos.csv.trim().length > 0;
  const leido = porCsv
    ? interpretarCsv(datos.csv!, solicitante.actor.uid)
    : {
        validas: [
          crearInvitacion({
            correo: datos.correo ?? '',
            rolAsignado: datos.rol ?? 'CATEDRATICO',
            nombre: datos.nombre ?? '',
            creadaPor: solicitante.actor.uid,
          }),
        ],
        rechazadas: [],
      };
  if (leido.validas.some((i) => i.rolAsignado !== 'CATEDRATICO')) {
    throw new HttpsError('permission-denied', 'Quien coordina una facultad solo invita catedráticos. Otro rol lo da la coordinación de la sede.');
  }

  const agregadas: string[] = [];
  const porInvitar: Invitacion[] = [];
  for (const i of leido.validas) {
    const perfil = await buscarPerfilPorCorreo(i.correo);
    const antes = perfil === null ? undefined : membresiasDe(perfil)[sedeId]?.facultades;
    if (perfil === null || antes === undefined) {
      porInvitar.push({ ...i, sedeId, facultades });
      continue;
    }
    await escribirFacultades(perfil, [...new Set([...antes, ...facultades])], solicitante);
    agregadas.push(i.correo);
  }

  const guardado = await guardarInvitaciones(porInvitar, solo);
  await escribirAsientos(
    [...guardado.creadas, ...guardado.actualizadas].map((correo) =>
      asiento(
        guardado.creadas.includes(correo) ? 'INVITACION_CREADA' : 'INVITACION_ACTUALIZADA',
        solicitante,
        'INVITACION',
        correo,
        `Invitación de ${correo} como catedrático de ${facultades.join(', ')}`,
        { rolAsignado: 'CATEDRATICO', facultades: [...facultades] },
      ),
    ),
  );
  return {
    creadas: guardado.creadas.length,
    actualizadas: guardado.actualizadas.length,
    yaEntraron: guardado.yaEntraron,
    deOtraSede: guardado.deOtraSede,
    agregadas,
    rechazadas: leido.rechazadas,
  };
}

export const revocarInvitacion = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS', { porFacultad: true });
  const correo = String((peticion.data as { correo?: string }).correo ?? '')
    .trim()
    .toLowerCase();

  if (!correo) {
    throw new HttpsError('invalid-argument', 'Falta el correo de la invitación.');
  }

  // 2.0.15: solo las de su sede. La de otra se responde como si no existiera.
  const lugar = await lugarDeLaInvitacion(correo);
  if (
    lugar === null ||
    lugar.sedeId !== solicitante.sedeId ||
    !esSoloSuyo(solicitante.soloFacultades, lugar.facultades)
  ) {
    throw new HttpsError('not-found', 'Esa invitación no existe.');
  }
  await eliminarInvitacion(correo);
  await escribirAsiento({
    ...asiento(
      'INVITACION_ELIMINADA',
      solicitante,
      'INVITACION',
      correo,
      `Invitación revocada para ${correo}`,
    ),
    // Ya no está el documento del que se sacarían.
    ambitos: lugar.facultades.map((f) => ambito(lugar.sedeId, f)),
  });

  return { revocada: correo };
});

// ---------------------------------------------------------------------------
// Usuarios — RF-USR-02, RF-AUT-08, RN-10
// ---------------------------------------------------------------------------

export const cambiarRol = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS');
  const { uid, rol } = peticion.data as { uid?: string; rol?: string };

  const nuevoRol = String(rol ?? '').toUpperCase() as Rol;
  if (!uid || !ROLES.includes(nuevoRol)) {
    throw new HttpsError('invalid-argument', 'Hace falta el usuario y un rol válido.');
  }

  const perfil = exigirDeLaSede(await buscarPerfil(uid), solicitante);
  if (uid === solicitante.actor.uid) {
    // Quitarse a uno mismo el rol de coordinador dejaría el sistema sin nadie
    // que pueda administrarlo.
    throw new HttpsError('failed-precondition', 'No puedes cambiar tu propio rol.');
  }

  // El rol es por sede (2.0): se cambia en la sede donde actúa quien lo pide.
  const sedeId = solicitante.sedeId;
  let membresias;
  try {
    membresias = conRolEnSede(perfil, sedeId, nuevoRol);
  } catch (e) {
    throw comoHttps(e);
  }
  // `rol` sigue siendo el de la sede principal, para las versiones anteriores.
  const rolPrincipal = membresias[sedePrincipal(membresias)]?.rol ?? nuevoRol;
  const actualizado: PerfilUsuario = { ...perfil, rol: rolPrincipal, membresias };
  await reemplazarMembresias(uid, membresias, rolPrincipal);
  await auth.setCustomUserClaims(uid, { ...claimsDe(actualizado) });
  await escribirAsiento(
    asiento(
      'USUARIO_ROL_CAMBIADO',
      solicitante,
      'USUARIO',
      uid,
      `Rol de ${perfil.correo} en ${sedeId}: ${rolEnSede(sedesDeMembresias(membresiasDe(perfil)), sedeId) ?? '—'} → ${nuevoRol}`,
      { rolAnterior: rolEnSede(sedesDeMembresias(membresiasDe(perfil)), sedeId) ?? '', rolNuevo: nuevoRol, sedeId },
    ),
  );

  return { uid, rol: nuevoRol };
});

export const cambiarEstadoUsuario = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS');
  const { uid, activo } = peticion.data as { uid?: string; activo?: boolean };

  if (!uid || typeof activo !== 'boolean') {
    throw new HttpsError('invalid-argument', 'Hace falta el usuario y el estado.');
  }
  if (uid === solicitante.actor.uid) {
    throw new HttpsError('failed-precondition', 'No puedes desactivar tu propia cuenta.');
  }

  const perfil = exigirDeLaSede(await buscarPerfil(uid), solicitante);
  exigirPoderSobreLaCuenta(peticion, perfil, solicitante);

  // RN-10: se desactiva, no se borra. El historial queda íntegro.
  await actualizarPerfil(uid, { activo });
  await auth.setCustomUserClaims(uid, { ...claimsDe({ ...perfil, activo }) });
  // Revocar los tokens hace efectiva la desactivación de inmediato; sin esto
  // el usuario seguiría operando hasta que su token caducara, hasta una hora.
  await auth.revokeRefreshTokens(uid);

  await escribirAsiento(
    asiento(
      activo ? 'USUARIO_REACTIVADO' : 'USUARIO_DESACTIVADO',
      solicitante,
      'USUARIO',
      uid,
      `${activo ? 'Reactivación' : 'Desactivación'} de ${perfil.correo}`,
      { correo: perfil.correo },
    ),
  );

  return { uid, activo };
});

export const cambiarAutorizacionesFinas = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS');
  const { uid, puedeEmitirUrgentes, puedeCrearRecurrentes, recibeAvisos: recibe } =
    peticion.data as {
      uid?: string;
      puedeEmitirUrgentes?: boolean;
      puedeCrearRecurrentes?: boolean;
      recibeAvisos?: boolean;
    };

  if (!uid) {
    throw new HttpsError('invalid-argument', 'Falta el usuario.');
  }

  const perfil = exigirDeLaSede(await buscarPerfil(uid), solicitante);
  exigirPoderSobreLaCuenta(peticion, perfil, solicitante);

  const urgentes = puedeEmitirUrgentes ?? perfil.puedeEmitirUrgentes;
  const recurrentes = puedeCrearRecurrentes ?? perfil.puedeCrearRecurrentes;
  // Al tocarla se fija explícitamente: a partir de ahí manda la decisión del
  // coordinador y ya no el valor por omisión del rol.
  const recibeFinal = recibe ?? recibeAvisos(perfil.rol, perfil.recibeAvisos);

  await actualizarPerfil(uid, {
    puedeEmitirUrgentes: urgentes,
    puedeCrearRecurrentes: recurrentes,
    recibeAvisos: recibeFinal,
  });
  await auth.setCustomUserClaims(uid, {
    ...claimsDe({
      ...perfil,
      puedeEmitirUrgentes: urgentes,
      puedeCrearRecurrentes: recurrentes,
      recibeAvisos: recibeFinal,
    }),
  });
  await escribirAsiento(
    asiento(
      'USUARIO_ROL_CAMBIADO',
      solicitante,
      'USUARIO',
      uid,
      `Autorizaciones finas de ${perfil.correo}: urgentes=${urgentes}, recurrentes=${recurrentes}, recibe=${recibeFinal}`,
      {
        puedeEmitirUrgentes: urgentes,
        puedeCrearRecurrentes: recurrentes,
        recibeAvisos: recibeFinal,
      },
    ),
  );

  return {
    uid,
    puedeEmitirUrgentes: urgentes,
    puedeCrearRecurrentes: recurrentes,
    recibeAvisos: recibeFinal,
  };
});

/** Escribe las facultades de alguien en la sede y deja el asiento. */
async function escribirFacultades(
  perfil: PerfilUsuario,
  facultades: readonly string[],
  solicitante: Solicitante,
): Promise<readonly string[]> {
  const { sedeId } = solicitante;
  const membresias = conFacultadesEnSede(perfil, sedeId, facultades, await leerFacultades(sedeId));
  const antes = membresiasDe(perfil)[sedeId]?.facultades ?? [];
  const despues = membresias[sedeId]?.facultades ?? [];
  await reemplazarMembresias(perfil.uid, membresias);
  await escribirAsiento(
    crearAsiento({
      tipo: 'USUARIO_FACULTADES_CAMBIADAS',
      actor: solicitante.actor,
      entidad: 'USUARIO',
      entidadId: perfil.uid,
      resumen: `Facultades de ${perfil.correo} en ${sedeId}: ${antes.join(', ') || '—'} → ${despues.join(', ') || '—'}`,
      datos: { antes, despues },
      sedeId,
      // Las de antes también: a quien coordina la que se quitó le consta.
      ambitos: [...new Set([...antes, ...despues])].map((f) => ambito(sedeId, f)),
    }),
  );
  return despues;
}

/**
 * A qué facultades de su sede pertenece una persona (2.0 · RF-FAC-01).
 *
 * Solo la coordinación de esa sede, y solo con facultades activas del catálogo
 * de la sede. No cambia el token: las facultades no viajan en él, se leen del
 * perfil al resolver un envío por facultad.
 */
export const cambiarFacultades = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS', { porFacultad: true });
  const { uid, facultades } = peticion.data as { uid?: string; facultades?: unknown };
  if (!uid) {
    throw new HttpsError('invalid-argument', 'Falta el usuario.');
  }
  const perfil = exigirDeLaSede(await buscarPerfil(uid), solicitante);

  try {
    if (!Array.isArray(facultades)) {
      throw new HttpsError('invalid-argument', 'La lista de facultades no es válida.');
    }
    const antes = membresiasDe(perfil)[solicitante.sedeId]?.facultades ?? [];
    const despues = await escribirFacultades(
      perfil,
      facultadesTrasElCambio(solicitante.soloFacultades, antes, facultades.map(String)),
      solicitante,
    );
    return { uid, facultades: despues };
  } catch (e) {
    throw comoHttps(e);
  }
});

/**
 * Qué facultades coordina una persona en una sede (RF-FAC-06).
 *
 * La nombra la coordinación de la sede, o un superadministrador en cualquiera.
 * Quien coordina una facultad no nombra a nadie: aquí sigue siendo catedrático.
 */
export const cambiarCoordinacionDeFacultad = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const datos = (peticion.data ?? {}) as { uid?: string; sedeId?: unknown; facultades?: unknown };
  let solicitante: Solicitante;
  const token: Record<string, unknown> = peticion.auth?.token ?? {};
  if (peticion.auth && token.activo === true && token.adminGeneral === true && esIdDeFacultad(datos.sedeId)) {
    const rol = rolDeLaSedePrincipal(token);
    solicitante = {
      actor: { uid: peticion.auth.uid, correo: (token.email as string | undefined) ?? '', rol },
      rol,
      sedeId: datos.sedeId,
      soloFacultades: null,
    };
  } else {
    solicitante = await exigir(peticion, 'ADMINISTRAR_USUARIOS');
  }
  if (!datos.uid) {
    throw new HttpsError('invalid-argument', 'Falta el usuario.');
  }
  const perfil = exigirDeLaSede(await buscarPerfil(datos.uid), solicitante);

  try {
    const { sedeId } = solicitante;
    const antes = membresiasDe(perfil)[sedeId]?.coordina ?? [];
    const membresias = conCoordinacionEnSede(perfil, sedeId, datos.facultades, await leerFacultades(sedeId));
    const despues = membresias[sedeId]?.coordina ?? [];
    await reemplazarMembresias(perfil.uid, membresias);
    await auth.setCustomUserClaims(perfil.uid, { ...claimsDe({ ...perfil, membresias }) });
    await escribirAsiento(
      crearAsiento({
        tipo: 'USUARIO_COORDINACION_CAMBIADA',
        actor: solicitante.actor,
        entidad: 'USUARIO',
        entidadId: perfil.uid,
        resumen: `Facultades que coordina ${perfil.correo} en ${sedeId}: ${antes.join(', ') || '—'} → ${despues.join(', ') || '—'}`,
        datos: { antes, despues },
        sedeId,
        ambitos: [...new Set([...antes, ...despues])].map((f) => ambito(sedeId, f)),
      }),
    );
    return { uid: perfil.uid, coordina: despues };
  } catch (e) {
    throw comoHttps(e);
  }
});

// ---------------------------------------------------------------------------
// Grupos — RF-USR-03, RF-USR-04, DT-08
// ---------------------------------------------------------------------------

export const guardarGrupo = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_GRUPOS', { porFacultad: true });
  const { grupoId, nombre, descripcion, miembros, facultadId } = peticion.data as {
    grupoId?: string;
    nombre?: string;
    descripcion?: string;
    miembros?: string[];
    /** Opcional (RF-FAC-03): la facultad a la que pertenece el grupo. */
    facultadId?: string | null;
  };

  try {
    if (facultadId !== undefined && facultadId !== null && !esIdDeFacultad(facultadId)) {
      throw new HttpsError('invalid-argument', 'La facultad no es válida.');
    }
    const grupo = crearGrupo({
      nombre: nombre ?? '',
      descripcion: descripcion ?? '',
      miembros: normalizarMiembros(miembros ?? []),
      creadoPor: solicitante.actor.uid,
    });

    const ref = grupoId
      ? db.collection(RUTAS.grupos).doc(grupoId)
      : db.collection(RUTAS.grupos).doc();

    // Un grupo es de una sede (RF-SED-01): la de quien lo crea. Editar uno de
    // otra sede se responde como si no existiera.
    let facultadPrevia: string | null = null;
    if (grupoId) {
      const previo = await ref.get();
      if (!previo.exists || sedeDelDocumento(previo.data()) !== solicitante.sedeId) {
        throw new HttpsError('not-found', 'Ese grupo no existe.');
      }
      facultadPrevia = (previo.get('facultadId') as string | null | undefined) ?? null;
      if (!esSoloSuyo(solicitante.soloFacultades, facultadPrevia === null ? [] : [facultadPrevia])) {
        throw new HttpsError('not-found', 'Ese grupo no existe.');
      }
    }

    // 2.0.7: la facultad tiene que ofrecerse en la sede, y cada miembro tiene
    // que ser de la sede (y de esa facultad, si el grupo tiene una).
    const facultadDelGrupo = facultadId === undefined ? facultadPrevia : facultadId;
    exigirSoloSuyo(solicitante.soloFacultades, facultadDelGrupo === null ? [] : [facultadDelGrupo], 'El grupo');
    if (facultadDelGrupo !== null) {
      const ofrecidas = await leerFacultades(solicitante.sedeId);
      if (!ofrecidas.some((f) => f.id === facultadDelGrupo && f.activa)) {
        throw new HttpsError('invalid-argument', 'Esa facultad no se ofrece en esta sede.');
      }
    }
    if (grupo.miembros.length > 0) {
      const perfiles = await db.getAll(
        ...grupo.miembros.map((uid) => db.collection(RUTAS.usuarios).doc(uid)),
      );
      const porUid = new Map(
        perfiles
          .filter((p) => p.exists)
          .map((p) => [p.id, { rol: (p.get('rol') as Rol | undefined) ?? 'CATEDRATICO', membresias: p.get('membresias') as unknown }]),
      );
      const nombres = new Map(perfiles.map((p) => [p.id, (p.get('nombre') as string | undefined) ?? '']));
      exigirMiembrosEnLugar(
        miembrosFueraDeLugar(grupo.miembros, porUid, solicitante.sedeId, facultadDelGrupo).map((uid) => ({
          uid,
          nombre: nombres.get(uid) ?? '',
        })),
        facultadDelGrupo !== null,
      );
    }

    await ref.set(
      {
        sedeId: solicitante.sedeId,
        ...(facultadId === undefined ? {} : { facultadId: facultadId ?? null }),
        ambitos: facultadDelGrupo === null ? [] : [ambito(solicitante.sedeId, facultadDelGrupo)],
        nombre: grupo.nombre,
        descripcion: grupo.descripcion,
        miembros: grupo.miembros,
        totalMiembros: grupo.totalMiembros,
        creadoPor: grupo.creadoPor,
        activo: grupo.activo,
        ...(grupoId ? {} : { creadoEn: FieldValue.serverTimestamp() }),
        actualizadoEn: FieldValue.serverTimestamp(),
      },
      { merge: true },
    );

    await escribirAsiento(
      asiento(
        grupoId ? 'GRUPO_MODIFICADO' : 'GRUPO_CREADO',
        solicitante,
        'GRUPO',
        ref.id,
        `${grupoId ? 'Modificación' : 'Creación'} del grupo «${grupo.nombre}» con ${grupo.totalMiembros} miembros`,
        { totalMiembros: grupo.totalMiembros },
      ),
    );

    return {
      grupoId: ref.id,
      totalMiembros: grupo.totalMiembros,
      // Aviso temprano de DT-08: llegar a 200 y descubrirlo el día que hace
      // falta agregar a alguien es peor que saberlo con margen.
      rozaElLimite: rozaElLimite(grupo.totalMiembros),
    };
  } catch (e) {
    throw comoHttps(e);
  }
});

/**
 * Activa o desactiva un grupo (RF-USR-04).
 *
 * No se borra: un grupo borrado dejaría mensajes históricos apuntando a algo
 * que ya no existe, y el reporte de entregas de un simulacro pasado tiene que
 * poder decir a qué grupo se envió. Desactivar lo saca de la lista de
 * destinatarios elegibles y conserva el rastro (RN-03 aplicado a grupos).
 */
export const cambiarEstadoGrupo = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_GRUPOS', { porFacultad: true });
  const { grupoId, activo } = peticion.data as {
    grupoId?: string;
    activo?: boolean;
  };

  if (!grupoId) {
    throw new HttpsError('invalid-argument', 'Falta el identificador del grupo.');
  }

  try {
    const ref = db.collection(RUTAS.grupos).doc(grupoId);
    const instantanea = await ref.get();

    const facultad = instantanea.get('facultadId') as string | null | undefined;
    if (
      !instantanea.exists ||
      sedeDelDocumento(instantanea.data()) !== solicitante.sedeId ||
      !esSoloSuyo(solicitante.soloFacultades, facultad ? [facultad] : [])
    ) {
      throw new HttpsError('not-found', 'Ese grupo no existe.');
    }

    await ref.update({
      activo: activo === true,
      actualizadoEn: FieldValue.serverTimestamp(),
    });

    await escribirAsiento(
      asiento(
        'GRUPO_MODIFICADO',
        solicitante,
        'GRUPO',
        grupoId,
        `${activo === true ? 'Reactivación' : 'Desactivación'} del grupo «${instantanea.get('nombre') as string}»`,
        { activo: activo === true },
      ),
    );

    return { grupoId, activo: activo === true };
  } catch (e) {
    throw comoHttps(e);
  }
});

/**
 * Quiénes se pueden meter en un grupo (RF-USR-03).
 *
 * ─────────────────────────────────────────────────────────────────────────────
 * Existe porque un administrador académico NO puede leer el padrón.
 * ─────────────────────────────────────────────────────────────────────────────
 *
 * Las reglas solo abren `usuarios` al coordinador, al auditor y al propio
 * interesado (documento 05, sección 5), y está bien que así sea: administrar
 * grupos no debería dar acceso a la lista completa de la institución con sus
 * roles y sus autorizaciones.
 *
 * Pero para armar un grupo hacen falta nombres. Aquí se devuelve lo mínimo
 * —quién recibe avisos, con su nombre y su correo— y nada más: ni rol, ni
 * banderas, ni quién está desactivado. Suficiente para elegir, insuficiente
 * para hacerse un directorio.
 */
export const destinatariosElegibles = onCall(OPCIONES_LLAMABLE, async (peticion) => {
  const solicitante = await exigir(peticion, 'ADMINISTRAR_GRUPOS', { porFacultad: true });

  const instantanea = await db.collection(RUTAS.usuarios).get();

  const elegibles = instantanea.docs
    .filter((d) => {
      if (d.get('activo') !== true) {
        return false;
      }
      // Solo la gente de la sede, con el rol que tiene en ella (2.0).
      const rolAqui = rolDelPerfilEnSede(d.data(), solicitante.sedeId);
      return (
        rolAqui !== null &&
        recibeAvisos(rolAqui, d.get('recibeAvisos') as boolean | undefined) &&
        esDeSuGente(solicitante.soloFacultades, { rol: rolAqui, membresias: d.get('membresias') as unknown }, solicitante.sedeId)
      );
    })
    .map((d) => ({
      uid: d.id,
      nombre: (d.get('nombre') as string | undefined) ?? d.id,
      correo: (d.get('correo') as string | undefined) ?? '',
      // 2.0.7: sus facultades EN esta sede, para ofrecer en un grupo de una
      // facultad solo a quien la tiene.
      facultades: membresiasDe({ rol: (d.get('rol') as Rol | undefined) ?? 'CATEDRATICO', membresias: d.get('membresias') as unknown })[
        solicitante.sedeId
      ]?.facultades ?? [],
    }));

  elegibles.sort((a, b) => a.nombre.localeCompare(b.nombre));

  return { elegibles };
});
