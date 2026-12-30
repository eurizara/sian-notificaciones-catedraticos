/**
 * Pruebas de las reglas de seguridad de Firestore — RNF-08.
 *
 * «Ningún cliente puede leer datos de otro usuario ni escribir fuera de su
 * ámbito.» Esa frase del documento 01 es la que se verifica aquí, caso por caso
 * y rol por rol, contra el emulador.
 *
 * Ejecutar con:
 *   firebase emulators:exec --only firestore "npm --prefix functions run test:rules"
 */

import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  doc,
  getDoc,
  getDocs,
  orderBy,
  deleteDoc,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const ID_PROYECTO = 'sian-reglas-test';

let entorno: RulesTestEnvironment;

/** Claims tal como los siembra la Function de alta de usuario. */
function claims(rol: string, activo = true, extra: Record<string, unknown> = {}) {
  return { rol, activo, ...extra };
}

const UID = {
  coordinador: 'uid-coordinador',
  administradora: 'uid-administradora',
  catedratico: 'uid-catedratico',
  otroCatedratico: 'uid-otro-catedratico',
  auditor: 'uid-auditor',
} as const;

function contexto(uid: string, rol: string, activo = true, extra: Record<string, unknown> = {}) {
  return entorno.authenticatedContext(uid, claims(rol, activo, extra)).firestore();
}

beforeAll(async () => {
  entorno = await initializeTestEnvironment({
    projectId: ID_PROYECTO,
    firestore: {
      rules: readFileSync(join(__dirname, '../../../firestore.rules'), 'utf8'),
    },
  });
});

afterAll(async () => {
  await entorno.cleanup();
});

beforeEach(async () => {
  await entorno.clearFirestore();

  // Siembra con las reglas desactivadas: representa lo que escribe el SDK de
  // administración desde las Cloud Functions, que no pasa por estas reglas.
  await entorno.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();

    await setDoc(doc(db, 'usuarios', UID.catedratico), {
      correo: 'catedratico@umg.edu.gt',
      nombre: 'Catedrático de Prueba',
      rol: 'CATEDRATICO',
      activo: true,
    });
    await setDoc(doc(db, 'usuarios', UID.otroCatedratico), {
      correo: 'otro@umg.edu.gt',
      nombre: 'Otro Catedrático',
      rol: 'CATEDRATICO',
      activo: true,
    });

    await setDoc(doc(db, 'grupos', 'g-1'), { nombre: 'Facultad de Ingeniería', totalMiembros: 2 });

    // Mensaje emitido por la administradora, dirigido al catedrático.
    await setDoc(doc(db, 'mensajes', 'm-1'), {
      titulo: 'Simulacro',
      tipo: 'URGENTE',
      creadoPor: UID.administradora,
      destinatariosUids: [UID.catedratico],
    });
    await setDoc(doc(db, 'mensajes', 'm-1', 'ocurrencias', 'o-1'), { numero: 1 });
    await setDoc(doc(db, 'mensajes', 'm-1', 'ocurrencias', 'o-1', 'entregas', UID.catedratico), {
      uid: UID.catedratico,
      mensajeId: 'm-1',
      estado: 'ENTREGADO',
      // Sin `entregadoEn` la consulta del historial no devolvería nada: ordena
      // por ese campo, y Firestore excluye los documentos que no lo tienen.
      entregadoEn: new Date('2026-08-03T13:00:00Z'),
    });

    await setDoc(doc(db, 'bitacora', 'b-1'), { tipo: 'MENSAJE_CREADO', actorUid: UID.administradora });
    await setDoc(doc(db, 'cola_despacho', 'c-1'), { mensajeId: 'm-1', estado: 'PENDIENTE' });
    await setDoc(doc(db, 'fallos_aparato', 'f-1'), { que: 'worker', veces: 1 });
    await setDoc(doc(db, 'plantillas', 'p-1'), {
      sedeId: 'bdm',
      nombre: 'Simulacro',
      titulo: 'Simulacro de evacuación',
      cuerpo: 'Hoy a las 10:00.',
      urgente: false,
      requiereConfirmacion: true,
      creadaPor: UID.administradora,
      actualizadaEn: new Date(),
    });
    await setDoc(doc(db, 'invitaciones', 'nuevo@umg.edu.gt'), { rolAsignado: 'CATEDRATICO' });
    await setDoc(doc(db, 'configuracion', 'institucional'), { zonaHoraria: 'America/Guatemala' });
    await setDoc(doc(db, 'sedes', 'bdm'), { nombre: 'Boca del Monte', activa: true });
    await setDoc(doc(db, 'sedes', 'bdm', 'facultades', 'ing-sistemas'), { nombre: 'Ingeniería en Sistemas', activa: true });
    await setDoc(doc(db, 'sedes', 'otra'), { nombre: 'Otra sede', activa: true });
    await setDoc(doc(db, 'sedes', 'otra', 'facultades', 'derecho'), { nombre: 'Derecho', activa: true });
    await setDoc(doc(db, 'demostraciones', 'd-1'), { texto: 'Aviso fijo' });
  });
});

