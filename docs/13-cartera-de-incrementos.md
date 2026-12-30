# 13 · Cartera de incrementos

**Versión:** 1.4 · 14 de noviembre de 2026 (alineada con la 2.0 tal como quedó en desarrollo, 2.0.10)

**Qué es este documento.** La **única lista** de lo que falta por hacer en SIAN y en qué
orden se pide. Cada propuesta, del responsable o del equipo, se registra aquí **antes** de
implementarse, y su estado se actualiza en el mismo pull request que la cambia. Así se ve de
un vistazo qué está hecho, qué está en camino y qué queda pendiente.

Los demás documentos explican el detalle y no repiten el estado:

- **01** fija el requisito (RF/RNF) cuando una propuesta se aprueba.
- **07** guarda la causa, el impacto y el plan de pago de cada deuda técnica (DT-n).
- **08** lleva el historial de cada versión liberada.
- **12** tiene el análisis de la evolución 1.6, 2.0 y 2.1/2.2, aprobado el 23/09/2026.
- **14** tiene el análisis de facultades, catálogos, caja chica y encuestas (06/11/2026) y el
  orden recomendado de todo lo pendiente.

---

## Estados

| Estado | Significa |
|---|---|
| Propuesta | Registrada, todavía sin aprobar por el responsable |
| Aprobada | El responsable la aprobó; espera su turno |
| En desarrollo | Rama o PR abierto hacia `develop` |
| En dev | Fusionada y desplegada en desarrollo; falta que el responsable la pruebe |
| En QA | Promovida a `qa` y desplegada |
| En producción | Liberada; se anota la versión y la fecha |
| Descartada | No se hará; se anota por qué |
| Bloqueada | Depende de algo externo; se anota de qué |

**Orden aprobado el 06/11/2026:** 1.6.20 DT-35 → 2.0 sedes, facultades y catálogos → 2.1 caja
chica base → 2.2 caja chica reportes → 2.3 encuestas → 2.4 y 2.5 repositorio.

**Reglas de orden.** Las correcciones van antes que las mejoras. Lo que tiene fecha límite va
primero. Lo que es base de otras cosas va antes, para no migrar los datos dos veces: sedes y
facultades (2.0) antes que caja chica, encuestas y repositorio. Lo que maneja dinero se hace
con la mayor prueba. A igual base, primero lo que más se usa y menos alternativa tiene hoy.
El razonamiento completo está en el documento 14, sección 6.

---

## Tabla principal

