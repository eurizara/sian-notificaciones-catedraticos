# 09 — Guion de pruebas por ronda

**Versión:** 1.0 · 3 de agosto de 2026

Este documento acompaña al plan de iteraciones (documento 08) desde el otro lado: por cada
incremento entregado dice **qué probar, en qué orden, qué debe pasar y qué queda fuera**.

## Cómo se usa

Cada ronda tiene tres partes, y las tres importan:

| Parte | Para qué sirve |
|---|---|
| **Alcance** | Qué se está validando y, sobre todo, **qué NO**. Probar algo fuera de alcance y darlo por roto es la forma más rápida de perder una tarde |
| **Pasos** | La secuencia exacta, con el resultado esperado de cada uno |
| **Criterio de salida** | Qué tiene que cumplirse para avanzar a la siguiente ronda |

Un paso que falla se anota como incidencia en GitHub con la etiqueta de su ronda, y se
clasifica como defecto, mejora o requisito nuevo (documento 08, iteración 2.2).

> **Estas rondas son de validación de alcance, no de calidad final.** Corren contra
> emuladores y datos sembrados. La validación con usuarios reales, el simulacro y la prueba
> de resistencia en iOS son la fase 2 (documento 08) y tienen sus propios criterios.

---

## Preparación, una sola vez por sesión

Dos terminales. En la primera:

```bash
cd ~/Proyectos/sian && npx firebase emulators:start --project sian-umg-bdm-dev
```

En la segunda:

```bash
cd ~/Proyectos/sian && FIRESTORE_EMULATOR_HOST=localhost:8080 FIREBASE_AUTH_EMULATOR_HOST=localhost:9099 npx tsx scripts/seed-dev.ts
```

Y para ver la aplicación, cualquiera de las dos vías:

| Vía | Comando | Cuándo conviene |
|---|---|---|
| Compilada | ya servida en **http://127.0.0.1:5050** | Probar la PWA tal como la verá el catedrático |
| En caliente | `cd app && flutter run -d chrome --web-port=5000 --dart-define=USE_EMULATOR=true` | Desarrollo: recarga al guardar |

Si cambias el código y usas la vía compilada, hay que reconstruir:
`cd app && flutter build web --dart-define=USE_EMULATOR=true`

### Cuentas sembradas

Todas con contraseña **`Aula#Magna2047`**:

| Correo | Rol | Particularidad |
|---|---|---|
| `coordinacion@umg.edu.gt` | Coordinador | Todos los permisos |
| `admin1@umg.edu.gt` | Administradora | **Sí** puede emitir urgentes |
| `admin2@umg.edu.gt` | Administradora | **No** puede emitir urgentes |
| `auditoria@umg.edu.gt` | Auditor | Solo lectura |
| `catedratico1@umg.edu.gt` | Catedrático | Su entrega está **CONFIRMADA** |
| `catedratico2@umg.edu.gt` | Catedrático | Su entrega está **ABIERTA**, sin confirmar |
| `catedratico3@umg.edu.gt` … `10` | Catedrático | Su entrega está **ENTREGADA**, sin abrir |

---

## Ronda 1 — Identidad, sesión y roles

**Estado: lista para probar.** Corresponde a la iteración 1.1 y a la primera rebanada de la 1.2.

### Alcance

**Sí se valida:** identidad institucional, inicio y cierre de sesión con correo y contraseña,
enrutado según rol, filtrado del menú por la matriz RBAC, lectura real del historial del
catedrático a través de las reglas de seguridad, y el rechazo explicativo de RF-AUT-03.

**No se valida todavía, y no es un defecto si no funciona:**

- Inicio de sesión con Google
- Alta de un usuario nuevo desde la lista blanca
- Crear, enviar o programar mensajes
- Notificaciones push de cualquier tipo
- Confirmar la lectura de un mensaje

### Pasos

| # | Acción | Resultado esperado |
|---|---|---|
| 1.1 | Abre la aplicación | Banda azul marino con el escudo de la UMG sobre un disco blanco, **SIAN UMG-BDM**, nombre completo del sistema, universidad y sede. El botón **Entrar con Google** se ve sin desplazar |
| 1.2 | Entra con `coordinacion@umg.edu.gt` | Panel con **6 secciones**: Mensajes, Programación, Grupos, Usuarios, Entregas, Bitácora |
| 1.3 | Recorre las 6 secciones | **Todas están construidas** desde la iteración 1.4: Mensajes, Programación, Grupos, Usuarios, Entregas y Bitácora |
| 1.4 | Cierra sesión y entra con `admin1@umg.edu.gt` | Mismo panel **sin Usuarios ni Bitácora**. Solo 4 secciones |
| 1.5 | Cierra sesión y entra con `auditoria@umg.edu.gt` | **Solo 2 secciones**: Entregas y Bitácora. Ninguna de emisión |
| 1.6 | Cierra sesión y entra con `catedratico1@umg.edu.gt` | Bandeja, **no** panel. Un mensaje: «Simulacro de evacuación» con distintivo rojo **URGENTE** |
| 1.7 | Observa el estado del mensaje | Dice **Confirmado**, en verde. **No** aparece el aviso de pendientes |
| 1.8 | Cierra sesión y entra con `catedratico2@umg.edu.gt` | El mismo mensaje, pero en estado **Abierto** y **sí** aparece «Tienes 1 alerta urgente sin confirmar» |
| 1.9 | Compara 1.7 con 1.8 | Es RF-CNF-02 en pantalla: **abrir un mensaje no lo confirma**. Son estados distintos y el sistema los trata distinto |
| 1.10 | Pulsa «Confirmar lectura» | Pide una confirmación aparte y avisa de que **no se puede deshacer**. Lo escribe el servidor, nunca el cliente (RF-CNF-04) |
| 1.11 | Entra con un correo inventado, por ejemplo `nadie@gmail.com` | «Correo o contraseña incorrectos» — **nunca** «ese correo no existe»: distinguirlo permitiría averiguar quién tiene cuenta |
| 1.12 | Reduce la ventana del navegador a ancho de teléfono | Nada se desborda. El menú del panel pasa a cajón desplegable; el nombre cede el sitio en la barra |
| 1.13 | Instala la PWA desde el navegador | El icono es el escudo completo, y bajo él dice **SIAN UMG-BDM**. En Android el anillo con «UNIVERSIDAD MARIANO GÁLVEZ» se ve **entero**, sin recortar por los bordes |
| 1.14 | Mira el icono de la pestaña del navegador | **No** es el escudo: es la marca reducida, anillo rojo y campo azul con la inicial. A ese tamaño el escudo completo es ilegible |

### Criterio de salida

- [ ] Los cuatro roles entran y ven exactamente lo que su rol permite (1.2, 1.4, 1.5, 1.6)
- [ ] La comparación 1.7 contra 1.8 muestra la diferencia entre abierto y confirmado
- [ ] Ningún mensaje de error revela si un correo existe (1.11)
- [ ] Nada desborda en ancho de teléfono (1.12)
- [ ] El branding institucional es correcto en aplicación, pestaña e icono instalado

---

## Ronda 2 — Lista blanca y alta de usuarios

**Estado: lista para probar.**

> **Antes de empezar, reinicia los emuladores.** Esta ronda estrena las
> primeras Cloud Functions, y el emulador solo carga las definiciones al
> arrancar. Si los tenías corriendo desde la ronda 1, deténlos con `Ctrl+C` y
> vuelve a levantarlos.

### Qué desbloquea

Que un usuario **que no existe todavía** pueda entrar por primera vez, y que el sistema le
cree el perfil y le siembre el rol a partir de la invitación. Es el corazón de RF-AUT-03.

### Alcance

**Sí se valida:** registro con correo y contraseña, la lista blanca como única
puerta de entrada, alta automática de perfil y rol al primer acceso, rechazo
explicativo con su asiento en bitácora, carga masiva por CSV, cambio de rol,
autorizaciones finas, desactivación y reactivación, y consulta filtrada de la
bitácora.

**No se valida todavía:** inicio de sesión con Google, grupos desde la interfaz
—las Functions existen, la pantalla llega después—, envío de mensajes,
notificaciones y programación.

### Pasos