describe('Acceso sin autenticar', () => {
  it('no puede leer absolutamente nada', async () => {
    const db = entorno.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'usuarios', UID.catedratico)));
    await assertFails(getDoc(doc(db, 'mensajes', 'm-1')));
    await assertFails(getDoc(doc(db, 'configuracion', 'institucional')));
    await assertFails(getDoc(doc(db, 'grupos', 'g-1')));
  });

  it('no puede escribir nada', async () => {
    const db = entorno.unauthenticatedContext().firestore();
    await assertFails(setDoc(doc(db, 'usuarios', UID.catedratico), { rol: 'COORDINADOR' }));
  });
});

describe('Perfil de usuario', () => {
  it('el catedrático lee su propio perfil pero no el de un colega', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(getDoc(doc(db, 'usuarios', UID.catedratico)));
    await assertFails(getDoc(doc(db, 'usuarios', UID.otroCatedratico)));
  });

  it('el coordinador y el auditor leen los perfiles de las sedes donde coordinan o auditan (2.0-f)', async () => {
    // Sus perfiles dicen dónde coordinan (`sedesCoordina`, 2.0.12): las reglas
    // lo leen de ahí.
    await entorno.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'usuarios', UID.coordinador), { rol: 'COORDINADOR', sedesIds: ['bdm'], sedesCoordina: ['bdm'] });
      await setDoc(doc(db, 'usuarios', UID.auditor), { rol: 'AUDITOR', sedesIds: ['bdm'], sedesCoordina: ['bdm'] });
    });
    await assertSucceeds(
      getDoc(doc(contexto(UID.coordinador, 'COORDINADOR'), 'usuarios', UID.catedratico)),
    );
    await assertSucceeds(
      getDoc(doc(contexto(UID.auditor, 'AUDITOR'), 'usuarios', UID.catedratico)),
    );
  });

  it('RF-USR-08 · el usuario actualiza sus datos, nunca su rol ni su estado', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    const perfil = doc(db, 'usuarios', UID.catedratico);

    await assertSucceeds(updateDoc(perfil, { nombre: 'Nombre Actualizado' }));
    await assertSucceeds(updateDoc(perfil, { unidadAcademica: 'Ingeniería en Sistemas' }));

    // Escalada de privilegios: es el ataque que estas reglas existen para parar.
    await assertFails(updateDoc(perfil, { rol: 'COORDINADOR' }));
    await assertFails(updateDoc(perfil, { activo: false }));
    await assertFails(updateDoc(perfil, { correo: 'otro@umg.edu.gt' }));
    await assertFails(updateDoc(perfil, { puedeEmitirUrgentes: true }));
    await assertFails(updateDoc(perfil, { puedeCrearRecurrentes: true }));
  });

  it('la lista blanca de campos editables falla cerrado ante un campo nuevo', async () => {
    // Si mañana el modelo de datos gana un campo y nadie se acuerda de
    // protegerlo, el cliente sigue sin poder escribirlo. Ese es todo el motivo
    // de usar `hasOnly` con lista blanca en vez de `hasAny` con lista negra.
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertFails(
      updateDoc(doc(db, 'usuarios', UID.catedratico), { campoInventadoEnElFuturo: 'lo que sea' }),
    );
  });

  it('nadie crea ni borra perfiles desde el cliente', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(setDoc(doc(db, 'usuarios', 'uid-inventado'), { rol: 'COORDINADOR' }));
  });

  it('RF-USR-09 · el usuario registra sus propios dispositivos, no los ajenos', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(
      setDoc(doc(db, 'usuarios', UID.catedratico, 'dispositivos', 't-1'), {
        tokenFCM: 'token-abc',
        plataforma: 'WEB_ANDROID',
        activo: true,
      }),
    );
    await assertFails(
      setDoc(doc(db, 'usuarios', UID.otroCatedratico, 'dispositivos', 't-2'), {
        tokenFCM: 'token-robado',
      }),
    );
  });
});

