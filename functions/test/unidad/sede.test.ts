/**
 * Pruebas de sedes, facultades y membresías — 2.0 · ADR-009 · RF-SED, RF-FAC.
 *
 * Lo que más importa aquí es que la migración no rompa nada: un perfil o un
 * token de antes de la 2.0 tiene que comportarse exactamente igual que antes,
 * como de la sede inicial con su rol de siempre. Y que con varias sedes nadie
 * pueda actuar en una que no es suya, ni por omisión.
 */

import { claimsDe, decidirActivacion, type PerfilUsuario } from '../../src/application/activarSesion';
import { ErrorAutorizacion, ErrorValidacion } from '../../src/domain/errores';
import type { Rol } from '../../src/domain/tipos';
import {
  FACULTAD_INICIAL,
  MAXIMO_DE_SEDES,
  SEDE_INICIAL,
  camposDeSedes,
  conFacultadesEnSede,
  conRolEnSede,
  elegirSede,
  enVariasSedes,
  esIdDeSede,
  exigirQueNadieQuedeSinSede,
  exigirMiembrosEnLugar,
  membresiasDe,
  miembrosFueraDeLugar,
  motivoParaNoCambiarSuperadministrador,
  perteneceASede,
  personasQueQuedanSinSede,
  rolEnSede,
  sedeDelDocumento,
  sedePrincipal,
  sedesDeMembresias,
  sedesDelToken,
  sinSede,
  tituloConSede,
  type Membresia,
} from '../../src/domain/sede';

describe('membresiasDe: un perfil de antes de la 2.0 es de la sede inicial', () => {
  it('sin membresías: la sede inicial con su rol de siempre', () => {
    expect(membresiasDe({ rol: 'COORDINADOR' })).toEqual({
      [SEDE_INICIAL]: { rol: 'COORDINADOR', facultades: [] },
    });
  });

  it('con membresías guardadas, se respetan y se ordenan las facultades', () => {
    expect(
      membresiasDe({
        rol: 'CATEDRATICO',
        membresias: {
          bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas', 'derecho', 'ing-sistemas'] },
          otra: { rol: 'COORDINADOR' },
        },
      }),
    ).toEqual({
      bdm: { rol: 'CATEDRATICO', facultades: ['derecho', 'ing-sistemas'] },
      otra: { rol: 'COORDINADOR', facultades: [] },
    });
  });

  it('una entrada mal escrita se descarta sin quitarle las demás', () => {
    expect(
      membresiasDe({
        rol: 'CATEDRATICO',
        membresias: {
          bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas', 'Con Espacios', 7] },
          'Sede Rara': { rol: 'COORDINADOR' },
          otra: { rol: 'REY' },
          vacia: null,
        },
      }),
    ).toEqual({ bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] } });
  });

  it('si no queda ninguna válida, vuelve a la de omisión', () => {
    expect(membresiasDe({ rol: 'AUDITOR', membresias: { x: 'basura' } })).toEqual({
      [SEDE_INICIAL]: { rol: 'AUDITOR', facultades: [] },
    });
    expect(membresiasDe({ rol: 'AUDITOR', membresias: ['bdm'] })).toEqual({
      [SEDE_INICIAL]: { rol: 'AUDITOR', facultades: [] },
    });
  });
});

describe('identificadores', () => {
  it('cortos, en minúsculas, con guiones en medio', () => {
    expect(esIdDeSede('bdm')).toBe(true);
    expect(esIdDeSede(FACULTAD_INICIAL.id)).toBe(true);
    expect(esIdDeSede('a')).toBe(true);
    expect(esIdDeSede('-bdm')).toBe(false);
    expect(esIdDeSede('bdm-')).toBe(false);
    expect(esIdDeSede('BDM')).toBe(false);
    expect(esIdDeSede('sede/otra')).toBe(false);
    expect(esIdDeSede('x'.repeat(33))).toBe(false);
    expect(esIdDeSede(7)).toBe(false);
  });
});

