/**
 * SIAN — Quién pide, en qué sede y hasta dónde alcanza (RF-FAC-06, 2.0.17).
 *
 * El rol en la sede viene en el token; qué facultades coordina, no: con quince
 * sedes no cabría. Se lee de su perfil, y solo si allí es catedrático, que es
 * el único caso en que puede coordinar una. Por eso quitarle la coordinación
 * surte efecto en la siguiente llamada, sin esperar a que renueve el token.
 *
 * La función que pregunte aquí TIENE que mirar `soloFacultades`. La que no
 * esté preparada usa `sujetoEnSede`, donde sigue siendo catedrático.
 */

import { sujetoEnSede } from '../application/sedeDeLaPeticion';
import type { ACTOR_SISTEMA, Actor } from '../domain/bitacora';
import { conAmbitoDeFacultad, type SujetoConAmbito } from '../domain/coordinacionDeFacultad';
import { buscarPerfil } from './repositorios';

export async function quienPide(
  auth: { uid: string; token: Readonly<Record<string, unknown>> },
  pedida?: unknown,
): Promise<SujetoConAmbito> {
  const sujeto = sujetoEnSede(auth, pedida);
  if (sujeto.rol !== 'CATEDRATICO' || !sujeto.activo) {
    return { ...sujeto, soloFacultades: null };
  }
  return conAmbitoDeFacultad(sujeto, await buscarPerfil(auth.uid));
}

/** Con qué rol firma la bitácora: coordinar una facultad no es coordinar la sede. */
export function rolDelActor(sujeto: SujetoConAmbito): Exclude<Actor['rol'], typeof ACTOR_SISTEMA> {
  return sujeto.soloFacultades === null ? sujeto.rol : 'COORDINADOR_FACULTAD';
}
