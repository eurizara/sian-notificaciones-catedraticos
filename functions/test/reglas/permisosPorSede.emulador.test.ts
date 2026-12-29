/**
 * El servidor también exige la sede (2.0.15), contra el emulador.
 *
 * Las reglas de Firestore (2.0.14) no se aplican a las funciones: usan el SDK
 * de administración. El 29/12/2026 se encontró que varias seguían autorizando
 * con el rol global, o sin mirar de qué sede era lo que tocaban: quien
 * coordinaba una sede podía ver quién recibió un aviso de otra, borrar o pisar
 * sus invitaciones y retirar sus aparatos. Las pruebas de reglas no podían
 * verlo. Estas llaman a las funciones de verdad.
 */

import type { CallableRequest } from 'firebase-functions/v2/https';

import { db } from '../../src/infrastructure/firebase';
import {
  cambiarAutorizacionesFinas,
  cambiarEstadoUsuario,
  crearInvitaciones,
  revocarInvitacion,
} from '../../src/triggers/administracion';
import { detalleEntregas } from '../../src/triggers/confirmacion';
import { retirarDispositivo } from '../../src/triggers/sonda';

const VN = 'villa-nueva';

type Sedes = Record<string, string>;

/** Una petición como la que llega: el token lo firma el servidor. */
function peticion(uid: string, sedes: Sedes, data: Record<string, unknown>, extra: Record<string, unknown> = {}) {
  return {
    auth: { uid, token: { rol: sedes.bdm ?? Object.values(sedes)[0], sedes, activo: true, email: `${uid}@umg.edu.gt`, ...extra } },
    data,
  } as unknown as CallableRequest;
}

async function codigoDe(p: Promise<unknown>): Promise<string> {
  try {
    await p;
    return 'permitido';
  } catch (e) {
    return (e as { code?: string }).code ?? String(e);
  }
}

const correr = (f: unknown, p: CallableRequest): Promise<unknown> =>
  (f as { run: (r: CallableRequest) => Promise<unknown> }).run(p);

const membresia = (rol: string) => ({ rol, facultades: [] });

async function limpiar(): Promise<void> {
  for (const c of ['usuarios', 'mensajes', 'invitaciones', 'bitacora']) {
    await db.recursiveDelete(db.collection(c));
  }
}