| # | Acción | Resultado esperado |
|---|---|---|
| 2.1 | Entra como `coordinacion@umg.edu.gt` → **Usuarios** → pestaña Invitaciones | Ves las invitaciones sembradas, las no usadas primero |
| 2.2 | Pulsa **Invitar**, modo «Una a una». Correo `nuevo.docente@umg.edu.gt`, rol Catedrático | Aparece en la lista como **sin usar** |
| 2.3 | Cierra sesión → **¿No tienes cuenta? Regístrate** | El aviso de lista blanca aparece **antes** del formulario, no después de fallar |
| 2.4 | Registra `nuevo.docente@umg.edu.gt` con contraseña `Aula#Magna2047` | Entra directo a su bandeja, ya con rol de catedrático |
| 2.5 | Prueba una contraseña débil, por ejemplo `abc` | Enumera **todos** los incumplimientos de una vez, no uno cada vez |
| 2.5a | Prueba `Password#2047` | Rechazada por **demasiado conocida**, aunque cumpla longitud y composición |
| 2.5b | Prueba una que contenga tu propio correo, por ejemplo `Nuevo.Docente#47` | Rechazada: sería lo primero que probaría quien te conoce |
| 2.5c | Prueba `Xk#Trueno1234` | Rechazada por **secuencia obvia** |
| 2.5d | Escribe `Trueno#47x` y ve alargándola | La barra de fuerza sube al alargar. Es la señal: **la longitud pesa más que añadir otro símbolo** |
| 2.6 | Vuelve como coordinador → Usuarios → Invitaciones | La invitación de 2.2 aparece ahora como **ya usada**, y sin botón de revocar |
| 2.7 | Pestaña Usuarios | `nuevo.docente` aparece en la lista con su rol |
| 2.8 | **Bitácora** → filtro «Altas de usuario» | Hay un `USUARIO_CREADO` con actor, rol y fecha |
| 2.9 | Cierra sesión y regístrate con `intruso@gmail.com` | **Rechazo explicativo.** No se crea perfil, y la credencial se borra |
| 2.10 | Vuelve como coordinador → Bitácora → filtro «Accesos rechazados» | Hay un `SESION_RECHAZADA` **destacado en rojo**, con el correo del intento. Es el criterio de aceptación literal de RF-AUT-03 |
| 2.11 | Repite 2.9 con el mismo correo | Vuelve a rechazarse. No queda ninguna cuenta huérfana acumulándose |
| 2.11a | En el ingreso, escribe un usuario y contraseña incorrectos | **Ambos campos se borran** y el cursor vuelve al correo. El mensaje de error sigue visible |
| 2.12 | Usuarios → despliega `admin2` → activa «Puede emitir alertas urgentes» | Confirmación. En Bitácora queda el cambio anotado |
| 2.13 | Despliega un catedrático → cambia su rol a Auditor | Se aplica, y al volver a entrar esa cuenta ve solo Entregas y Bitácora |
| 2.14 | Intenta cambiar **tu propio** rol | Se rechaza: dejarías el sistema sin quien lo administre |
| 2.15 | Desactiva la cuenta de `nuevo.docente` | Confirmación, con el aviso de que su historial se conserva |
| 2.16 | Cierra sesión y entra con `nuevo.docente` | «Cuenta desactivada», **distinto** de «no autorizado» (RN-10) |
| 2.17 | Reactívala y vuelve a entrar | Entra con normalidad, con su historial intacto |
| 2.18 | Invitar → modo **CSV**, con una línea buena y una mala a propósito | Informa cuántas creó y cuántas rechazó, con el **número de línea** y el motivo de cada rechazo |
| 2.19 | Revoca una invitación sin usar | Desaparece de la lista, con asiento en bitácora |
| 2.20 | Entra como `admin1` e intenta llegar a Usuarios o Bitácora | No están en su menú. Y si forzaras la ruta, las Functions rechazarían igual (RN-01) |

### Criterio de salida

- [ ] Un correo invitado puede registrarse y queda con su rol (2.2 a 2.4)
- [ ] Un correo **no** invitado es rechazado, sin perfil y con asiento (2.9, 2.10)
- [ ] La desactivación se distingue del no autorizado y es reversible (2.15 a 2.17)
- [ ] El CSV informa cada línea rechazada con su número (2.18)
- [ ] Ninguna contraseña débil, conocida o personal se acepta (2.5 a 2.5d)
- [ ] Un fallo de credenciales limpia el formulario y devuelve el foco (2.11a)
- [ ] Ningún rol ve secciones que no le corresponden (2.20)

### Fuera de alcance

Google, grupos desde la interfaz, envío de mensajes, notificaciones y
programación.

---

## Ronda 3 — Google, dispositivos e instalación en iOS

**Estado: desplegada y lista para probar** en **https://sian-umg-bdm-dev.web.app**

> Esta ronda corre contra el proyecto real, no contra emuladores. FCM no tiene emulador, así
> que la llegada de una notificación solo se comprueba aquí. Puedes probar desde cualquier
> equipo o teléfono; no hace falta tener nada encendido en tu Mac.

### Alcance

**Sí se valida:** inicio de sesión con la cuenta de Google, la lista blanca aplicándose
también a Google, permiso de notificaciones, registro del dispositivo, notificación de
prueba real, guía para revertir un permiso denegado, e instructivo de instalación en iOS con
detección automática.

**No se valida todavía:** redactar y enviar mensajes, programación, recurrencia y
confirmación de lectura. La notificación que llega en esta ronda es la **de prueba** que
emite el registro del dispositivo, no un aviso redactado por nadie.

### Qué desbloquea

Entrar con la cuenta institucional de Google, registrar el dispositivo y recibir la primera
notificación real.

### Pasos

| # | Acción | Resultado esperado |
|---|---|---|
| 3.1 | Abre la aplicación | **Entrar con Google** aparece arriba, antes del formulario |
| 3.2 | Entra con Google usando un correo **invitado** | Mismo resultado que con contraseña, mismo rol. El selector de cuenta aparece siempre |
| 3.3 | Cierra sesión y entra con Google con un correo **no** invitado | Pantalla roja de acceso no autorizado. Sin perfil, y con asiento en bitácora |
| 3.4 | Como coordinador, invita tu correo con rol **Catedrático** y entra con él | Aterrizas en la bandeja, con la tarjeta de notificaciones arriba |
| 3.5 | Pulsa **Activar notificaciones** y concede el permiso | La tarjeta pasa a verde y **llega una notificación de prueba real** |
| 3.6 | Revisa la bitácora como coordinador | Hay un asiento del registro del dispositivo, con plataforma y si la PWA está instalada |
| 3.7 | Deniega el permiso en otro navegador | La tarjeta se pone roja y explica **dónde** desbloquearlo en ese navegador concreto (RES-07) |
| 3.8 | Cierra la pestaña y pide que te vuelvan a registrar el dispositivo | Llega la notificación **con la aplicación cerrada** (RF-ENT-06) |
| 3.9 | Abre la aplicación en **Safari en iPhone**, sin instalar | Aparece el **instructivo de instalación** antes que la bandeja, no escondido en una ayuda |
| 3.10 | Ábrela en **Chrome en iPhone** | El instructivo avisa de que solo Safari puede añadir a la pantalla de inicio |
| 3.11 | Pulsa «Seguir sin instalar» | Entras a la bandeja, con la advertencia de que no te avisará de nada |
| 3.12 | Instala en la pantalla de inicio y abre desde el icono | El instructivo ya no aparece. El icono es el escudo y dice SIAN UMG-BDM |
| 3.13 | Activa las notificaciones desde la PWA instalada | Ahora sí llegan. En bitácora el dispositivo consta como instalado |
| 3.14 | Abre y cierra la aplicación varias veces | El identificador se refresca solo en cada apertura — mitigación del riesgo R-01 |
| 3.15 | Con la aplicación **instalada** y cerrada, pide que te manden dos avisos | Sobre el icono aparece el número **2** |
| 3.16 | Abre la aplicación y mira la fila de filtros | Dice **Sin leer (2)**: el mismo número que traía el icono |
| 3.17 | Abre los dos avisos y sal | El número desaparece del icono. **No** queda un «0» pegado |
| 3.18 | Abre uno que pida confirmación, no lo confirmes y sal | El icono **no** muestra número. La insignia cuenta lo que está sin abrir, no lo que está sin confirmar |
| 3.19 | Repite 3.15 desde una **pestaña** del navegador, sin instalar | No aparece ningún número, y las notificaciones siguen llegando igual: la insignia necesita un icono donde pintarse |
| 3.20 | Activa las notificaciones en un aparato recién instalado y **mira el icono antes de mandar nada** | Llega la notificación de prueba «tu dispositivo quedó registrado» y el icono **sigue en cero**: esa notificación no es un mensaje |
| 3.21 | Con dos dispositivos registrados para la misma persona, mándale un aviso | El icono dice **1**, no 2. Un mensaje cuenta una vez aunque llegue por varios caminos |
| 3.22 | Con el icono marcando un número, **abre la aplicación** | El número se corrige solo al que diga «Sin leer». Si no baja, la aplicación no está alcanzando al worker de mensajería |
| 3.23 | Entra, cierra sesión y vuelve a entrar tres veces; después mándate un aviso | El icono dice **1**. Cada ingreso deja un token nuevo, y ninguno debe sumar |
| 3.24 | Entra, cierra sesión y vuelve a entrar tres veces; después mira sus dispositivos en la base | Hay **uno solo**. Antes quedaba uno por cada ingreso (DT-18) |
| 3.25 | Manda un aviso a alguien con tokens muertos acumulados | Los muertos **desaparecen** de su lista de dispositivos tras el envío |
| 3.26 | **Cierra la aplicación del todo** —fuera del selector de apps— y mándate un aviso | Llega la notificación al teléfono. Es un camino distinto del de la aplicación abierta, y es el que importa |
| 3.27 | Cuenta las notificaciones que aparecieron | **Una sola.** El mismo `tag` no las funde en iOS: si hay dos, hay dos sitios mostrándolas |

### Criterio de salida

- [ ] Google entra y respeta la lista blanca igual que el correo y contraseña (3.2, 3.3)
- [ ] Llega una notificación real a un dispositivo real (3.5)
- [ ] Un permiso denegado explica dónde revertirse, en ese navegador (3.7)
- [ ] En iPhone sin instalar, el instructivo aparece solo (3.9)
- [ ] Instalada en iPhone, las notificaciones llegan (3.13)
- [ ] El número del icono coincide con el del filtro «Sin leer», y desaparece al leerlo todo (3.15, 3.16, 3.17)

### Fuera de alcance

Redactar y enviar mensajes, programación, recurrencia y confirmación de lectura.

> **La comparación que más importa de esta ronda es 3.9 contra 3.13.** Es donde se ve, en un
> dispositivo real, que sin instalar la PWA un catedrático con iPhone está incomunicado sin
> saberlo. Es el riesgo R-02 del documento 02, y el mayor riesgo de adopción del proyecto.

> **Ojo con esta ronda.** Es donde se materializa o se descarta el riesgo R-02: si el
> catedrático no instala la PWA, en iOS **no hay notificaciones en absoluto**.

