/**
 * Ninguna función autoriza con el rol global (2.0.15).
 *
 * `token.rol` es el rol en la sede principal. Autorizar con él dejaba a quien
 * coordina una sede ver y tocar cosas de otra, y le negaba lo suyo a quien
 * coordina solo en su segunda sede. Todas las funciones preguntan por el mismo
 * sitio (`sujetoEnSede`); esta prueba lee el código para que siga así.
 */

import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

import { rolDeLaSedePrincipal, sujetoEnSede } from '../../src/application/sedeDeLaPeticion';
import { motivoParaNoTocarLaCuenta } from '../../src/domain/sede';
import { decidirCarga } from '../../src/domain/invitacion';

const DIR = join(__dirname, '../../src/triggers');
const triggers = readdirSync(DIR).filter((f) => f.endsWith('.ts'));

describe('las funciones preguntan el rol en la sede', () => {
  it.each(triggers)('%s no lee token.rol', (f) => {
    expect(readFileSync(join(DIR, f), 'utf8')).not.toMatch(/token\??\.rol\b/);
  });

  it('el rol de la sede principal no es el de la sede donde se actúa', () => {
    const token = { rol: 'CATEDRATICO', activo: true, sedes: { bdm: 'CATEDRATICO', 'villa-nueva': 'COORDINADOR' } };
    expect(rolDeLaSedePrincipal(token)).toBe('CATEDRATICO');
    expect(sujetoEnSede({ uid: 'u', token }, 'villa-nueva').rol).toBe('COORDINADOR');
    expect(rolDeLaSedePrincipal({ rol: 'REY' })).toBe('CATEDRATICO');
  });
});

describe('la cuenta entera: desactivarla o autorizarla', () => {
  const m = (rol: string) => ({ rol, facultades: [] });
  const enDos = { rol: 'CATEDRATICO' as const, membresias: { bdm: m('CATEDRATICO'), 'villa-nueva': m('CATEDRATICO') } };

  it('hace falta coordinar todas las sedes de la persona', () => {
    const con = (sedesDelActor: Record<string, 'COORDINADOR' | 'AUDITOR'>) =>
      motivoParaNoTocarLaCuenta({ sedesDelActor, actorEsSuperadministrador: false, objetivo: enDos });
    expect(con({ bdm: 'COORDINADOR', 'villa-nueva': 'COORDINADOR' })).toBeNull();
    expect(con({ 'villa-nueva': 'COORDINADOR' })).toContain('también está en otra sede');
    expect(con({ bdm: 'AUDITOR', 'villa-nueva': 'COORDINADOR' })).toContain('también está en otra sede');
  });

  it('un superadministrador puede con cualquiera; y a él solo lo toca otro', () => {
    const objetivo = { ...enDos, adminGeneral: true };
    expect(motivoParaNoTocarLaCuenta({ sedesDelActor: {}, actorEsSuperadministrador: true, objetivo })).toBeNull();
    expect(
      motivoParaNoTocarLaCuenta({
        sedesDelActor: { bdm: 'COORDINADOR', 'villa-nueva': 'COORDINADOR' },
        actorEsSuperadministrador: false,
        objetivo,
      }),
    ).toContain('superadministrador');
  });

  it('un perfil de antes de la 2.0 es de la sede inicial', () => {
    expect(
      motivoParaNoTocarLaCuenta({ sedesDelActor: { bdm: 'COORDINADOR' }, actorEsSuperadministrador: false, objetivo: { rol: 'CATEDRATICO' } }),
    ).toBeNull();
  });
});

it('una invitación pendiente de otra sede no se pisa; una ya usada, tampoco', () => {
  expect(decidirCarga({ existe: true, consumida: false, deOtraSede: true })).toBe('DE_OTRA_SEDE');
  expect(decidirCarga({ existe: true, consumida: true, deOtraSede: true })).toBe('NO_TOCAR');
  expect(decidirCarga({ existe: true, consumida: false, deOtraSede: false })).toBe('ACTUALIZAR');
});