describe('Mensajes', () => {
  it('el destinatario lee el mensaje que le fue enviado', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(getDoc(doc(db, 'mensajes', 'm-1')));
  });

  it('un catedrático que no es destinatario no lo lee', async () => {
    const db = contexto(UID.otroCatedratico, 'CATEDRATICO');
    await assertFails(getDoc(doc(db, 'mensajes', 'm-1')));
  });

  it('el emisor lee lo suyo; el coordinador y el auditor, todo', async () => {
    await assertSucceeds(
      getDoc(doc(contexto(UID.administradora, 'ADMINISTRADORA'), 'mensajes', 'm-1')),
    );
    await assertSucceeds(getDoc(doc(contexto(UID.coordinador, 'COORDINADOR'), 'mensajes', 'm-1')));
    await assertSucceeds(getDoc(doc(contexto(UID.auditor, 'AUDITOR'), 'mensajes', 'm-1')));
  });

  it('RN-03 · ningún cliente escribe mensajes, ni siquiera el coordinador', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(setDoc(doc(db, 'mensajes', 'm-2'), { titulo: 'Directo' }));
    await assertFails(updateDoc(doc(db, 'mensajes', 'm-1'), { titulo: 'Editado' }));
  });
});

describe('Entregas y confirmación de lectura', () => {
  it('el destinatario lee su propia entrega', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(
      getDoc(doc(db, 'mensajes', 'm-1', 'ocurrencias', 'o-1', 'entregas', UID.catedratico)),
    );
  });

  it('un catedrático no lee la entrega de otro', async () => {
    const db = contexto(UID.otroCatedratico, 'CATEDRATICO');
    await assertFails(
      getDoc(doc(db, 'mensajes', 'm-1', 'ocurrencias', 'o-1', 'entregas', UID.catedratico)),
    );
  });

  it('RF-CNF-04 · nadie confirma escribiendo directo en Firestore', async () => {
    // La confirmación tiene valor probatorio: solo la escribe el servidor.
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertFails(
      updateDoc(doc(db, 'mensajes', 'm-1', 'ocurrencias', 'o-1', 'entregas', UID.catedratico), {
        estado: 'CONFIRMADO',
        confirmadoEn: new Date(),
      }),
    );
  });
});

describe('DT-27 · respuestas: una conversación de dos', () => {
  // Los dos catedráticos recibieron el aviso de la administradora, y solo el
  // primero respondió. Es el caso que importa: estar entre los destinatarios
  // abre el aviso, pero NO las respuestas de un compañero.
  const HILO = ['mensajes', 'm-1', 'hilos', UID.catedratico] as const;
  const TURNO = [...HILO, 'turnos', 't-1'] as const;

  beforeEach(async () => {
    await entorno.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await updateDoc(doc(db, 'mensajes', 'm-1'), {
        destinatariosUids: [UID.catedratico, UID.otroCatedratico],
      });
      await setDoc(doc(db, ...HILO), {
        mensajeId: 'm-1',
        uid: UID.catedratico,
        emisorUid: UID.administradora,
        actualizadoEn: new Date('2026-09-11T15:00:00Z'),
        sinLeerEmisor: 1,
      });
      await setDoc(doc(db, ...TURNO), { lado: 'CATEDRATICO', texto: 'No puedo asistir.' });
      await setDoc(doc(db, 'mensajes', 'm-1', 'privado', 'respuestas'), { avisadoEn: new Date() });
    });
  });

  it('quien respondió lee su hilo y sus turnos', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(getDoc(doc(db, ...HILO)));
    await assertSucceeds(getDocs(collection(db, ...HILO, 'turnos')));
  });

  it('quien emitió el aviso lee el hilo y sus turnos', async () => {
    const db = contexto(UID.administradora, 'ADMINISTRADORA');
    await assertSucceeds(getDoc(doc(db, ...HILO)));
    await assertSucceeds(getDocs(collection(db, ...HILO, 'turnos')));
  });

  it('otro destinatario del MISMO aviso no lee la conversación', async () => {
    const db = contexto(UID.otroCatedratico, 'CATEDRATICO');
    await assertFails(getDoc(doc(db, ...HILO)));
    await assertFails(getDoc(doc(db, ...TURNO)));
    await assertFails(getDocs(collection(db, 'mensajes', 'm-1', 'hilos')));
  });

  it('el coordinador lee todos los avisos, pero no las conversaciones ajenas', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(getDoc(doc(db, ...HILO)));
    await assertFails(getDoc(doc(db, ...TURNO)));
  });

  it('el auditor tampoco', async () => {
    const db = contexto(UID.auditor, 'AUDITOR');
    await assertFails(getDoc(doc(db, ...HILO)));
    await assertFails(getDoc(doc(db, ...TURNO)));
  });

  it('el emisor reúne sus hilos de todos sus avisos filtrando por él', async () => {
    const db = contexto(UID.administradora, 'ADMINISTRADORA');
    await assertSucceeds(
      getDocs(
        query(
          collectionGroup(db, 'hilos'),
          where('emisorUid', '==', UID.administradora),
          orderBy('actualizadoEn', 'desc'),
        ),
      ),
    );
  });

  it('el catedrático reúne sus respuestas sin leer, y solo las suyas (1.6.15)', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(
      getDocs(
        query(
          collectionGroup(db, 'hilos'),
          where('uid', '==', UID.catedratico),
          where('sinLeerCatedratico', '>', 0),
        ),
      ),
    );
    await assertFails(
      getDocs(
        query(
          collectionGroup(db, 'hilos'),
          where('uid', '==', UID.otroCatedratico),
          where('sinLeerCatedratico', '>', 0),
        ),
      ),
    );
  });

  it('una consulta de hilos que no filtra por uno mismo se rechaza entera', async () => {
    const coordinador = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(getDocs(collectionGroup(coordinador, 'hilos')));
    await assertFails(
      getDocs(
        query(collectionGroup(coordinador, 'hilos'), where('emisorUid', '==', UID.administradora)),
      ),
    );
  });

  it('nadie escribe en un hilo desde el cliente, ni siquiera sus dos partes', async () => {
    // Si se pudiera, bastaría la consola para responder en nombre de otro.
    const catedratico = contexto(UID.catedratico, 'CATEDRATICO');
    const emisor = contexto(UID.administradora, 'ADMINISTRADORA');
    await assertFails(setDoc(doc(catedratico, ...HILO, 'turnos', 't-2'), { texto: 'Directo' }));
    await assertFails(updateDoc(doc(catedratico, ...HILO), { sinLeerCatedratico: 0 }));
    await assertFails(setDoc(doc(emisor, ...HILO, 'turnos', 't-3'), { texto: 'Directo' }));
    await assertFails(updateDoc(doc(emisor, ...HILO), { sinLeerEmisor: 0 }));
  });

  it('un catedrático no crea un hilo en nombre de otro', async () => {
    const db = contexto(UID.otroCatedratico, 'CATEDRATICO');
    await assertFails(
      setDoc(doc(db, 'mensajes', 'm-1', 'hilos', UID.otroCatedratico), {
        uid: UID.otroCatedratico,
        emisorUid: UID.otroCatedratico,
      }),
    );
  });

  it('lo que el servidor guarda para plegar notificaciones no lo lee nadie', async () => {
    await assertFails(
      getDoc(doc(contexto(UID.coordinador, 'COORDINADOR'), 'mensajes', 'm-1', 'privado', 'respuestas')),
    );
    await assertFails(
      getDoc(
        doc(contexto(UID.administradora, 'ADMINISTRADORA'), 'mensajes', 'm-1', 'privado', 'respuestas'),
      ),
    );
  });

  it('una cuenta desactivada ya no lee su conversación', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO', false);
    await assertFails(getDoc(doc(db, ...HILO)));
  });
});