describe('sede principal y token', () => {
  it('la principal es la inicial si pertenece a ella; si no, la primera', () => {
    expect(sedePrincipal({ zeta: { rol: 'CATEDRATICO', facultades: [] }, bdm: { rol: 'AUDITOR', facultades: [] } })).toBe('bdm');
    expect(sedePrincipal({ zeta: { rol: 'CATEDRATICO', facultades: [] }, alfa: { rol: 'AUDITOR', facultades: [] } })).toBe('alfa');
    expect(sedePrincipal({})).toBe(SEDE_INICIAL);
  });

  it('al token va el rol por sede, sin facultades', () => {
    expect(
      sedesDeMembresias({
        otra: { rol: 'COORDINADOR', facultades: ['x'] },
        bdm: { rol: 'CATEDRATICO', facultades: [] },
      }),
    ).toEqual({ bdm: 'CATEDRATICO', otra: 'COORDINADOR' });
  });

  it('un token de antes de la 2.0 equivale a la sede inicial con el rol global', () => {
    expect(sedesDelToken({ rol: 'COORDINADOR' }, 'COORDINADOR')).toEqual({ bdm: 'COORDINADOR' });
    expect(sedesDelToken({ sedes: 'bdm' }, 'CATEDRATICO')).toEqual({ bdm: 'CATEDRATICO' });
    expect(sedesDelToken({ sedes: { 'Mal Id': 'COORDINADOR', bdm: 'REY' } }, 'AUDITOR')).toEqual({
      bdm: 'AUDITOR',
    });
  });

  it('un token de la 2.0 dice sus sedes', () => {
    expect(sedesDelToken({ sedes: { bdm: 'CATEDRATICO', otra: 'COORDINADOR' } }, 'CATEDRATICO')).toEqual({
      bdm: 'CATEDRATICO',
      otra: 'COORDINADOR',
    });
  });
});

describe('elegirSede: RF-SED-04 y RF-SED-05', () => {
  const una = { bdm: 'CATEDRATICO' } as const;
  const dos = { bdm: 'CATEDRATICO', otra: 'COORDINADOR' } as const;

  it('con una sola sede no se pregunta', () => {
    expect(elegirSede(una)).toBe('bdm');
    expect(elegirSede(una, '')).toBe('bdm');
    expect(elegirSede(una, null)).toBe('bdm');
  });

  it('con varias hay que decir cuál, y tiene que ser suya', () => {
    expect(elegirSede(dos, 'otra')).toBe('otra');
    expect(() => elegirSede(dos)).toThrow(ErrorValidacion);
    expect(() => elegirSede(dos)).toThrow(/más de una sede/);
  });

  it('pedir una sede ajena se rechaza, aunque solo tenga una', () => {
    expect(() => elegirSede(una, 'otra')).toThrow(ErrorAutorizacion);
    expect(() => elegirSede(dos, 'tercera')).toThrow(ErrorAutorizacion);
    expect(() => elegirSede(una, '../bdm')).toThrow(ErrorAutorizacion);
  });

  it('el rol en una sede, o nada si no pertenece', () => {
    expect(rolEnSede(dos, 'otra')).toBe('COORDINADOR');
    expect(rolEnSede(dos, 'tercera')).toBeNull();
    expect(rolEnSede(dos, 'constructor')).toBeNull();
  });
});

describe('pertenencia y documentos', () => {
  it('un perfil sin membresías pertenece solo a la sede inicial', () => {
    expect(perteneceASede({ rol: 'CATEDRATICO' }, 'bdm')).toBe(true);
    expect(perteneceASede({ rol: 'CATEDRATICO' }, 'otra')).toBe(false);
  });

  it('un documento sin sede es de la inicial', () => {
    expect(sedeDelDocumento({})).toBe('bdm');
    expect(sedeDelDocumento(undefined)).toBe('bdm');
    expect(sedeDelDocumento({ sedeId: 'otra' })).toBe('otra');
    expect(sedeDelDocumento({ sedeId: 'Mal Id' })).toBe('bdm');
  });
});

