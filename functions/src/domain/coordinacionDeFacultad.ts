/**
 * SIAN — Lo que alcanza quien coordina una facultad (RF-FAC-06, 2.0.17).
 *
 * ─────────────────────────────────────────────────────────────────────────────
 * Lo mismo que la coordinación de la sede, solo con su facultad.
 * ─────────────────────────────────────────────────────────────────────────────
 *
 * En la sede es catedrático (`membresias[sede].rol`), y aparte coordina una o
 * varias facultades (`membresias[sede].coordina`). Al pedir algo actúa como
 * COORDINADOR con `soloFacultades`: la gente, los grupos y los avisos de ellas.
 *
 * Es «cerrado por omisión»: solo las funciones que preguntan con `quienPide`
 * lo dejan pasar, y esas miran `soloFacultades`. En las demás sigue siendo
 * catedrático. No cambia roles de sede, no toca cuentas ni catálogos
 * (decisiones del responsable, 29 y 30/12/2026).
 *
 * Funciones puras (RNF-19).
 */

import type { Sujeto } from './autorizacion';
import { ErrorAutorizacion } from './errores';
import { ambito, membresiasDe } from './sede';
import type { Rol } from './tipos';

export interface SujetoConAmbito extends Sujeto {
  readonly sedeId: string;
  /** `null`: su rol vale en toda la sede. Lista: solo en esas facultades. */
  readonly soloFacultades: readonly string[] | null;
}

type Perfil = { readonly rol: Rol; readonly membresias?: unknown; readonly activo?: boolean };

/** El sujeto con lo que le da coordinar una facultad, si coordina alguna. */
export function conAmbitoDeFacultad(
  sujeto: Sujeto & { readonly sedeId: string },
  perfil: Perfil | null,
): SujetoConAmbito {
  const coordina =
    sujeto.rol === 'CATEDRATICO' && perfil !== null && perfil.activo !== false
      ? (membresiasDe(perfil)[sujeto.sedeId]?.coordina ?? [])
      : [];
  return coordina.length === 0
    ? { ...sujeto, soloFacultades: null }
    : { ...sujeto, rol: 'COORDINADOR', soloFacultades: coordina };
}

/** ¿Alguna de estas facultades está a su cargo? Con la sede entera, siempre. */
export function alcanza(solo: readonly string[] | null, facultades: readonly string[]): boolean {
  return solo === null || facultades.some((f) => solo.includes(f));
}

/** ¿Todas, y al menos una? Es lo que hace falta para CAMBIAR algo. */
export function esSoloSuyo(solo: readonly string[] | null, facultades: readonly string[]): boolean {
  return solo === null || (facultades.length > 0 && facultades.every((f) => solo.includes(f)));
}

/** ¿Esa persona es de su gente en esa sede? */
export function esDeSuGente(solo: readonly string[] | null, perfil: Perfil, sedeId: string): boolean {
  const m = membresiasDe(perfil)[sedeId];
  return m !== undefined && alcanza(solo, m.facultades);
}

export function exigirSoloSuyo(solo: readonly string[] | null, facultades: readonly string[], que: string): void {
  if (!esSoloSuyo(solo, facultades)) {
    throw new ErrorAutorizacion('FUERA_DE_SU_FACULTAD', `${que} tiene que ser de una facultad que usted coordina.`);
  }
}

/** Las facultades de una lista de claves `sede/facultad`, en esa sede. */
export function facultadesDeAmbitos(ambitos: unknown, sedeId: string): string[] {
  return Array.isArray(ambitos)
    ? ambitos
        .filter((a): a is string => typeof a === 'string' && a.startsWith(`${sedeId}/`))
        .map((a) => a.slice(sedeId.length + 1))
    : [];
}

/**
 * De qué facultades es un aviso: a cuáles se dirigió, directamente o por
 * grupos suyos. A personas sueltas, las de quien lo envió si coordina una
 * facultad. A toda la sede, ninguna: es de la sede.
 */
export function ambitosDelAviso(entrada: {
  readonly sedeId: string;
  readonly destinatarios: { readonly modo: string; readonly facultadesIds?: readonly string[] };
  readonly facultadesDeLosGrupos: readonly (string | null | undefined)[];
  readonly soloFacultades: readonly string[] | null;
}): string[] {
  const { sedeId, destinatarios, facultadesDeLosGrupos, soloFacultades } = entrada;
  const ids =
    destinatarios.modo === 'FACULTAD'
      ? (destinatarios.facultadesIds ?? [])
      : destinatarios.modo === 'GRUPOS'
        ? facultadesDeLosGrupos.filter((f): f is string => typeof f === 'string' && f !== '')
        : destinatarios.modo === 'INDIVIDUAL'
          ? (soloFacultades ?? [])
          : [];
  return [...new Set(ids)].sort().map((f) => ambito(sedeId, f));
}

/**
 * Las facultades que quedan al cambiarlas quien coordina solo algunas: toca
 * las suyas y deja las demás como estaban. Pedir una ajena que la persona no
 * tenía se rechaza.
 */
export function facultadesTrasElCambio(
  solo: readonly string[] | null,
  antes: readonly string[],
  pedidas: readonly string[],
): string[] {
  if (solo === null) {
    return [...pedidas];
  }
  const ajena = pedidas.find((f) => !solo.includes(f) && !antes.includes(f));
  if (ajena !== undefined) {
    throw new ErrorAutorizacion('FUERA_DE_SU_FACULTAD', 'Solo puede agregar o quitar las facultades que usted coordina.');
  }
  return [...antes.filter((f) => !solo.includes(f)), ...pedidas.filter((f) => solo.includes(f))];
}