### Android y escritorio: nada que probar aquí

Las notificaciones llegan **en una pestaña normal, sin instalar nada**. Instalar es opcional y
lo resuelve el propio navegador con su botón. No hay nada que SIAN tenga que explicar, así que
no se prueba ni se muestra ningún aviso: sería estorbar sin motivo.

Que en iPhone no llegue **ninguna** notificación sin instalar es precisamente lo que hace de
iOS el único caso especial, y lo único que justifica el instructivo. Los pasos 3.9 a 3.13 lo
cubren.

### Ronda 3-bis — reprueba de lo corregido (4 de agosto de 2026)

Tres hallazgos de la primera pasada, ya corregidos. Estos pasos son los que los verifican.

| # | Qué hacer | Qué debe ocurrir |
|---|---|---|
| 3.15 | Entra con un correo **no invitado** y pulsa «Volver al inicio de sesión» | Vuelve al formulario. Antes el botón no hacía nada: la pantalla se quedaba clavada |
| 3.16 | Repite 3.15 con Google en vez de correo | Mismo resultado: el botón funciona en los dos caminos |
| 3.17 | En iPhone, **primer** intento de «Entrar con Google» del día | Abre el selector de cuenta de Google. Antes moría en un `400. That's an error` y solo funcionaba al segundo intento |
| 3.18 | Abre el sitio en Safari en iPhone, **sin entrar** | Al pie del formulario aparece «Instálala en tu iPhone». Antes no había ninguna pista, y en iPhone ningún navegador ofrece botón de instalar |
| 3.19 | Toca ese aviso | Se abre el instructivo, con el paso de **Compartir** explícito — el botón del cuadrado con la flecha, no el menú de los tres puntos |
| 3.20 | Repite 3.18 desde Chrome en iPhone | Avisa de que solo Safari puede añadir a la pantalla de inicio. En Chrome para iOS **no se puede**, es una restricción de Apple |

> **Sobre 3.17.** Se intentó arreglar apuntando la autenticación al mismo dominio del sitio, y
> el remedio fue peor: el cliente de OAuth en Google Cloud solo autoriza el redirector de
> `.firebaseapp.com`, así que entrar con Google dejó de funcionar del todo con
> `Error 400: redirect_uri_mismatch`. Está revertido. El primer intento en Safari puede volver
> a fallar; el segundo entra. Ver la nota al final de esta sección.

### Antes de probar el ingreso con correo y contraseña

**Comprueba primero que esa cuenta existe con contraseña.** Es la causa más frecuente de
«no me reconoce las credenciales», y no es un fallo:

- Entrar con Google **no crea contraseña**. Una cuenta creada así solo entra por Google.
- Un correo que no estaba en la lista blanca queda **sin credencial**: el servidor la borra al
  rechazarlo, para no dejar cuentas huérfanas. Volver a intentarlo con ese correo dará
  «credenciales incorrectas», que es lo correcto.

Para tener una cuenta con contraseña: invítala primero desde Usuarios, y **regístrala** con
«¿No tienes cuenta? Regístrate», no con «Entrar».

Puedes ver qué credenciales existen de verdad:

```bash
npx firebase auth:export /tmp/usuarios.json --project sian-umg-bdm-dev --format=json
```

> **La recuperación de contraseña responde lo mismo exista o no la cuenta.** Es deliberado
> (RF-AUT-05): si dijera «ese correo no está registrado», cualquiera podría averiguar qué
> correos tienen cuenta probando uno por uno. El coste es que, al probar, un correo que no
> llega es indistinguible de un fallo. Si no llega nada, comprueba con el comando de arriba que
> la cuenta existe **y tiene contraseña**, y mira la carpeta de correo no deseado: el remitente
> es `noreply@sian-umg-bdm-dev.firebaseapp.com` y los filtros lo mandan ahí a menudo.

---

## Ronda 4 — Composición y envío inmediato

**Lista.** Es la iteración 1.3 y **el momento en que el sistema hace lo que promete**.

### Qué desbloquea

Escribir un aviso y que llegue a un teléfono real con la aplicación cerrada.

### Antes de empezar

Necesitas **dos cuentas**: la tuya de coordinación para redactar, y una de catedrático —en el
teléfono— para recibir. Con la del catedrático entra al menos una vez y activa las
notificaciones: sin dispositivo registrado no hay a dónde entregar (RN-02).

### Pasos

| # | Acción | Resultado esperado |
|---|---|---|
| 4.1 | En **Mensajes**, escribe un título muy largo | Se corta a los 80 caracteres y el contador lo dice. Igual el cuerpo a los 1000 (RF-MSG-06) |
| 4.2 | Pulsa **Enviar ahora** con el formulario vacío | Avisa de lo que falta y **no llega ni a contar** destinatarios |
| 4.3 | Redacta un aviso informativo a **todos los catedráticos** y pulsa enviar | Antes de nada muestra el **conteo exacto**: «llegará a N personas» (RF-USR-07) |
| 4.4 | Si hay cuentas desactivadas, míralo en ese mismo diálogo | Dice **cuántas quedan fuera y por qué**. «43 de 45» sin motivo no ayudaría a nadie |
| 4.5 | Pulsa **Cancelar** | No se envía nada. El texto sigue escrito |
| 4.6 | Vuelve a enviar y confirma | Aviso de éxito con cuántos lo recibieron, y el formulario se limpia |
| 4.7 | Comprueba en el teléfono, **con la aplicación cerrada** | Llega en menos de 30 segundos (RNF-01) |
| 4.8 | Redacta una **alerta urgente** y envíala | Tras el conteo pide una **segunda confirmación distinta**, en rojo (RF-MSG-13) |
| 4.9 | Cancela en esa segunda confirmación | No se envía. El botón de enviar **no cuenta** como confirmación |
| 4.10 | Envíala de verdad | Llega con **«URGENTE ·»** delante y no se descarta sola |
| 4.11 | En **Grupos**, crea uno con un catedrático dentro y envía **solo a ese grupo** | El conteo refleja el grupo, no a todos |
| 4.12 | Mete al mismo catedrático en dos grupos y envía a ambos | Recibe **un solo aviso**, no dos |
| 4.13 | Como `admin2` **sin** autorización de urgentes, mira la clasificación | La opción **Urgente** está bloqueada y explica por qué |
| 4.13a | Como **coordinador**, mira la misma opción | **Disponible**, sin necesidad de bandera: la matriz le da alcance total (documento 01, §2.2) |
| 4.14 | Envía a alguien que nunca registró dispositivo | Consta como **no entregado**, con el motivo, y a los demás sí les llega |
| 4.15 | Revisa la **bitácora** | Hay dos asientos por envío: creación y resultado, con cuántos y a cuántos |

### Grupos de destinatarios (RF-USR-03, RF-USR-04, DT-08)

Un grupo decide a quién le llega una alerta de emergencia. Equivocarse de grupo al redactar es
enviar un aviso a veinte personas creyendo que van cuarenta y cinco, y eso no se descubre hasta
que alguien pregunta por qué no le avisaron.

| # | Acción | Resultado esperado |
|---|---|---|
| 4.29 | Entra en **Grupos** por primera vez | Explica para qué sirven, en vez de una lista vacía sin más |
| 4.30 | **Nuevo grupo**, ponle nombre y guarda sin elegir a nadie | No lo guarda: un grupo vacío no le llegaría a nadie |
| 4.31 | Guarda sin nombre | Tampoco. Dice qué falta |
| 4.32 | Elige dos catedráticos y guarda | Aparece en la lista con el **número de miembros** visible en el círculo |
| 4.33 | Fíjate en la lista de personas del editor | Las cuentas **desactivadas** y el auditor no aparecen: no reciben mensajes |
| 4.34 | Usa el buscador con un nombre o un correo | Filtra por ambos |
| 4.35 | Edita el grupo, quita a uno y guarda | El número baja en la lista |
| 4.36 | Pulsa **Desactivar** | Pide confirmación y explica que **no se borra**, para que los avisos ya enviados sigan diciendo a quién fueron |
| 4.37 | Cancela esa confirmación | Sigue activo |
| 4.38 | Desactívalo de verdad y ve a **Mensajes** → Grupos concretos | **No aparece** como destinatario |
| 4.39 | Vuelve a Grupos y **Reactiva** | Sin confirmación —no destruye nada— y vuelve a estar disponible al redactar |

> **El paso que más enseña es 4.38.** Un grupo desactivado sigue en la lista de administración
> —tachado, con su historia— pero desaparece de los destinatarios elegibles. Ofrecerlo sería
> tender la trampa: el servidor rechaza el envío a un grupo inactivo.

### Nota de voz e imagen (RF-MSG-03, 04, 05, 07, 08 · RF-ENT-08, 09)

Una nota de voz existe porque **escribir con prisa es difícil**: quien tiene que avisar de una
fuga de gas no va a redactar 500 caracteres.

