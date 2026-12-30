/**
 * Coordinar una facultad (RF-FAC-06, 2.0.17), contra el emulador.
 *
 * El caso que importa: Paty es CATEDRÁTICA en Boca del Monte —da clases en
 * Sistemas— y coordina Psicología. Manda en Psicología y en nada más: ni en
 * Sistemas, ni en la sede, ni en la Psicología de Villa Nueva. Se prueba en los
 * dos sitios que deciden: las funciones, llamándolas, y las reglas.
 */

import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { assertFails, assertSucceeds, initializeTestEnvironment, type RulesTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp, setDoc, where, type Firestore } from 'firebase/firestore';
import type { CallableRequest } from 'firebase-functions/v2/https';

import { crearAsiento } from '../../src/domain/bitacora';
import { camposDeSedes, type Membresias } from '../../src/domain/sede';
import { db } from '../../src/infrastructure/firebase';
import { escribirAsiento } from '../../src/infrastructure/repositorios';
import * as admin from '../../src/triggers/administracion';
import { detalleEntregas } from '../../src/triggers/confirmacion';
import { contarDestinatarios, personasDestinatarias } from '../../src/triggers/envio';
import { cambiarProgramacion, programarMensaje } from '../../src/triggers/programacion';
import { dispositivosQueNecesitanAtencion, retirarDispositivo } from '../../src/triggers/sonda';

// Los permisos de la sesión viven en Auth, que aquí no se levanta.
jest.mock('firebase-admin/auth', () => ({
  getAuth: () => ({ setCustomUserClaims: jest.fn().mockResolvedValue(undefined), revokeRefreshTokens: jest.fn() }),
}));