describe('RF-ENT-12 · historial del catedrático por grupo de colecciones', () => {
  // Es la consulta que declara el documento 05, sección 4. Las consultas de
  // grupo de colecciones NO evalúan las reglas escritas sobre la ruta
  // completa: necesitan su propia declaración. Sin ella, el catedrático no
  // podría leer su propio historial y nadie se enteraría hasta construir la
  // bandeja.
  const historialDe = (db: ReturnType<typeof contexto>, uid: string) =>
    getDocs(
      query(
        collectionGroup(db, 'entregas'),
        where('uid', '==', uid),
        orderBy('entregadoEn', 'desc'),
      ),
    );

  it('el catedrático lee su propio historial', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(historialDe(db, UID.catedratico));
  });

  it('un catedrático no puede pedir el historial de otro', async () => {
    const db = contexto(UID.otroCatedratico, 'CATEDRATICO');
    await assertFails(historialDe(db, UID.catedratico));
  });

  it('RF-CNF-06 · el emisor y el auditor sí consultan entregas ajenas', async () => {
    await assertSucceeds(
      historialDe(contexto(UID.administradora, 'ADMINISTRADORA'), UID.catedratico),
    );
    await assertSucceeds(
      historialDe(contexto(UID.auditor, 'AUDITOR'), UID.catedratico),
    );
  });

  it('sin filtrar por uid, la consulta se rechaza entera', async () => {
    // Sin el filtro, las reglas no pueden garantizar que todo lo devuelto sea
    // suyo, así que Firestore rechaza la consulta completa en vez de recortar
    // el resultado.
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertFails(getDocs(query(collectionGroup(db, 'entregas'))));
  });
});