| # | Acción | Resultado esperado |
|---|---|---|
| 4.16 | Pulsa **Grabar nota de voz** y concede el micrófono | Empieza a contar, con barra y segundos restantes |
| 4.17 | Habla unos segundos y detén | Queda adjunta, con su duración y su peso |
| 4.18 | Graba y **deja pasar los 60 segundos** | Se **corta sola** al llegar al límite y lo dice. La grabación se conserva (RF-MSG-07) |
| 4.19 | Deniega el permiso del micrófono y vuelve a intentarlo | Explica **dónde** se vuelve a permitir, no un «no se pudo» |
| 4.20 | Mientras grabas, mira el indicador del teléfono | Al detener o salir de la pantalla, **se apaga**. El micrófono no puede quedarse abierto |
| 4.21 | **Adjuntar imagen** y elige una foto | Aparece con vista previa, nombre y peso |
| 4.22 | Intenta adjuntar un PDF | Rechazo con motivo: solo JPEG, PNG y WebP (RF-MSG-08) |
| 4.23 | Intenta una imagen de más de 5 MB | Rechazo con motivo, **antes** de subir nada |
| 4.24 | Quita un adjunto con la ✕ | Desaparece. El texto sigue intacto |
| 4.25 | Envía un aviso con **texto, voz e imagen** a la vez | Se suben los dos y el aviso sale (RF-MSG-05) |
| 4.26 | En el teléfono del catedrático, abre la bandeja | La nota de voz **se reproduce** y la imagen se ve (RF-ENT-08, 09) |
| 4.27 | Toca la imagen | Se amplía a pantalla completa y se puede acercar |
| 4.28 | Graba en **Safari** y escucha en **Chrome**, y al revés | Se oye en los dos. Safari graba `mp4` y Chrome `webm`, y el reproductor entiende ambos |

### Criterio de salida

- [ ] Un aviso llega a un teléfono real con la aplicación **cerrada** (4.7)
- [ ] Una urgente exige **dos** confirmaciones y cancelar en la segunda no envía (4.8, 4.9)
- [ ] El conteo previo coincide con lo que de verdad se envía (4.3, 4.11)
- [ ] Quien está en dos grupos recibe **una** vez (4.12)
- [ ] Una alerta urgente **con voz e imagen** llega a un Android y a un iPhone reales, con la
      aplicación cerrada, en menos de 30 segundos (4.25, 4.26) — es el criterio de la
      iteración 1.3
- [ ] El micrófono se suelta siempre (4.20)
- [ ] Un grupo desactivado desaparece de los destinatarios elegibles (4.38)
- [ ] Cada envío deja su rastro en bitácora (4.15)

### Fuera de alcance

Programación, recurrencia y confirmación de lectura: son la ronda 5.

> **Lo que de verdad se pone a prueba aquí es 4.7.** Todo lo demás es interfaz; ese paso es el
> criterio de la iteración 1.3 y la razón de ser del sistema. Si un aviso no llega a un
> teléfono con la aplicación cerrada, nada del resto importa.

> **Y 4.9 es el que protege de un accidente.** Una alerta urgente hace sonar el teléfono de
> todos los catedráticos. Que el botón de enviar no baste para dispararla es lo que separa un
> simulacro de un incidente.

---

## Ronda 5 — Programación, recurrencia y confirmación

**Lista.** Es la iteración 1.4 y **cierra el ciclo funcional del sistema**.

### Qué desbloquea

Dejar un aviso preparado para que salga solo, repetirlo mientras haga falta, y saber con
evidencia quién declaró haberlo leído.

### Antes de empezar

El planificador corre **cada minuto**. Para no esperar de más, programa a **2 o 3 minutos
vista** en vez de a una hora.

### Programar a fecha y hora (RF-PRG-02, 03, 04)

| # | Acción | Resultado esperado |
|---|---|---|
| 5.1 | Redacta un aviso y elige **En una fecha y hora** | Aparecen los selectores de fecha y hora |
| 5.2 | Pulsa programar sin elegir fecha | Avisa de que falta, y no programa |
| 5.3 | Elige una hora **ya pasada** | Rechazo: «esa fecha y hora ya pasaron» (RF-PRG-04) |
| 5.4 | Programa para dentro de 3 minutos y confirma | Aviso de programado. El botón decía **Programar envío**, no «Enviar ahora» |
| 5.5 | Ve a **Programación** | Aparece con su próxima salida y estado *Programado* |
| 5.6 | Espera a la hora, con el teléfono cerrado | **Llega solo**, sin que nadie toque nada (RNF-01) |
| 5.7 | Vuelve a Programación | Ahora dice *Enviado* y ya **no ofrece** suspender ni cancelar (RN-03) |

### Repetición (RF-PRG-05..09)

| # | Acción | Resultado esperado |
|---|---|---|
| 5.8 | Elige **Repetido cada cierto tiempo** | Aparecen intervalo, rango de fechas, hora y días |
| 5.9 | Intenta programar sin ver las próximas fechas | **No deja**: hay que mirarlas antes (RF-PRG-09) |
| 5.10 | Deja la fecha de fin vacía | Avisa de que es obligatoria: una repetición sin fin es un envío sin freno |
| 5.11 | Pon «cada 1 día, a las 07:00, lunes y miércoles» y pulsa ver fechas | Salen hasta **10 fechas concretas**, y todas caen en lunes o miércoles |
| 5.12 | Cambia a «cada 2 minutos» y vuelve a ver | Las fechas cambian. **Cambiar el patrón borra la vista previa**: hay que volver a mirarla |
| 5.13 | Programa una repetición cada 2 minutos, con fin en 10 minutos | Llegan varias, separadas 2 minutos |
| 5.14 | Deja correr hasta la fecha de fin | Se detiene sola. El estado pasa a *Repeticiones agotadas* |

### Suspender y cancelar (RF-PRG-10, 11)

| # | Acción | Resultado esperado |
|---|---|---|
| 5.15 | En una repetición activa, pulsa **Suspender** | Se detiene **sin pedir confirmación**: se puede deshacer |
| 5.16 | Comprueba que no llega nada mientras está suspendida | Silencio |
| 5.17 | Pulsa **Reanudar** | Vuelve a salir |
| 5.18 | Pulsa **Cancelar** | **Sí pide confirmación**, y explica la diferencia con suspender |
| 5.19 | Fíjate en el botón de descartar ese diálogo | Dice **«No, dejarla activa»**, no «Cancelar»: dos botones diciendo lo mismo con significados opuestos sería una trampa |
| 5.20 | Confirma la cancelación | Se detiene definitivamente y ya no ofrece reanudar |

### Confirmación de lectura (RF-CNF-01..07)

| # | Acción | Resultado esperado |
|---|---|---|
| 5.21 | Envía un aviso con **Exigir confirmación de lectura** | Llega al catedrático con el botón **Confirmar lectura** activo |
| 5.22 | Abre la bandeja **sin** confirmar, y mira el reporte de entregas | Consta como **abierto**, no como confirmado. Es RF-CNF-02 en pantalla |
| 5.23 | Pulsa Confirmar lectura | Pide confirmación y avisa de que **no se puede deshacer** |
| 5.24 | Cancela ahí | No confirma nada |
| 5.25 | Confirma de verdad | Mensaje de éxito, y el botón desaparece |
| 5.26 | Vuelve a intentarlo desde otro dispositivo | «Ya estaba confirmado». Una confirmación no se repite (RF-CNF-05) |
| 5.27 | Como coordinador, ve a **Entregas** | Barra de progreso, entregados y **porcentaje de confirmación** |
| 5.27a | Mira la fecha de cada aviso | Dice **cuándo se envió**, no cuándo saldrá. Un envío inmediato también la tiene |
| 5.27b | Mira un aviso recurrente | Dice **última salida** y, aparte, la próxima. «Enviado el…» sería engañoso en algo que sale una y otra vez |
| 5.28 | Con 1 de 2 confirmados, mira el porcentaje | **50 %**, no 100 %. Se calcula sobre el TOTAL, no sobre los entregados |
| 5.28a | Mira ahora un aviso que **no** exigía confirmación | Dice «no exigía confirmación» y su barra mide **entrega**. **No** dice «faltan N por confirmar»: nadie tenía que confirmarlo |
| 5.28b | Comprueba que tampoco marca 100 % de confirmación | Sería igual de falso: afirmaría que confirmaron algo que nunca se les pidió |
| 5.29 | Revisa la **bitácora** | Hay asiento de programación, de cada ocurrencia disparada y de cada confirmación |

### Idempotencia y retraso (RF-PRG-12, 13, 14)

| # | Acción | Resultado esperado |
|---|---|---|
| 5.30 | Deja una repetición corriendo 15 minutos | **Ni un solo aviso duplicado**. El despachador puede solaparse consigo mismo y no debe notarse |
| 5.31 | Programa algo, y comprueba una hora después | Si venció hace más de 30 minutos, **no sale**: queda *omitida* con su asiento. Nadie quiere el aviso de un simulacro de anteayer |

### Criterio de salida

- [ ] Un aviso programado llega **solo**, con el teléfono cerrado (5.6)
- [ ] Una repetición produce las fechas que la vista previa prometió (5.11, 5.13)
- [ ] No se puede programar una repetición sin haber visto las fechas (5.9)
- [ ] Suspender se deshace; cancelar no, y se avisa (5.15, 5.18)
- [ ] Abrir y confirmar son estados **distintos** (5.22)
- [ ] Una confirmación no se repite ni se deshace (5.26)
- [ ] El porcentaje se calcula sobre el total de destinatarios (5.28)
- [ ] Un aviso sin confirmación exigida se mide por entrega, no por confirmación (5.28a)
- [ ] **Ningún aviso duplicado** en 15 minutos de repetición (5.30)

> **El paso que más vale de toda la ronda es 5.30.** Un aviso que sale dos veces destruye más
> confianza que uno que no sale: la siguiente vez nadie se lo cree. El despachador corre cada
> minuto y puede solaparse consigo mismo, así que la ausencia de duplicados no es casualidad
> sino tres defensas en capas — y esto es lo único que lo demuestra en la práctica.

## Registro de rondas ejecutadas

