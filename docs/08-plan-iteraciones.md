# 08 — Plan de iteraciones

**Versión:** 1.0 · 2 de agosto de 2026

---

## Panorama

```mermaid
flowchart LR
    F0["Fase 0<br/>Requerimientos y diseño"] --> F1["Fase 1<br/>Prototipo funcional"]
    F1 --> V1{"¿El alcance<br/>es correcto?"}
    V1 -->|No| F1
    V1 -->|Sí| F2["Fase 2<br/>Pruebas de calidad"]
    F2 --> V2{"¿Pasa la validación<br/>con usuarios reales?"}
    V2 -->|No| F2
    V2 -->|Sí| F3["Fase 3<br/>Producción"]
    F3 --> F4["Fase 4<br/>Evolución continua"]
    F4 -.->|"nuevos requisitos"| F1

    style F0 fill:#e2efda,stroke:#375623
    style F1 fill:#deebf7,stroke:#1f4e79
    style F2 fill:#fff2cc,stroke:#bf8f00
    style F3 fill:#fbe5e5,stroke:#a62828
```

---

## Fase 0 — Requerimientos y diseño

**Estado: completada con la entrega de este repositorio.**

| Entregable | Documento |
|------------|-----------|
| Levantamiento de requerimientos | `docs/01` |
| Arquitectura, patrones y ambientes | `docs/02` |
| Diagrama de flujo | `docs/03` |
| Diagramas de secuencia | `docs/04` |
| Modelo de datos y reglas de seguridad | `docs/05` |
| Guía de despliegue | `docs/06` |
| Registro de deuda técnica | `docs/07` |
| Plan de iteraciones | `docs/08` |

**Criterio de salida:** el solicitante aprueba el documento 01 como línea base.

---

## Fase 1 — Prototipo funcional

**Objetivo:** validar que el alcance es el correcto, con software que funcione de verdad, no
con maquetas.

Se ejecuta en el ambiente `dev`. El alcance corresponde a lo que seleccionaste: núcleo
completo, confirmación y bitácora, programación y recurrencia, y adjuntos de voz e imagen.

### Iteración 1.1 — Cimientos

| Entregable | Requisitos |
|------------|-----------|
| Repositorio con la estructura definida y la integración continua funcionando | documento 02, sección 8 |
| Proyecto `sian-umg-bdm-dev` creado, Blaze activo, alerta de presupuesto configurada | documento 06, etapa C |
| Emuladores corriendo en local con datos sembrados | documento 06, etapa D |
| Capa de dominio en TypeScript: entidades, máquinas de estado y estrategias de recurrencia, con pruebas unitarias | RF-PRG-05..09 |
| Reglas de seguridad con sus pruebas automatizadas | RNF-08 |

**Criterio de salida:** `flutter analyze` y las pruebas pasan en verde en la integración
continua, y las reglas de seguridad rechazan correctamente todos los accesos indebidos.

> Esta iteración no produce nada visible para el usuario, y aun así es la que determina si el
> resto del proyecto será mantenible. Es también la lección más valiosa para tus estudiantes:
> lo que se ve al final depende de lo que no se ve al principio.

### Iteración 1.2 — Autenticación y usuarios

| Entregable | Requisitos |
|------------|-----------|
| Inicio de sesión con Google y con correo/contraseña | RF-AUT-01, 02, 05, 06 |
| Lista blanca institucional y asignación de rol por custom claims | RF-AUT-03, 04 |
| Registro de dispositivo, permiso de notificaciones y notificación de prueba | RF-USR-09 |
| Instructivo de instalación de PWA con detección de iOS | RES-05, R-02 |
| Administración de usuarios, grupos e invitaciones | RF-USR-01..07 |

**Criterio de salida:** cuatro usuarios con roles distintos entran, ven exactamente lo que su
rol permite, y un correo no autorizado es rechazado y queda registrado.

### Iteración 1.3 — Mensajes y entrega inmediata

| Entregable | Requisitos |
|------------|-----------|
| Composición con texto, clasificación y validaciones | RF-MSG-01, 02, 06, 13 |
| Grabación de nota de voz y adjunto de imagen | RF-MSG-03, 04, 05, 07, 08 |
| Envío inmediato con procesamiento por lotes y reintentos | RF-PRG-01, RF-ENT-01..06, 10, 11, 14 |
| Recepción, detalle con reproductor de voz e imagen, e historial | RF-ENT-07, 08, 09, 12 |
| Bitácora escribiendo todos los eventos de este flujo | RF-BIT-01, 02 |

**Criterio de salida:** una alerta urgente con voz e imagen llega a un teléfono Android real y
a un iPhone real, con la aplicación cerrada, en menos de 30 segundos.

### Iteración 1.4 — Programación, recurrencia y confirmación

| Entregable | Requisitos |
|------------|-----------|
| Programación a fecha y hora con manejo correcto de zona horaria | RF-PRG-02, 03, 04 |
| Recurrencia con vista previa de las próximas 10 ocurrencias | RF-PRG-05..09 |
| Despachador con transacción de bloqueo e idempotencia | RF-PRG-12, 13, 14 |
| Job de Cloud Scheduler creado y verificado | RES-04 |
| Suspender, reanudar y cancelar programaciones | RF-PRG-10, 11 |
| Confirmación de lectura con sus tres estados | RF-CNF-01..07 |
| Vista de trazabilidad por mensaje y consulta de bitácora | RF-BIT-05, 07, 08 |

**Criterio de salida:** todos los criterios de la lista de verificación de demostración
(documento 06, etapa E.6) se cumplen, **incluida la prueba de resistencia en iOS**.

### Puerta de decisión al final de la fase 1

Sesión de revisión con el coordinador académico, con el sistema funcionando en vivo. Tres
resultados posibles:

| Resultado | Acción |
|-----------|--------|
| El alcance es correcto | Avanzar a la fase 2 |
| El alcance requiere ajustes menores | Iteración 1.5 correctiva, luego fase 2 |
| El alcance está mal planteado | Volver al documento 01, versión 2, y replanificar |

**Si la prueba de resistencia en iOS falló**, esta puerta no se cruza hasta implementar la
redundancia por correo (DT-03). No se lleva a usuarios reales un canal de alertas que puede
callar sin avisar.

---

## Fase 2 — Pruebas de calidad

**Objetivo:** verificar que el sistema aguanta el uso real, con gente real, en el ambiente
`sian-umg-bdm-qa`.

### Iteración 2.1 — Habilitar el ambiente QA

- Crear `sian-umg-bdm-qa` con Blaze y alerta de presupuesto.
- Configurar el despliegue automático desde `develop`.
- Cargar la lista blanca con los correos de los participantes de la prueba.
- Aplicar el branding institucional que proporciones.

### Iteración 2.2 — Pruebas contigo

Recorrido completo de los 12 casos de uso del documento 01, sección 8, verificando cada
criterio de aceptación. Todo hallazgo se registra como incidencia en GitHub, clasificada
como defecto, mejora o requisito nuevo.

### Iteración 2.3 — Pruebas con catedráticos voluntarios

Entre 8 y 15 participantes, mezclando Android e iOS, durante **dos semanas mínimo**.

| Métrica | Meta |
|---------|------|
| Instalación exitosa de la PWA sin ayuda presencial | ≥ 80% |
| Tasa de entrega de notificaciones | ≥ 95% |
| Tiempo hasta la primera confirmación en una alerta urgente | ≤ 5 minutos |
| Tasa de confirmación a las 24 horas | ≥ 90% |
| Notificaciones perdidas en iOS durante las dos semanas | 0 |
| Primer aviso enviado por un emisor sin capacitación | ≤ 3 minutos (RNF-12) |

### Iteración 2.4 — Simulacro real

