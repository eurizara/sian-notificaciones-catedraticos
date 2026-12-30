/**
 * SIAN — Bitácora: catálogo de eventos y construcción de asientos.
 *
 * Traducción literal del catálogo del documento 05, sección 3. RNF-17 dice que
 * «todo cambio de estado deja asiento, sin excepción», y RF-BIT-03 que la
 * bitácora es inmutable: nadie la edita, ni siquiera el servidor.
 *
 * El actor se guarda **desnormalizado** —correo y rol junto al UID— porque la
 * bitácora debe poder leerse dentro de dos años sin depender de que ese
 * usuario siga existiendo (documento 05, sección 2.9).
 */

import { ErrorValidacion } from './errores';
import type { Rol } from './tipos';

export const TIPOS_EVENTO = [
  'SESION_INICIADA',
  'SESION_RECHAZADA',
  'SESION_CERRADA',
  'USUARIO_CREADO',
  // Registrar el aparato de alguien no es darlo de alta. Se anotaba como
  // USUARIO_CREADO, y con eso el filtro «Altas de usuario» de la bitácora
  // mostraba diecisiete altas donde había dos personas.
  'DISPOSITIVO_REGISTRADO',
  // Y retirarlo tampoco es dar de baja a nadie. Se anota aparte porque el motivo
  // importa para diagnosticar: no es lo mismo un token que FCM declaró muerto
  // que un aparato que lleva dos meses sin abrirse (DT-22, DT-18).
  'DISPOSITIVO_RETIRADO',
  'USUARIO_ROL_CAMBIADO',
  'USUARIO_DESACTIVADO',
  'USUARIO_REACTIVADO',
  'INVITACION_CREADA',
  // Volver a cargar un correo que ya estaba en la lista NO es crearlo. La
  // bitácora tiene valor probatorio (RF-BIT): si una carga masiva de doscientas
  // líneas escribe doscientas «altas» cuando ciento noventa ya existían, el
  // registro deja de servir para reconstruir qué pasó.
  'INVITACION_ACTUALIZADA',
  'INVITACION_ELIMINADA',
  'GRUPO_CREADO',
  'GRUPO_MODIFICADO',
  // 2.0 (RF-CAT-04): alta, cambio, desactivación o reactivación en un catálogo.
  'CATALOGO_MODIFICADO',
  // 2.0 (RF-FAC-01): a qué facultades de una sede pertenece una persona.
  'USUARIO_FACULTADES_CAMBIADAS',
  // Coordinar una facultad (RF-FAC-06).
  'USUARIO_COORDINACION_CAMBIADA',
  // 2.0.1 (RF-SED-02, RF-SED-06): asignar o quitar una sede, y la
  // administración general.
  'USUARIO_SEDES_CAMBIADAS',
  'USUARIO_ADMIN_GENERAL_CAMBIADO',
  'MENSAJE_CREADO',
  'MENSAJE_PROGRAMADO',
  'MENSAJE_SUSPENDIDO',
  'MENSAJE_REANUDADO',
  'MENSAJE_CANCELADO',
  'OCURRENCIA_DISPARADA',
  'OCURRENCIA_OMITIDA',
  'ENVIO_INICIADO',
  'ENVIO_COMPLETADO',
  'ENTREGA_FALLIDA',
  'MENSAJE_ABIERTO',
  'LECTURA_CONFIRMADA',
  // DT-27. Sin el texto: la conversación es de dos personas, y la bitácora la
  // leen el coordinador y el auditor. Queda que ocurrió, no qué se dijo.
  'RESPUESTA_ENVIADA',
  'BITACORA_CONSULTADA',
  'CONFIGURACION_MODIFICADA',
] as const;
export type TipoEvento = (typeof TIPOS_EVENTO)[number];

export const ENTIDADES = [
  'MENSAJE',
  'USUARIO',
  'GRUPO',
  'CATALOGO',
  'ENTREGA',
  'SESION',
  'CONFIGURACION',
  'INVITACION',
  // El aparato de alguien no es la persona. Separarlos permite que la bitácora
  // conteste «¿qué le pasó a este teléfono?» sin mezclarlo con «¿qué le pasó a
  // este usuario?» (DT-22).
  'DISPOSITIVO',
] as const;
export type EntidadBitacora = (typeof ENTIDADES)[number];