| Ronda | Fecha | Quién | Resultado | Incidencias |
|---|---|---|---|---|
| 1 | 3 ago 2026 | Coordinación | Superada | — |
| 2 | 4 ago 2026 | Coordinación | Superada | — |
| 3 | 4 ago 2026 | Coordinación | Superada tras reprueba | Botón muerto tras el rechazo · Google rechazaba el ingreso · sin instructivo en móvil |
| 4 | 8–10 ago 2026 | Coordinación | Superada tras reprueba | Adjuntos perdidos · audio mudo al primer intento · envío con adjunto a medias |
| 5 | 10 ago 2026 | Coordinación | Superada | — |

> Las tres rondas que necesitaron reprueba tienen algo en común: **el defecto
> no estaba en lo que se probaba, sino en lo que se daba por hecho**. El botón
> de volver, los adjuntos que se subían pero no se declaraban, el permiso de
> notificaciones que la propia aplicación se denegaba. Ninguno habría salido de
> una prueba de escritorio.

## Comprobar que las alertas de operación funcionan

Una alerta que nadie probó no es una alerta: es una suposición. Y su fallo es del peor
tipo, porque se descubre el día que se necesitaba.

Estas comprobaciones se hacen **una vez por ambiente**, después de correr
`scripts/configurar-alertas.py`, y se repiten si cambia el correo de destino.

| # | Acción | Resultado esperado |
|---|---|---|
| A-1 | Listar las políticas del proyecto | Dos: «está fallando» y «dejó de correr», ambas habilitadas y con un canal |
| A-2 | Mirar el canal de notificación | Tipo correo, habilitado, con la dirección correcta |
| A-3 | Crear una política desechable que **sí** vaya a saltar —por ejemplo, ejecuciones del despachador mayores que cero— y esperar | **Llega el correo.** Es la única forma de saber que el canal entrega, y no solo que está configurado |
| A-4 | Borrar la política desechable | Deja de haber alertas de mentira que enseñen a ignorar las de verdad |
| A-5 | Abrir el cuerpo de cada alerta | Dice qué mirar y en qué orden, sin dar por sabido el sistema |

**A-3 es la que importa.** Una política puede estar impecable y el correo no salir nunca:
la dirección mal escrita, el canal deshabilitado, el mensaje en No deseado. Comprobar la
configuración solo demuestra que la configuración existe.

> **Y hay que hacerla en LOS TRES ambientes, no en uno.** Cada proyecto tiene su propio
> canal de notificación: son objetos distintos, en proyectos distintos, aunque apunten al
> mismo correo y se hayan creado con el mismo script. Probar el de desarrollo y dar por
> buenos los otros dos es dar por probado justamente el de producción, que es el único que
> va a sonar cuando importe.
>
> El día que se pusieron las alertas se hizo esa prueba solo en desarrollo. Llegó el
> correo, y por un momento pareció que todo estaba comprobado. Lo que estaba comprobado
> era un tercio.

**Ejecutada el 26 de agosto de 2026 en los tres ambientes.** Los tres canales entregaron
el correo, y las tres políticas de prueba se borraron después. Queda en cada proyecto
exactamente lo que tiene que quedar: dos alertas, habilitadas, con un canal cada una.

Correr el script una segunda vez es además una comprobación en sí misma: tiene que decir
«ya existía» y «actualizada», nunca crear una segunda copia. Una alerta duplicada manda
dos correos por incidente, y dos correos idénticos se aprenden a borrar sin leer.

Queda fuera de esto la tasa de entrega —si los avisos llegaron a los catedráticos—, que
sigue viéndose mensaje por mensaje en Entregas. Es la mitad que queda de DT-07.

---

## Hallazgos posteriores a las rondas

Encontrados usando el sistema, no ejecutando el guion. Se anotan aquí porque
cada uno señala un paso que al guion le falta.

| Hallazgo | Qué lo destapó | Paso que hay que añadir |
|---|---|---|
| Tras cambiar el identificador del dispositivo, NADIE recibía | Registrar un aparato nuevo y ver que da error | Después de cambiar el identificador de una colección, **mandar un aviso de verdad a un aparato recién registrado** |
| El mismo arreglo funcionaba en dev y no en producción | Probar dev recién reinstalado y producción sin reinstalar | Comprobar un arreglo **sin reinstalar**, cerrando y reabriendo: es lo que va a hacer la gente |
| Con la aplicación **cerrada** no notificaba nada, aunque el aviso llegara | Mandar un aviso con la app cerrada del todo | Probar **con la aplicación cerrada**, no solo en segundo plano ni con ella abierta |
| La notificación aparecía **dos veces** | El arreglo anterior, probado en dev | Contar las notificaciones, no solo comprobar que llega alguna |
| Cuatro personas constaron como «no le llegó» teniendo todo bien | Mirar Entregas del primer aviso a la planta | Revisar Entregas **después de cada envío real**, no solo tras las pruebas de laboratorio |
| El número del icono solo subía, nunca bajaba | Tres ingresos y un aviso: marcaba 3 con 1 sin leer | **Abrir la aplicación y mirar si el número se corrige solo.** Si no baja, el aviso no está llegando al worker |
| Entrar con Google falla en la PWA de iOS | Cerrar sesión y volver a entrar desde el iPhone | Probar el ingreso **cerrando sesión y volviendo a entrar**, no solo la primera vez |
| La insignia decía 3 con un solo mensaje sin leer | Varios ingresos seguidos, luego un aviso | Entrar **varias veces** antes de mandar el aviso: cada ingreso deja un token más |
| La insignia decía 2 con un solo mensaje sin leer | Activar notificaciones y mandarse el primer aviso | Activar el permiso **y mirar el icono antes de mandar nada**: tiene que quedar en cero |
| El despliegue dio **verde** con 18 de 19 Functions caídas | Contar los endpoints después de estrenar producción | **Contar** lo desplegado contra lo que el código publica, en vez de creerle al color del trabajo |
| El manual mandaba a instalar el ambiente de **desarrollo** | Revisar el manual antes de publicarlo en producción | Abrir el manual **desde el ambiente donde se va a publicar** y seguir sus pasos al pie de la letra |
| Una recarga masiva reseteaba a quien ya había entrado | Cargar el CSV completo por segunda vez | Cargar la lista **dos veces** y revisar el estado de quien ya entró |
| La carga decía «17 creadas» donde 16 ya existían | Mirar el mensaje después de recargar | Comparar el número que anuncia con el que había antes |
| Registrar un aparato se anotaba como «alta de usuario» | Filtrar la bitácora por «Altas de usuario» | Contrastar el filtro contra la lista real de usuarios |
| La insignia del icono no aparecía nunca en iPhone | Instalar la aplicación y mandarse un aviso | Probar la insignia **en el aparato instalado**, no solo con pruebas |
| La insignia decía 3 donde había 1 mensaje | Un aviso que necesitó sus reintentos de entrega | Comprobar el número **después de un reintento**, no solo tras una entrega limpia |
| La bandeja tardaba segundos en mostrar el aviso nuevo | Abrir la aplicación al recibir uno | Cronometrar **desde que se abre hasta que aparece**, no solo que aparezca |
| Un mensaje abierto se veía igual que uno cerrado | Leer cuatro avisos seguidos en el celular | Abrir un mensaje **y mirar la lista**, no solo el mensaje |
| La separación del detalle no se veía en los ya leídos | Abrir un mensaje viejo, sin nada pendiente | Probar cada cambio visual **en los cuatro estados**, no solo en el que se estaba mirando |
| La bandeja no abría con una cuenta de catedrático | Entrar con un catedrático real | Recorrer **cada ronda** con una cuenta de cada rol, no solo con la de coordinación |
| Un icono nuevo tardaba una semana en aparecer | Un despliegue con un botón nuevo | Comprobar los cambios en la **aplicación instalada**, no solo en una pestaña |
| Girar el teléfono borraba el mensaje a medio escribir | Redactar en el celular | Girar el aparato **en mitad de cada formulario** |
| iOS decía «notificaciones bloqueadas» estándolo | Abrir la aplicación varias veces seguidas | Reabrir la aplicación instalada tres veces y mirar la tarjeta |

> **El del despliegue en verde es el más peligroso.** Un despliegue que se cae
> ruidosamente es un problema; uno que se cae en silencio y se declara exitoso
> es peor, porque nadie va a mirar. `firebase deploy` avisó de las dieciocho
> fallas con un ⚠ y salió con código 0, así que el trabajo apareció en verde y
> el pipeline siguió adelante a desplegar el hosting. Producción quedó con la
> aplicación entera y un solo endpoint vivo. Ahora hay un paso que cuenta lo
> desplegado contra lo que el código publica y falla si falta algo.

> **El del manual es el más silencioso de la lista.** La dirección del sitio
> estaba escrita a mano en dieciocho sitios, y era la de desarrollo. Publicado
> en producción, el manual le habría dicho a cada catedrático que instalara el
> ambiente de pruebas. La aplicación se ve idéntica en los tres ambientes, así
> que nadie lo habría notado hasta preguntarse por qué no le llegan los avisos
> que sí llegaron a los demás. Nada de esto falla: simplemente sale mal.

> **Tres de ellos salieron del mismo gesto: repetir algo.** Cargar la
> misma lista dos veces, entrar dos veces, registrar el aparato dos veces. El
> guion recorre cada paso una vez y da por hecho que repetirlo da lo mismo, y
> casi siempre da lo mismo — hasta que hay estado de por medio. Todo paso que
> escriba algo merece hacerse **dos veces seguidas** y comprobar que la segunda
> no deshace la primera.

> **Las notificaciones en iOS llevan seis defectos, y los seis los encontró una
> persona con el teléfono en la mano.** Cuatro de la insignia, uno de que no
> notificaba con la aplicación cerrada, y uno de que notificaba dos veces. Los
> seis vivían enteros en el service worker, que no tiene ni una prueba
> automatizada (DT-17). Los dos últimos se aislaron comparando **caminos que
> solo se diferencian en el estado de la aplicación**: abierta contra cerrada.
> Ese contraste es la herramienta más útil que ha dado este guion, y por eso el
> paso 3.26 exige cerrarla del todo en vez de dejarla en segundo plano.