Ejercicio coordinado con la institución: alerta urgente de simulacro con voz e imagen,
enviada a todos los participantes sin aviso previo, midiendo tiempo de entrega y de
confirmación de principio a fin.

**Es la prueba definitiva.** Si el sistema no rinde aquí, no está listo para producción, por
muy bien que se vea en las demás pruebas.

### Criterio de salida de la fase 2

- [ ] Todas las metas de la iteración 2.3 alcanzadas
- [ ] Simulacro ejecutado sin fallos de entrega
- [ ] Cero defectos de severidad alta abiertos
- [ ] Cobertura de pruebas ≥ 70% en dominio y aplicación (RNF-15)
- [ ] Documento de deuda técnica actualizado
- [ ] Auditoría de accesibilidad WCAG 2.1 AA aprobada (RNF-13)
- [ ] El coordinador académico firma la aceptación

---

## Fase 3 — Producción

### Iteración 3.1 — Habilitar producción

*Ejecutada el 26 de agosto de 2026.*

- [x] Crear `sian-umg-bdm` con Blaze y alerta de presupuesto. *(24-08-2026; documento 11.)*
- [x] Proteger `main` y exigir aprobación manual en el ambiente `produccion` de GitHub.
- [x] Reglas de seguridad, índices, Storage y las 19 Functions desplegadas.
- [x] CORS del bucket aplicado. No lo hace `firebase deploy` (documento 11, sección 4).
- [x] Sembrar la primera invitación: `eua031989@gmail.com` como COORDINADOR.
- [x] Manuales publicados, con la dirección del sitio resuelta en tiempo de ejecución.
- [ ] Cargar la lista blanca institucional definitiva. *La hace coordinación desde la
      aplicación, por carga masiva.*
- [x] Pagar la deuda **DT-07** (sin observabilidad ni alertas) antes de abrir a todos:
      nadie debe operar producción a ciegas. *Alertas puestas el 26-08-2026; queda el
      indicador de tasa de entrega, que es comodidad y no ceguera.*
- [ ] Pagar la deuda **DT-14** (los correos de recuperación caen en No deseado) antes de
      que la gente empiece a olvidar contraseñas de verdad.

> La deuda que queda abierta, DT-14, no bloquea el arranque con coordinación, que es la
> semana 1 del despliegue escalonado. Sí bloquea la semana 3: el día que se abra a toda la
> institución, alguien va a olvidar su contraseña y el correo de recuperación va a caer en
> No deseado.

### Pendientes para la próxima iteración en desarrollo

*Anotados el 29 de agosto de 2026, después de una semana de puesta en producción con
siete defectos de notificación encontrados a mano.*

**Todo esto se trabaja en `develop` y se promueve por el flujo normal.** Nada se toca
directamente en producción: la semana pasada mostró lo que cuesta.

> **Estado al 29 de agosto de 2026: solo documentado.** Ninguno de estos puntos está
> empezado. No hay código escrito, ni ramas abiertas, ni nada desplegado en ningún
> ambiente. Producción quedó estable y así se deja.
>
> Lo que hay aquí es el análisis hecho mientras estaba fresco —qué falla, por qué, qué se
> descartó y con qué argumento—, para que retomarlo la semana entrante no obligue a
> reconstruirlo. **La decisión de arrancar cada punto es del usuario**, uno por uno o en
> bloque; hasta entonces esto es una lista, no un compromiso.
>
> Cuando se retome: leer primero la ficha completa en el documento 07, porque varias
> traen una advertencia sobre el camino que **no** hay que tomar —el push invisible que no
> existe, el tema oscuro que no se enciende sin verificar contraste, la limpieza de
> dispositivos que borra de más—, y esas advertencias son la parte cara del análisis.

### Correcciones — primero, y se liberan antes de tocar nada más

> **Liberadas en producción el 10 de septiembre de 2026** (C-1, C-2 y C-3), tras probarse en
> desarrollo y en QA. C-4 sigue bloqueada esperando a Sistemas de la UMG. Con eso se cumplió
> la regla: las mejoras empiezan después, y empezaron el 11.

Algo falla hoy. Se arranca por aquí, se prueba en desarrollo, se promueve y **se libera**.
Hasta que las cuatro estén en producción no se empieza con las mejoras.

| # | Corrección | Estado |
|:---:|---|---|
| C-1 | **DT-26** · el contador se queda encendido en Android | **Corregida el 09/09.** Una notificación solo se cerraba al tocarla; quien abría desde el icono las dejaba puestas, y el lanzador de Android las cuenta. Ahora la aplicación manda al worker cuáles siguen sin leer y el worker retira las demás. **DT-17 pagada con ella**: 14 pruebas donde no había ninguna |
| C-2 | **DT-23 → DT-22** · el canal se pierde solo | **Corregida el 09/09 y completada el 12/09.** Sonda en seco —ahora **diaria**— que valida los tokens sin entregar nada, y apartado en la pantalla de coordinación con quién no recibiría un aviso ahora mismo. El 12/09 se cerró la mitad que faltaba: el worker se vuelve a suscribir solo y reporta la suscripción, y el sistema lo despierta cada doce horas en Android instalado |
| C-3 | **DT-18** · dispositivos arrastrados | **Corregida el 09/09.** La misma sonda retira lo que lleva más de sesenta días sin actividad, con el motivo anotado en la bitácora |
| C-5 | ~~**DT-31** · «entregado» no es «se mostró»~~ | **Hecha el 11/09, en desarrollo y QA.** Acuse de recibo desde el service worker, prioridad alta en todo aviso, un reintento medido y autodiagnóstico en la aplicación. Es lo único que convierte «supuestamente le llegó» en un dato |
| C-4 | **DT-14** · correos de recuperación | **Bloqueada, y no por programación.** Exige un buzón institucional y entradas SPF/DKIM en el DNS de la UMG. Lo que sí se hizo: el aviso en pantalla ahora dice que revise la carpeta de no deseado, que es donde caen |

> **DT-17 — pruebas del service worker — no es una corrección con vida propia: es la
> condición para liberar C-1.** De los siete defectos de notificación, los siete vivían en
> ese archivo y ninguno lo encontró una prueba. El contador ya falló una vez y volvió; sin
> pruebas, la tercera es cuestión de tiempo. Viaja con C-1 y se prueba con ella.

> **C-5 se antepone a las mejoras que quedan.** El 11 de septiembre un aviso salió a 23
> personas: 5 fallaron y varias de las 18 «entregadas» nunca vieron la notificación y se
> enteraron por WhatsApp. Mientras no se mida el último tramo —del servicio de push al
> aparato—, cada envío se evalúa con un dato que puede no ser cierto. La ficha DT-31 trae
> el diagnóstico completo del caso, con nombres y aparatos.
>
> **Y hay una parte que no es código y recupera más entregas que ninguna otra:** tres
> personas no tienen ningún dispositivo registrado, cuatro tienen la aplicación sin instalar
> en el celular y una solo la tiene en una computadora. Ocho de veinticuatro dependen de un
> canal débil antes de que falle nada.

**Cómo se liberan.** Una por una por el flujo normal —`develop` → `qa` → `main`— y no todas
juntas al final. Cada una que llega a producción es gente que vuelve a recibir avisos, y
juntarlas solo aumenta lo que hay que revisar si algo sale mal. DT-24 ya se liberó así, sola
y de urgencia, y funcionó.

### La versión que se ve en pantalla

Desde el 11 de septiembre de 2026 la aplicación **enseña su versión** y avisa cuando hay una
más reciente publicada. El esquema es `MAYOR.MENOR.PARCHE`:

  · **MAYOR.MENOR es la iteración de este documento.** La **1.5** es la de septiembre de
    2026: correcciones C-1 a C-5 y mejoras M-1 a M-5. Así, «1.5.2» se puede buscar aquí y
    leer qué trae — una versión con la fecha solo diría cuándo salió, que es justo lo que
    ya dice `desplegadoEn` en `version.json`.
  · **PARCHE sube con cada cambio liberado** dentro de la iteración.