const VN = 'villa-nueva';
const correr = <T = Record<string, unknown>>(f: unknown, uid: string, data: Record<string, unknown>, token: Record<string, unknown> = {}): Promise<T> =>
  (f as { run: (r: CallableRequest) => Promise<T> }).run({
    auth: { uid, token: { activo: true, rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO' }, email: `${uid}@umg.edu.gt`, ...token } },
    data: { sedeId: 'bdm', ...data },
  } as unknown as CallableRequest);

const paty = <T = Record<string, unknown>>(f: unknown, data: Record<string, unknown> = {}) => correr<T>(f, 'paty', data);
const coord = <T = Record<string, unknown>>(f: unknown, data: Record<string, unknown> = {}) =>
  correr<T>(f, 'coord', data, { rol: 'COORDINADOR', sedes: { bdm: 'COORDINADOR' } });

async function codigo(p: Promise<unknown>): Promise<string> {
  return p.then(() => 'permitido', (e: { code?: string }) => e.code ?? String(e));
}

async function persona(uid: string, membresias: Membresias, extra: Record<string, unknown> = {}): Promise<void> {
  const rol = Object.values(membresias)[0]!.rol;
  await db.doc(`usuarios/${uid}`).set({
    nombre: uid, correo: `${uid}@umg.edu.gt`, activo: true, rol, zonaHoraria: 'America/Guatemala', proveedorAuth: 'google.com',
    puedeEmitirUrgentes: false, puedeCrearRecurrentes: false, membresias, ...camposDeSedes(membresias), ...extra,
  });
}

const cat = (facultades: string[], coordina?: string[]) => ({ rol: 'CATEDRATICO' as const, facultades, ...(coordina ? { coordina } : {}) });

let entorno: RulesTestEnvironment;

beforeAll(async () => {
  entorno = await initializeTestEnvironment({
    projectId: process.env.GCLOUD_PROJECT!,
    firestore: { rules: readFileSync(join(__dirname, '../../../firestore.rules'), 'utf8') },
  });
});

beforeEach(async () => {
  for (const c of ['usuarios', 'sedes', 'grupos', 'mensajes', 'invitaciones', 'bitacora', 'plantillas', 'cola_despacho']) {
    await db.recursiveDelete(db.collection(c));
  }
  for (const s of ['bdm', VN]) {
    await db.doc(`sedes/${s}`).set({ nombre: s, activa: true });
    for (const f of ['psi', 'sis']) await db.doc(`sedes/${s}/facultades/${f}`).set({ nombre: f, activa: true });
  }
  await persona('paty', { bdm: cat(['sis'], ['psi']) });
  await persona('coord', { bdm: { rol: 'COORDINADOR', facultades: [] } });
  await persona('ana-psi', { bdm: cat(['psi']) });
  await persona('leo-psi-sis', { bdm: cat(['psi', 'sis']) });
  await persona('beto-sis', { bdm: cat(['sis']) });
  await persona('vera-psi-vn', { [VN]: cat(['psi']) });
  await db.doc('grupos/g-psi').set({ nombre: 'Psi', sedeId: 'bdm', facultadId: 'psi', ambitos: ['bdm/psi'], activo: true, miembros: ['ana-psi'] });
  await db.doc('grupos/g-sis').set({ nombre: 'Sis', sedeId: 'bdm', facultadId: 'sis', ambitos: ['bdm/sis'], activo: true, miembros: ['beto-sis'] });
  await db.doc('grupos/g-libre').set({ nombre: 'Libre', sedeId: 'bdm', facultadId: null, ambitos: [], activo: true, miembros: ['ana-psi'] });
});

afterAll(async () => {
  await entorno.cleanup();
});

describe('nombrar a quien coordina una facultad', () => {
  it('la nombra la coordinación de la sede; queda en su perfil y en la bitácora de esa facultad', async () => {
    expect(await coord(admin.cambiarCoordinacionDeFacultad, { uid: 'ana-psi', facultades: ['psi'] })).toEqual({ uid: 'ana-psi', coordina: ['psi'] });
    const d = await db.doc('usuarios/ana-psi').get();
    expect(d.get('ambitosCoordina')).toEqual(['bdm/psi']);
    expect(d.get('membresias.bdm')).toEqual({ rol: 'CATEDRATICO', facultades: ['psi'], coordina: ['psi'] });
    const b = await db.collection('bitacora').get();
    expect(b.docs.map((x) => [x.get('tipo'), x.get('ambitos')])).toEqual([['USUARIO_COORDINACION_CAMBIADA', ['bdm/psi']]]);
  });

  it('quien coordina una facultad no nombra a nadie', async () => {
    expect(await codigo(paty(admin.cambiarCoordinacionDeFacultad, { uid: 'ana-psi', facultades: ['psi'] }))).toBe('permission-denied');
  });

  it('un superadministrador, en cualquier sede', async () => {
    const r = correr(admin.cambiarCoordinacionDeFacultad, 's', { uid: 'vera-psi-vn', sedeId: VN, facultades: ['psi'] }, { adminGeneral: true });
    expect(await r).toEqual({ uid: 'vera-psi-vn', coordina: ['psi'] });
  });

  it('no a quien ya tiene un rol en toda la sede, ni una facultad que no se ofrece', async () => {
    await persona('admin', { bdm: { rol: 'ADMINISTRADORA', facultades: [] } });
    expect(await codigo(coord(admin.cambiarCoordinacionDeFacultad, { uid: 'admin', facultades: ['psi'] }))).toBe('invalid-argument');
    expect(await codigo(coord(admin.cambiarCoordinacionDeFacultad, { uid: 'ana-psi', facultades: ['derecho'] }))).toBe('invalid-argument');
  });

  it('al darle un rol de sede deja de coordinar la facultad; al quitársela, deja de poder en el acto', async () => {
    await coord(admin.cambiarRol, { uid: 'paty', rol: 'ADMINISTRADORA' });
    expect((await db.doc('usuarios/paty').get()).get('membresias.bdm')).toEqual({ rol: 'ADMINISTRADORA', facultades: ['sis'] });
    await persona('paty', { bdm: cat(['sis']) });
    expect(await codigo(paty(personasDestinatarias))).toBe('permission-denied');
  });
});

describe('su gente', () => {
  it('para enviar y para armar grupos ve a la de Psicología de su sede, y a nadie más', async () => {
    const p = await paty<{ personas: { uid: string }[] }>(personasDestinatarias);
    expect(p.personas.map((x) => x.uid).sort()).toEqual(['ana-psi', 'leo-psi-sis']);
    const e = await paty<{ elegibles: { uid: string }[] }>(admin.destinatariosElegibles);
    expect(e.elegibles.map((x) => x.uid).sort()).toEqual(['ana-psi', 'leo-psi-sis']);
    const a = await paty<{ catedraticos: number; filas: { uid: string }[] }>(dispositivosQueNecesitanAtencion);
    expect(a.catedraticos).toBe(2);
  });

  it('no toca roles, cuentas, autorizaciones ni aparatos, ni de su propia gente', async () => {
    expect(await codigo(paty(admin.cambiarRol, { uid: 'ana-psi', rol: 'COORDINADOR' }))).toBe('permission-denied');
    expect(await codigo(paty(admin.cambiarEstadoUsuario, { uid: 'ana-psi', activo: false }))).toBe('permission-denied');
    expect(await codigo(paty(admin.cambiarAutorizacionesFinas, { uid: 'ana-psi', recibeAvisos: false }))).toBe('permission-denied');
    expect(await codigo(paty(retirarDispositivo, { uid: 'ana-psi', dispositivoId: 'x' }))).toBe('permission-denied');
  });

  it('quita a alguien de su facultad sin tocarle las otras; una ajena, no', async () => {
    expect(await paty(admin.cambiarFacultades, { uid: 'leo-psi-sis', facultades: [] })).toEqual({ uid: 'leo-psi-sis', facultades: ['sis'] });
    expect(await codigo(paty(admin.cambiarFacultades, { uid: 'ana-psi', facultades: ['psi', 'sis'] }))).toBe('invalid-argument');
    expect(await codigo(paty(admin.cambiarFacultades, { uid: 'beto-sis', facultades: ['psi'] }))).toBe('not-found');
  });

  it('invita catedráticos a su facultad; a quien ya está en la sede, lo agrega', async () => {
    expect(await paty(admin.crearInvitaciones, { correo: 'nueva@umg.edu.gt', rol: 'CATEDRATICO' })).toMatchObject({ creadas: 1, agregadas: [] });
    expect((await db.doc('invitaciones/nueva@umg.edu.gt').get()).data()).toMatchObject({ sedeId: 'bdm', facultades: ['psi'], ambitos: ['bdm/psi'], rolAsignado: 'CATEDRATICO' });
    expect(await paty(admin.crearInvitaciones, { correo: 'beto-sis@umg.edu.gt', rol: 'CATEDRATICO' })).toMatchObject({ creadas: 0, agregadas: ['beto-sis@umg.edu.gt'] });
    expect((await db.doc('usuarios/beto-sis').get()).get('membresias.bdm.facultades')).toEqual(['psi', 'sis']);
  });

  it('no invita con otro rol ni a otra facultad, ni toca invitaciones ajenas', async () => {
    expect(await codigo(paty(admin.crearInvitaciones, { correo: 'x@umg.edu.gt', rol: 'COORDINADOR' }))).toBe('permission-denied');
    expect(await codigo(paty(admin.crearInvitaciones, { correo: 'x@umg.edu.gt', rol: 'CATEDRATICO', facultades: ['sis'] }))).toBe('invalid-argument');
    await db.doc('invitaciones/sis@umg.edu.gt').set({ rolAsignado: 'CATEDRATICO', nombre: '', sedeId: 'bdm', facultades: ['sis'], consumida: false });
    expect(await paty(admin.crearInvitaciones, { correo: 'sis@umg.edu.gt', rol: 'CATEDRATICO' })).toMatchObject({ deOtraSede: ['sis@umg.edu.gt'] });
    expect(await codigo(paty(admin.revocarInvitacion, { correo: 'sis@umg.edu.gt' }))).toBe('not-found');
  });

  it('una facultad con quien la coordine está en uso, aunque no dé clases en ella', async () => {
    const { contarPersonasConFacultad } = await import('../../src/infrastructure/sedes');
    await persona('ana-psi', { bdm: cat([]) });
    await persona('leo-psi-sis', { bdm: cat(['sis']) });
    expect(await contarPersonasConFacultad('bdm', 'psi')).toBe(1);
  });
});

describe('sus grupos', () => {
  it('crea y edita los de su facultad', async () => {
    const r = await paty<{ grupoId: string }>(admin.guardarGrupo, { nombre: 'Nuevo', miembros: ['ana-psi'], facultadId: 'psi' });
    expect((await db.doc(`grupos/${r.grupoId}`).get()).get('ambitos')).toEqual(['bdm/psi']);
    expect(await codigo(paty(admin.cambiarEstadoGrupo, { grupoId: 'g-psi', activo: false }))).toBe('permitido');
  });

  it('no los de otra facultad, ni uno sin facultad, ni se lleva uno ajeno', async () => {
    expect(await codigo(paty(admin.guardarGrupo, { nombre: 'X', miembros: [], facultadId: 'sis' }))).toBe('invalid-argument');
    expect(await codigo(paty(admin.guardarGrupo, { nombre: 'X', miembros: ['ana-psi'] }))).toBe('invalid-argument');
    expect(await codigo(paty(admin.guardarGrupo, { grupoId: 'g-sis', nombre: 'X', miembros: [], facultadId: 'psi' }))).toBe('not-found');
    expect(await codigo(paty(admin.cambiarEstadoGrupo, { grupoId: 'g-libre', activo: false }))).toBe('not-found');
  });
});

describe('sus avisos', () => {
  const contar = (destinatarios: Record<string, unknown>) => paty<{ total: number; motivos: Record<string, number> }>(contarDestinatarios, { destinatarios });

  it('a su facultad y a sus grupos; a toda la sede, a otra facultad o a otro grupo, no', async () => {
    expect((await contar({ modo: 'FACULTAD', facultadesIds: ['psi'] })).total).toBe(2);
    expect((await contar({ modo: 'GRUPOS', gruposIds: ['g-psi'] })).total).toBe(1);
    for (const d of [{ modo: 'TODOS' }, { modo: 'FACULTAD', facultadesIds: ['psi', 'sis'] }, { modo: 'GRUPOS', gruposIds: ['g-sis'] }, { modo: 'GRUPOS', gruposIds: ['g-libre'] }]) {
      expect(await codigo(contar(d))).toBe('permission-denied');
    }
  });

  it('a una persona que no es suya, no llega, y consta', async () => {
    expect(await contar({ modo: 'INDIVIDUAL', usuariosIds: ['ana-psi', 'beto-sis'] })).toMatchObject({ total: 1, motivos: { FUERA_DE_LA_FACULTAD: 1 } });
  });

  it('programado: se comprueba al programar, y guarda su límite para el día del envío', async () => {
    const base = { titulo: 'T', cuerpo: 'C', ejecutarEn: new Date(Date.now() + 86_400_000).toISOString() };
    expect(await codigo(paty(programarMensaje, { ...base, destinatarios: { modo: 'TODOS' } }))).toBe('permission-denied');
    const r = await paty<{ mensajeId: string }>(programarMensaje, { ...base, destinatarios: { modo: 'FACULTAD', facultadesIds: ['psi'] } });
    const d = await db.doc(`mensajes/${r.mensajeId}`).get();
    expect([d.get('ambitos'), d.get('soloFacultades'), d.get('creadoPor')]).toEqual([['bdm/psi'], ['psi'], 'paty']);
  });

  it('cancela lo que es solo de su facultad; lo de dos facultades o de la sede, no', async () => {
    for (const [id, ambitos] of [['solo', ['bdm/psi']], ['dos', ['bdm/psi', 'bdm/sis']], ['sede', []]] as const) {
      await db.doc(`mensajes/${id}`).set({ titulo: id, sedeId: 'bdm', creadoPor: 'coord', estado: 'PROGRAMADO', ambitos });
    }
    expect(await codigo(paty(cambiarProgramacion, { mensajeId: 'solo', accion: 'CANCELAR' }))).toBe('permitido');
    expect(await codigo(paty(cambiarProgramacion, { mensajeId: 'dos', accion: 'CANCELAR' }))).toBe('permission-denied');
    expect(await codigo(paty(cambiarProgramacion, { mensajeId: 'sede', accion: 'CANCELAR' }))).toBe('permission-denied');
  });

  it('Entregas: de un aviso a dos facultades ve solo a su gente; uno de la sede no lo ve', async () => {
    for (const [id, ambitos] of [['dos', ['bdm/psi', 'bdm/sis']], ['sede', []]] as const) {
      await db.doc(`mensajes/${id}`).set({ titulo: id, sedeId: 'bdm', creadoPor: 'coord', ambitos });
      await db.doc(`mensajes/${id}/ocurrencias/o`).set({});
      for (const uid of ['ana-psi', 'beto-sis']) await db.doc(`mensajes/${id}/ocurrencias/o/entregas/${uid}`).set({ uid, estado: 'ENTREGADO' });
    }
    const r = await paty<{ destinatarios: { uid: string }[] }>(detalleEntregas, { mensajeId: 'dos' });
    expect(r.destinatarios.map((x) => x.uid)).toEqual(['ana-psi']);
    expect((await coord<{ destinatarios: unknown[] }>(detalleEntregas, { mensajeId: 'dos' })).destinatarios).toHaveLength(2);
    expect(await codigo(paty(detalleEntregas, { mensajeId: 'sede' }))).toBe('not-found');
  });
});

describe('la bitácora dice de qué facultad es cada cosa', () => {
  const asiento = (entidad: 'USUARIO' | 'GRUPO' | 'MENSAJE' | 'ENTREGA' | 'CATALOGO', entidadId: string) =>
    crearAsiento({ tipo: 'GRUPO_MODIFICADO', actor: { uid: 'x', correo: 'x', rol: 'COORDINADOR' }, entidad, entidadId, resumen: entidadId, sedeId: 'bdm' });

  it('la saca de la persona, el grupo o el aviso; si no hay de dónde, ninguna, y se escribe igual', async () => {
    await db.doc('mensajes/m').set({ ambitos: ['bdm/psi', `${VN}/psi`] });
    for (const a of [asiento('USUARIO', 'leo-psi-sis'), asiento('GRUPO', 'g-psi'), asiento('MENSAJE', 'm'), asiento('ENTREGA', 'm/ana-psi'), asiento('CATALOGO', 'sedes/bdm'), asiento('USUARIO', 'borrado')]) {
      await escribirAsiento(a);
    }
    const b = await db.collection('bitacora').get();
    expect(Object.fromEntries(b.docs.map((d) => [d.get('resumen'), d.get('ambitos')]))).toEqual({
      'leo-psi-sis': ['bdm/psi', 'bdm/sis'], 'g-psi': ['bdm/psi'], m: ['bdm/psi'], 'm/ana-psi': ['bdm/psi'], 'sedes/bdm': [], borrado: [],
    });
  });
});

describe('las reglas de Firestore', () => {
  const PSI = 'bdm/psi';
  const comoPaty = () => entorno.authenticatedContext('paty', { activo: true, rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO' } }).firestore() as unknown as Firestore;
  const comoAna = () => entorno.authenticatedContext('ana-psi', { activo: true, rol: 'CATEDRATICO', sedes: { bdm: 'CATEDRATICO' } }).firestore() as unknown as Firestore;
  const suyos = (f: Firestore, c: string, a = PSI) => query(collection(f, c), where('sedeId', '==', 'bdm'), where('ambitos', 'array-contains-any', [a]));

  beforeEach(async () => {
    for (const [id, a] of [['psi', [PSI]], ['sis', ['bdm/sis']], ['sede', []]] as const) {
      await db.doc(`mensajes/${id}`).set({ sedeId: 'bdm', ambitos: a, creadoPor: 'coord', destinatariosUids: [] });
      await db.doc(`bitacora/${id}`).set({ sedeId: 'bdm', ambitos: a, tipo: 'X' });
      await db.doc(`invitaciones/${id}`).set({ sedeId: 'bdm', ambitos: a });
    }
    await db.doc('plantillas/de-coord').set({ sedeId: 'bdm', creadaPor: 'coord', nombre: 'n', titulo: 't', cuerpo: 'c' });
  });

  it('ve su gente, sus grupos, sus avisos, sus invitaciones y su bitácora', async () => {
    const f = comoPaty();
    const gente = await assertSucceeds(getDocs(query(collection(f, 'usuarios'), where('ambitos', 'array-contains-any', [PSI]))));
    expect(gente.docs.map((d) => d.id).sort()).toEqual(['ana-psi', 'leo-psi-sis']);
    for (const c of ['grupos', 'mensajes', 'bitacora', 'invitaciones']) {
      expect((await assertSucceeds(getDocs(suyos(f, c)))).docs).toHaveLength(1);
    }
  });

  it('nada de otra facultad —ni la suya como catedrática—, ni de la sede, ni de la misma facultad en otra sede', async () => {
    const f = comoPaty();
    for (const c of ['grupos', 'mensajes', 'bitacora', 'invitaciones']) {
      await assertFails(getDocs(suyos(f, c, 'bdm/sis')));
      await assertFails(getDocs(query(collection(f, c), where('sedeId', '==', 'bdm'))));
    }
    await assertFails(getDocs(query(collection(f, 'usuarios'), where('ambitos', 'array-contains-any', ['bdm/sis']))));
    await assertFails(getDocs(query(collection(f, 'usuarios'), where('ambitos', 'array-contains-any', [`${VN}/psi`]))));
    await assertFails(getDocs(query(collection(f, 'usuarios'), where('sedesIds', 'array-contains', 'bdm'))));
    await assertFails(getDoc(doc(f, 'usuarios', 'beto-sis')));
  });

  it('un catedrático que no coordina no gana nada; y ya no lee los grupos de la sede', async () => {
    const f = comoAna();
    for (const c of ['grupos', 'mensajes', 'bitacora', 'invitaciones']) {
      await assertFails(getDocs(suyos(f, c)));
    }
    await assertFails(getDoc(doc(f, 'grupos', 'g-psi')));
    await assertFails(getDocs(query(collection(f, 'plantillas'), where('sedeId', '==', 'bdm'))));
  });

  it('usa las plantillas de la sede y guarda las suyas; las de otros no las borra', async () => {
    const f = comoPaty();
    await assertSucceeds(getDocs(query(collection(f, 'plantillas'), where('sedeId', '==', 'bdm'))));
    await assertFails(deleteDoc(doc(f, 'plantillas', 'de-coord')));
    const mia = (sedeId: string) => ({ nombre: 'n', titulo: 't', cuerpo: 'c', creadaPor: 'paty', sedeId, actualizadaEn: serverTimestamp() });
    await assertSucceeds(setDoc(doc(f, 'plantillas', 'mia'), mia('bdm')));
    await assertSucceeds(deleteDoc(doc(f, 'plantillas', 'mia')));
    await assertFails(setDoc(doc(f, 'plantillas', 'en-vn'), mia(VN)));
  });
});