describe('conRolEnSede', () => {
  it('cambia el rol en una sede sin tocar las otras ni las facultades', () => {
    expect(
      conRolEnSede(
        {
          rol: 'CATEDRATICO',
          membresias: {
            bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
            otra: { rol: 'CATEDRATICO', facultades: [] },
          },
        },
        'bdm',
        'COORDINADOR',
      ),
    ).toEqual({
      bdm: { rol: 'COORDINADOR', facultades: ['ing-sistemas'] },
      otra: { rol: 'CATEDRATICO', facultades: [] },
    });
  });

  it('el primer cambio de un perfil sin membresías lo deja migrado', () => {
    expect(conRolEnSede({ rol: 'CATEDRATICO' }, 'bdm', 'ADMINISTRADORA')).toEqual({
      bdm: { rol: 'ADMINISTRADORA', facultades: [] },
    });
  });

  it('no deja pasar del máximo de sedes', () => {
    const muchas: Record<string, { rol: 'CATEDRATICO'; facultades: string[] }> = {};
    for (let i = 0; i < MAXIMO_DE_SEDES; i++) {
      muchas[`s${i}`] = { rol: 'CATEDRATICO', facultades: [] };
    }
    expect(() => conRolEnSede({ rol: 'CATEDRATICO', membresias: muchas }, 'una-mas', 'CATEDRATICO')).toThrow(
      ErrorValidacion,
    );
  });
});

describe('claims de la 2.0', () => {
  const base: PerfilUsuario = {
    uid: 'u',
    correo: 'a@umg.edu.gt',
    nombre: 'A',
    rol: 'CATEDRATICO',
    activo: true,
    proveedorAuth: 'google.com',
    puedeEmitirUrgentes: false,
    puedeCrearRecurrentes: false,
    zonaHoraria: 'America/Guatemala',
  };

  it('un perfil sin membresías lleva al token la sede inicial', () => {
    expect(claimsDe(base).sedes).toEqual({ bdm: 'CATEDRATICO' });
    expect(claimsDe(base).adminGeneral).toBe(false);
  });

  it('con varias sedes, el token lleva el rol de cada una', () => {
    const c = claimsDe({
      ...base,
      adminGeneral: true,
      membresias: {
        bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
        otra: { rol: 'COORDINADOR', facultades: [] },
      },
    });
    expect(c.sedes).toEqual({ bdm: 'CATEDRATICO', otra: 'COORDINADOR' });
    expect(c.adminGeneral).toBe(true);
    expect(c.rol).toBe('CATEDRATICO');
  });

  it('con el máximo de sedes, los claims siguen cabiendo en el token (1000 bytes)', () => {
    const membresias: Record<string, Membresia> = {};
    for (let i = 0; i < MAXIMO_DE_SEDES; i++) {
      membresias[`sede-de-nombre-largo-${String(i).padStart(2, '0')}`] = {
        rol: 'ADMINISTRADORA',
        facultades: ['una', 'otra'],
      };
    }
    // RF-FAC-06: en el token va solo la señal, no qué facultades coordina.
    membresias['sede-de-nombre-largo-00'] = {
      rol: 'CATEDRATICO',
      facultades: ['una'],
      coordina: ['una', 'otra', 'tercera'],
    };
    const c = claimsDe({ ...base, puedeEmitirUrgentes: true, puedeCrearRecurrentes: true, membresias });
    expect(c.coordinaFacultad).toBe(true);
    expect(Buffer.byteLength(JSON.stringify(c), 'utf8')).toBeLessThan(1000);
  });

  it('un alta nueva nace migrada, en la sede inicial con el rol de su invitación', () => {
    const r = decidirActivacion({
      uid: 'nuevo',
      correo: 'nueva@umg.edu.gt',
      proveedorAuth: 'google.com',
      invitacion: {
        correo: 'nueva@umg.edu.gt',
        rolAsignado: 'ADMINISTRADORA',
        nombre: 'Nueva',
        consumida: false,
        creadaPor: 'coord',
        creadaEn: new Date('2026-11-07T00:00:00Z'),
      },
      perfilExistente: null,
      zonaHorariaInstitucional: 'America/Guatemala',
    });
    expect(r.tipo).toBe('PERFIL_CREADO');
    if (r.tipo !== 'PERFIL_CREADO') return;
    expect(r.perfil.membresias).toEqual({ bdm: { rol: 'ADMINISTRADORA', facultades: [] } });
    expect(r.claims.sedes).toEqual({ bdm: 'ADMINISTRADORA' });
  });
});