describe('2.0.15 · las funciones exigen la sede', () => {
  beforeEach(async () => {
    await limpiar();
    await db.doc('usuarios/solo-bdm').set({ nombre: 'Solo BDM', correo: 's@x', activo: true, rol: 'CATEDRATICO', membresias: { bdm: membresia('CATEDRATICO') } });
    await db.doc('usuarios/solo-bdm/dispositivos/ap-1').set({ plataforma: 'WEB_ANDROID', activo: true });
    await db.doc('usuarios/en-dos').set({
      nombre: 'En Dos', correo: 'd@x', activo: true, rol: 'ADMINISTRADORA',
      membresias: { bdm: membresia('ADMINISTRADORA'), [VN]: membresia('CATEDRATICO') },
    });
    await db.doc('usuarios/super').set({ nombre: 'Súper', correo: 'p@x', activo: true, rol: 'COORDINADOR', adminGeneral: true, membresias: { [VN]: membresia('COORDINADOR') } });
    await db.doc('mensajes/m-bdm').set({ titulo: 'De BDM', sedeId: 'bdm', creadoPor: 'otra' });
    await db.doc('mensajes/m-bdm/ocurrencias/o').set({ estado: 'ENVIADO' });
    await db.doc('mensajes/m-bdm/ocurrencias/o/entregas/solo-bdm').set({ uid: 'solo-bdm', estado: 'ENTREGADO', sedeId: 'bdm' });
    await db.doc('mensajes/m-vn').set({ titulo: 'De VN', sedeId: VN, creadoPor: 'otra' });
    await db.doc('invitaciones/nueva@umg.edu.gt').set({ rolAsignado: 'CATEDRATICO', nombre: 'Nueva', sedeId: 'bdm', consumida: false });
  });

  afterAll(limpiar);

  const coordVN: Sedes = { [VN]: 'COORDINADOR' };
  const coordBdm: Sedes = { bdm: 'COORDINADOR' };
  /** Da clases en Boca del Monte —su sede principal— y coordina Villa Nueva. */
  const mixto: Sedes = { bdm: 'CATEDRATICO', [VN]: 'COORDINADOR' };

  describe('detalleEntregas: quién recibió un aviso', () => {
    it('no se ve el de una sede a la que no se pertenece', async () => {
      expect(await codigoDe(correr(detalleEntregas, peticion('c', coordVN, { mensajeId: 'm-bdm' })))).toBe('permission-denied');
      expect(await codigoDe(correr(detalleEntregas, peticion('c', coordBdm, { mensajeId: 'm-bdm' })))).toBe('permitido');
    });

    it('manda el rol en la sede del aviso, no el de la sede principal', async () => {
      expect(await codigoDe(correr(detalleEntregas, peticion('m', mixto, { mensajeId: 'm-vn' })))).toBe('permitido');
      expect(await codigoDe(correr(detalleEntregas, peticion('m', mixto, { mensajeId: 'm-bdm' })))).toBe('permission-denied');
    });
  });

  describe('retirarDispositivo', () => {
    it('no se retira el aparato de alguien de otra sede, ni se dice que existe', async () => {
      expect(await codigoDe(correr(retirarDispositivo, peticion('c', coordVN, { uid: 'solo-bdm', dispositivoId: 'ap-1' })))).toBe('not-found');
      expect((await db.doc('usuarios/solo-bdm/dispositivos/ap-1').get()).exists).toBe(true);
    });

    it('el de alguien de la sede, sí', async () => {
      expect(await codigoDe(correr(retirarDispositivo, peticion('c', coordBdm, { uid: 'solo-bdm', dispositivoId: 'ap-1' })))).toBe('permitido');
      expect((await db.doc('usuarios/solo-bdm/dispositivos/ap-1').get()).exists).toBe(false);
    });
  });

  describe('invitaciones', () => {
    it('no se revoca la de otra sede', async () => {
      expect(await codigoDe(correr(revocarInvitacion, peticion('c', coordVN, { correo: 'nueva@umg.edu.gt' })))).toBe('not-found');
      expect((await db.doc('invitaciones/nueva@umg.edu.gt').get()).exists).toBe(true);
      expect(await codigoDe(correr(revocarInvitacion, peticion('c', coordBdm, { correo: 'nueva@umg.edu.gt' })))).toBe('permitido');
    });

    it('invitar a quien ya tiene invitación de otra sede no se la quita: se avisa', async () => {
      const r = (await correr(crearInvitaciones, peticion('c', coordVN, { correo: 'nueva@umg.edu.gt', rol: 'COORDINADOR', nombre: 'X' }))) as {
        creadas: number; actualizadas: number; deOtraSede: string[];
      };
      expect(r).toMatchObject({ creadas: 0, actualizadas: 0, deOtraSede: ['nueva@umg.edu.gt'] });
      expect((await db.doc('invitaciones/nueva@umg.edu.gt').get()).data()).toMatchObject({ sedeId: 'bdm', rolAsignado: 'CATEDRATICO' });
    });
  });

  describe('lo que vale para la cuenta entera, no para una sede', () => {
    it('quien coordina una sede no desactiva a alguien que también está en otra', async () => {
      expect(await codigoDe(correr(cambiarEstadoUsuario, peticion('c', coordVN, { uid: 'en-dos', activo: false, sedeId: VN })))).toBe('failed-precondition');
      expect((await db.doc('usuarios/en-dos').get()).get('activo')).toBe(true);
    });

    it('ni le da urgentes, que valdrían en la otra sede', async () => {
      expect(await codigoDe(correr(cambiarAutorizacionesFinas, peticion('c', coordVN, { uid: 'en-dos', puedeEmitirUrgentes: true, sedeId: VN })))).toBe('failed-precondition');
    });

    it('a un superadministrador solo lo toca otro superadministrador', async () => {
      expect(await codigoDe(correr(cambiarEstadoUsuario, peticion('c', coordVN, { uid: 'super', activo: false })))).toBe('failed-precondition');
    });
  });
});