export const ORIGENES = ['PANEL_WEB', 'APP_DOCENTE', 'PLANIFICADOR'] as const;
export type OrigenEvento = (typeof ORIGENES)[number];

/** UID reservado para cuando actúa el sistema y no una persona. */
export const ACTOR_SISTEMA = 'SISTEMA';

export interface Actor {
  readonly uid: string;
  readonly correo: string;
  /** `COORDINADOR_FACULTAD`: actuó coordinando una facultad (RF-FAC-06). */
  readonly rol: Rol | typeof ACTOR_SISTEMA | 'COORDINADOR_FACULTAD';
}

export interface AsientoBitacora {
  readonly tipo: TipoEvento;
  readonly actorUid: string;
  readonly actorCorreo: string;
  readonly actorRol: string;
  readonly entidad: EntidadBitacora;
  readonly entidadId: string;
  readonly resumen: string;
  readonly datos: Readonly<Record<string, unknown>>;
  readonly ocurridoEn: Date;
  readonly origen: OrigenEvento;
  /**
   * La sede donde ocurrió (2.0, RF-SED-01). Ausente en lo que no es de una
   * sede —un inicio de sesión— y en lo anterior a la 2.0, que es de la inicial.
   */
  readonly sedeId?: string;
  /**
   * De qué facultades es, como `sede/facultad` (RF-FAC-06): lo que ve quien
   * las coordina. Si no se dice, `escribirAsiento` lo saca de la entidad.
   */
  readonly ambitos?: readonly string[];
}

export interface EntradaAsiento {
  readonly tipo: TipoEvento;
  readonly actor: Actor;
  readonly entidad: EntidadBitacora;
  readonly entidadId: string;
  readonly resumen: string;
  readonly datos?: Readonly<Record<string, unknown>>;
  readonly origen?: OrigenEvento;
  readonly ocurridoEn?: Date;
  readonly sedeId?: string;
  /**
   * De qué facultades es, como `sede/facultad` (RF-FAC-06): lo que ve quien
   * las coordina. Si no se dice, `escribirAsiento` lo saca de la entidad.
   */
  readonly ambitos?: readonly string[];
}

/**
 * Construye un asiento válido, o lanza.
 *
 * Un asiento sin resumen legible es un asiento inútil: dentro de dos años,
 * quien audite no va a reconstruir qué pasó a partir de un identificador.
 */
export function crearAsiento(entrada: EntradaAsiento): AsientoBitacora {
  if (!TIPOS_EVENTO.includes(entrada.tipo)) {
    throw new ErrorValidacion(
      'TIPO_EVENTO_INVALIDO',
      `Tipo de evento fuera del catálogo del documento 05: «${String(entrada.tipo)}».`,
    );
  }
  if (!ENTIDADES.includes(entrada.entidad)) {
    throw new ErrorValidacion(
      'ENTIDAD_INVALIDA',
      `Entidad fuera del catálogo: «${String(entrada.entidad)}».`,
    );
  }
  if (!entrada.entidadId) {
    throw new ErrorValidacion(
      'ENTIDAD_ID_OBLIGATORIO',
      'Todo asiento debe señalar sobre qué entidad ocurrió (RF-BIT-02).',
    );
  }
  if (!entrada.resumen.trim()) {
    throw new ErrorValidacion(
      'RESUMEN_OBLIGATORIO',
      'Todo asiento debe traer un resumen legible por una persona (RF-BIT-02).',
    );
  }

  return Object.freeze({
    tipo: entrada.tipo,
    actorUid: entrada.actor.uid,
    actorCorreo: entrada.actor.correo,
    actorRol: entrada.actor.rol,
    entidad: entrada.entidad,
    entidadId: entrada.entidadId,
    resumen: entrada.resumen.trim(),
    datos: Object.freeze({ ...(entrada.datos ?? {}) }),
    ocurridoEn: entrada.ocurridoEn ?? new Date(),
    origen: entrada.origen ?? 'PANEL_WEB',
    ...(entrada.sedeId === undefined ? {} : { sedeId: entrada.sedeId }),
    ...(entrada.ambitos === undefined ? {} : { ambitos: [...entrada.ambitos] }),
  });
}

/** Actor que representa al propio sistema, no a una persona. */
export const actorSistema: Actor = Object.freeze({
  uid: ACTOR_SISTEMA,
  correo: ACTOR_SISTEMA,
  rol: ACTOR_SISTEMA,
});