La tabla va por grupos y **en el orden recomendado** en el [documento 14, sección 6](14-analisis-facultades-catalogos-caja-chica-encuestas.md#6-orden-recomendado-y-por-qué).
Cada funcionalidad nueva tiene **su propia fila**, con el requisito del documento 01 como ID.
Lo marcado «Propuesta» espera la aprobación del responsable. El orden de B lo aprobó el
responsable el 06/11/2026.

### A. Lo siguiente: correcciones

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 1 | DT-35 | Tocar la notificación de una respuesta no la abre en iPhone | Corrección | Media | En producción | 1.6.20 | #226, #229, #230 | 2026-11-14 |

### B. Funcionalidades nuevas aprobadas el 23/09/2026 y pedidas el 06/11/2026

Origen: los pedidos del responsable del 23/09/2026 (sedes y repositorio, aprobados ese día;
documento 12) y del 06/11/2026 (facultades, catálogos, caja chica y encuestas, aprobados ese día con sus diez
decisiones; documento 14). **La 2.0 está en desarrollo** (2.0.10 en dev desde el 14/11/2026,
esperando la prueba del responsable antes de pasar a QA). **De la 2.1 en adelante, ninguna está
empezada**; el 14/11/2026 se alinearon con lo que la 2.0 dejó hecho (ver «Alineación con la 2.0»
en cada ficha y el documento 14, sección 8).

**2.0 · Varias sedes, facultades y mantenimiento de catálogos** (una sola migración)

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 2 | RF-SED-01 | Cada aviso, grupo, carpeta y registro de bitácora pertenece a una sede (desde 2.0.8 también las entregas y desde 2.0.9 las respuestas nuevas) | Funcionalidad | Alta | En dev | 2.0.10 | #232, #246, #247 | 2026-11-14 |
| 3 | RF-SED-02 | Una persona en varias sedes, con un rol y sus facultades en cada una | Funcionalidad | Alta | En dev | 2.0.10 | #231, #239, #243, #244 | 2026-11-14 |
| 4 | RF-SED-03 | «Enviar a todos» significa todos los de la sede elegida | Funcionalidad | Alta | En dev | 2.0.10 | #232 | 2026-11-14 |
| 5 | RF-SED-04 | Quien está en más de una sede elige en cuál trabaja y siempre ve en cuál está (también el catedrático, con lo pendiente de las otras y la sede en la notificación) | Funcionalidad | Alta | En dev | 2.0.10 | #235, #246, #248 | 2026-11-14 |
| 6 | RF-SED-05 | Nadie ve ni modifica nada de una sede a la que no pertenece (en la app y en el servidor; en las reglas, con la 2.0-f) | Seguridad | Alta | En dev | 2.0.10 | #232, #245, #247 | 2026-11-14 |
| 7 | RF-SED-06 | Superadministrador (campo técnico `adminGeneral`): crea sedes y pone a la gente en ellas; solo lo designa otro superadministrador | Funcionalidad | Alta | En dev | 2.0.10 | #234, #239, #242 | 2026-11-14 |
| 8 | RF-FAC-01 | Facultades en tres niveles: catálogo único de la UMG → las que ofrece cada sede → las de cada persona en cada sede | Funcionalidad | Alta | En dev | 2.0.10 | #234, #236, #244 | 2026-11-14 |
| 9 | RF-FAC-02 | Un aviso puede dirigirse a toda una facultad | Funcionalidad | Alta | En dev | 2.0.10 | #232, #236 | 2026-11-14 |
| 10 | RF-FAC-03 | Los grupos pueden pertenecer a una facultad, se filtran por ella y solo admiten a quien la tiene | Funcionalidad | Media | En dev | 2.0.10 | #232, #236, #245 | 2026-11-14 |
| 11 | RF-FAC-04 | Con una sola facultad o ninguna, no se pregunta ni se muestra | Funcionalidad | Media | En dev | 2.0.10 | #236 | 2026-11-14 |
| 12 | RF-FAC-05 | Los reportes se filtran por facultad (Entregas, Alcance, Respuestas; caja chica en la 2.2) | Funcionalidad | Media | Aprobada | 2.0 | — | 2026-11-14 |
| 13 | RF-CAT-01 | Pantalla de mantenimiento por catálogo: buscador, alta, edición, activar/desactivar | Funcionalidad | Alta | En dev | 2.0.10 | #234, #241 | 2026-11-14 |
| 14 | RF-CAT-02 | Lo que está en uso no se borra ni se retira: se desactiva y conserva su nombre (una facultad que tiene alguien o un grupo no se retira de la sede) | Funcionalidad | Alta | En dev | 2.0.10 | #234, #244, #245 | 2026-11-14 |
| 15 | RF-CAT-03 | Sin nombres repetidos en el mismo catálogo | Funcionalidad | Media | En dev | 2.0.10 | #234 | 2026-11-14 |
| 16 | RF-CAT-04 | Cada cambio de un catálogo queda en la bitácora | Seguridad | Media | En dev | 2.0.10 | #234 | 2026-11-14 |
| 17 | RF-CAT-05 | Cada catálogo lo mantiene solo su rol: sedes y facultades de la UMG, el superadministrador; lo que ofrece una sede, su coordinación | Seguridad | Alta | En dev | 2.0.10 | #234, #244 | 2026-11-14 |
| 17a | 2.0-f | Las reglas exigen la sede, y lo viejo sin sede (bitácora, entregas, respuestas) se completa | Seguridad | Alta | En dev (2.0.12, 2.0.14 y su corrección 2.0.15) | 2.0.15 | #251, #253 | 2026-12-29 |
| 17b | SED-DES | No se desactiva la única sede activa de nadie: se dice cuántas personas y quiénes | Mejora | Media | En dev | 2.0.11 | #250 | 2026-11-23 |
| 17d | RF-FAC-06 | Una facultad puede tener coordinación propia, que solo ve y maneja lo de su facultad | Funcionalidad | Alta | En desarrollo | 2.0.17 | — | 2026-12-30 |
| 17c | PROM-2.0 | Promoción de la 2.0 a QA y producción: respaldo, migración de sedes y catálogo en cada ambiente | Operación | Alta | Aprobada · espera indicación del responsable | 2.0.10 | — | 2026-11-14 |

**2.1 · Caja chica, base**

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 18 | RF-CCH-01 | La coordinación de la sede crea la caja de cada facultad que la sede ofrece y registra su carga inicial | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 19 | RF-CCH-02 | La coordinación asigna como operadores a uno o varios catedráticos de esa sede con esa facultad | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 20 | RF-CCH-03 | Solo los operadores registran entradas y salidas | Seguridad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 21 | RF-CCH-04 | Cada movimiento lleva fecha, tipo, monto, observación y quién lo registró | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 22 | RF-CCH-05 | Catálogos de tipos de entrada y de salida (donaciones, aportes, publicidad, pastel, almuerzos, convivios…) | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 23 | RF-CCH-06 | Un aporte de catedrático exige elegir al catedrático y entra al kárdex | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 24 | RF-CCH-07 | Kárdex en orden con el saldo después de cada movimiento | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 25 | RF-CCH-08 | El saldo lo calcula el servidor, en la misma transacción que el movimiento | Seguridad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 26 | RF-CCH-09 | Ninguna salida deja el saldo en negativo | Seguridad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 27 | RF-CCH-10 | Los movimientos no se editan ni se borran; se corrigen con una anulación | Seguridad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 28 | RF-CCH-11 | Los catedráticos con esa facultad en esa sede ven solo el saldo (en su sede de trabajo); el kárdex, solo los encargados | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 29 | RF-CCH-15 | Cada catedrático ve sus propios aportes; solo los encargados ven los de todos | Seguridad | Alta | Aprobada | 2.1 | — | 2026-11-06 |
| 30 | RF-CCH-16 | Aportes periódicos (cuota con monto y frecuencia), eventuales o de monto libre | Funcionalidad | Alta | Aprobada | 2.1 | — | 2026-11-06 |

**2.2 · Caja chica, reportes**

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 31 | RF-CCH-12 | Aportes acumulados por catedrático (solo los encargados) | Funcionalidad | Media | Aprobada | 2.2 | — | 2026-11-06 |
| 32 | RF-CCH-13 | Reporte por rango de fechas y totales por tipo | Funcionalidad | Media | Aprobada | 2.2 | — | 2026-11-06 |
| 33 | RF-CCH-14 | Exportar el kárdex a CSV (solo los encargados) | Funcionalidad | Baja | Aprobada | 2.2 | — | 2026-11-06 |
| 34 | RF-CCH-17 | Cuotas periódicas: cada catedrático ve si está al día; los encargados ven quién tiene pendientes | Funcionalidad | Media | Aprobada | 2.2 | — | 2026-11-06 |

**2.3 · Encuestas**

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 35 | RF-ENC-01 | Quienes emiten avisos crean encuestas: opción única, múltiple, escala y texto corto | Funcionalidad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 36 | RF-ENC-02 | Se envían con los mismos destinatarios que un aviso, por notificación | Funcionalidad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 37 | RF-ENC-03 | Cada persona responde una sola vez, hasta la fecha de cierre | Funcionalidad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 38 | RF-ENC-04 | Encuestas anónimas: nadie puede saber quién respondió qué | Seguridad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 39 | RF-ENC-05 | Resultados sumados por pregunta, para quienes emiten avisos | Funcionalidad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 40 | RF-ENC-06 | Quién respondió y quién no (en las anónimas, solo la participación) | Funcionalidad | Media | Aprobada | 2.3 | — | 2026-11-06 |
| 41 | RF-ENC-07 | Recordatorio a quien no respondió | Funcionalidad | Baja | Aprobada | 2.3 | — | 2026-11-06 |
| 42 | RF-ENC-08 | Exportar los resultados a CSV | Funcionalidad | Baja | Aprobada | 2.3 | — | 2026-11-06 |

**2.4 · Repositorio de archivos: administración** (aprobado el 23/09 como 2.1; pasa a 2.4 con el orden aprobado el 06/11)

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 43 | RF-REP-01 | Crear, renombrar y borrar carpetas, hasta dos niveles | Funcionalidad | Media | Aprobada | 2.4 | — | 2026-11-06 |
| 44 | RF-REP-02 | Subir archivos de tipos permitidos, de hasta 25 MB | Funcionalidad | Media | Aprobada | 2.4 | — | 2026-11-06 |
| 45 | RF-REP-03 | Cupo de almacenamiento por sede (2 GB) que el servidor no deja superar | Funcionalidad | Media | Aprobada | 2.4 | — | 2026-11-06 |
| 46 | RF-REP-04 | El acceso a cada carpeta se da por grupos | Funcionalidad | Media | Aprobada | 2.4 | — | 2026-11-06 |
| 47 | RF-REP-07 | No se aceptan ejecutables ni archivos comprimidos | Seguridad | Media | Aprobada | 2.4 | — | 2026-11-06 |

**2.5 · Repositorio de archivos: catedrático** (antes 2.2)

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 48 | RF-REP-05 | El catedrático ve y descarga solo las carpetas de sus grupos | Funcionalidad | Media | Aprobada | 2.5 | — | 2026-11-06 |
| 49 | RF-REP-06 | Descarga con enlace que caduca a los 10 minutos y queda en la bitácora (cierra DT-04 / S-6) | Seguridad | Media | Aprobada | 2.5 | — | 2026-11-06 |
| 50 | REP-AV | Aviso automático «hay un archivo nuevo en tu carpeta» (opcional) | Funcionalidad | Baja | Propuesta | 2.5 | — | 2026-11-06 |

### C. Seguridad y mantenimiento

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 51 | S-4 | Exigir App Check en las funciones | Seguridad | Media | Bloqueada | — | — | 2026-11-06 |
| 52 | DT-13 | La política de contraseñas se aplica solo en el cliente | Seguridad | Media | Propuesta | — | — | 2026-11-06 |
| 53 | DT-12 | Vulnerabilidades moderadas heredadas de `firebase-admin` | Seguridad | Baja | Propuesta | — | — | 2026-11-06 |
| 54 | MNT-M | Versiones mayores pendientes de dependencias | Mantenimiento | Media | Propuesta | — | — | 2026-11-06 |
| 55 | DT-11 | La CLI de Firebase queda anclada por JDK 17 | Deuda técnica | Media | Propuesta | — | — | 2026-11-06 |

### D. Funcionalidades propuestas, sin aprobar

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 56 | ALC-1 | Alcance muestra a quién no le aparecen los avisos (lo que queda de DT-31) | Funcionalidad | Media | Propuesta | — | — | 2026-11-06 |
| 57 | RF-CNF-09 | Recordatorio automático a quien no confirma | Funcionalidad | Media | Propuesta | — | — | 2026-11-06 |
| 58 | DT-03 | Aviso urgente también por correo | Funcionalidad | Media | Propuesta | — | — | 2026-11-06 |
| 59 | RF-ADM-04 | Tablero de métricas para la coordinación | Funcionalidad | Baja | Propuesta | — | — | 2026-11-06 |
| 60 | RF-BIT-06 | Exportar la bitácora a CSV | Funcionalidad | Baja | Propuesta | — | — | 2026-11-06 |
| 61 | RF-AUT-10 | Verificación en dos pasos para la coordinación | Seguridad | Baja | Propuesta | — | — | 2026-11-06 |
| 62 | RF-BIT-10 | Encadenamiento criptográfico de la bitácora | Seguridad | Baja | Propuesta | — | — | 2026-11-06 |
| 63 | DT-01 | Distribuir el APK de Android por descarga directa | Funcionalidad | Baja | Propuesta | — | — | 2026-11-06 |

### E. Deuda técnica menor

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 64 | DT-30 | Chrome puede marcar los avisos como «posible spam» | Deuda técnica | Media | Propuesta | — | — | 2026-11-06 |
| 65 | DT-15 | Reparación temporal de la fuente de iconos | Deuda técnica | Baja | Propuesta | — | — | 2026-11-06 |
| 66 | DT-16 | `Entorno.configuracionCompleta` no se usa | Deuda técnica | Baja | Propuesta | — | — | 2026-11-06 |

### F. Operación (no es código)

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 67 | OPS-1 | Personas sin un canal confiable en producción | Operación | Alta | Aprobada | — | — | 2026-11-06 |
| 68 | OPS-2 | Aparatos con versiones anteriores a 1.6.9 que impiden exigir App Check | Operación | Media | Aprobada | — | — | 2026-11-06 |
| 69 | OPS-3 | Medir la carga inicial en un iPhone real (S-7) | Operación | Baja | Aprobada | — | — | 2026-11-06 |
| 70 | OPS-4 | Registrar el estado del despliegue escalonado (3.2), la estabilización (3.3) y el criterio de salida de la fase 3 | Operación | Media | Aprobada | — | — | 2026-11-06 |

### G. Documentación

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 71 | DOC-07 | Estados viejos en el resumen del documento 07 (DT-07, DT-21, DT-23) | Documentación | Baja | En producción | 1.6.20 | #222 | 2026-11-14 |
| 72 | DOC-CAT | El guion de la cátedra dice 12 pasos de despliegue y son 15 | Documentación | Baja | Aprobada | — | — | 2026-11-06 |
| 73 | DOC-14 | Análisis de facultades, catálogos, caja chica y encuestas (alineado con la 2.0 el 14/11/2026) | Documentación | Alta | En producción · alineación en dev | 1.6.20 | #223, #224 | 2026-11-14 |

### H. Bloqueadas por algo externo

| Orden | ID | Incremento | Tipo | Prioridad | Estado | Versión | PR | Actualizado |
|---|---|---|---|---|---|---|---|---|
| 74 | DT-14 | Los correos de la cuenta caen en No deseado (C-4) | Corrección | Media | Bloqueada | — | — | 2026-11-06 |
| 75 | RES | Canal de respaldo por SMS o WhatsApp | Funcionalidad | Media | Bloqueada | — | — | 2026-11-06 |
| 76 | DT-02 | Sonido y vibración propios en iPhone | Funcionalidad | Baja | Bloqueada | — | — | 2026-11-06 |

---

## Fichas

### MNT-11 · Actualización mensual de dependencias de noviembre

- **Estado:** En producción (1.6.19, 2026-11-03, PR #217) · **Prioridad:** Media · **Origen:** flujo mensual automático (S-8), 2026-11-01
- **Problema:** las dependencias se desactualizan solas; cada mes sin actualizar acumula
  riesgo.
- **Propuesta:** menores y parches dentro de los rangos declarados, en `app/pubspec.lock`,
  `functions/package-lock.json` y `package-lock.json`.
- **Criterios de aceptación:**
  - [x] La integración continua completa en verde (5 de 5 controles)
  - [x] Despliegue a desarrollo en verde, con sus verificaciones de sistema
  - [x] En QA y producción como 1.6.19 (2026-11-03)
- **Pruebas:** la batería completa de la CI, sin cambios en las pruebas.
- **Accesibilidad y usabilidad:** no aplica (no cambia ninguna pantalla).
- **Documentos tocados:** 08 y notas de la versión (en 1.6.19).
- **Historial:** 2026-11-01 Propuesta (PR automático) · 2026-11-02 En dev · 2026-11-03 En QA y en producción

### DEM-1 · Demostraciones de CI/CD para la cátedra

- **Estado:** En producción (1.6.19, 2026-11-03; PR #214, #215 y #216) · **Prioridad:** Media · **Origen:** responsable, 2026-10-14
- **Problema:** mostrar en clase, con el proyecto real, cómo la CI detiene un error y deja
  pasar su corrección: una prueba de unidad, una de integración y una de interfaz.
- **Propuesta:** tres cambios pequeños que no tocan la aplicación:
  `functions/test/unidad/demostraciones/` (ordenar versiones),
  la colección `demostraciones` de solo lectura en `firestore.rules` con sus dos pruebas, y
  `app/test/demostraciones/contador_avisos.dart` con su prueba de widget.
- **Criterios de aceptación:**
  - [x] Cada demostración falla primero en un control distinto y pasa después de corregirla
  - [x] Desplegadas en desarrollo
  - [x] En QA y producción, y las tres ramas iguales (2026-11-03)
- **Pruebas:** 1 de unidad (Functions), 2 de reglas contra el emulador, 2 de widget.
- **Accesibilidad y usabilidad:** no aplica (no hay pantalla nueva).
- **Documentos tocados:** el guion de la cátedra vive fuera del repositorio
  (`SIAN-Git-CICD-GitHub-Actions.docx`). Su corrección quedó como DOC-CAT.
- **Historial:** 2026-10-14 Aprobada · 2026-10-17 En dev · 2026-11-03 En producción

### DOC-13 · Esta cartera de incrementos

- **Estado:** En producción (1.6.19, 2026-11-03, PR #218; ampliada el 2026-11-06) · **Prioridad:** Alta · **Origen:** responsable, 2026-11-02
- **Problema:** las propuestas estaban repartidas en los documentos 07, 08 y 12, con estados
  que ya no eran ciertos (varias decían «hecho en desarrollo» estando en producción).
- **Propuesta:** una sola lista con formato estándar, estados fijos y fichas con criterios
  marcables.
- **Criterios de aceptación:**
  - [x] Recoge lo pendiente de los documentos 07, 08 y 12
  - [x] El README y los documentos 08 y 12 la enlazan
  - [ ] El responsable la revisa y aprueba el orden
  - [x] Cada funcionalidad nueva tiene su propia fila (1.1, 2026-11-06)
- **Pruebas:** no aplica (solo documentación); la CI completa en verde.
- **Accesibilidad y usabilidad:** no aplica.
- **Documentos tocados:** 13 (nuevo), README, 08, 12.
- **Historial:** 2026-11-02 Aprobada · 2026-11-02 En dev · 2026-11-03 En producción · 2026-11-06 versión 1.1: sedes y repositorio separados por requisito; temas de operación y documentación agregados

### DT-35 · Tocar la notificación de una respuesta no la abre en iPhone

- **Estado:** En producción (1.6.20, 2026-11-14, PR #230) · **Prioridad:** Media · **Origen:** responsable, 2026-09-24
- **Problema:** en Android, tocar la notificación abre la respuesta. En iPhone la aplicación
  se queda en la bandeja. Desde 1.6.15 la respuesta devuelve el aviso a «Sin leer», así que
  no se pierde, pero no se llega directo a ella.
- **Propuesta:** encontrar por qué el mensaje del service worker no llega a la página en la
  PWA de iOS (la página puede estar congelada o restaurarse sin cargar) y llevar a la
  respuesta sin importar el filtro del aviso.
- **Criterios de aceptación:**
  - [x] En iPhone, tocar la notificación de una respuesta abre esa conversación (probado por el responsable en desarrollo, 1.6.20, 2026-11-07)
  - [ ] Funciona con la aplicación cerrada, en segundo plano y abierta
  - [ ] Android sigue funcionando igual (regresión)
  - [x] Causa probable encontrada y corregida: la app leía el destino antes de que el worker lo guardara (1.6.20)
  - [x] Prueba de widget que reproduce la carrera y falla sin la corrección
  - [x] Reportes `apertura` revisados en Alcance tras probar en iPhone (C6-7): ninguno del iPhone; el destino se encontró a la primera (2026-11-07)
- **Pruebas:** prueba de widget de la apertura y prueba del service worker (`npm run test:sw`);
  prueba manual en iPhone según el guion C6 del documento 09.
- **Accesibilidad y usabilidad:** heurística de Nielsen «estado visible del sistema»: la
  persona debe ver la respuesta que motivó la notificación.
- **Documentos tocados:** 07 (DT-35), 09, manual del catedrático.
- **Historial:** 2026-09-24 Aprobada · 2026-09-28 mitigada en producción (1.6.0, 1.6.15) · 2026-11-06 En dev (1.6.20, PR #226): causa probable encontrada y corregida con reintentos, más diagnóstico `apertura` · 2026-11-07 En QA (PR #229) · 2026-11-14 probada en QA por el responsable y En producción (PR #230)

### S-4 · Exigir App Check en las funciones

- **Estado:** Bloqueada · **Prioridad:** Media · **Origen:** revisión de registros, 2026-09-23 (DT-33)
- **Problema:** las funciones aceptan llamadas hechas fuera de la aplicación. App Check está
  en modo observación en los tres ambientes desde el 28/09 (`EXIGIR_APP_CHECK = false`).
- **Bloqueo:** si se exige hoy, los aparatos con versiones anteriores a 1.6.9 dejarían de
  funcionar. Al 10/10 eran 4 de 28 en producción.
- **Propuesta:** cuando ningún aparato activo use una versión anterior a 1.6.9, cambiar a
  `EXIGIR_APP_CHECK = true`, primero en desarrollo, luego en QA y por último en producción.
- **Criterios de aceptación:**
  - [ ] Una semana sin llamadas sin token (`MISSING`) en producción
  - [ ] Ningún aparato activo en una versión anterior a 1.6.9 (se ve en Alcance)
  - [ ] Exigido en los tres ambientes, con la prueba de `appCheck.test.ts` actualizada
- **Pruebas:** `functions/test/unidad/appCheck.test.ts`.
- **Accesibilidad y usabilidad:** a quien tenga una versión vieja, la aplicación debe
  decirle que actualice, no fallar en silencio.
- **Documentos tocados:** 07 (DT-33), 11.
- **Historial:** 2026-09-23 Aprobada · 2026-09-28 en observación en los tres ambientes · 2026-11-02 Bloqueada

### DT-13 · La política de contraseñas se aplica solo en el cliente

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** documento 07
- **Problema:** las reglas de la contraseña (largo y composición) se comprueban en la
  aplicación, no en el servidor.
- **Propuesta:** activar la política de contraseñas de Firebase Authentication en los tres
  ambientes, alineada con `politicaContrasena`.
- **Criterios de aceptación:**
  - [ ] Una contraseña débil se rechaza aunque no venga de la aplicación
  - [ ] El mensaje de error dice qué falta, en lenguaje de usuario
- **Pruebas:** `politicaContrasena.test.ts` y una prueba manual en desarrollo.
- **Accesibilidad y usabilidad:** Nielsen, «mensajes de error que ayudan».
- **Documentos tocados:** 07, 11.

### DT-12 · Vulnerabilidades moderadas heredadas de `firebase-admin`

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 07
- **Propuesta:** revisar `npm audit` después de MNT-M; cerrar la ficha si la versión mayor
  nueva las elimina.
- **Criterios de aceptación:**
  - [ ] `npm audit --audit-level=moderate --omit=dev` sin hallazgos, o cada uno justificado en el 07
- **Documentos tocados:** 07.

### MNT-M · Versiones mayores pendientes de dependencias

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** PR #217 (lista de mayores, 2026-11-01)
- **Problema:** el flujo mensual solo sube menores y parches. Quedan mayores pendientes:
  `firebase-functions` 7, `firebase-admin` 14, `firebase` 13, `eslint` 10, `typescript` 7 y
  los complementos de Firebase para Flutter (`cloud_firestore` 7, `firebase_auth` 7,
  `firebase_core` 5, entre otros).
- **Propuesta:** subirlas de a una familia por PR, leyendo las notas de cada versión, con la
  CI decidiendo.
- **Criterios de aceptación:**
  - [ ] Cada familia en su PR, con la batería completa en verde
  - [ ] El total de pruebas no baja
  - [ ] Probado en desarrollo con un aviso real de punta a punta
- **Pruebas:** regresión completa (Functions, reglas, service worker, aplicación).
- **Documentos tocados:** 06, 07 (DT-12), 11.

### DT-11 · La CLI de Firebase queda anclada por JDK 17

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** documento 07
- **Problema:** `firebase-tools` 14 o posterior exige JDK 21; esta Mac y el documento 06 usan
  JDK 17, así que la CLI queda en la serie 13.
- **Propuesta:** instalar JDK 21, subir `firebase-tools` y actualizar el documento 06.
- **Criterios de aceptación:**
  - [ ] Los emuladores y los despliegues funcionan con la versión nueva
- **Documentos tocados:** 06, 07.

### 2.0 · Varias sedes (RF-SED-01 a RF-SED-06)

- **Estado:** En dev (2.0.10, 2026-11-14) · **Prioridad:** Alta · **Origen:** responsable, pedido del 23/09/2026: «esto puede crecer a nuevas sedes y cada usuario puede pertenecer a diferentes sedes»
- **Propuesta:** un solo proyecto con los datos separados por sede, no un proyecto por sede.
  Las membresías (`membresias: { bdm: { rol: 'COORDINADOR', facultades: [...] }, … }`) se
  guardan en el perfil y las sedes con su rol viajan en el token de sesión,
  como hoy el rol. Un selector de sede en la barra, que solo aparece con más de una sede.
  Migración en siete pasos, de ampliar y después contraer: la app vieja sigue funcionando
  hasta que las reglas exigen la sede. Detalle en el documento 12, sección 6, y en el ADR-009.
- **Criterios de aceptación (uno por requisito):**
  - [x] RF-SED-01 · Mensajes, grupos y bitácora llevan `sedeId` (entregas desde 2.0.8, respuestas desde 2.0.9); un guion idempotente pone `bdm` en lo existente. Las carpetas, con la 2.4
  - [x] RF-SED-02 · Una persona tiene un rol (y sus facultades) distinto en cada sede
  - [x] RF-SED-03 · «Enviar a todos» resuelve solo dentro de la sede elegida
  - [x] RF-SED-04 · El selector aparece solo con más de una sede; el catedrático ve siempre dónde está (2.0.8) y la notificación dice la sede (2.0.10)
  - [x] RF-SED-05 · En la aplicación y en el servidor, una persona de la sede A no ve nada de la B (avisos, grupos, usuarios, invitaciones, respuestas, bitácora: 2.0.7 a 2.0.9)
  - [x] RF-SED-05 · Lo mismo exigido en las reglas de Firestore (2.0.14)
  - [x] RF-SED-06 · Solo el superadministrador crea sedes y pone gente en ellas (2.0.4)
  - [x] Correr la migración dos veces deja lo mismo (desarrollo, 07/11 y 08/11)
  - [ ] Probado por el responsable en desarrollo (2.0.10, casos F-1 a F-15 del documento 09)
  - [ ] Respaldo de QA y de producción verificado antes de migrar (PROM-2.0)
  - [ ] Probado en QA con datos parecidos a los de producción
- **Avance por pasos** (ADR-009, «Plan de implementación»):
  - [x] 2.0-a (PR #231, en desarrollo) · Membresías con rol por sede; `sedes` y `adminGeneral` en el token; todos los claims desde `claimsDe` (corrige que cambiar un rol borraba `recibeAvisos` del token)
  - [x] 2.0-b (PR #232, en desarrollo) · Avisos, grupos y bitácora con `sedeId`; «todos» dentro de la sede; envío a una facultad; Alcance, grupos y usuarios por sede
  - [x] 2.0-c (PR #233) · Guion de migración idempotente (`scripts/migrar-sedes.py`, con pruebas en la CI), corrido en desarrollo el 07/11: 114 escrituras, segunda corrida sin cambios
  - [x] 2.0-d (PR #234) · Mantenimiento de sedes y facultades (sección Catálogos, componente común)
  - [x] 2.0-e1 (PR #235) · La sede de trabajo en cada llamada; selector de sede; grupos y programados por sede
  - [x] 2.0-e2 (PR #236) · Envío y grupos por facultad; facultades de cada persona en Usuarios. RF-FAC-05 (reportes por facultad) queda para después de la 2.0-f
  - [x] 2.0.1 (PR #239) · Sedes y personas desde la aplicación: Personas y sedes, administración general, invitaciones con sede y facultades
  - [x] 2.0.2 (PR #240) · La administración general se da también desde Usuarios, por quien coordina
  - [x] 2.0.3 (PR #241) · Catálogos en bloques plegados
  - [x] 2.0.4 (PR #242) · Superadministrador (reemplaza a la administración general); rol, facultades y sedes de cada persona en Usuarios; Catálogos solo con listas
  - [x] 2.0.5 (PR #243) · Corrección: quitar una sede la quita de verdad (`update` en vez de `set` con merge); el superadministrador cambia sus propias sedes
  - [x] 2.0.6 (PR #244) · Catálogo único de facultades (sede → facultad → persona), aprobado el 08/11/2026 con tres decisiones: (1) solo el superadministrador crea facultades en el catálogo; (2) qué facultades ofrece una sede lo deciden el superadministrador y la coordinación de esa sede, eligiendo del catálogo; (3) no se retira una facultad de una sede mientras alguien la tenga asignada (se dice cuántos). Facultades de cada persona por sede en el diálogo Sedes. Tras desplegar: correr `migrar-sedes.py` en desarrollo para adoptar las facultades existentes
  - [x] 2.0.7 (PR #245) · Corrección (reporte del 14/11/2026): grupos coherentes con la sede y la facultad. La lista de gente para un grupo, el envío individual y la revisión del canal se quedaban con la sede anterior; un grupo de una facultad solo admite a quien la tiene; el servidor lo exige al guardar y al enviar
  - [x] 2.0.8 (PR #246) · Corrección (14/11/2026): el catedrático que está en varias sedes ve siempre en qué sede está y con qué facultades; su bandeja muestra los avisos de esa sede, dice cuántos tiene sin leer en las otras (y si hay urgentes), y una notificación de otra sede lo cambia a ella. Las entregas nuevas llevan `sedeId`
  - [x] 2.0.9 (PR #247) · Corrección (14/11/2026): pantallas de administración que mezclaban sedes: bitácora, invitaciones y respuestas, solo de la sede de trabajo
  - [x] 2.0.10 (PR #248) · Mejora (propuesta del 14/11/2026, aprobada por el responsable el mismo día): la sede en el título de la notificación para quien está en más de una sede, «Villa Nueva · Simulacro»; también en los recordatorios de urgentes
  - [x] 2.0.11 (PR #250) · SED-DES: no se desactiva la única sede activa de nadie (aprobada el 23/11/2026)
  - [x] 2.0.12 (PR #251) · 2.0-f, ampliar: consultas por sede, todo asiento con sede, listas de sedes en los perfiles, migración F1 a F3
  - [x] 2.0.13 (PR #252) · Corrección: lo que se ve (panel o bandeja, secciones) depende del rol en la sede de trabajo, no del de la sede principal
  - [x] 2.0.14 (PR #253) · 2.0-f, contraer: las reglas de Firestore exigen la sede (RF-SED-05)
  - [x] 2.0.15 (PR #255) · Corrección de seguridad (29/12/2026): las funciones del servidor también exigen la sede; varias autorizaban con el rol global
  - [x] 2.0.16 (PR #256) · Plantillas por sede (decisión del responsable, 30/12/2026)
  - [ ] 2.0.17 · Coordinación propia de una facultad (RF-FAC-06)
  - [ ] RF-FAC-06 · Coordinación propia de una facultad (2.0.17; ficha propia)
  - [ ] RF-FAC-05 · Reportes por facultad (ficha de la ampliación)
  - [ ] 2.0-f · Las reglas exigen la sede, con pruebas cruzadas. Decisiones F1 a F3 tomadas el 23/11/2026 (ADR-009); lista para construir
  - [ ] PROM-2.0 · Pasar la 2.0 a QA cuando el responsable lo indique (ficha propia)
- **Pruebas:** reglas por sede contra el emulador, dominio («todos» por sede), migración
  contra el emulador, guion en el documento 09; regresión completa.
- **Accesibilidad y usabilidad:** la sede actual siempre visible (estado del sistema); el
  selector con etiqueta para lectores de pantalla y navegable con el tabulador.
- **Documentos tocados:** 01, 02, 05, 09, 10, 11, ADR-009, los dos manuales.

### 2.0 (ampliación) · Facultades y mantenimiento de catálogos (RF-FAC-01 a 05, RF-CAT-01 a 05)

- **Estado:** En dev (2.0.10, 2026-11-14), salvo RF-FAC-05 · **Prioridad:** Alta · **Origen:** responsable, 06/11/2026: «en el manejo de sedes también hay que agregar el manejo de facultades … a todos estos catálogos … hay que crear un [mantenimiento]»
- **Propuesta:** facultades en la **misma migración** de la 2.0; una pantalla de mantenimiento
  común para todos los catálogos. Análisis en el documento 14, secciones 2 y 3. **Cambio del
  08/11/2026 (2.0.6):** «el nivel más alto es la sede, luego facultad»: la facultad dejó de ser
  propia de cada sede y pasó a un catálogo único de la UMG; cada sede elige de él las que
  ofrece, y a cada persona solo se le asignan las que su sede ofrece (ADR-009, sección 2.0.6).
- **Criterios de aceptación:**
  - [x] RF-FAC-01 · Catálogo único → oferta de cada sede → facultades de cada persona por sede (2.0.6)
  - [x] RF-FAC-02 · Avisos a toda una facultad
  - [x] RF-FAC-03 · Grupos por facultad, solo con quien la tiene (2.0.7)
  - [x] RF-FAC-04 · Con una facultad o ninguna, no se muestra
  - [ ] RF-FAC-05 · Reportes filtrables por facultad: Entregas, Alcance y Respuestas (la caja chica, en la 2.2)
  - [x] RF-CAT-01 · Mantenimiento con buscador, alta, edición, activar/desactivar
  - [x] RF-CAT-02 · Lo que está en uso se desactiva, no se borra ni se retira
  - [x] RF-CAT-03 · Sin nombres repetidos
  - [x] RF-CAT-04 · Cambios en la bitácora
  - [x] RF-CAT-05 · Cada catálogo, solo su rol
  - [x] Decisión 11 (23/11/2026): **cada facultad puede tener su coordinador**, que solo ve y maneja lo de su facultad → RF-FAC-06, Aprobada
  - [x] Decisión 3: por ahora solo Ingeniería en Sistemas (2026-11-06)
  - [x] Decisión 2: una persona puede estar en varias facultades (2026-11-06)
- **Pruebas:** reglas por sede y facultad contra el emulador; widget del mantenimiento común;
  migración idempotente; regresión completa.
- **Accesibilidad y usabilidad:** un solo patrón de mantenimiento para todos (consistencia);
  confirmación antes de desactivar (prevención de errores).

### Caja chica (RF-CCH-01 a 17)

- **Estado:** Aprobada (2026-11-06): base 2.1, reportes 2.2 · **Prioridad:** Alta · **Origen:** responsable, 06/11/2026
- **Propuesta:** cajas por sede con operadores, catálogos de tipos, carga inicial, kárdex con
  saldo y anulaciones en lugar de ediciones. El saldo lo calcula el servidor en transacción.
  En dos entregas: base (01 a 11) y reportes (12 a 14). Análisis en el documento 14, sección 4.
- **Criterios de aceptación:**
  - [ ] RF-CCH-01 · Crear caja con carga inicial
  - [ ] RF-CCH-02 · Asignar uno o varios operadores
  - [ ] RF-CCH-03 · Solo operadores registran
  - [ ] RF-CCH-04 · Fecha, tipo, monto, observación y autor en cada movimiento
  - [ ] RF-CCH-05 · Catálogos de tipos de entrada y salida
  - [ ] RF-CCH-06 · Aportes con catedrático
  - [ ] RF-CCH-07 · Kárdex con saldo después de cada movimiento
  - [ ] RF-CCH-08 · Saldo calculado en el servidor, en transacción
  - [ ] RF-CCH-09 · Nunca saldo negativo
  - [ ] RF-CCH-10 · Anulación en lugar de edición o borrado
  - [ ] RF-CCH-11 · Todos los catedráticos ven el saldo
  - [ ] RF-CCH-12 · Aportes por catedrático
  - [ ] RF-CCH-13 · Reporte por fechas y totales por tipo
  - [ ] RF-CCH-14 · Exportar el kárdex a CSV (solo encargados)
  - [ ] RF-CCH-15 · Cada catedrático ve sus aportes; los encargados, todos
  - [x] Decisiones 4, 5, 6 y 8: una caja por sede y facultad; catedráticos solo ven el saldo; cada uno sus aportes; sin foto de comprobante (2026-11-06)
  - [ ] RF-CCH-16 · Aportes periódicos, eventuales o de monto libre
  - [ ] RF-CCH-17 · Cuotas periódicas al día o pendientes
  - [x] Decisiones 7 y 9: aportes periódicos, eventuales y libres; sin aprobación de una segunda persona (2026-11-06)
- **Alineación con la 2.0 (14/11/2026):** la caja chica se apoya en lo que la 2.0 dejó hecho,
  con las mismas reglas que ya rigen grupos y facultades:
  - La caja es de una **facultad que la sede ofrece** (`sedes/{s}/cajas/{facultadId}`). No se
    puede retirar de la sede una facultad que tiene caja (igual que con personas y grupos, 2.0.6
    y 2.0.7).
  - **Operadores y aportantes** son catedráticos **de esa sede con esa facultad**. Quien deja la
    sede o pierde la facultad deja de poder registrar: el servidor lo comprueba en cada
    movimiento, como el envío comprueba la facultad del grupo (`FUERA_DE_LA_FACULTAD`).
  - El catedrático ve el saldo y sus aportes **de su sede de trabajo**, con el mismo aviso de lo
    que tiene en otras sedes que tiene la bandeja (2.0.8).
  - La crea y le pone operadores la **coordinación de la sede** (rol en esa sede) y, en cualquier
    sede, el superadministrador. Cada movimiento queda en la bitácora **de esa sede** (2.0.9).
  - Decisiones del 23/11/2026 (documento 14, sección 8): la crean y le asignan operadores la
    **coordinación de la sede, la de la facultad** (RF-FAC-06) y el superadministrador; los
    tipos de entrada y salida son **de cada sede**, de su coordinación; **solo quetzales**;
    operadores y aportantes **solo de esa sede y facultad**.
- **Pruebas:** dominio (saldo, anulación, negativo, tipos que exigen catedrático), reglas
  (nadie escribe movimientos desde el cliente), concurrencia (dos movimientos a la vez),
  operadores y aportantes fuera de la sede o facultad, regresión completa.
- **Accesibilidad y usabilidad:** montos con formato de quetzales y lectura clara para
  lectores de pantalla; confirmación antes de registrar una salida; errores que dicen qué hacer.

### Encuestas (RF-ENC-01 a 08)

- **Estado:** Aprobada (2026-11-06), versión 2.3 · **Prioridad:** Media · **Origen:** responsable, 06/11/2026
- **Propuesta:** reutilizar el envío, la entrega y el Alcance de los avisos; respuestas
  anónimas separadas de la participación. Análisis en el documento 14, sección 5.
- **Criterios de aceptación:**
  - [ ] RF-ENC-01 · Tipos de pregunta: opción única, múltiple, escala y texto corto
  - [ ] RF-ENC-02 · Mismos destinatarios que un aviso
  - [ ] RF-ENC-03 · Una respuesta por persona, hasta el cierre
  - [ ] RF-ENC-04 · Anónimas de verdad
  - [ ] RF-ENC-05 · Resultados sumados
  - [ ] RF-ENC-06 · Quién respondió y quién no
  - [ ] RF-ENC-07 · Recordatorio
  - [ ] RF-ENC-08 · Exportar a CSV
  - [x] Decisión 10: crean y ven resultados quienes pueden emitir avisos (2026-11-06)
- **Alineación con la 2.0 (14/11/2026):** no cambia lo aprobado; hereda lo hecho. Los
  destinatarios se resuelven igual que un aviso (sede de trabajo, facultad, grupos con su
  facultad, personas); la crea quien puede emitir **en esa sede**; la encuesta lleva `sedeId`
  y su participación también; el catedrático ve las de su sede de trabajo con lo pendiente en
  las otras, y la notificación dice la sede si está en varias (2.0.8 y 2.0.10). Los resultados
  se pueden ver por facultad (RF-FAC-05).
- **Pruebas:** reglas (una respuesta por persona; en anónimas, ninguna regla ni consulta une
  respuesta y persona), dominio de resultados, regresión completa.
- **Accesibilidad y usabilidad:** preguntas navegables con el tabulador; progreso visible;
  guardar antes de enviar.

### 2.4 · Repositorio de archivos: administración (RF-REP-01 a 04 y 07)

- **Estado:** Aprobada (2026-09-23), sin empezar; versión 2.4 por el orden aprobado el 06/11 · **Prioridad:** Media · **Origen:** responsable, 23/09/2026: carpetas, archivos con límite de tamaño y acceso por grupos, «validar si esto es posible en firebase … y que no dispare costos»
- **Costo (comprobado el 23/09):** cabe en la cuota gratuita de Storage en `us-central1`
  (5 GB guardados, 100 GB de descarga al mes). Hoy los adjuntos ocupan 1,5 MB.
- **Propuesta:** `sedes/{s}/carpetas/{c}` y sus `archivos/{a}`; el archivo en
  `repositorio/{sede}/{carpeta}/{archivo}`. Detalle en el documento 12, sección 7, y en el ADR-010.
- **Criterios de aceptación:**
  - [ ] RF-REP-01 · Coordinación y administración crean, renombran y borran carpetas, hasta dos niveles
  - [ ] RF-REP-02 · Suben PDF, Word, Excel, PowerPoint, imágenes y texto de hasta 25 MB
  - [ ] RF-REP-03 · El servidor rechaza la subida que pasaría el cupo de la sede (2 GB), con un mensaje claro
  - [ ] RF-REP-04 · Dan y quitan acceso a una carpeta por grupos
  - [ ] RF-REP-07 · Ejecutables y comprimidos se rechazan
  - [ ] La coordinación ve el cupo usado
- **Alineación con la 2.0 (14/11/2026):** las carpetas ya estaban pensadas por sede; ahora
  el acceso por **grupos** respeta solo la facultad (un grupo de una facultad solo tiene a quien
  la tiene, 2.0.7). Decidido el 23/11/2026 (documento 14, sección 8):
  - **Cupo total de 4 GB** (dentro de la cuota gratuita) que el superadministrador reparte
    entre sedes; se puede **ampliar**, con una alerta clara del costo extra antes de
    confirmarlo (RF-REP-03).
  - Una carpeta se puede abrir a **toda una facultad**, además de por grupos (RF-REP-04).
- **Pruebas:** reglas (un catedrático no sube ni lista carpetas), dominio (cupo, tipos,
  acceso), regresión completa.
- **Accesibilidad y usabilidad:** subir con progreso visible y opción de cancelar; errores
  que digan qué pasó y qué hacer.
- **Documentos tocados:** 01, 02, 05, 09, 10, ADR-010, manual de coordinación.

### 2.5 · Repositorio de archivos: catedrático (RF-REP-05 y 06, REP-AV)

- **Estado:** Aprobada (2026-09-23), sin empezar · **Prioridad:** Media · **Origen:** responsable, 23/09/2026: «luego se agregará al catedrático esta opción … para que descargue los archivos si tiene acceso»
- **Propuesta:** una sección **Archivos** con solo sus carpetas. La descarga la entrega una
  función con un enlace firmado de 10 minutos, después de comprobar el acceso; el mismo
  mecanismo cierra DT-04 para los adjuntos de los avisos.
- **Criterios de aceptación:**
  - [ ] RF-REP-05 · El catedrático ve solo las carpetas de sus grupos
  - [ ] RF-REP-06 · La descarga usa un enlace que caduca y queda en la bitácora
  - [ ] Quitarle el acceso a un grupo surte efecto de inmediato
  - [ ] DT-04 · Un catedrático no puede descargar un adjunto que no le corresponde, aunque conozca la ruta
  - [ ] REP-AV (opcional, Propuesta) · Aviso automático de archivo nuevo en una carpeta
- **Alineación con la 2.0 (14/11/2026):** el catedrático ve las carpetas de **su sede de
  trabajo**, con aviso de lo nuevo en las otras (como la bandeja, 2.0.8); quien pierde el grupo
  o la facultad pierde el acceso de inmediato.
- **Pruebas:** reglas y función de enlace; de punta a punta en QA: subir un PDF, verlo
  como catedrático del grupo y **no** verlo como catedrático de otro grupo.
- **Accesibilidad y usabilidad:** nombres de archivo legibles por lectores de pantalla,
  tamaño y tipo visibles antes de descargar.
- **Documentos tocados:** 05, 07 (DT-04), 09, 10, manual del catedrático.

### 2.0-f · Las reglas exigen la sede

- **Estado:** En dev: 2.0.12 (ampliar, PR #251), 2.0.14 (contraer, PR #253) y 2.0.15 (las funciones del servidor) · **Prioridad:** Alta · **Origen:** ADR-009, plan de implementación (paso «contraer»)
- **Problema:** hoy la separación por sede la cumplen la aplicación y el servidor, pero las
  reglas de Firestore todavía dejan leer a quien coordina lo de cualquier sede. Para que las
  reglas lo exijan, cada consulta tiene que pedir la sede, y lo viejo que no la tiene dejaría
  de verse.
- **Decisiones pendientes** (ADR-009, «2.0-f: lo que falta decidir»; documento 14, sección 8):
  - [x] F1 · Bitácora anterior a la 2.0: se le pone `sedeId: 'bdm'`, con constancia en la propia bitácora (decidido el 23/11/2026)
  - [x] F2 · Entregas y respuestas anteriores a la 2.0.8/2.0.9: toman la sede de su aviso (23/11/2026)
  - [x] F3 · Lista de sedes en cada perfil (`sedesIds`) y en el token (23/11/2026)
- **Criterios de aceptación:**
  - [x] 2.0.12 · La aplicación pide a Firestore todo filtrado por sede; todo asiento lleva sede (con prueba que lee el código); perfiles con `sedesIds`/`sedesCoordina`
  - [x] 2.0.12 · Migración F1 a F3 en desarrollo: 1399 de 1399, segunda corrida sin cambios
  - [x] 2.0.14 · Las reglas exigen la sede, con pruebas cruzadas contra el emulador (60 → 65): nadie lee nada de otra sede, y manda el rol en la sede del documento
  - [ ] Lo viejo se sigue viendo donde corresponde (probado por el responsable)
  - [ ] Migración en QA y producción antes de desplegar (PROM-2.0)

### SED-DES · Al desactivar una sede con personas, decir cuántas quedarían sin sede activa

- **Estado:** En dev (2.0.11, PR #250) · **Prioridad:** Media · **Origen:** revisión del 08/11/2026 · aprobada por el responsable el 23/11/2026
- **Problema:** desactivar una sede no saca a nadie de ella; quien solo está en esa sede queda
  con su única sede inactiva sin que nadie lo sepa.
- **Propuesta:** al desactivarla, el servidor calcula qué cuentas activas se quedarían sin
  ninguna sede activa y lo impide, diciendo cuántas, quiénes y qué hacer, igual que al retirar
  una facultad (2.0.6).
- **Criterios de aceptación:**
  - [x] Solo cuentan las cuentas activas cuya única sede activa es esa (también un perfil de antes de la 2.0 en `bdm`)
  - [x] El mensaje dice cuántas, quiénes (hasta tres) y qué hacer
  - [x] En Catálogos el mensaje se queda 10 segundos y se puede cerrar
  - [ ] Probado por el responsable en desarrollo (caso F-16 del documento 09)

### PROM-2.0 · Pasar la 2.0 a QA y a producción

- **Estado:** Aprobada, espera la indicación del responsable (la dará después de probar la 2.0.10 en desarrollo) · **Prioridad:** Alta · **Origen:** responsable, 14/11/2026
- **Pasos:**
  - [ ] PR `develop → qa` (lo fusiona el equipo con los checks en verde)
  - [ ] Respaldo del día de QA comprobado
  - [ ] `migrar-sedes.py` en QA: primero el plan, luego `--aplicar`, y una segunda corrida sin cambios (incluye el catálogo único de facultades)
  - [ ] Designar al superadministrador en QA (lo hace el responsable)
  - [ ] Prueba del responsable en QA con el guion del documento 09 (F-1 a F-15)
  - [ ] PR `qa → main`: lo fusiona y aprueba el responsable; antes, lo mismo en producción

### RF-FAC-06 · Coordinación propia de una facultad

- **Estado:** En desarrollo (2.0.17) · **Prioridad:** Alta · **Origen:** decisión 11 del responsable (documento 14, sección 8)
- **Problema:** hoy la coordinación es de la sede entera. Una facultad con su propio
  coordinador (por ejemplo, Psicología en Boca del Monte) no tiene cómo manejar solo lo suyo.
- **Propuesta:** un rol de coordinación **por facultad dentro de la sede**: ve y maneja la gente,
  los grupos, los avisos y, en la 2.1, la caja de su facultad; no lo de las otras. Se diseña
  junto con la 2.0-f, porque las reglas tienen que conocerlo. Va antes de la caja chica, que
  lo usa (decisión 12).
- **Decisiones del responsable (29 y 30/12/2026):**
  1. Hace lo mismo que la coordinación de la sede, solo con su facultad: su gente, sus grupos,
     avisos a su facultad, Entregas y Respuestas.
  2. Una persona puede coordinar una facultad y ser catedrática de otra en la misma sede.
  3. De la bitácora ve solo lo de su gente y sus grupos: cada asiento tiene que llevar sus
     facultades (una lista: una persona puede estar en dos). Lo anterior no la lleva.
  4. La nombran la coordinación de la sede o el superadministrador, en Usuarios.
  5. (30/12/2026) «Manejar a su gente»: invita catedráticos a su facultad y agrega o quita a
     personas de ella. No cambia roles de sede ni toca cuentas.
- **Criterios de aceptación:**
  - [x] Se asigna en Usuarios, por sede y facultad, por la coordinación de la sede o el superadministrador
  - [x] Ve y envía solo a la gente de su facultad; sus grupos solo de su facultad
  - [x] No ve ni cambia nada de otra facultad ni de otra sede (pruebas cruzadas)
  - [x] El servidor y las reglas lo exigen, no solo la aplicación (103 pruebas contra el emulador)
  - [ ] Probado por el responsable en desarrollo (F-23 a F-27 del documento 09)

### ALC-1 · Alcance muestra a quién no le aparecen los avisos

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** lo que queda de DT-31 (documento 07)
- **Problema:** el acuse ya registra si el aparato **mostró** el aviso, pero ninguna pantalla
  lista a quién le llegan los avisos sin que los vea.
- **Propuesta:** en Alcance, una lista plegable de personas cuyos aparatos no mostraron los
  últimos avisos, para saber a quién llamar.
- **Criterios de aceptación:**
  - [ ] La lista sale de los acuses, sin lecturas extra por cada persona
  - [ ] Distingue «no lo mostró» de «no sabe acusar» (versión vieja)

### RF-CNF-09 · Recordatorio automático a quien no confirma

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** documentos 08 y 12
- **Propuesta:** volver a avisar, una sola vez y tras un plazo configurable, a quien no
  confirmó un aviso que pedía confirmación.

### DT-03 · Redundancia por correo para los avisos urgentes

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** documento 08 (cartera, prioridad 1)
- **Propuesta:** enviar también por correo los avisos urgentes. Depende de DT-14 para que el
  correo no caiga en No deseado.

### RF-ADM-04 · Tablero de métricas para la coordinación

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 08

### RF-BIT-06 · Exportar la bitácora a CSV

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 08

### RF-AUT-10 · Verificación en dos pasos para la coordinación

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 08

### RF-BIT-10 · Encadenamiento criptográfico de la bitácora

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 08

### DT-30 · Chrome puede marcar los avisos como «posible spam»

- **Estado:** Propuesta · **Prioridad:** Media · **Origen:** documento 07

### DT-15 · Reparación temporal de la fuente de iconos

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 07

### DT-16 · `Entorno.configuracionCompleta` no se usa

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documento 07

### DT-01 · Distribuir el APK de Android por descarga directa

- **Estado:** Propuesta · **Prioridad:** Baja · **Origen:** documentos 07 y 08
- **Nota:** distribuirlo por Play Store (TWA) no es una salida segura sin comprobarlo antes.

### OPS-1 · Personas sin un canal confiable en producción

- **Estado:** Aprobada · **Prioridad:** Alta · **Origen:** documento 07 (DT-31)
- **Problema:** 8 personas dependen de un canal débil antes de que falle nada: 3 sin ningún
  aparato registrado, 4 con la aplicación sin instalar en el celular y 1 solo en una
  computadora. **No es código**: hay que contactarlas.
- **Criterios de aceptación:**
  - [ ] La lista actual sale de Alcance en producción
  - [ ] Cada persona contactada, con la guía de instalación del manual
  - [ ] Se vuelve a medir y se anota el resultado aquí

### OPS-2 · Aparatos que impiden exigir App Check

- **Estado:** Aprobada · **Prioridad:** Media · **Origen:** S-4
- **Problema:** al 10/10 había 4 de 28 aparatos de producción con versiones anteriores a 1.6.9:
  uno en Android que debe actualizar, un iPhone del responsable con un registro viejo y dos
  registros de computadora que la sonda debía retirar hacia el 26–27/10.
- **Criterios de aceptación:**
  - [ ] Comprobar en Alcance de producción qué aparatos quedan en versiones anteriores a 1.6.9
  - [ ] Cada uno actualizado o retirado
  - [ ] Con cero, S-4 pasa de Bloqueada a Aprobada

### OPS-3 · Medir la carga inicial en un iPhone real (S-7)

- **Estado:** Aprobada · **Prioridad:** Baja · **Origen:** documento 12, «Medición de la carga inicial»
- **Lo hace el responsable:** abrir SIAN instalada dos veces seguidas, con buena señal y con
  datos móviles, y comparar con lo que tardaba antes de la 1.6.11.
- **Criterios de aceptación:**
  - [ ] Resultado anotado en el documento 12

### OPS-4 · Estado del despliegue escalonado y de la estabilización

- **Estado:** Aprobada · **Prioridad:** Media · **Origen:** documento 08, iteraciones 3.2 y 3.3
- **Problema:** el documento 08 planifica el despliegue por etapas (coordinación, una
  facultad, toda la institución), la estabilización del primer mes y un criterio de salida
  (un mes con más de 95 % de entrega y sin incidencias graves), pero no registra en qué punto
  está cada uno.
- **Criterios de aceptación:**
  - [ ] El responsable indica qué etapa se alcanzó
  - [ ] La tasa de entrega del último mes se mide con los acuses y se anota
  - [ ] El documento 08 marca cada iteración como hecha o en curso

### DOC-07 · Estados viejos en el resumen del documento 07

- **Estado:** En producción (1.6.20, 2026-11-14, PR #222) · **Prioridad:** Baja · **Origen:** revisión del 2026-11-06
- **Problema:** el resumen decía «Pagada (en desarrollo y QA)» para DT-07, DT-21 y DT-23, que
  están en producción desde la 1.5.11 (2026-09-14).
- **Criterios de aceptación:**
  - [x] El resumen dice «en producción desde 1.5.11»

### DOC-CAT · El guion de la cátedra dice 12 pasos y son 15

- **Estado:** Aprobada · **Prioridad:** Baja · **Origen:** demostración del 2026-10-17
- **Problema:** el documento `SIAN-Git-CICD-GitHub-Actions.docx` (fuera del repositorio)
  dice que el job de despliegue tiene 12 pasos; tiene 15 propios.
- **Criterios de aceptación:**
  - [ ] El guion dice «los pasos del despliegue» o el número correcto

### DOC-14 · Análisis de facultades, catálogos, caja chica y encuestas

- **Estado:** En producción (1.6.20, 2026-11-14); la alineación del 14/11 (sección 8), en dev · **Prioridad:** Alta · **Origen:** responsable, 06/11/2026
- **Criterios de aceptación:**
  - [x] Documento 14 con lo pedido, modelo, riesgos, decisiones y orden recomendado
  - [x] Requisitos propuestos en el documento 01, sección 3.10
  - [x] Una fila por requisito en esta cartera
  - [x] Seis de las diez decisiones resueltas (2026-11-06, PR #224)
  - [x] Orden aprobado y las cuatro decisiones restantes resueltas (2026-11-06)
  - [x] Alineado con la 2.0 tal como quedó (sección 8, 2026-11-14)
  - [x] Decisiones 11 a 17 de la sección 8, tomadas por el responsable el 23/11/2026

### DT-14 · Los correos de la cuenta caen en No deseado (C-4)

- **Estado:** Bloqueada · **Prioridad:** Media · **Origen:** documento 07
- **Bloqueo:** depende de Sistemas de la UMG (un buzón propio y los registros SPF/DKIM del
  dominio). No hay nada que hacer en el código.

### RES · Canal de respaldo por SMS o WhatsApp

- **Estado:** Bloqueada · **Prioridad:** Media · **Origen:** documento 12, sección 8
- **Bloqueo:** aplazado por decisión del responsable. Es lo único que cubre a quien no abre
  la aplicación; se retoma cuando se decida.

### DT-02 · Sonido y vibración propios en iPhone

- **Estado:** Bloqueada · **Prioridad:** Baja · **Origen:** documento 07
- **Bloqueo:** exige una aplicación nativa y la cuenta de desarrollador de Apple (99 USD al
  año).

---

## Ya liberado

Lo terminado no se repite aquí. El detalle de cada versión está en el documento 08, y el de
cada deuda pagada, en el 07. En resumen:

| Versión | En producción | Qué cerró |
|---|---|---|
| 1.5.11 | 2026-09-14 | Web Push directo con llaves VAPID propias, responder a un aviso (DT-27), acuse de lo mostrado (DT-31), manual dentro de la aplicación (DT-28) |
| 1.5.13 | 2026-09-24 | Node.js 22 (DT-32 / S-1), respaldos diarios de Firestore (S-2), presupuestos (S-3) |
| 1.6.0 a 1.6.17 | 2026-09-28 | C-6, U-1 a U-7, App Check en observación (S-4), fallos del aparato (S-5 / DT-34), carga inicial (S-7), dependencias mensuales y rotación de VAPID (S-8, S-9), mensajes de 1000 caracteres, plantillas (RF-MSG-14), respuestas en «Sin leer» |
| 1.6.18 | 2026-10-15 | Mantenimiento de octubre y resumen de la sonda |
| 1.6.19 | 2026-11-03 | Mantenimiento de noviembre (MNT-11), demostraciones de CI/CD (DEM-1) y esta cartera (DOC-13) |
| 1.6.20 | 2026-11-14 | En iPhone, tocar la notificación de una respuesta lleva a ella (DT-35); análisis de facultades, caja chica y encuestas (DOC-14) |