describe('conFacultadesEnSede (RF-FAC-01)', () => {
  const CATALOGO = [
    { id: 'ing-sistemas', activa: true },
    { id: 'derecho', activa: true },
    { id: 'cerrada', activa: false },
  ];

  it('fija las facultades de esa sede, sin tocar el rol ni las otras sedes', () => {
    expect(
      conFacultadesEnSede(
        {
          rol: 'CATEDRATICO',
          membresias: {
            bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
            otra: { rol: 'COORDINADOR', facultades: ['x'] },
          },
        },
        'bdm',
        ['derecho', 'ing-sistemas', 'derecho'],
        CATALOGO,
      ),
    ).toEqual({
      bdm: { rol: 'CATEDRATICO', facultades: ['derecho', 'ing-sistemas'] },
      otra: { rol: 'COORDINADOR', facultades: ['x'] },
    });
  });

  it('un perfil sin membresías queda migrado', () => {
    expect(conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', ['ing-sistemas'], CATALOGO)).toEqual({
      bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
    });
  });

  it('dejarla sin facultades es válido', () => {
    expect(conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', [], CATALOGO).bdm?.facultades).toEqual([]);
  });

  it('una facultad inexistente o inactiva se rechaza', () => {
    expect(() => conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', ['quimica'], CATALOGO)).toThrow(
      ErrorValidacion,
    );
    expect(() => conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', ['cerrada'], CATALOGO)).toThrow(
      /no existe o está inactiva/,
    );
  });

  it('alguien de otra sede, o una lista mal formada, se rechaza', () => {
    expect(() => conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'otra', [], CATALOGO)).toThrow(/no pertenece/);
    expect(() => conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', 'ing-sistemas', CATALOGO)).toThrow(
      ErrorValidacion,
    );
    expect(() => conFacultadesEnSede({ rol: 'CATEDRATICO' }, 'bdm', ['Con Espacio'], CATALOGO)).toThrow(
      ErrorValidacion,
    );
  });
});

describe('sinSede (RF-SED-06)', () => {
  it('saca de una sede sin tocar las otras', () => {
    expect(
      sinSede(
        {
          rol: 'CATEDRATICO',
          membresias: {
            bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
            otra: { rol: 'COORDINADOR', facultades: [] },
          },
        },
        'otra',
      ),
    ).toEqual({ bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] } });
  });

  it('nunca de la última: para eso está desactivar la cuenta', () => {
    expect(() => sinSede({ rol: 'CATEDRATICO' }, 'bdm')).toThrow(/única sede/);
  });

  it('de una sede a la que no pertenece, se rechaza', () => {
    expect(() => sinSede({ rol: 'CATEDRATICO' }, 'otra')).toThrow(/no pertenece/);
  });
});

describe('2.0.1 · la invitación dice la sede y las facultades', () => {
  const base = {
    correo: 'nueva@umg.edu.gt',
    rolAsignado: 'CATEDRATICO' as const,
    nombre: 'Nueva',
    consumida: false,
    creadaPor: 'coord',
    creadaEn: new Date('2026-11-08T00:00:00Z'),
  };
  const activar = (invitacion: typeof base & { sedeId?: string; facultades?: string[] }) =>
    decidirActivacion({
      uid: 'nuevo',
      correo: 'nueva@umg.edu.gt',
      proveedorAuth: 'google.com',
      invitacion,
      perfilExistente: null,
      zonaHorariaInstitucional: 'America/Guatemala',
    });

  it('entra en la sede de quien la invitó, con sus facultades', () => {
    const r = activar({ ...base, sedeId: 'otra', facultades: ['derecho'] });
    if (r.tipo !== 'PERFIL_CREADO') throw new Error(r.tipo);
    expect(r.perfil.membresias).toEqual({ otra: { rol: 'CATEDRATICO', facultades: ['derecho'] } });
    expect(r.claims.sedes).toEqual({ otra: 'CATEDRATICO' });
  });

  it('una invitación de antes no dice sede: la inicial', () => {
    const r = activar(base);
    if (r.tipo !== 'PERFIL_CREADO') throw new Error(r.tipo);
    expect(r.perfil.membresias).toEqual({ bdm: { rol: 'CATEDRATICO', facultades: [] } });
  });
});