> **La insignia lleva cuatro defectos, y los cuatro los encontró una persona.**
> No aparecía nunca; luego decía 3 donde había 1; luego 2 donde había 1; luego
> solo subía y nunca bajaba, porque el aviso de la aplicación se iba al service
> worker equivocado. Los tres
> vivían enteros dentro del service worker, que no tiene ni una prueba
> automatizada, y las 307 pruebas de Flutter y las 261 de Functions estuvieron
> en verde durante los tres. Está registrado como **DT-17**. Mientras no se
> pague, estos pasos hay que hacerlos **en un teléfono con la aplicación
> instalada**: en el escritorio, dos de los tres no se reproducen.

> **La insignia merece una nota aparte.** El código llamaba a
> `clearAppBadge()` cuando `registration.getNotifications()` daba cero. En
> Android esa lista trae las notificaciones que siguen en pantalla y todo
> cuadraba; en iOS devuelve vacío para las que muestra el propio service worker,
> así que cada aviso que llegaba **apagaba** la insignia en lugar de encenderla.
> Ninguna prueba podía verlo: la lógica de conteo era correcta y estaba probada,
> y lo que fallaba era una suposición sobre el navegador. Solo aparece con la
> aplicación instalada en un iPhone de verdad, que es exactamente el escenario
> que el guion daba por cubierto.

> **El más caro de todos es el de los roles.** Todas las rondas se recorrieron
> con cuentas de coordinación, que pueden leer los mensajes sin condiciones; la
> pantalla del catedrático nunca se ejecutó con un catedrático. Una prueba con
> el rol equivocado no es media prueba: es ninguna.

## Certificación del ambiente de calidad

Antes de que QA sirva para probar el sistema, hay que probar el ambiente. Un fallo de
aprovisionamiento se disfraza de fallo de la aplicación y se persigue durante horas en el
lugar equivocado, así que estas comprobaciones se hacen primero y se dejan escritas.

Ejecutadas contra `sian-umg-bdm-qa` el 24 de agosto de 2026:

| # | Qué se comprueba | Cómo | Resultado |
|---|---|---|---|
| C-1 | Las reglas de seguridad están puestas | Leer `mensajes` sin autenticar por REST | `PERMISSION_DENIED` |
| C-2 | Las 25 Functions existen y arrancaron | Listar funciones de `us-central1` | 25 de 25 en estado `ACTIVE` |
| C-3 | Las Functions rechazan a quien no se identificó | `POST` a `activarSesion` sin token | HTTP 401, `UNAUTHENTICATED` |
| C-4 | El navegador puede llamarlas | `OPTIONS` con `Origin` de QA | HTTP 204 |
| C-5 | El despachador quedó programado | Listar jobs de Cloud Scheduler | 1 job, cada minuto, `ENABLED` |
| C-6 | La aplicación servida apunta a QA | Leer `/firebase-config.js` del sitio | `projectId: 'sian-umg-bdm-qa'` |
| C-7 | La aplicación arranca de verdad | Abrir el sitio y mirar la consola | Pantalla de ingreso, consola sin errores |
| C-8 | Los manuales y sus imágenes se sirven | Pedir las dos portadas y tres capturas | HTTP 200, `image/png`, tamaño correcto |
| C-9 | Los manuales no se quedan cacheados | Leer la cabecera de `/manuales/` | `cache-control: no-cache` |
| C-10 | La base arranca limpia | Contar documentos de las seis colecciones | `invitaciones` 2 · todo lo demás 0 |
| C-11 | Solo entran los dos usuarios previstos | Leer `invitaciones` | COORDINADOR y CATEDRATICO, uno cada uno |
| C-12 | El código que se desplegó pasa sus pruebas | `npm test`, `flutter test`, lint, analyze | 257 + 290 pruebas, sin hallazgos |
| C-13 | La clave VAPID viaja en el paquete servido | Buscarla dentro de `main.dart.js` ya publicado | presente |
| C-14 | El proveedor de Google quedó habilitado | Consultar `defaultSupportedIdpConfigs` | `google.com` activo |
| C-15 | Google acepta la URL de retorno | Pedir el `authorize` de Google con el `redirect_uri` de QA | HTTP 302 a la pantalla de acceso |

**C-6 no es una formalidad.** El script que genera la configuración cargaba `.env.local`
por encima de las variables exportadas, así que el primer paquete compilado «para QA»
apuntaba a desarrollo y no lo decía. Se detectó porque esta comprobación existe. Mientras
haya más de un ambiente, verificar contra cuál habla el paquete servido es parte del
despliegue, no un extra.

**C-15 tampoco es una formalidad.** En desarrollo, cambiar el dominio de autenticación
dejó el ingreso con Google roto con un `Error 400: redirect_uri_mismatch`, y el síntoma
aparece recién al pulsar el botón, con una cuenta real. La comprobación pide a Google el
`authorize` con la URL de retorno del ambiente y mira si responde: si el `redirect_uri`
no estuviera registrado, Google contesta el error ahí mismo, sin necesidad de entrar con
ninguna cuenta.

Lo que esta certificación **no** cubre es el recorrido completo con cuentas reales:
entrar, redactar, enviar, recibir la notificación en el aparato y confirmar la lectura.
Eso son las rondas 1 a 5, y se recorren con una cuenta de cada rol —la ronda que se
recorrió solo con coordinación fue la que dejó pasar el defecto más caro del proyecto.

---

## Probar que la notificación abre lo que la originó (C-6, DT-35)

Cada paso se prueba con la app **cerrada**, **en segundo plano** y **abierta en otra
pantalla**, en iPhone y en Android.

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| C6-1 | Tocar la notificación de un aviso nuevo | Se abre **el detalle de ese aviso** |
| C6-2 | Como catedrático, responder un aviso. Quien lo envió toca la notificación de la respuesta | Se abre **Respuestas**, con ese aviso desplegado y la respuesta a la vista |
| C6-2b | Repetir C6-2 y C6-3 con el aviso en **«Sin confirmar»** y en **«Leídos»**, y con la app dejada en otra pantalla (por ejemplo, Alcance o el filtro «Todos») | Lleva **a esa respuesta** en todos los casos, sin importar el filtro del aviso ni la pantalla de partida. Es el caso que delató el fallo |
| C6-3 | Quien envió el aviso contesta. El catedrático toca esa notificación | Se abre **la conversación** dentro de ese aviso |
| C6-6 | Con el aviso ya **confirmado** o en «Leídos», quien lo envió contesta. El catedrático abre SIAN (tocando la notificación o no) | El aviso aparece en **«Sin leer»** con «Respuesta nueva de quien lo envió», y cuenta en la pestaña y en el icono. Al desplegarlo se ve la respuesta; al salir, el aviso vuelve a «Leídos» y sigue confirmado. Solo le pasa a quien recibió la respuesta (1.6.15) |
| C6-4 | Con la app abierta redactando algo, tocar una notificación | La app pasa al frente y abre el destino **sin recargarse** |
| C6-5 | Tocar la notificación de prueba del registro del aparato | Abre la bandeja, como antes |
| C6-7 | **iPhone (1.6.20).** Con la app en segundo plano unos minutos (que iOS la congele), tocar la notificación de una respuesta. Repetir tres veces, una con la app cerrada del todo | Lleva **a esa respuesta** en los tres casos, a lo sumo en unos segundos. Después, en Alcance → Fallos de los aparatos: si aparece «Abrir lo que se tocó en una notificación (diagnóstico)», anotar el detalle (intento y milisegundos) en la ficha DT-35 |

## Probar App Check en modo observación (DT-33, 1.6.9)

Solo en un ambiente donde ya se dio de alta la clave (documento 11, «App Check»).

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| AC-1 | Abrir la app instalada en iPhone y en Android, y en la computadora; entrar y mirar la bandeja | Todo igual que antes: ningún aviso, ninguna demora nueva |
| AC-2 | Enviar un aviso, responderlo y abrir Alcance | Funciona igual |
| AC-3 | En el Explorador de registros, filtrar las llamadas de los últimos 30 minutos por `jsonPayload.verifications.app` | Las de los pasos anteriores dicen **`VALID`**; las de aparatos en una versión anterior a 1.6.9, `MISSING` |
| AC-4 | Abrir la app con reCAPTCHA bloqueado (por ejemplo, con un bloqueador de anuncios en la computadora) | Arranca y funciona; esas llamadas dicen `MISSING`. Así se ve en la observación qué se quedaría fuera al exigirlo |

## Probar el reporte de fallos del aparato (DT-34, 1.6.10)

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| RF-1 | Abrir Alcance sin haber provocado nada | «Ningún aparato reportó fallos en las últimas 24 horas.» (o los reales, si los hay) |
| RF-2 | En Chrome de la computadora: herramientas de desarrollo → **Red** → bloquear solicitudes con el patrón `*registrarDispositivo*`; recargar SIAN y tocar «Activar notificaciones». Quitar el bloqueo y recargar Alcance | Aparece «El registro para recibir avisos», con **Computadora** y la versión 1.6.10. El reporte sale aunque el registro falle: va a otra función |
| RF-3 | Leer el detalle del fallo en Alcance | No contiene correos, nombres ni números largos |
| RF-4 | Provocar el mismo fallo tres veces seguidas | Cuenta **una** vez: el aparato no insiste antes de 10 minutos |
| RF-5 | En la consola de Firestore, mirar `fallos_aparato` | Documentos con `aparato` al azar, sin uid ni correo |