describe('Bitácora', () => {
  it('RF-BIT-04 · solo el coordinador y el auditor la leen', async () => {
    await assertSucceeds(getDoc(doc(contexto(UID.coordinador, 'COORDINADOR'), 'bitacora', 'b-1')));
    await assertSucceeds(getDoc(doc(contexto(UID.auditor, 'AUDITOR'), 'bitacora', 'b-1')));
    await assertFails(getDoc(doc(contexto(UID.catedratico, 'CATEDRATICO'), 'bitacora', 'b-1')));
    await assertFails(
      getDoc(doc(contexto(UID.administradora, 'ADMINISTRADORA'), 'bitacora', 'b-1')),
    );
  });

  it('RF-BIT-03 · es inmutable para todo cliente', async () => {
    for (const [uid, rol] of [
      [UID.coordinador, 'COORDINADOR'],
      [UID.auditor, 'AUDITOR'],
      [UID.catedratico, 'CATEDRATICO'],
    ] as const) {
      const db = contexto(uid, rol);
      await assertFails(setDoc(doc(db, 'bitacora', 'b-2'), { tipo: 'INVENTADO' }));
      await assertFails(updateDoc(doc(db, 'bitacora', 'b-1'), { tipo: 'ALTERADO' }));
    }
  });
});

describe('Cola de despacho', () => {
  it('es invisible para todos los roles, sin excepción', async () => {
    for (const [uid, rol] of [
      [UID.coordinador, 'COORDINADOR'],
      [UID.auditor, 'AUDITOR'],
      [UID.administradora, 'ADMINISTRADORA'],
      [UID.catedratico, 'CATEDRATICO'],
    ] as const) {
      const db = contexto(uid, rol);
      await assertFails(getDoc(doc(db, 'cola_despacho', 'c-1')));
      await assertFails(setDoc(doc(db, 'cola_despacho', 'c-2'), { estado: 'PENDIENTE' }));
    }
  });
});

describe('Fallos de los aparatos (DT-34)', () => {
  it('solo las funciones los leen y escriben: ningún rol, ni sin sesión', async () => {
    for (const db of [
      entorno.unauthenticatedContext().firestore(),
      contexto(UID.coordinador, 'COORDINADOR'),
      contexto(UID.catedratico, 'CATEDRATICO'),
    ]) {
      await assertFails(getDoc(doc(db, 'fallos_aparato', 'f-1')));
      await assertFails(setDoc(doc(db, 'fallos_aparato', 'f-2'), { que: 'worker' }));
      await assertFails(setDoc(doc(db, 'fallos_por_dia', '20260926'), { documentos: 0 }));
    }
  });
});

describe('Plantillas de avisos (RF-MSG-14)', () => {
  const buena = (creadaPor: string) => ({
    nombre: 'Recordatorio',
    titulo: 'Recuerde responder',
    cuerpo: 'Por favor responda el aviso anterior.',
    urgente: false,
    requiereConfirmacion: false,
    creadaPor,
    actualizadaEn: serverTimestamp(),
    sedeId: 'bdm',
  });

  it('quien emite avisos las lee y las crea a su nombre', async () => {
    for (const [uid, rol] of [
      [UID.coordinador, 'COORDINADOR'],
      [UID.administradora, 'ADMINISTRADORA'],
    ] as const) {
      const db = contexto(uid, rol);
      await assertSucceeds(getDoc(doc(db, 'plantillas', 'p-1')));
      await assertSucceeds(getDocs(query(collection(db, 'plantillas'), where('sedeId', '==', 'bdm'))));
      await assertSucceeds(setDoc(doc(db, 'plantillas', `nueva-${uid}`), buena(uid)));
    }
  });

  it('catedráticos, auditoría y sin sesión no las ven ni las tocan', async () => {
    for (const db of [
      contexto(UID.catedratico, 'CATEDRATICO'),
      contexto(UID.auditor, 'AUDITOR'),
      contexto(UID.administradora, 'ADMINISTRADORA', false),
      entorno.unauthenticatedContext().firestore(),
    ]) {
      await assertFails(getDoc(doc(db, 'plantillas', 'p-1')));
      await assertFails(setDoc(doc(db, 'plantillas', 'x'), buena(UID.catedratico)));
      await assertFails(deleteDoc(doc(db, 'plantillas', 'p-1')));
    }
  });

  it('no se crea a nombre de otro', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(setDoc(doc(db, 'plantillas', 'y'), buena(UID.administradora)));
  });

  it('con los mismos límites que un aviso, y sin campos de más', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    const malas: Record<string, unknown>[] = [
      { ...buena(UID.coordinador), nombre: '' },
      { ...buena(UID.coordinador), nombre: 'n'.repeat(61) },
      { ...buena(UID.coordinador), titulo: 't'.repeat(81) },
      { ...buena(UID.coordinador), cuerpo: 'c'.repeat(1001) },
      { ...buena(UID.coordinador), urgente: 'sí' },
      { ...buena(UID.coordinador), destinatarios: ['todos'] },
      { ...buena(UID.coordinador), actualizadaEn: new Date(2000, 0, 1) },
    ];
    for (const [i, mala] of malas.entries()) {
      await assertFails(setDoc(doc(db, 'plantillas', `mala-${i}`), mala));
    }
  });

  it('otra persona que emite la edita o la borra, pero no le cambia la autoría', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR');
    await assertFails(
      updateDoc(doc(db, 'plantillas', 'p-1'), {
        creadaPor: UID.coordinador,
        actualizadaEn: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      updateDoc(doc(db, 'plantillas', 'p-1'), {
        cuerpo: 'Hoy a las 11:00.',
        actualizadaEn: serverTimestamp(),
      }),
    );
    await assertSucceeds(deleteDoc(doc(db, 'plantillas', 'p-1')));
  });
});