describe('2.0.4 · el superadministrador', () => {
  const coord = { uid: 'c', rol: 'COORDINADOR' as const };
  const admin = { uid: 'a', rol: 'ADMINISTRADORA' as const };
  const cate = { uid: 'k', rol: 'CATEDRATICO' as const };
  const otroSuper = { uid: 's', rol: 'COORDINADOR' as const, adminGeneral: true };
  const base = { actorUid: 'yo', actorEsSuperadministrador: true, superadministradores: 2 };

  it('un superadministrador designa a quien decida que use el panel', () => {
    expect(motivoParaNoCambiarSuperadministrador({ ...base, objetivo: coord, valor: true })).toBeNull();
    expect(motivoParaNoCambiarSuperadministrador({ ...base, objetivo: admin, valor: true })).toBeNull();
  });

  it('la coordinación no lo designa: es lo que impide meter gente en otra sede', () => {
    expect(
      motivoParaNoCambiarSuperadministrador({ ...base, actorEsSuperadministrador: false, objetivo: coord, valor: true }),
    ).toMatch(/Solo un superadministrador/);
  });

  it('a un catedrático no: no tiene panel', () => {
    expect(motivoParaNoCambiarSuperadministrador({ ...base, objetivo: cate, valor: true })).toMatch(/no tiene panel/);
  });

  it('nadie se lo cambia a sí mismo', () => {
    expect(motivoParaNoCambiarSuperadministrador({ ...base, actorUid: 's', objetivo: otroSuper, valor: false })).toMatch(
      /propio/,
    );
  });

  it('siempre queda al menos uno', () => {
    expect(motivoParaNoCambiarSuperadministrador({ ...base, objetivo: otroSuper, valor: false })).toBeNull();
    expect(
      motivoParaNoCambiarSuperadministrador({ ...base, superadministradores: 1, objetivo: otroSuper, valor: false }),
    ).toMatch(/único superadministrador/);
  });
});


describe('2.0.7 · quién cabe en un grupo', () => {
  const perfiles = new Map<string, { rol: Rol; membresias?: unknown }>([
    ['ana', { rol: 'CATEDRATICO', membresias: { bdm: { rol: 'CATEDRATICO', facultades: ['psicologia'] } } }],
    ['beto', { rol: 'CATEDRATICO', membresias: { 'villa-nueva': { rol: 'CATEDRATICO', facultades: ['psicologia'] } } }],
    ['carla', { rol: 'CATEDRATICO', membresias: { bdm: { rol: 'CATEDRATICO', facultades: [] } } }],
    // De antes de la 2.0: es de bdm, sin facultades.
    ['vieja', { rol: 'CATEDRATICO' }],
  ]);

  it('sin facultad: los de la sede', () => {
    expect(miembrosFueraDeLugar(['ana', 'beto', 'carla', 'vieja', 'borrado'], perfiles, 'bdm', null)).toEqual([
      'beto',
      'borrado',
    ]);
  });

  it('con facultad: los de la sede que la tienen allí', () => {
    expect(miembrosFueraDeLugar(['ana', 'beto', 'carla', 'vieja'], perfiles, 'bdm', 'psicologia')).toEqual([
      'beto',
      'carla',
      'vieja',
    ]);
    expect(miembrosFueraDeLugar(['beto'], perfiles, 'villa-nueva', 'psicologia')).toEqual([]);
  });

  it('el mensaje dice cuántos, quiénes (hasta tres) y qué hacer', () => {
    expect(() => exigirMiembrosEnLugar([], true)).not.toThrow();
    expect(() => exigirMiembrosEnLugar([{ uid: 'b', nombre: 'Beto' }], false)).toThrow(
      'Un miembro no es de esta sede: Beto. Quítelos del grupo antes de guardar.',
    );
    expect(() =>
      exigirMiembrosEnLugar(
        [
          { uid: 'a', nombre: 'A' },
          { uid: 'b', nombre: 'B' },
          { uid: 'c', nombre: '' },
          { uid: 'd', nombre: 'D' },
        ],
        true,
      ),
    ).toThrow('4 miembros no son de esta sede con la facultad del grupo: A, B, c y 1 más.');
  });
});

describe('2.0.10 · la sede en la notificación', () => {
  it('solo a quien está en más de una sede', () => {
    expect(
      enVariasSedes([
        { uid: 'una', rol: 'CATEDRATICO', membresias: { bdm: { rol: 'CATEDRATICO', facultades: [] } } },
        {
          uid: 'dos',
          rol: 'CATEDRATICO',
          membresias: {
            bdm: { rol: 'CATEDRATICO', facultades: [] },
            'villa-nueva': { rol: 'CATEDRATICO', facultades: [] },
          },
        },
        // De antes de la 2.0: una sola, la inicial.
        { uid: 'vieja', rol: 'CATEDRATICO' },
      ]),
    ).toEqual(new Set(['dos']));
  });

  it('el título lleva la sede delante; sin nombre, queda igual', () => {
    expect(tituloConSede('Simulacro', 'Villa Nueva')).toBe('Villa Nueva · Simulacro');
    expect(tituloConSede('Simulacro', '  ')).toBe('Simulacro');
    expect(tituloConSede('Simulacro', null)).toBe('Simulacro');
  });
});