El número vive en `app/lib/core/version.dart`, que es su única fuente: `pubspec.yaml` tiene
que decir lo mismo —hay una prueba que falla si se separan— y el sellado del despliegue lo
copia a `version.json`, que es contra lo que la aplicación se compara.

**Al subir la versión:** cambiar el número en esos dos sitios, anotar aquí qué trae —el
detalle técnico— y escribir su sección en **las notas de la versión**
(`app/web/manuales/notas/index.html`), que es lo que leen catedráticos y coordinación. Una
prueba falla si la versión de la aplicación no tiene su sección allí.

**Dónde está cada versión (16/09/2026):** producción y QA en **1.5.11** —liberada el 13/09 a
las 23:48—; desarrollo en **1.5.12**.

| Versión | Qué trae |
|---|---|
| 1.5.0 | Iteración de septiembre: correcciones C-1 a C-5 y mejoras M-1 a M-5 |
| 1.5.1 | La versión se ve también en el menú lateral del panel y en el menú de la cuenta. En 1.5.0 solo estaba en el cajón de pantalla estrecha y al final de la bandeja: en una computadora no aparecía por ningún lado |
| 1.5.2 | No se acusa a un aparato que no sabía acusar. El acuse viaja con la aplicación, así que un teléfono sin actualizar no puede contestar: de esos no se afirma nada, ni se les insiste. Y la tarjeta del catedrático se calla en cuanto el aparato demuestra que sí muestra notificaciones |
| 1.5.3 | Que llegue un acuse deja constancia de que esa persona puede acusar. Hacía falta porque el service worker se renueva en cada arranque mientras la aplicación espera a que alguien recargue: hay aparatos que acusan con la versión sin reportar |
| 1.5.4 | El aviso de versión nueva se comprueba también al volver a la aplicación. En una PWA de iPhone, «abrirla» restaura la página sin recargarla: se podía estar usándola a diario con el paquete de la semana anterior |
| 1.5.5 | El canal se repara solo donde se puede: el worker se vuelve a suscribir y reporta la suscripción, el sistema lo despierta cada doce horas en Android instalado, la sonda pasa a diaria y el retiro de un registro muerto deja asiento en bitácora |
| 1.5.6 | **Web Push directo con llaves propias.** El aparato se suscribe con nuestra llave VAPID y el servidor le envía sin pasar por el token de FCM, así que el service worker puede renovar el canal él solo. Conviven las dos vías: cada aparato usa la suya |
| 1.5.7 | **El worker se busca, no se espera.** `navigator.serviceWorker.ready` no resuelve nunca en esta aplicación —el worker de Flutter se da de baja solo y el nuestro vive en otro alcance—, y esperarlo dejó el registro del dispositivo colgado sin un solo error: ningún aparato volvió a registrarse, ni por la vía nueva ni por FCM. Ahora el registro se busca por su guion, con plazo, y si no aparece se sigue por FCM |
| 1.5.8 | **La suscripción propia llegaba y se tiraba.** El trigger de registro enumeraba los campos a mano y no leía `webPush`: un aparato suscrito con nuestra llave no pide token de FCM, así que llegaba vacío por las dos vías y el registro se rechazaba con un 400 —en el iPhone, «Activa las notificaciones» que no se iba nunca—. `versionApp` se perdía igual desde 1.5.2. Ahora la traducción vive en el dominio, en un solo sitio y probada |
| 1.5.9 | **La insignia de las notificaciones es una silueta.** Android pinta el icono pequeño usando solo el canal alfa, y los iconos de SIAN son opacos de borde a borde: salía un cuadrado blanco macizo junto al nombre y en la barra de estado. Ahora es una campana blanca sobre transparente |
| 1.5.10 | **Guía de «Permitir uso en segundo plano» en Android.** Con ese ajuste apagado, Chrome retiene las notificaciones esperando a la aplicación instalada y las suelta tarde, de golpe y a nombre de Chrome. Desde la web no se puede cambiar ni consultar: una tarjeta en la bandeja lo explica una vez, y el manual del catedrático trae los pasos y la advertencia de no tocar «Anular suscripción» |
| 1.5.11 | **Alcance dice quién no tiene la última versión.** La lista de canal solo traía a quien tenía problemas para recibir; quien recibía bien con una versión vieja no salía en ningún sitio. Ahora Alcance compara cada aparato de cada destinatario con la versión publicada y lista los atrasados, aparato por aparato. De paso: el servidor elegía «la versión más reciente» ordenando como texto, y con 1.5.10 se quedaba con 1.5.9 |
| 1.5.12 | **Alcance no confunde reinstalar con estar atrasado.** Reinstalar la app deja el registro anterior, y en producción 5 de las 15 personas ya actualizadas salían como atrasadas por registros de agosto de su mismo teléfono. Un aparato atrasado cuenta como reemplazado si la persona tiene otro en la versión publicada, de la misma plataforma y navegador y con actividad más reciente; se indica aparte y no se borra nada |
| 1.5.13 | **Mantenimiento con fecha límite.** Las funciones pasan de Node.js 20 —que Google retira el 30/10/2026— a Node.js 22, con una prueba que avisa 90 días antes del próximo retiro (DT-32). **Respaldos programados de Firestore** en los tres ambientes, que no existían: producción diario (7 días) y semanal (12 semanas). Se verificó que el techo de gasto de 10 USD cubre los tres proyectos |
| 1.6.0 | **Tocar una notificación abre lo que la originó** (corrección C-6, DT-35, RF-ENT-07). Un aviso se abre desplegado y primero en la lista, esté en el filtro que esté; la respuesta a quien envió el aviso abre esa conversación. La respuesta lleva el aviso en un campo propio (`avisoId`), no en `mensajeId`, para no tocar el contador del icono. El worker ya no usa `navigate()` —no controla la ventana—: con la app abierta le avisa por mensaje, y sin ella la abre con el destino en la dirección |
| 1.6.1 | **C-6 en iPhone.** Probada la 1.6.0: en Android llegaba a la respuesta; en iPhone la app se abría en «Sin leer». El worker ahora **guarda** el destino (Cache API) antes de avisar, y la app lo recoge al arrancar, al recibir el mensaje y **al volver al frente**; se borra al leerlo y el mismo destino no se abre dos veces en diez segundos |
| 1.6.2 | **Copiar y enlaces (U-1, U-2).** El texto del aviso y de las respuestas es seleccionable y tiene un botón **Copiar** (todo, solo el título o solo el mensaje). Las direcciones web, los correos y los teléfonos de Guatemala se pueden tocar; ningún otro esquema se vuelve enlace (`javascript:`, `data:`…), la web se abre en otra pestaña sin acceso a SIAN, y fechas, horas o carnés no se confunden con teléfonos |
| 1.6.3 | **Guardar imágenes (U-3).** Botón **Guardar** en la imagen ampliada de un aviso: en Android y en la computadora se descarga como archivo con el nombre del adjunto; en iPhone abre el menú Compartir, que es donde está «Guardar imagen». La imagen se prepara al abrirse, porque Safari solo abre Compartir en el mismo gesto que lo pide. Y la imagen ampliada dice si no se pudo cargar |
| 1.6.4 | **El tabulador recorre los formularios en orden (U-4, RNF-23).** Desde «Título», Tab saltaba al menú lateral: Flutter ordena el foco por renglones de pantalla y el menú comparte renglones con el formulario. El menú y el contenido del panel son ahora grupos de foco separados, lo que vale para todas las secciones (redactar, usuarios, grupos). Prueba que recorre las ocho paradas del formulario y falla sin el arreglo |
| 1.6.5 | **Los manuales siguen el modo claro u oscuro (U-5, RNF-24).** Un solo archivo de estilos (`manuales/estilo.css`) para los tres documentos, que antes copiaban el mismo bloque. Cada color es una variable con su valor oscuro, tomado de la paleta oscura de la app y medido contra AA (la peor combinación, 7.01:1). Manda la apariencia elegida en SIAN —el manual comparte el almacenamiento del mismo dominio—, y con «igual que el dispositivo», el teléfono. Se aplica antes de pintar, sin parpadeo |
| 1.6.6 | **Enviar a personas concretas (U-6, RF-USR-06).** Tercer modo de destinatarios, «Personas concretas», con buscador por nombre o correo (sin distinguir tildes), las elegidas como fichas que se pueden quitar, y la confirmación dice **a quién va, con nombres**. La lista la da una función nueva, `personasDestinatarias`, con el mismo permiso que redactar y **el mismo criterio que el envío** (activo, que reciba avisos, que no sea quien escribe), y solo con nombre y correo: las reglas no se abrieron. El servidor ya resolvía y validaba el modo `INDIVIDUAL`. 26 funciones |
| 1.6.7 | **Mensajes de hasta 1000 caracteres** (antes 500; RF-MSG-06). La notificación lleva un resumen de 240, cortado en una palabra y con «…» (`resumenParaNotificacion`), y la bandeja el texto completo: la carga del push queda por debajo de 1 KB aunque el mensaje tenga 1000 caracteres con tildes |
| 1.6.8 | **Mejoras de Alcance (U-7).** (a) Coordinación **retira un registro** con un botón y confirmación; función `retirarDispositivo` con el permiso `ADMINISTRAR_USUARIOS`, anotada en la bitácora con quién. (b) La **sonda diaria retira sola los registros reemplazados** —misma persona, plataforma y navegador que uno usado después— a los 14 días (`reemplazadosPorOtro`). (c) **«Enviar recordatorio a estas N personas»** abre Mensajes con ellas elegidas y un texto sugerido. (d) Alcance **no vuelve a validar** contra FCM lo validado en los últimos 10 minutos, y la sonda ya **no valida por FCM los aparatos con Web Push** (les mandaba un token vacío). 27 funciones |
| 1.6.9 | **App Check en modo observación (S-4, DT-33).** La aplicación pide un token de App Check con reCAPTCHA Enterprise y lo adjunta a cada llamada; se enciende solo si el ambiente trae la clave de sitio (`SIAN_APP_CHECK`, variable del repositorio `<AMB>_APP_CHECK_KEY`), nunca contra los emuladores, y un fallo al encenderlo no impide arrancar. En las funciones, las 23 llamables comparten `OPCIONES_LLAMABLE` y la decisión de exigirlo es una sola constante, `EXIGIR_APP_CHECK`, hoy `false`: se observa en los registros (`verifications.app`) sin dejar a nadie fuera. Las dos rutas HTTP del service worker (`acuse`, renovación de la suscripción) quedan fuera a propósito. Procedimiento en el documento 11 |
| 1.6.10 | **Los fallos del aparato llegan al servidor (S-5, DT-34).** Función HTTP `reportarFallo`: tipo de una lista cerrada, versión, plataforma e identificador de aparato al azar; el detalle se limpia de correos, números largos, claves y rutas en el aparato y otra vez en el servidor. Un documento por aparato, tipo y día en `fallos_aparato`, con una escritura por minuto como mucho y 500 documentos nuevos al día (`fallos_por_dia`); la sonda diaria borra lo de más de 30 días. Reportan: arranque, registro del aparato, suscripción directa, worker, notificación en primer plano, App Check y errores no atrapados, cada tipo una vez cada 10 minutos por aparato. **Alcance** muestra «N aparatos reportaron fallos en las últimas 24 horas», por tipo, plataforma y versión. 28 funciones |
| 1.6.11 | **Abrir SIAN ya no descarga todo otra vez (S-7).** Medido: cada apertura bajaba 820 KB de código y ~350 KB de escudo y tipografías, porque se servían sin caché y Hosting no contesta 304 a eso. `scripts/huella-paquete.sh` pone la huella del contenido en el nombre del paquete (`main.<huella>.dart.js`, caché de un año, `immutable`) y el despliegue lo corre en los tres ambientes; si Flutter cambia el formato del arranque, falla antes de publicar. El escudo y las tipografías, una semana, con una prueba que exige cambiarles el nombre si cambian. La carga diferida del panel se midió (81 KB, ~10 %) y se descartó. Comprobado con el emulador de Hosting: la segunda apertura ya no pide ni el paquete ni esos archivos |
| 1.6.12 | **Mantenimiento que nadie miraba (S-8, S-9).** (a) Dependabot, configurado desde 1.1, no había abierto ni un pull request. Lo reemplaza `actualizar-dependencias.yml`: el día 1 de cada mes sube menores y parches de funciones, raíz y aplicación en un solo PR contra `develop`, lanza la CI sobre él (`ci.yml` acepta `workflow_dispatch`) y lista las mayores pendientes. Si el repositorio no deja a las acciones abrir PR, abre un issue con el enlace. Dependabot queda solo para las acciones de GitHub. (b) **Procedimiento escrito para rotar las llaves VAPID** (documento 11): cuándo, qué cuesta —cada aparato debe abrir SIAN una vez—, el orden exacto, cómo volver atrás y cuándo destruir la versión vieja. Una prueba vigila las dos cosas. Sin cambios para quien usa SIAN |
| 1.6.13 | **Plantillas de avisos (RF-MSG-14).** **Usar plantilla** en Mensajes abre una lista con buscador: seis **predefinidas** en el código (recordatorio de actualizar, de responder, simulacro, suspensión de clases, reunión, evacuación inmediata) y las **propias**, en `plantillas/`, compartidas entre quienes emiten. Elegir una llena título, mensaje, tipo y confirmación; si ya había texto, pregunta antes de reemplazarlo. Lo que la plantilla traía **entre corchetes** (`[día]`, `[hora]`) no deja enviar hasta completarlo. **Guardar como plantilla** pide un nombre. Las urgentes solo se ofrecen a quien puede emitirlas. Reglas de Firestore con los mismos límites que un aviso, autoría fija y solo para `esEmisor()`. De paso, el manual decía «mensaje hasta 500» y no mencionaba personas concretas (1.6.6, 1.6.7) ni los fallos en Alcance (1.6.10): corregido |
| 1.6.14 | **Primera actualización mensual de dependencias (S-8).** La lanzó el flujo nuevo el 26/09/2026: menores y parches de funciones, raíz y aplicación, entre ellos `firebase_messaging` 16.4.3 → 16.7.0, `cloud_firestore` 6.7.1 → 6.10.0 y `firebase_storage` 13.4.5 → 13.6.0. **La CI la detuvo**, que es para lo que está: `firebase_messaging` 16.7 añade el estado de permiso `deniedPermanently` y el analizador exige tratarlo. Se trata como denegado (la salida está en los ajustes del aparato). El repositorio no deja a las acciones abrir pull requests, así que el flujo abrió el issue #190 con el enlace, como estaba previsto |
| 1.6.15 | **Una respuesta nueva devuelve el aviso a «Sin leer»** (C-6, pedido del responsable el 26/09/2026). En iPhone, tocar la notificación de una respuesta seguía abriendo la bandeja en «Sin leer», donde el aviso ya leído o confirmado no estaba: la respuesta se perdía. Ahora la etapa de un aviso es «Sin leer» mientras su conversación tenga respuestas sin leer para el catedrático (`sinLeerCatedratico`), con la marca «Respuesta nueva de quien lo envió»; cuentan las pestañas y el número del icono. **La entrega no se toca** —lectura y confirmación son constancia—: al leer la conversación, el aviso vuelve a su etapa. La bandeja junta sus avisos con una consulta de grupo sobre `hilos` (`uid`, `sinLeerCatedratico > 0`, índice nuevo); si esa consulta falla, la bandeja sigue como antes. Solo afecta a quien recibió la respuesta |
| 1.6.16 | **Pantallas más cortas en Respuestas y Alcance** (pedido del responsable el 26/09/2026). **Respuestas** muestra 10 conversaciones a la vez, con «Ver más», como Entregas; se cuentan conversaciones y no avisos, y un aviso con más de las que caben se muestra en parte (`primerasConversaciones`). En **Alcance**, la lista de quién no recibiría un aviso y la de quién tiene una versión anterior arrancan **plegadas** bajo un encabezado con su número («Ver a las N personas…»); el resumen y el botón «Enviar recordatorio» siguen a la vista |
| 1.6.17 | **El desplazamiento de Respuestas se trababa; más listas plegables** (26/09/2026). La causa, la misma que en la bandeja en agosto (2acf262): `TarjetaNotificaciones` —que Respuestas muestra a quien no recibe avisos— vivía **dentro** de la lista; al volver a la cima se recreaba, cambiaba de alto y atrapaba la vista. Sale de la lista, con una prueba que lo exige. Además: en **Respuestas** cada aviso es plegable con quién respondió dentro (abierto solo si hay algo sin leer), y en **Alcance** también se pliega el detalle de los fallos de aparatos. Todos los desplegables llevan **clave de página**: sin ella, uno abierto volvía plegado al salir y regresar a la pantalla, cambiaba de alto y reproducía el mismo atasco (hay prueba, y se comprobó que falla sin la clave). Y el contenido lleva su propia clave: el texto seleccionable del detalle de un fallo guardaba su posición en el mismo sitio que el «abierto» del desplegable y rompía al desplegar |
| 1.6.18 | **Mantenimiento de octubre.** (a) Segunda actualización mensual (PR #206): menores y parches de funciones y raíz, entre ellos el cliente de Firestore del servidor 9.2 → 9.3 y `google-gax` 6.7 → 6.10; la aplicación no tenía nada que subir. El flujo ya abrió el PR solo, pero su CI quedó esperando aprobación: GitHub trata al bot de Actions como colaborador nuevo (ver documento 11). (b) El resumen de la sonda diaria no descontaba los registros retirados por reemplazo: el 03/10 producción retiró uno y dijo «quedan 29» con 28. Ahora sale de `resumenDeSonda`, con prueba. Comprobado de paso: la primera sonda de producción (29/09) retiró exactamente los 3 registros previstos |
| 1.6.19 | **Mantenimiento de noviembre.** (a) Tercera actualización mensual (PR #217): menores y parches de la aplicación (`pubspec.lock`), de las funciones y de la raíz; su CI volvió a quedar esperando aprobación y se aprobó por API. (b) Las tres demostraciones de CI/CD de la cátedra (PR #214, #215 y #216): una prueba de unidad (`functions/test/unidad/demostraciones/`), la colección `demostraciones` de solo lectura con dos pruebas de reglas, y una prueba de widget (`app/test/demostraciones/`); ninguna toca la aplicación. (c) Cartera de incrementos, documento 13 (PR #218), y dos reglas de gobierno nuevas. Las versiones mayores pendientes quedan registradas como MNT-M en la cartera |
| 1.6.20 | **En iPhone, tocar la notificación de una respuesta lleva a ella (DT-35).** Causa encontrada en el código: al volver al frente, la aplicación leía **una sola vez y al instante** el destino que guarda el worker. En iPhone, tocar la notificación trae la app al frente y despierta al worker a la vez; si la app leía antes de que el worker guardara, no encontraba nada, y si además el mensaje del worker se perdía (app congelada) no quedaba ningún camino. Ahora vuelve a mirar a los 0,3 · 1 · 2,5 y 5,5 segundos, para en cuanto encuentra el destino y deja de buscar si la app pasa a segundo plano. **Diagnóstico (DT-34):** un tipo nuevo de reporte, `apertura`, avisa cuando el destino llegó tarde o solo por el mensaje, para confirmar en producción qué hace iOS. 3 pruebas de widget nuevas; la que reproduce el caso falla sin los reintentos |
| 2.0.0 | **Varias sedes y facultades, en desarrollo** (ADR-009, documento 14; PR #231 a #236). Membresías con rol por sede y sedes en el token; avisos, grupos y bitácora con `sedeId`; «todos» dentro de la sede; envío, grupos y personas por facultad (solo con dos o más facultades); catálogos de sedes y facultades con un componente común; selector de sede (solo con más de una); migración idempotente corrida en desarrollo. Con una sola sede, nada cambia para quien usa SIAN. Falta el paso 2.0-f (reglas que exigen la sede), que espera decisión del responsable |
| 2.0.1 | **Sedes y personas desde la aplicación** (pedido del responsable el 08/11/2026). Funciones `asignarSede`, `quitarSede` (nunca la última) y `cambiarAdminGeneral` (solo a quien coordina; nadie se cambia a sí mismo), con asientos `USUARIO_SEDES_CAMBIADAS` y `USUARIO_ADMIN_GENERAL_CAMBIADO`. En Catálogos, la administración general ve Sedes y **Personas y sedes**; quien no la tiene ve quién lo mantiene. Las invitaciones llevan la sede de quien invita y, opcionalmente, facultades. Las facultades de cada persona se mantienen en Usuarios en cuanto existe una. Catálogos usa la sede de trabajo |
| 2.0.2 | **La administración general se da desde Usuarios** (pedido del responsable el 08/11/2026): la da la coordinación de la sede a gente de su sede, o la administración general a gente de cualquier sede; solo a quien coordina y nunca a sí mismo. Regla pura `motivoParaNoCambiarAdminGeneral`, con pruebas |
| 2.0.3 | **Quién da la administración general, y a quién** (decisión del responsable, 08/11/2026): solo quien coordina, a la persona de su sede que decida —salvo a un catedrático, que no tiene panel—, y solo desde Usuarios (se quitó del diálogo de Personas y sedes para que haya un solo lugar). Quien la tiene ve Catálogos aunque no coordine. Catálogos en bloques plegados con su resumen, con claves propias para no atascar el desplazamiento |
| 2.0.4 | **Superadministrador y todo de una persona en Usuarios** (decisión del responsable, 08/11/2026). La «administración general» se reemplaza por el **superadministrador** (campo técnico `adminGeneral`, sin migrar): solo lo designa otro superadministrador, nunca a sí mismo, a un catedrático ni retirando al último; así la coordinación de una sede no puede poner a nadie en otra. Rol, facultades, sedes y superadministrador se manejan en la ficha de cada persona en Usuarios; el superadministrador ve «Esta sede / Todas las sedes». Catálogos queda solo con las listas. Se corrigió un párrafo del manual que había quedado mal redactado |
| 2.0.5 | **Quitar una sede la quita de verdad, y el superadministrador cambia sus propias sedes** (reporte y pedido del responsable, 08/11/2026). Al cambiar a una persona de Boca del Monte a Villa Nueva, la sede anterior volvía: las membresías se guardaban con `set(..., {merge: true})`, que en Firestore mezcla los mapas y nunca borra una clave. Ahora `reemplazarMembresias` usa `update`, que reemplaza el campo entero (`cambiarRol`, `cambiarFacultades`, `asignarSede`, `quitarSede`), con prueba de regresión contra el emulador que también demuestra la trampa. El superadministrador cambia sus propias sedes (como sus facultades); sigue sin poder quitarse su rol ni quedarse sin sede |
| 2.0.6 | **Catálogo único de facultades: sede → facultad → persona** (propuesta aprobada por el responsable el 08/11/2026). `facultades/{id}` es la lista única de la UMG, solo del superadministrador (`guardarFacultad`); cambiar un nombre lo lleva a cada sede y no se desactiva una facultad que alguna sede ofrece. `sedes/{sede}/facultades/{id}` pasa a ser lo que ofrece la sede, elegido del catálogo con `ofrecerFacultad` (superadministrador en cualquier sede, coordinación en la suya), y no se retira una que alguien de la sede tiene asignada (`decidirOferta`, con el conteo `membresias.<sede>.facultades`). En el diálogo Sedes de Usuarios, el superadministrador elige las facultades de la persona en cada sede (`asignarSede` con `facultades`). El guion `migrar-sedes.py` adopta en el catálogo las facultades que ya tenían las sedes, con su mismo identificador |
| 2.0.7 | **Grupos coherentes con la sede y la facultad** (reporte del responsable, 14/11/2026: María, de Villa Nueva y Psicología, no aparecía para ningún grupo). Causa: `elegiblesProvider` se pedía una vez y no miraba la sede de trabajo, así que al cambiar de sede seguía ofreciendo la gente de la anterior; lo mismo pasaba con las personas del envío individual y con la revisión del canal. Además, un grupo de una facultad ofrecía a toda la sede. Ahora `destinatariosElegibles` devuelve las facultades de cada persona en la sede y el editor solo ofrece a quien tiene la del grupo, y avisa de los miembros que ya no caben para quitarlos. `guardarGrupo` exige que la facultad se ofrezca en la sede y que cada miembro sea de la sede y de esa facultad (`miembrosFueraDeLugar`). Al enviar, un miembro sin la facultad del grupo queda fuera con el motivo `FUERA_DE_LA_FACULTAD`, salvo que otro grupo sin facultad lo incluya. Tampoco se retira de una sede una facultad que usa un grupo |
| 2.0.8 | **El catedrático en varias sedes** (pedido del responsable, 14/11/2026: «que puedan ver en su app en qué sede están logueados y que los mensajes que se le muestren respeten dicha relación»). En un teléfono la barra ocultaba la sede. Ahora `SedeEnBandeja` dice siempre en qué sede está y con qué facultades (para quien tiene varias sedes o facultades), con «Cambiar de sede». La bandeja muestra los avisos de la sede de trabajo (`MensajeRecibido.sedeId`, del mensaje; sin el campo, `bdm`). Lo pendiente en las otras sedes se dice con su número y sus urgentes, y lleva a esa sede de un toque; una notificación de otra sede cambia a ella. La insignia del icono sigue contando todas. Cada aviso por facultad dice para cuál. Las entregas nuevas guardan `sedeId` (paso hacia la 2.0-f). De paso, el estado de cada aviso ya no desborda su fila en pantallas estrechas |
| 2.0.9 | **Pantallas del panel que mezclaban sedes** (hallado en la revisión a fondo pedida por el responsable el 14/11/2026). Bitácora, invitaciones y Respuestas mostraban lo de todas las sedes. Ahora filtran por la sede de trabajo: el asiento y la invitación ya llevaban `sedeId`, y los hilos de respuesta nuevos lo guardan (`responderAviso`). Lo que no lo tiene se lee como de `bdm`, igual que todo lo anterior a la 2.0 |
| 2.0.10 | **La sede en la notificación** (propuesta surgida de la revisión del 14/11/2026, aprobada por el responsable el mismo día). A quien está en más de una sede (`enVariasSedes`), el título de la notificación lleva la sede delante: «Villa Nueva · Simulacro» (`tituloConSede`); el service worker antepone «URGENTE · » como siempre. Lo arma el servidor en `despachar` y en los recordatorios de urgentes (`insistencia`), así que llega igual a los aparatos que aún no se actualizaron. Con una sola sede la notificación no cambia. El nombre de la sede se lee solo si alguien lo va a ver |
| 2.0.11 | **SED-DES: no se desactiva la única sede activa de nadie** (propuesta del 08/11/2026, aprobada por el responsable el 23/11/2026). `guardarSede` calcula, al desactivar, qué cuentas activas se quedarían sin ninguna sede activa (`personasQueQuedanSinSede`) y lo impide diciendo cuántas, quiénes (hasta tres) y qué hacer (`exigirQueNadieQuedeSinSede`), igual que al retirar una facultad. El mensaje de rechazo en Catálogos se queda 10 segundos y se puede cerrar (WCAG 2.2.1). En el mismo PR quedan registradas las decisiones del responsable del 23/11/2026 (F1 a F3 y 11 a 17) |
| 2.0.12 | **2.0-f, primera parte (ampliar)**, con las decisiones F1 a F3 del 23/11/2026. Cada perfil guarda `sedesIds` y `sedesCoordina` (`camposDeSedes`), al día en cada cambio de membresías y al iniciar sesión; van en el perfil y no en el token porque con 15 sedes de nombre largo el token pasaría de 1000 bytes (las reglas de la 2.0.13 leen el perfil de quien consulta, probado en el emulador). La app pide a Firestore usuarios, invitaciones, grupos, avisos y bitácora **filtrados por sede** (`where`), con dos índices nuevos (`mensajes` y `bitacora` por `sedeId` y fecha). **Todo asiento lleva sede**: once tipos se escribían sin ella (sesiones, aparatos, lecturas, respuestas y los del panel); una prueba lee el código del servidor y falla si una llamada nueva la olvida. `migrar-sedes.py` completa lo viejo (F1 bitácora a `bdm` con su propio asiento, F2 entregas y respuestas con la sede de su aviso, F3 listas en los perfiles, invitaciones sin sede a `bdm`) y escribe por tandas de 500 (`batchWrite`); en desarrollo, 1399 de 1399 y la segunda corrida sin cambios |
| 2.0.13 | **Corrección: lo que se ve depende del rol en la sede de trabajo** (hallado al preparar las reglas de la 2.0-f, 23/11/2026). La aplicación decidía panel o bandeja, las secciones del panel, si se ven todos los avisos, las respuestas, Catálogos, Canal y los urgentes con `usuario.rol`, que es el rol de la sede principal: quien coordina en Villa Nueva y da clases en Boca del Monte nunca veía el panel en Villa Nueva, y al revés vería un panel que las reglas de la 2.0-f le negarían. `UsuarioSesion.enSede` y `usuarioEnSedeProvider` dan la persona con el rol de la sede de trabajo, y el enrutador y esas secciones lo usan; cambiar de sede cambia la pantalla. Las reglas que exigen la sede pasan a la 2.0.14 |
| 2.0.14 | **2.0-f, segunda parte (contraer): las reglas de Firestore exigen la sede** (RF-SED-05). El permiso se mira con el rol **en la sede del documento** (`rolEn`, `coordinaOAuditaEn`, `emiteEn`; sin `sedeId`, `bdm`). Usuarios: la gente de las sedes donde se coordina o audita (`sedesIds.hasAny(sedesCoordina)` del propio perfil) o todo para el superadministrador. Grupos: los de una sede propia. Avisos, ocurrencias y entregas: la coordinación, la auditoría y quien emite, los de su sede; el destinatario, los suyos. Bitácora e invitaciones: las de su sede. Una consulta sin la sede se rechaza entera; la app ya la pide desde la 2.0.12, y la lista de avisos dejó de leer los nombres de los grupos de todas las sedes. Pruebas cruzadas contra el emulador: 60 → 65 |
| 2.0.15 | **Corrección de seguridad: las funciones también exigen la sede** (hallado el 29/12/2026 al diseñar RF-FAC-06). La 2.0.14 cerró las reglas, pero las funciones usan el SDK de administración y no pasan por ellas. `detalleEntregas` autorizaba con el rol global sin mirar la sede del aviso; `revocarInvitacion` y `retirarDispositivo` no miraban de qué sede era lo que tocaban; invitar pisaba la invitación pendiente de otra sede; desactivar una cuenta o darle autorizaciones —que vale en todas sus sedes— bastaba con coordinar una (`motivoParaNoTocarLaCuenta`: ahora todas, o ser superadministrador, y a un superadministrador solo lo toca otro). Al revés, plantillas y adjuntos miraban el rol global y se le negaban a quien coordina solo en su segunda sede. Todas las funciones preguntan por el mismo sitio (`sujetoEnSede`) y una prueba lee el código para que ninguna vuelva a leer `token.rol`. Pruebas nuevas que llaman a las funciones contra el emulador (8 fallaban antes de corregir) y las primeras de las reglas de Storage |
| 2.0.16 | **Plantillas por sede** (decisión del responsable, 30/12/2026). Cada plantilla lleva `sedeId`; las reglas la dejan leer, crear, editar y borrar a quien emite en ESA sede, y no se pasa de una a otra. La app pide las de la sede de trabajo. `migrar-sedes.py` pone `bdm` a las que no tenían sede |
| 2.0.17 | **Coordinación propia de una facultad** (RF-FAC-06, decisiones del responsable del 29 y 30/12/2026). En la sede la persona es catedrática y su membresía lleva `coordina: [facultades]`; no es un rol nuevo ni va en el token (solo una señal para Storage). `quienPide` la deja actuar como coordinación con `soloFacultades` en las funciones preparadas; en las demás sigue siendo catedrática (cerrado por omisión). Cada perfil, grupo, invitación, aviso y asiento dice de qué facultades es (`ambitos`, `sede/facultad`), y las reglas lo comparan con `ambitosCoordina` de quien consulta. Envía a su facultad, sus grupos o su gente; el límite se guarda en lo programado. Invita catedráticos a su facultad o agrega a quien ya está en la sede. No toca roles, cuentas, aparatos ni catálogos. Los grupos dejaron de leerse por cualquier persona de la sede. `cambiarCoordinacionDeFacultad` es nueva; `migrar-sedes.py` llena `ambitos` (la bitácora anterior no lo lleva). Pruebas que llaman a las funciones y a las reglas contra el emulador: 79 → 103 |

**Dónde se ve.** En el pie de la bandeja y del panel; cuando hay una más reciente, una
tarjeta arriba con el botón de actualizar. Y en **Alcance**, la versión de cada persona:
desde C-5 eso cambia cómo se leen los datos, porque el acuse de que una notificación se
mostró lo manda el service worker, que viaja con la versión.

### Mejoras — después, y sobre un canal que ya sea confiable

Nada de esto falla: falta. Se empieza cuando las cuatro correcciones estén liberadas.

| # | Mejora | Qué aporta |
|:---:|---|---|
| M-1 | ~~**DT-07** · tasa de entrega en el panel~~ | **Hecha el 10/09, en desarrollo y QA.** Tarjeta con la semana al inicio de Entregas, calculada con los contadores que ya existían |
| — | ~~**DT-20** · saber en qué ambiente se está~~ | **Pagada el 09/09.** Se adelantó al resto de mejoras porque hace más segura la prueba de todo lo demás. Banda en pantalla e icono marcado; producción no lleva ninguna de las dos |
| M-3 | ~~**DT-28** · manual accesible desde la barra~~ | **Hecha el 10/09, en desarrollo y QA.** Botón a la izquierda de recargar, abre el manual del rol en otra pestaña |
| M-4 | ~~**DT-21** · tema oscuro y preferencia del usuario~~ | **Hecha el 10/09, en desarrollo y QA.** Paleta oscura medida contra AA (ninguno de los colores de antes pasaba), sigue al dispositivo por omisión y se puede fijar desde la barra |
| M-5 | ~~**DT-27** · responder a un aviso~~ | **Hecha el 11/09, en desarrollo y QA.** El catedrático responde dentro del aviso; el emisor las ve agrupadas por aviso, con el número de las que no ha leído junto a la sección |

> **Por qué las mejoras van después y no en paralelo.** Construir encima de un canal que
> pierde gente solo multiplica el problema. Una respuesta a un aviso que nunca llegó no le
> sirve a nadie, y un panel que informa muy bien sobre un canal roto informa muy bien de
> algo roto.

**Sobre DT-27**, la pregunta era si conviene una pestaña de conversaciones. La
recomendación: para el catedrático **no** —responde dentro del aviso, porque el vínculo con
el mensaje es justo lo que da sentido a la respuesta—, y para el emisor sí hace falta
agregación, pero anclada al mensaje: «3 respuestas» en cada aviso, y un indicador global
para enterarse sin abrir uno por uno. Lo que conviene **no** construir es una mensajería
general de cualquiera con cualquiera, que convertiría un sistema de avisos en un chat. El
detalle, con lo que hay que resolver antes de escribir código, en la ficha del documento 07.

**Sobre DT-28**, el manual ya está publicado y servido por la propia aplicación; lo único
que falta es el botón. Va a la izquierda de recargar, siguiendo el orden razonado de la
barra: salir en el borde, y el manual —la acción más inocua— más lejos de él. Lo que no es
trivial es la accesibilidad: nombre accesible verificado con lector de pantalla, aviso de
que abre pestaña nueva (WCAG 3.2.5), tamaño de objetivo en pantalla estrecha, y la
dirección resuelta desde `location.origin` para no repetir el error de incrustar el
ambiente equivocado.

**Sobre DT-26**, lo único que hay por ahora es el síntoma, y así queda anotado a
propósito: el contador del icono se queda encendido en Android con todo leído, y en iOS no.
No se ha investigado ni tocado nada.

Esa asimetría entre plataformas es lo que más orienta. Si la cuenta de mensajes estuviera
mal, fallaría en las dos; que solo falle en una apunta al **apagado** del contador, que sí
se resolvió de forma distinta en cada plataforma. Es una sospecha razonable y hay que
comprobarla antes de escribir una línea — la ficha del documento 07 deja las cinco
preguntas que conviene contestar primero.

**Y es un contador que ya falló antes**, cuando marcaba dos donde debía marcar uno. Que
vuelva por segunda vez es el argumento más concreto a favor de DT-17: mientras el service
worker no tenga pruebas, cada corrección ahí se sostiene solo en que alguien se acuerde de
probarla a mano en los dos sistemas.

**Sobre DT-18**, hay dos caminos y conviene elegir con cuidado:

  · *Un script de limpieza de una vez*, que deje el dispositivo más reciente por persona.
    Rápido, y arriesgado: borrar tokens a mano puede dejar a alguien sin avisos.
  · *Retirar por antigüedad*, que la limpieza quite también lo que lleve sin actividad
    unos sesenta días. Más lento, pero se mantiene solo y no depende de acertar hoy.

El segundo es el recomendado. La semana pasada ya se aprendió lo que cuesta una limpieza
que borra más de lo que debe.

**Sobre DT-20 y DT-21**, los dos son más baratos de lo que parecen, pero por motivos
distintos:

  · El ambiente ya se puede saber en tiempo de ejecución sin configuración nueva:
    `Firebase.app().options.projectId` devuelve `sian-umg-bdm-dev`, `sian-umg-bdm-qa` o
    `sian-umg-bdm`. **Producción no lleva sufijo**, así que comparar por «termina en `-prd`»
    la dejaría sin identificar. Lo que hay que pensar es el diseño, y conviene al revés de
    lo habitual: **producción sin distintivo** —es lo normal y lo que ven los
    catedráticos— y que griten desarrollo y QA.
  · El tema oscuro **ya está escrito y conectado**; lo apaga una sola línea en `main.dart`.
    Pero encenderlo sin más incumpliría RNF-13: la paleta oscura no está verificada contra
    WCAG 2.1 AA y el escudo pierde definición sobre fondo oscuro. Primero se verifica el
    contraste, después se enciende, y al final se agrega que el usuario pueda elegir.

**Sobre DT-22**, la idea de mandar un aviso de canal cada cierto tiempo **no funciona**, y
vale la pena saberlo antes de intentarlo: en web no existe la notificación invisible. El
navegador exige que todo push termine en algo visible, y si el service worker no muestra
nada lo muestra el navegador con un texto genérico. Repetirlo puede costar la suscripción,
o sea que mataría justo lo que quiere conservar.

Lo que sí es invisible es el **envío en seco** de FCM —`sendEach(mensajes, true)`—, que
valida el token sin entregar nada. El teléfono no se entera y devuelve los mismos códigos
de error que la limpieza ya sabe leer.

Empezar **semanal**, que es el plazo más corto conocido —Safari borra los datos de un sitio
sin instalar que no se toca en alrededor de una semana— y dejar que la sonda anote la
antigüedad de cada token al morir. Con dos o tres meses de datos, la recurrencia se ajusta
con hechos de esta población en vez de con cifras generales.

**Sobre DT-23 y el orden.** Antes de construir el panel conviene preguntarse si el problema
se puede reducir, y sí se puede. Desde el servidor **no hay forma de revivir un token
muerto** —la suscripción vive en el navegador y solo él puede crear otra—, pero el estándar
define `pushsubscriptionchange`: el navegador despierta al service worker cuando rota o
invalida una suscripción, y ahí se puede volver a suscribir sin que la persona se entere.
El service worker de SIAN no lo escucha hoy.

Lo que hay que probar en desarrollo con un iPhone real es si iOS despierta al service
worker con la aplicación cerrada, que es cuando suele morir una suscripción. No está
documentado. **Periodic Background Sync** resolvería el caso completo pero no existe en
Safari, así que dejaría fuera a la mayoría.

Aun con todo funcionando queda un resto que ningún mecanismo web alcanza —desinstalar,
retirar el permiso, un aparato apagado semanas—, y por eso DT-22 sigue haciendo falta como
red. Escaparse del todo pide aplicación nativa, que es DT-01 y DT-02 y cuesta 99 USD/año.

**Y algo que no es una deuda con número pero pesa igual:** cuando se cambie el
identificador de una colección, revisar todo lo que la lee. Cambiar `dispositivos` de
token a instalación dejó a todo el mundo sin notificaciones durante horas porque el lado
que lee siguió usando el identificador del documento. El compilador no puede avisar de
eso: `d.id` sigue siendo una cadena válida.

---

### Iteración 3.2 — Despliegue escalonado

| Semana | Alcance | Objetivo |
|:---:|---------|----------|
| 1 | Coordinación académica y participantes de la fase 2 | Verificar el ambiente productivo con gente que ya conoce el sistema |
| 2 | Una facultad o escuela completa | Detectar problemas de escala y de adopción |
| 3 | Toda la institución | Operación normal |

### Iteración 3.3 — Estabilización

Durante el primer mes:

- Revisión **semanal** del consumo en la consola de facturación. La alerta de 1 USD no
  sustituye mirar los números.
- Revisión de la tasa de entrega y de la bitácora de errores.
- Atención a incidencias reportadas dentro de un día hábil.

### Criterio de salida de la fase 3

Un mes de operación con tasa de entrega sostenida por encima del 95%, costo real de 0 USD y
sin incidencias de severidad alta.

---

## Fase 4 — Evolución continua

Ritmo sugerido: iteraciones de dos semanas.

### Evolución aprobada: 1.5.13, 1.6, 2.0 y 2.1 (23/09/2026)

Lo pedido el 23/09 —copiar, enlaces, descargar imágenes, tabulador, manual oscuro, envío a
personas concretas, mejoras de Alcance, **varias sedes** y **repositorio de archivos**—, más
lo encontrado al revisar el código, está en el [documento 12](12-plan-evolucion-1.6-2.x.md),
aprobado el 23/09.

| Iteración | Estado |
|---|---|
| **1.5.13** — Node.js 22 (DT-32), respaldos, presupuestos | **En producción** desde el 24/09/2026 |
| **1.6** — mejoras de uso, seguridad y estabilidad (1.6.0 a 1.6.17, tabla de versiones arriba) | **En producción** desde el 28/09/2026 (en calidad desde el 27/09) |
| **2.0** — varias sedes (ADR-009) | Aprobada, sin empezar |
| **2.1 · 2.2** — repositorio de archivos (ADR-010) | Aprobada, sin empezar |

### Cartera de mejoras candidatas

> **Desde el 02/11/2026 el estado y el orden de cada mejora se llevan en el
> [documento 13](13-cartera-de-incrementos.md).** Esta tabla se conserva como origen.

| Prioridad | Mejora | Origen |
|:---:|--------|--------|
| 1 | Redundancia por correo para mensajes urgentes | DT-03 |
| 2 | Observabilidad y alertas operativas | DT-07 |
| 3 | URLs firmadas para adjuntos | DT-04 |
| 4 | Recordatorio automático a quienes no confirman | RF-CNF-09 |
| 5 | ~~Plantillas de mensajes frecuentes~~ — hecho en 1.6.13 | RF-MSG-14 |
| 6 | Tablero de métricas para la coordinación | RF-ADM-04 |
| 7 | Exportación de bitácora a CSV | RF-BIT-06 |
| 8 | Distribución de APK Android por descarga directa | DT-01 |
| 9 | Encadenamiento criptográfico de la bitácora | RF-BIT-10 |
| 10 | Verificación en dos pasos para el coordinador | RF-AUT-10 |

### Reglas de gobierno del proyecto

1. Ningún requisito nuevo entra sin actualizar el documento 01 y su matriz de trazabilidad.
2. Ninguna funcionalidad se despliega a producción sin haber pasado por QA.
3. Toda deuda técnica nueva se registra en el documento 07 en el mismo pull request.
4. La documentación se actualiza en el mismo commit que el código que la afecta, nunca
   después.
5. Toda propuesta se registra en la cartera (documento 13) antes de implementarse, y su
   estado se actualiza en el mismo pull request que la cambia.
6. Cada incremento corre la batería completa de pruebas (regresión) y llega con las pruebas
   que cubren lo nuevo; si aparece algo que la integración continua no revisa, se agrega.

---

## Estimación de esfuerzo

Supuesto: una persona con dedicación parcial, aproximadamente 15 horas semanales.

| Fase | Iteraciones | Esfuerzo estimado | Duración con dedicación parcial |
|------|:---:|:---:|:---:|
| 0 · Requerimientos y diseño | 1 | Completada | — |
| 1 · Prototipo | 4 | 120–160 h | 8–11 semanas |
| 2 · Pruebas de calidad | 4 | 60–80 h | 4–5 semanas, incluidas 2 de prueba con usuarios |
| 3 · Producción | 3 | 40–50 h | 3–4 semanas |
| **Total hasta producción** | **11** | **220–290 h** | **15–20 semanas** |

Estas cifras suponen que el desarrollo lo hace una sola persona. Si incorporas estudiantes al
proyecto, el calendario se acorta pero el esfuerzo total sube por la coordinación: cuenta
entre un 20% y un 30% adicional de horas.

### La ruta más corta a una demostración

Si lo que necesitas es enseñar algo funcionando pronto, el camino mínimo es
**iteración 1.1 + 1.2 + la primera mitad de 1.3**: autenticación, envío inmediato de texto y
recepción con notificación real. Son entre 50 y 70 horas, unas 4 semanas con dedicación
parcial, y ya permite mostrar el valor central del sistema al coordinador académico.