describe('Invitaciones, grupos y configuración', () => {
  it('RF-AUT-03 · solo el coordinador consulta la lista blanca', async () => {
    await assertSucceeds(
      getDoc(doc(contexto(UID.coordinador, 'COORDINADOR'), 'invitaciones', 'nuevo@umg.edu.gt')),
    );
    await assertFails(
      getDoc(doc(contexto(UID.administradora, 'ADMINISTRADORA'), 'invitaciones', 'nuevo@umg.edu.gt')),
    );
    await assertFails(
      getDoc(doc(contexto(UID.catedratico, 'CATEDRATICO'), 'invitaciones', 'nuevo@umg.edu.gt')),
    );
  });

  it('la configuración la lee todo usuario activo; los grupos, quien emite; ninguno los escribe', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    // 2.0.17: un grupo dice quién está en él; a un catedrático no le hace falta.
    await assertFails(getDoc(doc(db, 'grupos', 'g-1')));
    await assertSucceeds(getDoc(doc(contexto(UID.administradora, 'ADMINISTRADORA'), 'grupos', 'g-1')));
    await assertSucceeds(getDoc(doc(db, 'configuracion', 'institucional')));
    await assertFails(setDoc(doc(db, 'grupos', 'g-2'), { nombre: 'Inventado' }));
    await assertFails(
      updateDoc(doc(db, 'configuracion', 'institucional'), { toleranciaRetrasoMin: 9999 }),
    );
  });
});

describe('RN-10 · usuario desactivado', () => {
  it('conserva la lectura de su perfil pero pierde el resto del sistema', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO', false);

    // Sigue siendo dueño de su documento, así que puede verlo.
    await assertSucceeds(getDoc(doc(db, 'usuarios', UID.catedratico)));

    // Pero deja de operar: ni configuración, ni grupos, ni actualizar perfil.
    await assertFails(getDoc(doc(db, 'configuracion', 'institucional')));
    await assertFails(getDoc(doc(db, 'grupos', 'g-1')));
    await assertFails(updateDoc(doc(db, 'usuarios', UID.catedratico), { nombre: 'Nuevo' }));
  });

  it('un coordinador desactivado pierde sus privilegios de coordinador', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR', false);
    await assertFails(getDoc(doc(db, 'bitacora', 'b-1')));
    await assertFails(getDoc(doc(db, 'usuarios', UID.catedratico)));
  });
});

describe('Token sin rol', () => {
  it('un usuario autenticado sin claims no obtiene privilegios por defecto', async () => {
    const db = entorno.authenticatedContext('uid-sin-claims').firestore();
    await assertFails(getDoc(doc(db, 'bitacora', 'b-1')));
    await assertFails(getDoc(doc(db, 'grupos', 'g-1')));
    await assertFails(getDoc(doc(db, 'mensajes', 'm-1')));
  });
});

describe('Demostración 2 · colección de solo lectura', () => {
  it('cualquier persona activa la puede leer', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(getDoc(doc(db, 'demostraciones', 'd-1')));
  });

  it('nadie la puede escribir desde la aplicación', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertFails(setDoc(doc(db, 'demostraciones', 'd-2'), { texto: 'Inventado' }));
  });
});