describe('SED-DES (2.0.11) · desactivar una sede no deja a nadie sin sede activa', () => {
  const perfiles = [
    { uid: 'maria', nombre: 'María', activo: true, rol: 'CATEDRATICO' as Rol, membresias: { 'villa-nueva': { rol: 'CATEDRATICO', facultades: [] } } },
    // Está también en bdm, que sigue activa: no queda sin sede.
    {
      uid: 'eze',
      nombre: 'Eze',
      activo: true,
      rol: 'COORDINADOR' as Rol,
      membresias: {
        bdm: { rol: 'COORDINADOR', facultades: [] },
        'villa-nueva': { rol: 'COORDINADOR', facultades: [] },
      },
    },
    // Su otra sede ya está inactiva: también queda sin sede activa.
    {
      uid: 'ana',
      nombre: 'Ana',
      activo: true,
      rol: 'CATEDRATICO' as Rol,
      membresias: {
        cerrada: { rol: 'CATEDRATICO', facultades: [] },
        'villa-nueva': { rol: 'CATEDRATICO', facultades: [] },
      },
    },
    // Cuenta desactivada: no cuenta.
    { uid: 'ida', nombre: 'Ida', activo: false, rol: 'CATEDRATICO' as Rol, membresias: { 'villa-nueva': { rol: 'CATEDRATICO', facultades: [] } } },
    // De antes de la 2.0: es de bdm.
    { uid: 'vieja', activo: true, rol: 'CATEDRATICO' as Rol },
  ];
  const activas = new Set(['bdm', 'villa-nueva']);

  it('cuenta solo a las cuentas activas cuya única sede activa es esa', () => {
    expect(personasQueQuedanSinSede(perfiles, activas, 'villa-nueva').map((p) => p.uid)).toEqual(['maria', 'ana']);
  });

  it('la sede inicial también: un perfil de antes de la 2.0 es de bdm', () => {
    expect(personasQueQuedanSinSede(perfiles, activas, 'bdm').map((p) => p.uid)).toEqual(['vieja']);
  });

  it('el mensaje dice cuántos, quiénes y qué hacer; sin nadie, no lanza', () => {
    expect(() => exigirQueNadieQuedeSinSede('Villa Nueva', [])).not.toThrow();
    expect(() => exigirQueNadieQuedeSinSede('Villa Nueva', [{ uid: 'maria', nombre: 'María' }])).toThrow(
      '«Villa Nueva» es la única sede activa de 1 persona: María. Antes de desactivarla, póngalas en otra sede o desactive sus cuentas en Usuarios.',
    );
    expect(() =>
      exigirQueNadieQuedeSinSede(
        'Villa Nueva',
        ['a', 'b', 'c', 'd', 'e'].map((u) => ({ uid: u, nombre: '' })),
      ),
    ).toThrow('de 5 personas: a, b, c y 2 más.');
  });
});

describe('2.0-f (F3) · las listas de sedes que leen las reglas', () => {
  it('en qué sedes está y en cuáles coordina o audita, ordenadas', () => {
    expect(
      camposDeSedes({
        'villa-nueva': { rol: 'COORDINADOR', facultades: [] },
        bdm: { rol: 'CATEDRATICO', facultades: ['ing-sistemas'] },
        otra: { rol: 'AUDITOR', facultades: [] },
        cuarta: { rol: 'ADMINISTRADORA', facultades: [] },
      }),
    ).toEqual({
      sedesIds: ['bdm', 'cuarta', 'otra', 'villa-nueva'],
      sedesCoordina: ['otra', 'villa-nueva'],
      ambitos: ['bdm/ing-sistemas'],
      ambitosCoordina: [],
      sedesConFacultadACargo: [],
    });
  });

  it('un catedrático no coordina ninguna', () => {
    expect(camposDeSedes({ bdm: { rol: 'CATEDRATICO', facultades: [] } })).toMatchObject({
      sedesIds: ['bdm'],
      sedesCoordina: [],
    });
  });
});