## Probar la carga inicial (S-7, 1.6.11)

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| CI-1 | Tras desplegar, abrir `https://<proyecto>.web.app/version.json` | Dice 1.6.11 |
| CI-2 | Abrir SIAN instalada en el iPhone, cerrarla del todo y volver a abrirla | Abre igual o más rápido que la 1.6.10; todo se ve bien (escudo, letra, iconos) |
| CI-3 | En Chrome de la computadora, herramientas de desarrollo → Red, recargar dos veces | En la segunda, `main.<huella>.dart.js`, el escudo y las Urbanist salen «(memory cache)» o «(disk cache)» |
| CI-4 | Publicar una versión nueva y pulsar «Actualizar» | Se carga la nueva: el nombre del paquete cambió |

## Probar las plantillas de avisos (RF-MSG-14, 1.6.13)

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| PL-1 | Como coordinación, Mensajes → **Usar plantilla** | Aparecen las seis incluidas, con buscador |
| PL-2 | Elegir «Simulacro de evacuación» y pulsar enviar sin tocar nada | No deja: «Complete lo que está entre corchetes: [día], [hora]» |
| PL-3 | Completar el día y la hora y enviar a sí mismo | Sale y llega como cualquier aviso, con confirmación de lectura |
| PL-4 | Escribir algo, pulsar **Guardar como plantilla**, darle nombre | «Plantilla … guardada»; aparece en **Guardadas** para otra cuenta de coordinación o administración |
| PL-5 | Con texto escrito, elegir una plantilla | Pregunta si reemplazar; «Cancelar» deja lo escrito |
| PL-6 | Como administradora **sin** permiso de urgentes, abrir la lista | No aparece «Evacuación inmediata» |
| PL-7 | Borrar una plantilla guardada | Pide confirmación y desaparece para todos |

## Probar las listas cortas (1.6.16)

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| LC-1 | Abrir **Respuestas** con más de 10 conversaciones | Se ven 10 y «Mostrando 10 de N»; «Ver más» trae 10 más |
| LC-2 | Abrir **Alcance** | Las dos listas aparecen plegadas con su número; el resumen y «Enviar recordatorio» se ven sin desplegar |
| LC-3 | Tocar cada encabezado | Se abre la lista; retirar un registro sigue funcionando |
| LC-4 | En **Respuestas**, en el teléfono, bajar hasta el final y volver a subir varias veces, con avisos abiertos y plegados | El desplazamiento no se traba en ningún punto, tampoco al llegar arriba; lo abierto sigue abierto (1.6.17) |
| LC-5 | En Respuestas, tocar el título de un aviso | Se pliega o despliega; los que tienen algo sin leer arrancan abiertos |

## Probar el mantenimiento de 1.5.13

| # | Paso | Qué debe ocurrir |
|---|------|------------------|
| N-1 | Tras desplegar, revisar el runtime de las funciones del ambiente | Las 25 en **nodejs22** |
| N-2 | Mandar un aviso a un iPhone y a un Android con la app en 1.5.13 | Llega por Web Push directo en segundos, igual que antes: el cifrado cambió de Node, no de comportamiento |
| N-3 | Responder un aviso y ver Alcance | Funcionan igual |
| N-4 | `python3 scripts/configurar-respaldos.py <proyecto> --revisar` | Todo «ya está» |
| N-5 | Después del primer domingo, restaurar un respaldo de desarrollo en una base nueva (documento 11) | Los documentos de la base restaurada coinciden con los de ese día. Borrar la base temporal al terminar. **Hecho el 10/10/2026: 1 578 de 1 578 idénticos** |

## Probar la versión a la vista

| # | Paso | Qué debe ocurrir |
|:--:|------|------------------|
| V-1 | Abre la aplicación y baja hasta el final de la bandeja | Dice **SIAN 1.5.0** |
| V-2 | Abre `https://<ambiente>.web.app/version.json` | Trae `"version": "1.5.0"`, el mismo número |
| V-3 | Con una versión anterior instalada, despliega una nueva y vuelve a abrir | Arriba aparece la tarjeta **«Hay una versión más reciente»** con el botón Actualizar |
| V-4 | Pulsa **Actualizar** | Recarga y el pie ya dice la versión nueva |
| V-5 | Entra como coordinación a **Alcance** | Cada persona de la lista muestra su versión; las que no coinciden con la publicada van en dorado |
| V-6 | En **Alcance**, baja hasta **Versión de la aplicación** | Dice cuántas personas tienen algún aparato sin la versión publicada y lista cada aparato atrasado con su versión y última actividad. Quien está al día no sale |
| V-7 | Actualiza uno de esos aparatos y recarga Alcance | Ese aparato desaparece de la lista |
| V-7b | Reinstala la app en un aparato ya actualizado (queda el registro anterior) y recarga Alcance | La persona **no** sale como atrasada; debajo del resumen aparece «Además hay 1 registro de una instalación anterior…» |
| V-9 | Como coordinación, en Alcance → «Versión de la aplicación», toca la papelera de un aparato y confirma | Desaparece de la lista; en la bitácora queda «Retirado desde Alcance» con tu nombre. La administradora no ve la papelera |
| V-10 | Toca **Enviar recordatorio a estas N personas** | Se abre Mensajes en «Personas concretas» con esas personas y el texto sugerido, que se puede cambiar |
| V-11 | Deja un registro viejo de reinstalación sin tocar 14 días (o simúlalo en desarrollo) | La sonda diaria lo retira con «Retirado por una instalación más reciente del mismo aparato» |
| V-8 | Abre el manual → **Notas de la versión** | La primera sección es la versión que dice el pie de la bandeja, marcada **Actual**; los dos manuales enlazan a esta página |

## Probar que el canal se repara solo (DT-23)

Hace falta un **Android con la aplicación instalada**. En iPhone estos pasos no aplican:
la API de revisión periódica no existe ahí, y el canal se sigue renovando al abrir.

| # | Paso | Qué debe ocurrir |
|:--:|------|------------------|
| S-1 | Instala e inicia sesión en Android | En Firestore, su dispositivo queda con `versionApp` y, al poco, con `canalRevisadoEn` o `webPush` |
| S-2 | En Chrome → Configuración del sitio → Notificaciones, **quita y vuelve a dar** el permiso | El worker se resuscribe solo y el registro queda con `suscripcionRotadaEn` y `tokenPendienteDeRenovar` |
| S-3 | Sin abrir la aplicación, mira **Alcance** | Esa persona aparece con su registro caducado, **sin necesidad de haber perdido un aviso** |
| S-4 | Abre la aplicación en el teléfono | El registro se renueva y desaparece de Alcance |
| S-5 | Manda un aviso y revisa la bitácora si alguien falla | Aparece `DISPOSITIVO_RETIRADO` con el motivo, no solo en los registros técnicos |
| S-6 | Entra con un aparato nuevo en un ambiente **con llaves propias** | Su registro queda con `webPush` y **sin** `tokenFCM`: se suscribió con nuestra llave |
| S-7 | Mándale un aviso | Le llega igual. En el reporte cuenta como entregado, y el acuse funciona como siempre |
| S-8 | Con la aplicación abierta, mándale otro | Sale la tarjeta dentro de la aplicación **y** la notificación del sistema: con la vía propia, quien avisa a la pantalla es el worker |
| S-9 | Un aparato de antes, con token de FCM | Sigue recibiendo por FCM. Cada aparato usa **una sola** vía, nunca las dos |
| S-10 | Android con la app instalada y notificaciones activas: abre la bandeja | Sale **una vez** la tarjeta «Un ajuste más para que los avisos lleguen al momento», con los tres pasos. «Ya lo activé» la retira y no vuelve. En iPhone, computadora o Android sin instalar **no** sale |
| S-11 | En ese Android, con «Permitir uso en segundo plano» **apagado**, deja la pantalla apagada 5 minutos y manda dos avisos | Llegan tarde, de golpe y con cabecera «Chrome» — es la falla que la guía previene. Ojo: el panel puede decir «se mostró» antes de que se vean (DT-31) |
| S-12 | Enciende el ajuste y repite S-11 | Llegan en segundos y a nombre de **SIAN** |

## Probar que se sabe si la notificación se mostró (DT-31, C-5)

| # | Paso | Qué debe ocurrir |
|:--:|------|------------------|
| A-1 | Manda un aviso a un teléfono con la aplicación instalada y las notificaciones activas | La notificación aparece, y en el panel el aviso dice **«Se mostró en 1 de 1 aparatos»** |
| A-2 | Apaga las notificaciones de SIAN en los ajustes del **sistema** (no en el navegador) y manda otro aviso | El aviso consta entregado y **no** se muestra. El panel dice «Se mostró en 0 de 1» |
| A-3 | Abre el detalle de ese aviso en el panel | Esa persona aparece como **«Su aparato no lo mostró»**, distinta de «No lo ha abierto» |
| A-4 | Espera diez minutos sin abrir la aplicación | Llega un **segundo** empujón del mismo aviso. Solo uno: no hay un tercero |
| A-5 | Vuelve a encender las notificaciones y abre la bandeja del catedrático | Aparece la tarjeta «… llegó a este aparato y no te lo mostró», con el botón de prueba |
| A-6 | Pulsa **Enviarme una de prueba** | Llega la notificación de prueba |
| A-7 | Mira un aviso enviado **antes** de C-5 | No dice nada de mostrados: de esos no se mide nada |

## Probar las respuestas a un aviso (DT-27)

Hacen falta **dos aparatos** o dos sesiones: una de catedrático y una de quien emite. Lo
que más importa comprobar no es que la conversación funcione, sino quién NO la ve.