describe('2.0 · Sedes y facultades (ADR-009, RF-SED-05, RF-SED-06)', () => {
  it('un token de antes de la 2.0 lee la sede inicial y sus facultades, y nada de otra', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO');
    await assertSucceeds(getDoc(doc(db, 'sedes', 'bdm')));
    await assertSucceeds(getDoc(doc(db, 'sedes', 'bdm', 'facultades', 'ing-sistemas')));
    await assertFails(getDoc(doc(db, 'sedes', 'otra')));
    await assertFails(getDoc(doc(db, 'sedes', 'otra', 'facultades', 'derecho')));
  });

  it('con sedes en el token, solo las suyas', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO', true, { sedes: { otra: 'CATEDRATICO' } });
    await assertSucceeds(getDoc(doc(db, 'sedes', 'otra')));
    await assertSucceeds(getDoc(doc(db, 'sedes', 'otra', 'facultades', 'derecho')));
    await assertFails(getDoc(doc(db, 'sedes', 'bdm')));
    await assertFails(getDocs(collection(db, 'sedes')));
  });

  it('la administración general las lee y las lista todas', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR', true, {
      sedes: { bdm: 'COORDINADOR' },
      adminGeneral: true,
    });
    await assertSucceeds(getDoc(doc(db, 'sedes', 'otra')));
    await assertSucceeds(getDocs(collection(db, 'sedes')));
    await assertSucceeds(getDocs(collection(db, 'sedes', 'otra', 'facultades')));
  });

  it('nadie las escribe desde la aplicación, ni la administración general', async () => {
    const admin = contexto(UID.coordinador, 'COORDINADOR', true, { adminGeneral: true });
    await assertFails(setDoc(doc(admin, 'sedes', 'nueva'), { nombre: 'Nueva', activa: true }));
    await assertFails(updateDoc(doc(admin, 'sedes', 'bdm'), { activa: false }));
    await assertFails(
      setDoc(doc(admin, 'sedes', 'bdm', 'facultades', 'medicina'), { nombre: 'Medicina', activa: true }),
    );
  });

  it('un desactivado no lee ni su sede', async () => {
    const db = contexto(UID.catedratico, 'CATEDRATICO', false);
    await assertFails(getDoc(doc(db, 'sedes', 'bdm')));
  });
});

describe('2.0.6 · Catálogo único de facultades', () => {
  it('cualquier cuenta activa lo lee: la coordinación elige de él', async () => {
    const db = contexto(UID.coordinador, 'COORDINADOR', true, { sedes: { bdm: 'COORDINADOR' } });
    await assertSucceeds(getDocs(collection(db, 'facultades')));
    await assertSucceeds(getDoc(doc(db, 'facultades', 'ing-sistemas')));
    await assertSucceeds(getDoc(doc(contexto(UID.catedratico, 'CATEDRATICO'), 'facultades', 'ing-sistemas')));
  });

  it('un desactivado no lo lee', async () => {
    await assertFails(getDocs(collection(contexto(UID.catedratico, 'CATEDRATICO', false), 'facultades')));
  });

  it('nadie lo escribe desde la aplicación, ni el superadministrador: solo la función', async () => {
    const admin = contexto(UID.coordinador, 'COORDINADOR', true, { adminGeneral: true });
    await assertFails(setDoc(doc(admin, 'facultades', 'medicina'), { nombre: 'Medicina', activa: true }));
    await assertFails(setDoc(doc(admin, 'facultades', 'ing-sistemas'), { activa: false }));
  });
});

describe('2.0-f · las reglas exigen la sede (2.0.14)', () => {
  const VN = 'villa-nueva';
  const COORD_VN = 'uid-coord-vn';
  const MIXTO = 'uid-mixto';
  const SUPER = 'uid-super';

  beforeEach(async () => {
    await entorno.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'usuarios', COORD_VN), { rol: 'COORDINADOR', sedesIds: [VN], sedesCoordina: [VN] });
      // Catedrático en Boca del Monte y coordinador en Villa Nueva.
      await setDoc(doc(db, 'usuarios', MIXTO), { rol: 'CATEDRATICO', sedesIds: ['bdm', VN], sedesCoordina: [VN] });
      await setDoc(doc(db, 'usuarios', 'uid-de-vn'), { rol: 'CATEDRATICO', sedesIds: [VN], sedesCoordina: [] });
      await setDoc(doc(db, 'usuarios', 'uid-de-bdm'), { rol: 'CATEDRATICO', sedesIds: ['bdm'], sedesCoordina: [] });
      await setDoc(doc(db, 'grupos', 'g-vn'), { nombre: 'Psicología VN', sedeId: VN });
      await setDoc(doc(db, 'mensajes', 'm-vn'), { titulo: 'Aviso VN', sedeId: VN, creadoPor: COORD_VN, destinatariosUids: ['uid-de-vn'] });
      await setDoc(doc(db, 'mensajes', 'm-vn', 'ocurrencias', 'o-1', 'entregas', 'uid-de-vn'), {
        uid: 'uid-de-vn', mensajeId: 'm-vn', sedeId: VN, estado: 'ENTREGADO',
      });
      await setDoc(doc(db, 'bitacora', 'b-vn'), { tipo: 'GRUPO_CREADO', sedeId: VN });
      await setDoc(doc(db, 'invitaciones', 'nueva@umg.edu.gt'), { rolAsignado: 'CATEDRATICO', sedeId: VN });
    });
  });

  const coordVN = () => contexto(COORD_VN, 'COORDINADOR', true, { sedes: { [VN]: 'COORDINADOR' } });
  const mixto = () => contexto(MIXTO, 'CATEDRATICO', true, { sedes: { bdm: 'CATEDRATICO', [VN]: 'COORDINADOR' } });

  it('usuarios: la coordinación ve a la gente de su sede, no la de otra', async () => {
    const db = coordVN();
    await assertSucceeds(getDocs(query(collection(db, 'usuarios'), where('sedesIds', 'array-contains', VN))));
    await assertFails(getDocs(query(collection(db, 'usuarios'), where('sedesIds', 'array-contains', 'bdm'))));
    await assertFails(getDocs(collection(db, 'usuarios')));
    await assertFails(getDoc(doc(db, 'usuarios', 'uid-de-bdm')));
  });

  it('grupos, avisos, bitácora e invitaciones: los de su sede, y la consulta tiene que pedirla', async () => {
    const db = coordVN();
    for (const c of ['grupos', 'mensajes', 'bitacora', 'invitaciones']) {
      await assertSucceeds(getDocs(query(collection(db, c), where('sedeId', '==', VN))));
      await assertFails(getDocs(query(collection(db, c), where('sedeId', '==', 'bdm'))));
      await assertFails(getDocs(collection(db, c)));
    }
    await assertFails(getDoc(doc(db, 'grupos', 'g-1')));
    await assertFails(getDoc(doc(db, 'mensajes', 'm-1')));
    await assertFails(getDoc(doc(db, 'bitacora', 'b-1')));
  });

  it('con un rol distinto en cada sede, manda el de la sede del documento', async () => {
    const db = mixto();
    await assertSucceeds(getDocs(query(collection(db, 'bitacora'), where('sedeId', '==', VN))));
    // En Boca del Monte es catedrático: no ve la bitácora ni los avisos ajenos.
    await assertFails(getDocs(query(collection(db, 'bitacora'), where('sedeId', '==', 'bdm'))));
    await assertFails(getDoc(doc(db, 'mensajes', 'm-1')));
    await assertSucceeds(getDocs(query(collection(db, 'usuarios'), where('sedesIds', 'array-contains', VN))));
    await assertFails(getDocs(query(collection(db, 'usuarios'), where('sedesIds', 'array-contains', 'bdm'))));
  });

  it('entregas: la coordinación, las de su sede; el catedrático, solo las suyas', async () => {
    await assertSucceeds(
      getDocs(query(collectionGroup(coordVN(), 'entregas'), where('sedeId', '==', VN))),
    );
    await assertFails(getDocs(collectionGroup(coordVN(), 'entregas')));
    const catedratico = contexto('uid-de-vn', 'CATEDRATICO', true, { sedes: { [VN]: 'CATEDRATICO' } });
    await assertSucceeds(
      getDocs(query(collectionGroup(catedratico, 'entregas'), where('uid', '==', 'uid-de-vn'))),
    );
    await assertSucceeds(getDoc(doc(catedratico, 'mensajes', 'm-vn')));
  });

  it('el superadministrador ve a la gente y la bitácora de todas las sedes', async () => {
    const db = contexto(SUPER, 'COORDINADOR', true, { sedes: { bdm: 'COORDINADOR' }, adminGeneral: true });
    await assertSucceeds(getDocs(collection(db, 'usuarios')));
    await assertSucceeds(getDocs(query(collection(db, 'bitacora'), where('sedeId', '==', VN))));
  });

  it('2.0.16 · plantillas: cada sede, las suyas; y manda el rol en esa sede', async () => {
    await entorno.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'plantillas', 'p-vn'), { nombre: 'De VN', titulo: 't', cuerpo: 'c', creadaPor: COORD_VN, sedeId: VN });
      await setDoc(doc(ctx.firestore(), 'plantillas', 'p-bdm'), { nombre: 'De BDM', titulo: 't', cuerpo: 'c', creadaPor: 'x', sedeId: 'bdm' });
    });
    const nueva = (sedeId: string) => ({
      nombre: 'n', titulo: 't', cuerpo: 'c', creadaPor: MIXTO, actualizadaEn: serverTimestamp(), sedeId,
    });
    const db = mixto(); // da clases en Boca del Monte y coordina Villa Nueva
    await assertSucceeds(getDocs(query(collection(db, 'plantillas'), where('sedeId', '==', VN))));
    await assertSucceeds(setDoc(doc(db, 'plantillas', 'nueva-vn'), nueva(VN)));
    await assertFails(getDocs(query(collection(db, 'plantillas'), where('sedeId', '==', 'bdm'))));
    await assertFails(getDocs(collection(db, 'plantillas')));
    await assertFails(setDoc(doc(db, 'plantillas', 'nueva-bdm'), nueva('bdm')));
    await assertFails(deleteDoc(doc(db, 'plantillas', 'p-bdm')));
    // Ni se lleva una de su sede a otra.
    await assertFails(updateDoc(doc(db, 'plantillas', 'p-vn'), { sedeId: 'bdm', actualizadaEn: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(db, 'plantillas', 'p-vn'), { cuerpo: 'otro', actualizadaEn: serverTimestamp() }));
  });
});