| # | Paso | Qué debe ocurrir |
|:--:|------|------------------|
| R-1 | Como catedrático, abre un aviso recibido | Bajo el mensaje, un botón **Responder a …** |
| R-2 | Escribe y envía | El cuadro se vacía y la respuesta aparece arriba, con tu nombre y la hora |
| R-3 | Pulsa enviar dos veces seguidas | Se guarda **una** sola respuesta |
| R-4 | Como emisor, mira el menú | Un número junto a **Respuestas** |
| R-5 | Abre **Respuestas** | El aviso, con «1 conversación · 1 sin leer» y el nombre de quien respondió |
| R-6 | Abre la conversación y contesta | El número desaparece; al catedrático le llega una notificación |
| R-7 | Entra con **otro catedrático** que recibió el mismo aviso | No ve nada de esa conversación, ni dentro del aviso |
| R-8 | Entra como **auditor** o como otro coordinador | La sección Respuestas no existe para el auditor; el otro coordinador no ve las conversaciones de un aviso ajeno |
| R-9 | Desde Entregas, en el aviso propio | Una línea «N respuestas» que abre las conversaciones de ese aviso |
| R-10 | Manda dos respuestas seguidas desde dos catedráticos | Al emisor le llega **una** notificación, no dos (la segunda se pliega diez minutos) |

## Probar en Android: dos cosas que despistan y no son defectos

Anotado el 10 de septiembre de 2026, después de perder un rato con las dos.

### Tras cambiar iconos o manifiesto, esperar a que Android regenere la aplicación

Android no instala un acceso directo: genera un **WebAPK**, una aplicación de verdad. Cuando
el manifiesto cambia, Chrome la regenera, y eso tarda.

Mientras tanto las notificaciones se atribuyen a «Chrome · sitio» en vez de a la aplicación,
y **la insignia no funciona**. Parece un defecto y no lo es.

Comprobarlo en `chrome://webapks`:

```
  Update Status: Pending                         ← todavía no terminó
  Last Update Completion Time: ...1969           ← nunca completó
```

Se resuelve cerrando la aplicación y el navegador y volviendo a abrir. Antes de dar por roto
el contador en Android, mirar esto (DT-29).

### Al instalar, elegir «Instalar» y no «Crear acceso directo»

El menú de Chrome ofrece «Instalar y crear acceso directo», y según la versión puede abrir un
diálogo con dos opciones. **Solo la instalación genera el WebAPK**; el acceso directo no
recibe insignia y sus notificaciones vienen del navegador.

Señal de que salió bien: al abrirla **no se ve la barra de direcciones**.

### No mandar avisos de prueba en ráfaga con títulos repetidos

Chrome tiene detección de notificaciones abusivas. Varios avisos titulados «Nuevo mensaje no
11, 12, 13» en pocos minutos, sin abrir ninguno, la disparan: aparece «Posible spam» con un
botón de **anular suscripción** bien visible.

En pruebas es un incordio. En producción, quien lo toque por error deja de recibir avisos sin
saberlo (DT-30). Las pruebas de volumen van en desarrollo, y con títulos que se parezcan a
un aviso real.

## Probar las facultades por sede (2.0.6)

Con una cuenta de superadministrador y otra de coordinación en una sola sede.

| Paso | Acción | Resultado esperado |
|---|---|---|
| F-1 | Superadministrador: Catálogos → **Facultades de la UMG** → Agregar «Psicología» | Aparece en la lista; en la bitácora, «Facultad «Psicología» (catálogo): alta» |
| F-2 | Superadministrador: **Facultades que ofrece cada sede** → elegir Villa Nueva → marcar Psicología | «Psicología: se ofrece en Villa Nueva.» |
| F-3 | Coordinación: Catálogos → **Facultades de su sede** | No hay «Agregar facultad»; se ven las de la lista de la UMG con casillas |
| F-4 | Superadministrador: Usuarios → una persona de Villa Nueva → Sedes → Cambiar | Debajo de Villa Nueva, «Facultades en Villa Nueva» con solo las que ofrece; marcar Psicología y guardar |
| F-5 | Coordinación (o superadministrador) de Villa Nueva: desmarcar Psicología en lo que ofrece la sede | No se retira: «La tiene 1 persona en esta sede. Primero quítesela en Usuarios; después retírela de la sede.» (si la usa un grupo, también lo dice) |
| F-6 | Quitarle Psicología a esa persona y repetir F-5 | Se retira: «Psicología: ya no se ofrece en Villa Nueva.» |
| F-7 | Superadministrador: desactivar en la lista de la UMG una facultad que alguna sede ofrece | No se desactiva: dice qué sedes la ofrecen |
| F-8 (2.0.7) | En Boca del Monte, abrir Grupos → Nuevo; cambiar arriba a Villa Nueva y volver a Grupos → Nuevo | En Villa Nueva aparecen las personas de Villa Nueva (María), no las de Boca del Monte |
| F-9 (2.0.7) | En una sede con dos facultades, Grupo nuevo → Facultad: Psicología | Solo aparecen quienes tienen Psicología en esa sede |
| F-10 (2.0.7) | Quitarle la facultad a un miembro de ese grupo y abrir el grupo | Aviso «Un miembro ya no es de esta sede con la facultad del grupo» y botón Quitarlos; al redactar a ese grupo, el conteo dice «1 que ya no tienen la facultad del grupo» |
| F-11 (2.0.8) | Con una cuenta de catedrático en Boca del Monte y Villa Nueva, en el teléfono, abrir la bandeja | Arriba: «Está en la sede …» y sus facultades; solo los avisos de esa sede |
| F-12 (2.0.8) | Enviar un aviso urgente desde Villa Nueva a esa persona mientras está en Boca del Monte | Debajo de la sede: «En Villa Nueva: 1 sin leer, 1 urgente sin confirmar»; al tocarlo pasa a Villa Nueva |
| F-13 (2.0.8) | Tocar la notificación de un aviso de la otra sede | La aplicación cambia a esa sede y abre el aviso |
| F-14 (2.0.9) | Con una cuenta que coordina en dos sedes, abrir Bitácora, Usuarios → Invitaciones y Respuestas; cambiar de sede | Cada una muestra solo lo de la sede de trabajo, y cambia al cambiar de sede |
| F-15 (2.0.10) | Enviar un aviso desde Villa Nueva a una persona que está en dos sedes y a otra que está solo en Villa Nueva | A la primera la notificación dice «Villa Nueva · …»; a la segunda, solo el título |
| F-16 (2.0.11) | Superadministrador: Catálogos → Sedes → desactivar Villa Nueva mientras María solo está en Villa Nueva | No se desactiva: «“Villa Nueva” es la única sede activa de 1 persona: María…»; el mensaje se queda unos 10 segundos. Si María está también en Boca del Monte, sí se desactiva |
| F-17 (2.0.12) | Bitácora en Boca del Monte y luego en Villa Nueva; filtrar por «Inicios de sesión» | En cada sede, los inicios de sesión y aparatos de su gente; los cambios de grupos e invitaciones hechos en cada sede, en la suya. Aparece un asiento «Migración 2.0-f…» en Boca del Monte |
| F-18 (2.0.13) | Poner a una persona como catedrática en Boca del Monte y coordinadora en Villa Nueva; entrar con ella | En Boca del Monte ve su bandeja; al cambiar a Villa Nueva (botón de la sede) ve el panel de coordinación; al volver, otra vez la bandeja |
| F-19 (2.0.14) | Con la cuenta del caso F-18, recorrer en Villa Nueva Usuarios, Grupos, Mensajes, Entregas, Respuestas, Bitácora e Invitaciones; luego cambiar a Boca del Monte y abrir la bandeja | Ninguna pantalla muestra un error de permisos; en Villa Nueva solo aparece lo de Villa Nueva |
| F-20 (2.0.15) | Con la cuenta del caso F-18, en Villa Nueva: usar una plantilla, adjuntar una imagen, enviar y abrir el detalle en Entregas | Funciona todo; antes se negaba por ser catedrática en su sede principal |
| F-21 (2.0.15) | Con una coordinación que no sea superadministradora, abrir en Usuarios a alguien que también está en otra sede | «Cuenta activa» y «Recibe avisos» bloqueadas, con «También está en otra sede: lo cambia un superadministrador» |
| F-22 (2.0.16) | En Villa Nueva, guardar una plantilla; cambiar a Boca del Monte y abrir «Usar plantilla» | La de Villa Nueva no aparece en Boca del Monte, ni al revés; las que trae SIAN, en las dos |
| F-23 (2.0.17) | Coordinación de la sede: Usuarios → un catedrático de Sistemas → «Coordina una facultad» → Psicología. Entrar con esa cuenta | Ve el panel (no solo la bandeja), con «Coordina Psicología» en la cuenta; sin Catálogos |
| F-24 (2.0.17) | Con esa cuenta, Mensajes | No está «Todos»: «Toda mi facultad», con Psicología elegida. El conteo es el de la gente de Psicología de esa sede |
| F-25 (2.0.17) | Con esa cuenta, Usuarios: invitar un correo nuevo y otro de alguien que ya está en la sede; abrir una ficha | El nuevo queda invitado a Psicología; el otro, agregado. En la ficha solo están las facultades, sin rol ni cuenta |
| F-26 (2.0.17) | Con esa cuenta, Grupos, Entregas, Alcance y Bitácora | Solo lo de Psicología. Ninguna pantalla muestra un error de permisos |
| F-27 (2.0.17) | La coordinación de la sede le quita la coordinación | A la siguiente acción se le niega; al volver a abrir SIAN, ve su bandeja |
