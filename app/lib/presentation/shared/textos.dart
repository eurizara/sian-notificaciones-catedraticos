/// SIAN — Textos de la interfaz.
///
/// RNF-21: la interfaz está en español, y los textos residen en archivos de
/// recursos, **nunca incrustados en el código**. Que hoy solo exista un idioma
/// no cambia la regla: agregar otro debe ser añadir un archivo, no refactorizar
/// la aplicación (deuda DT-09, en estado mitigado precisamente por esto).
library;

import 'package:flutter/material.dart' show IconData, Icons;

import '../../core/audio/grabacion.dart';
import '../../domain/politica_contrasena.dart';
import '../../infrastructure/firebase/repositorio_catalogos.dart';

abstract final class Textos {
  // --- Identidad -----------------------------------------------------------
  /// Nombre corto del sistema, con la sede que le da alcance.
  static const String nombreApp = 'SIAN UMG-BDM';

  static const String nombreCompleto =
      'Sistema Institucional de Avisos y Notificaciones';

  static const String institucion = 'Universidad Mariano Gálvez de Guatemala';
  static const String sede = 'Sede Boca del Monte';

  /// Lema institucional que aparece en el escudo.
  static const String lema =
      'Y conoceréis la verdad, y la verdad os hará libres';

  // --- Inicio de sesión ----------------------------------------------------
  static const String etiquetaCorreo = 'Correo institucional';
  static const String etiquetaContrasena = 'Contraseña';
  static const String mostrarContrasena = 'Mostrar contraseña';
  static const String ocultarContrasena = 'Ocultar contraseña';
  static const String botonEntrar = 'Entrar';
  static const String botonOlvideContrasena = '¿Olvidaste tu contraseña?';
  static const String botonSalir = 'Cerrar sesión';

  /// Recarga de verdad, la del navegador: descarta lo acumulado y trae la
  /// versión desplegada más reciente, que en una aplicación instalada puede
  /// llevar días sin renovarse.
  static const String botonRecargar = 'Recargar la aplicación';

  /// El nombre del botón del manual, que es también lo que lee el lector de
  /// pantalla. Dice que se abre aparte porque un cambio de contexto sin anunciar
  /// desorienta (WCAG 3.2.5): quien no ve la pantalla tiene que saber que ahora
  /// hay dos pestañas y dónde quedó la aplicación.
  static const String botonManual = 'Manual de usuario (se abre en una pestaña nueva)';

  /// Instalada, el manual se abre en la misma ventana: prometer una pestaña
  /// nueva sería describir algo que no va a pasar.
  static const String botonManualInstalada =
      'Manual de usuario (se abre aquí, con un botón para volver)';

  // --- Apariencia (DT-21) ----------------------------------------------------

  /// El nombre del botón incluye lo que está elegido: quien usa un lector de
  /// pantalla oye el estado sin tener que abrir el menú para averiguarlo.
  static String botonApariencia(String elegido) => 'Apariencia: $elegido';
  static const String apariencia = 'Apariencia';

  /// El botón de la cuenta en el teléfono. Dice quién está dentro, porque en
  /// pantalla estrecha el nombre no cabe en la barra, y qué hay dentro.
  static String botonCuenta(String nombre, String rol) =>
      'Tu cuenta: $nombre ($rol). Apariencia y cerrar sesión';

  /// «Dispositivo» y no «sistema»: «sistema» se confunde con SIAN, que para
  /// quien lo usa también es «el sistema».
  static const String temaSistema = 'Igual que el dispositivo';
  static const String temaClaro = 'Claro';
  static const String temaOscuro = 'Oscuro';

  // --- Distintivo de ambiente (DT-20) ----------------------------------------

  /// Etiqueta de la banda que avisa en qué ambiente se está.
  ///
  /// Dice «no es producción» antes que el nombre del ambiente, porque eso es lo
  /// que hay que saber en el segundo que se mira. Cuál de los dos es, después.
  static const String ambienteDesarrollo = 'NO ES PRODUCCIÓN · Desarrollo';
  static const String ambienteCalidad = 'NO ES PRODUCCIÓN · Calidad (QA)';
  static const String ambienteDesconocido = 'NO ES PRODUCCIÓN · ambiente sin identificar';

  // --- Dispositivos que necesitan atención (DT-22) ----------------------------

  static const String seccionCanal = 'Alcance';
  static const String seccionCanalTitulo = 'Dispositivos que necesitan atención';
  static const String seccionCanalDescripcion =
      'Quién no recibiría un aviso si se enviara ahora mismo, y qué le hace '
      'falta a cada uno. Ordenado por gravedad: primero quien no puede recibir '
      'nada. Solo aparece quien tiene algo que corregir.';

  /// El resumen que encabeza la pantalla de Alcance.
  ///
  /// ──────────────────────────────────────────────────────────────────────────
  /// Se leyó al revés, y por eso está escrito con este cuidado.
  /// ──────────────────────────────────────────────────────────────────────────
  ///
  /// La primera versión decía «Los 1 catedráticos pueden recibir avisos» cuando
  /// había un solo destinatario y todo estaba bien. El coordinador lo entendió
  /// como «1 catedrático no puede recibir» — exactamente lo contrario.
  ///
  /// La concordancia rota es lo que lo provocó: «Los 1» obliga a releer, y al
  /// releer se busca sentido en las palabras sueltas —«1», «catedráticos»— antes
  /// que en la frase. Un resumen que se puede entender del revés no informa: da
  /// una impresión, y la impresión puede ser la contraria del dato.
  ///
  /// Dice «personas» y no «catedráticos» porque no todos lo son: quien recibe
  /// avisos lo decide una bandera por persona, y un coordinador que además da
  /// clases entra en la cuenta. Llamarlos a todos catedráticos era la misma
  /// inexactitud que ya había hecho que esta pantalla contara sobre la población
  /// equivocada.
  static String canalResumen(int cuantos, int total) {
    if (total == 0) {
      return 'Todavía no hay nadie configurado para recibir avisos.';
    }
    if (cuantos == 0) {
      return total == 1
          ? 'La única persona que recibe avisos está al día.'
          : 'Las $total personas que reciben avisos están al día.';
    }
    return cuantos == 1
        ? '1 de $total no recibiría un aviso enviado ahora.'
        : '$cuantos de $total no recibirían un aviso enviado ahora.';
  }

  static const String canalTodoEnOrden = 'No hay nada que atender.';

  /// Qué le pasa a la persona, en una frase que se pueda leer de un vistazo.
  /// La única señal que mira un hecho y no una condición.
  ///
  /// Se mandó un aviso de verdad y no llegó. Cualquier otra fila describe algo
  /// que **podría** impedir la entrega; esta describe una que ya no ocurrió.
  static const String canalUltimoEnvioFallo = 'El último aviso NO le llegó';

  static const String canalSinDispositivo = 'Sin dispositivo registrado';

  /// El caso que más engaña: el documento se ve perfecto y el token está muerto.
  ///
  /// Se dice «su registro caducó» y no «token muerto» porque quien lee esto no
  /// tiene por qué saber qué es un token, y lo que necesita es entender que no
  /// es culpa suya ni algo que la persona hizo mal.
  static const String canalTokenMuerto = 'Su registro caducó: no le llegaría nada';
  static const String canalPermisoDenegado = 'Rechazó el permiso de notificaciones';
  static const String canalSoloEnPestana = 'Solo en pestaña, sin instalar';
  static const String canalSinActividad = 'Sin abrir la aplicación hace tiempo';

  /// Ni «al día» ni «falló». Las dos cosas serían falsas.
  ///
  /// Su último aviso no llegó, pero desde entonces volvió a entrar y su aparato
  /// se registró de nuevo. Todo lo comprobable dice que está bien — y eso ya se
  /// dijo una vez de este mismo caso y era mentira. Lo honesto es decir que
  /// respondió y que la comprobación de verdad es el próximo envío.
  static const String canalReenganchado = 'Se reenganchó: falta confirmarlo con un envío';

  /// Y qué hay que pedirle, que es distinto en cada caso.
  static const String canalPedirRegistrar =
      'Que entre y active las notificaciones.';

  static const String canalPedirReenganchar =
      'Que cierre sesión, abra la aplicación y vuelva a entrar. Si sigue sin '
      'llegarle, que la desinstale y la instale otra vez.';

  static const String canalPedirReabrir =
      'Que abra la aplicación una vez. Con eso se renueva solo, sin reinstalar '
      'ni volver a configurar nada.';
  static const String canalPedirPermiso =
      'Que vuelva a conceder el permiso desde los ajustes del navegador.';
  static const String canalPedirInstalar =
      'Que instale la aplicación en la pantalla de inicio. En iPhone, sin '
      'instalar no llega ninguna notificación.';
  static const String canalPedirEsperar =
      'Ya hizo lo que se le pidió. Se confirma solo con el próximo aviso que '
      'se mande: si le llega, desaparece de esta lista.';

  static const String canalPedirAbrir =
      'Que abra la aplicación una vez. Con eso se renueva su registro.';

  static String canalDesdeCuando(int dias) => dias <= 0
      ? 'Actividad hoy'
      : dias == 1
      ? 'Última actividad ayer'
      : 'Última actividad hace $dias días';

  static const String canalSinActividadNunca = 'Nunca ha entrado';
  static const String canalReintentar = 'Volver a revisar';
  static const String canalFallo =
      'No se pudo revisar el alcance. Vuelve a intentarlo.';
  static const String verificandoSesion = 'Verificando sesión…';
  /// Lo que se ve tras pedir el enlace de recuperación.
  ///
  /// ──────────────────────────────────────────────────────────────────────────
  /// Menciona «No deseado» a propósito, y no es un detalle de redacción.
  /// ──────────────────────────────────────────────────────────────────────────
  ///
  /// El correo sale del dominio de Firebase y **llega a No deseado en
  /// `miumg.edu.gt`**, que es Google Workspace: comprobado en pruebas reales
  /// (DT-14). El arreglo de fondo exige un servidor SMTP propio y control del
  /// DNS institucional, que no depende de programación sino de que Sistemas de
  /// la UMG ceda un buzón y una entrada de DNS.
  ///
  /// Mientras tanto, decirlo aquí es lo único que evita la conclusión de que «la
  /// recuperación no funciona» y la llamada a coordinación que viene después.
  /// La frase se mantiene ambigua sobre si la cuenta existe (RF-AUT-05): decir
  /// que no existiría revelaría quién está registrado.
  static const String recuperacionEnviada =
      'Si ese correo tiene cuenta, recibirás un enlace para restablecerla. '
      'Revisa también la carpeta de correo no deseado: ahí suele caer.';

  static const String validacionCorreoObligatorio = 'Escribe tu correo.';
  static const String validacionCorreoInvalido =
      'Ese correo no tiene forma válida.';
  static const String validacionContrasenaObligatoria =
      'Escribe tu contraseña.';

  // Deliberadamente sin distinguir «no existe» de «contraseña incorrecta»:
  // hacerlo permitiría averiguar qué correos tienen cuenta probando uno a uno.
  static const String errorCredenciales = 'Correo o contraseña incorrectos.';
  static const String errorCorreoInvalido = 'Ese correo no tiene forma válida.';
  static const String errorCuentaDesactivada =
      'Esta cuenta está desactivada. Contacta a la coordinación académica.';
  static const String errorDemasiadosIntentos =
      'Demasiados intentos fallidos. Espera unos minutos antes de reintentar.';
  static const String errorSinRed =
      'Sin conexión. Revisa tu red e inténtalo de nuevo.';
  static const String errorInesperado =
      'Ocurrió un error inesperado. Inténtalo de nuevo.';
  static const String errorCorreoParaRecuperar =
      'Escribe tu correo para enviarte el enlace de recuperación.';

  // --- Registro (RF-AUT-02, RF-AUT-06) -------------------------------------
  static const String registroTitulo = 'Crear cuenta';
  static const String botonCrearCuenta = 'Crear cuenta';
  static const String botonYaTengoCuenta = 'Ya tengo cuenta';
  static const String botonNoTengoCuenta = '¿No tienes cuenta? Regístrate';
  static const String etiquetaRepetirContrasena = 'Repite la contraseña';

  static const String registroAvisoListaBlanca =
      'Solo pueden registrarse los correos institucionales previamente '
      'autorizados por la coordinación académica. Si el tuyo no lo está, la '
      'cuenta no se creará.';
  static const String registroAyudaCorreo =
      'El mismo que autorizó la coordinación académica';
  static const String registroAyudaContrasena =
      'Mínimo 10 caracteres, con mayúscula, minúscula y un número';

  static const String registroAyudaContrasenaLarga =
      'Mínimo 10 caracteres con mayúscula, minúscula, número y símbolo. No '
      'puede contener tu nombre ni tu correo.';

  static const String fuerzaInsuficiente = 'No cumple la política';
  static const String fuerzaAceptable = 'Aceptable — alargarla la mejora mucho';
  static const String fuerzaBuena = 'Buena';
  static const String fuerzaExcelente = 'Excelente';

  /// Explica un incumplimiento en lenguaje llano.
  static String explicarIncumplimiento(IncumplimientoContrasena i) =>
      switch (i) {
        IncumplimientoContrasena.longitudMinima =>
          'Necesita al menos 10 caracteres.',
        IncumplimientoContrasena.faltaMayuscula => 'Le falta una mayúscula.',
        IncumplimientoContrasena.faltaMinuscula => 'Le falta una minúscula.',
        IncumplimientoContrasena.faltaDigito => 'Le falta un número.',
        IncumplimientoContrasena.faltaSimbolo =>
          'Le falta un símbolo, por ejemplo # o \$.',
        IncumplimientoContrasena.contieneDatosPersonales =>
          'No puede contener tu nombre ni tu correo: sería lo primero que '
              'probaría quien te conoce.',
        IncumplimientoContrasena.demasiadoComun =>
          'Es una contraseña demasiado conocida o contiene el nombre de la '
              'institución.',
        IncumplimientoContrasena.secuenciaObvia =>
          'Contiene una secuencia obvia, como «1234» o «abcd».',
        IncumplimientoContrasena.caracterRepetido =>
          'Repite el mismo carácter demasiadas veces seguidas.',
      };

  static const String validacionContrasenasNoCoinciden =
      'Las contraseñas no coinciden.';
  static const String errorCorreoYaRegistrado =
      'Ese correo ya tiene una cuenta. Inicia sesión en vez de registrarte.';
  static const String errorContrasenaDebil =
      'Esa contraseña es demasiado débil.';
  static const String errorRegistroDeshabilitado =
      'El registro con correo y contraseña no está habilitado.';

  // --- Rechazo de acceso (RF-AUT-03) ---------------------------------------
  static const String rechazoCorreoUsado =
      'Correo con el que intentaste entrar';
  static const String botonVolverAIngreso = 'Volver al inicio de sesión';

  static const String rechazoNoAutorizadoTitulo = 'Acceso no autorizado';
  static const String rechazoNoAutorizadoExplicacion =
      'Tu autenticación fue correcta, pero este correo no está en la lista de '
      'usuarios autorizados del sistema.';
  static const String rechazoNoAutorizadoSalida =
      'Si crees que debería estarlo, pide a la coordinación académica que te '
      'registre. El intento quedó anotado en la bitácora.';

  static const String rechazoDesactivadaTitulo = 'Cuenta desactivada';
  static const String rechazoDesactivadaExplicacion =
      'Tu cuenta existe pero fue desactivada, así que ya no recibes mensajes.';
  static const String rechazoDesactivadaSalida =
      'Tu historial se conserva íntegro. Contacta a la coordinación académica '
      'para reactivarla.';

  static const String rechazoSinRolTitulo = 'Sesión sin rol asignado';
  static const String rechazoSinRolExplicacion =
      'Entraste correctamente, pero tu sesión todavía no lleva un rol.';
  static const String rechazoSinRolSalida =
      'Suele resolverse cerrando sesión y volviendo a entrar: el rol se asigna '
      'en el servidor y tu sesión puede haberse emitido antes.';

  // --- Panel de administración ---------------------------------------------
  static const String panelTitulo = 'Panel de administración';
  static const String sinSeccionesDisponibles =
      'Tu rol no tiene secciones asignadas en el panel.';

  static const String seccionMisMensajes = 'Mis mensajes';
  static const String seccionMisMensajesTitulo = 'Mis mensajes';
  static const String seccionMisMensajesDescripcion =
      'Los avisos que recibes tú. Aparece porque la coordinación te tiene '
      'marcado como destinatario, además de emisor.';

  static const String etiquetaRecibeAvisos = 'Recibe avisos';
  static const String detalleRecibeAvisos =
      'Además de gestionar el sistema, le llegan los avisos como a un '
      'catedrático. Útil para quien da clases y también emite.';

  static const String seccionMensajes = 'Mensajes';
  static const String seccionMensajesTitulo = 'Composición y envío';
  static const String seccionMensajesDescripcion =
      'Redactar avisos informativos y alertas urgentes, con texto, nota de voz '
      'e imagen. Incluye la doble confirmación obligatoria antes de que salga '
      'una alerta urgente.';

  static const String seccionProgramacion = 'Programación';
  static const String seccionProgramacionTitulo = 'Programación y recurrencia';
  static const String seccionProgramacionDescripcion =
      'Programar un mensaje a fecha y hora, o definir un patrón de repetición '
      'con vista previa de las próximas diez ocurrencias antes de guardar.';

  static const String seccionGrupos = 'Grupos';
  static const String seccionGruposTitulo = 'Grupos de destinatarios';
  static const String seccionGruposDescripcion =
      'Crear grupos, agregar y quitar catedráticos, y ver cuántos destinatarios '
      'resuelve cada uno antes de enviar.';

  static const String seccionUsuarios = 'Usuarios';
  static const String seccionUsuariosTitulo = 'Usuarios, roles e invitaciones';
  static const String seccionUsuariosDescripcion =
      'Registrar los correos institucionales autorizados, asignar roles y '
      'desactivar cuentas sin borrar su historial.';

  static const String seccionEntregas = 'Entregas';
  static const String seccionEntregasTitulo = 'Reporte de entregas';
  static const String seccionEntregasDescripcion =
      'Ver quién confirmó y quién no, con el porcentaje sobre el total de '
      'destinatarios y la trazabilidad completa de cada mensaje.';

  // --- Respuestas a un aviso (DT-27) --------------------------------------

  // --- Versión de la aplicación ----------------------------------------------

  /// Se puede leer en voz alta por teléfono, que es de lo que se trata: el
  /// identificador de commit tiene cuarenta caracteres y nadie lo va a dictar.
  static String version(String version) => 'SIAN $version';
  static String versionConActualizacion(String version) =>
      'SIAN $version · hay una versión más reciente';

  static const String hayVersionNueva =
      'Hay una versión más reciente de SIAN. Actualizar tarda unos segundos y '
      'no pierdes nada de lo que ya recibiste.';
  static const String botonActualizarAhora = 'Actualizar';

  /// En el Alcance: con qué versión está cada persona.
  static String versionDeLaPersona(String version) =>
      version.isEmpty ? 'Versión desconocida' : 'Versión $version';
  static String versionAlDia(String version) => 'Versión publicada: $version';

  // --- Alcance: quién no tiene la última versión (13/09/2026) ---------------
  static const String canalVersionesTitulo = 'Versión de la aplicación';
  static String canalVersionesResumen(int atrasados, int conAparato, String publicada) =>
      atrasados == 0
      ? 'Todos los que tienen aparato están en la versión $publicada.'
      : atrasados == 1
      ? '1 de $conAparato personas tiene algún aparato sin la versión $publicada.'
      : '$atrasados de $conAparato personas tienen algún aparato sin la versión $publicada.';
  static const String canalVersionesPedir =
      'Pídeles abrir SIAN en ese aparato y tocar «Actualizar» en la tarjeta de '
      'versión nueva. «Versión desconocida» es un aparato que no ha abierto '
      'SIAN en mucho tiempo; si ya no lo usa, deja de aparecer solo a los 60 '
      'días sin actividad.';
  static String canalVersionesReemplazados(int n) => n == 1
      ? 'Además hay 1 registro de una instalación anterior de un aparato que ya '
            'se actualizó. No hay que pedir nada: se retira solo a los 60 días.'
      : 'Además hay $n registros de instalaciones anteriores de aparatos que ya '
            'se actualizaron. No hay que pedir nada: se retiran solos a los 60 días.';
  // --- Alcance: retirar y recordar (1.6) --------------------------------------
  static String botonRecordarVersion(int n) => n == 1
      ? 'Enviar recordatorio a esta persona'
      : 'Enviar recordatorio a estas $n personas';
  static const String retirarRegistro = 'Retirar este registro';
  static const String retirarTitulo = '¿Retirar este registro?';
  static String retirarDetalle(String aparato, String persona) =>
      'Se retirará el registro de $aparato de $persona. Si todavía lo usa, se '
      'registrará solo la próxima vez que abra SIAN en él. Queda en la bitácora.';
  static const String botonRetirar = 'Retirar';
  static const String registroRetirado = 'Registro retirado.';
  static const String registroNoRetirado =
      'No se pudo retirar el registro. Inténtalo de nuevo.';
  static const String verReemplazados = 'Ver y retirar';
  static const String ocultarReemplazados = 'Ocultar';

  /// El recordatorio sugerido. Cabe en 500 caracteres aunque el límite ya sea
  /// de 1000: se lee entero en la notificación de un iPhone.
  static const String recordatorioTitulo =
      'Verifique su versión de SIAN y responda este aviso';
  static String recordatorioCuerpo(String version) =>
      'Le pedimos confirmar que su SIAN está al día:\n\n'
      '1. Baje hasta el final de sus mensajes: debe decir SIAN $version.\n\n'
      '2. Si dice otra versión o no aparece, toque Recargar (flecha circular, '
      'arriba) y vuelva a revisar.\n\n'
      '3. Si usa Android con la app instalada y le aparece la tarjeta «Un ajuste '
      'más…», siga sus pasos.\n\n'
      '4. Toque Responder debajo de este aviso y escriba: «Listo, $version».\n\n'
      'Si ya lo hizo antes, solo responda. Gracias.';

  // --- Plantillas de avisos (RF-MSG-14) ------------------------------------

  static const String plantillaUsar = 'Usar plantilla';
  static const String plantillaGuardar = 'Guardar como plantilla';
  static const String plantillaElegirTitulo = 'Plantillas';
  static const String plantillaBuscar = 'Buscar plantilla';
  static const String plantillaPropias = 'Guardadas';
  static const String plantillaPredefinidas = 'Incluidas en SIAN';
  static const String plantillaSinResultados = 'Ninguna plantilla coincide.';
  static const String plantillaReemplazarTitulo = '¿Reemplazar lo escrito?';
  static const String plantillaReemplazarDetalle =
      'La plantilla reemplaza el título y el mensaje que ya escribió.';
  static const String plantillaReemplazar = 'Reemplazar';
  static const String plantillaSinCompletar =
      'Complete lo que está entre corchetes';

  static String plantillaFaltan(List<String> marcadores) =>
      '$plantillaSinCompletar: ${marcadores.join(', ')}';

  static const String plantillaNombre = 'Nombre de la plantilla';
  static const String plantillaNombreAyuda =
      'Así la reconocerán en la lista. La verán todos los que envían avisos.';
  static const String plantillaGuardarConfirmar = 'Guardar';

  static String plantillaGuardada(String nombre) =>
      'Plantilla «$nombre» guardada.';

  static const String plantillaNoSeGuardo =
      'No se pudo guardar la plantilla. Intente de nuevo.';
  static const String plantillaBorrar = 'Borrar plantilla';
  static const String plantillaBorrarTitulo = '¿Borrar la plantilla?';

  static String plantillaBorrarDetalle(String nombre) =>
      'Se borra «$nombre» para todos los que envían avisos. Los avisos ya '
      'enviados con ella no cambian.';

  static const String plantillaBorrarConfirmar = 'Borrar';

  // --- Fallos reportados por los aparatos (DT-34) --------------------------

  /// Encabezados de las listas plegables de Alcance.
  static String canalVerPersonas(int n) =>
      n == 1 ? 'Ver a la persona' : 'Ver a las $n personas';

  static String canalVerFallos(int n) =>
      n == 1 ? 'Ver el tipo de fallo' : 'Ver los $n tipos de fallo';

  static String canalVerAtrasados(int n) => n == 1
      ? 'Ver a la persona con una versión anterior'
      : 'Ver a las $n personas con una versión anterior';

  static const String canalFallosTitulo = 'Fallos reportados por los aparatos';

  static String canalFallosResumen(int aparatos) => switch (aparatos) {
    0 => 'Ningún aparato reportó fallos en las últimas 24 horas.',
    1 => '1 aparato reportó fallos en las últimas 24 horas.',
    _ => '$aparatos aparatos reportaron fallos en las últimas 24 horas.',
  };

  static const String canalFallosNota =
      'Sin nombres: solo qué falló, en qué tipo de aparato y en qué versión. '
      'Se conservan 30 días.';

  static String canalFalloCuenta(int aparatos, int veces) =>
      '$aparatos ${aparatos == 1 ? 'aparato' : 'aparatos'} · '
      '$veces ${veces == 1 ? 'vez' : 'veces'}';

  static String nombreFallo(String clave) => switch (clave) {
    'arranque' => 'La aplicación no pudo arrancar',
    'registro-dispositivo' => 'El registro para recibir avisos',
    'suscripcion-propia' => 'La vía directa de avisos no respondió (se usó la otra)',
    'worker' => 'El servicio de notificaciones del aparato',
    'notificacion' => 'Mostrar una notificación con la app abierta',
    'app-check' => 'La comprobación de la aplicación (App Check)',
    'no-controlado' => 'Un error inesperado',
    'apertura' => 'Abrir lo que se tocó en una notificación (diagnóstico)',
    _ => clave,
  };

  static String nombrePlataforma(String plataforma) => switch (plataforma) {
    'WEB_ANDROID' => 'Android',
    'WEB_IOS' => 'iPhone',
    'WEB_ESCRITORIO' => 'Computadora',
    _ => plataforma.isEmpty ? 'Aparato' : plataforma,
  };

  // --- Se mostró en el aparato (DT-31) ---------------------------------------

  /// «Entregado» solo dice que FCM aceptó el mensaje; esto dice que el aparato
  /// lo enseñó, que es lo que la persona experimenta.
  static String seMostroEn(int mostrados, int entregados) =>
      mostrados >= entregados
      ? 'Se mostró en los $entregados aparatos'
      : 'Se mostró en $mostrados de $entregados aparatos';

  static const String detalleNoSeMostro = 'Su aparato no lo mostró';

  /// La tarjeta del catedrático cuando su propio teléfono no le avisó.
  static String avisosQueNoSeMostraron(int cuantos) => cuantos == 1
      ? 'Un aviso llegó a este aparato y no te lo mostró'
      : '$cuantos avisos llegaron a este aparato y no te los mostró';

  static const String porQueNoSeMostro =
      'El aviso sí llegó: fue el teléfono el que no lo enseñó. Suele ser un '
      'modo de concentración, el ahorro de batería, o las notificaciones de '
      'SIAN apagadas en los ajustes del sistema —que son distintas del permiso '
      'del navegador—.';
  static const String botonProbarNotificacion = 'Enviarme una de prueba';
  static const String probandoNotificacion = 'Enviando…';
  static const String pruebaEnviada =
      'Enviada. Si no aparece en unos segundos, el teléfono la está bloqueando.';

  static const String seccionRespuestas = 'Respuestas';
  static const String seccionRespuestasTitulo = 'Respuestas a tus avisos';
  static const String seccionRespuestasDescripcion =
      'Lo que te contestaron sobre cada aviso que enviaste. Cada conversación '
      'es solo entre tú y quien respondió: nadie más la ve.';

  static const String respuestasVacio =
      'Todavía nadie ha respondido a tus avisos. Cuando alguien lo haga, '
      'aparecerá aquí, junto al aviso al que contesta.';
  static const String respuestasFallo =
      'No se pudieron cargar las respuestas. Revisa la conexión.';

  /// Sin notificaciones, las respuestas solo se ven al abrir el panel. Se dice
  /// en esta pantalla porque aquí es donde se echa de menos.
  static const String respuestasSinNotificaciones =
      'Para enterarte de una respuesta sin tener SIAN abierta, activa las '
      'notificaciones en este dispositivo.';
  static const String respuestasNotifPendienteDetalle =
      'Sin ellas, las respuestas a tus avisos solo se ven al abrir el panel.';
  static String respuestasNotifActivasDetalle(String navegador) =>
      'Te avisaremos de las respuestas en este dispositivo ($navegador).';

  static String conversaciones(int n) =>
      n == 1 ? '1 conversación' : '$n conversaciones';
  static String sinLeer(int n) => n == 1 ? '1 sin leer' : '$n sin leer';

  /// En la tarjeta de un aviso que volvió a «Sin leer» por una respuesta.
  static String respuestaNuevaEnAviso(int n) => n == 1
      ? 'Respuesta nueva de quien lo envió'
      : '$n respuestas nuevas de quien lo envió';
  static String respuestasDeUnAviso(int n) =>
      n == 1 ? '1 respuesta' : '$n respuestas';

  /// El nombre accesible del número junto a la sección.
  static String insigniaRespuestas(int n) =>
      n == 1 ? '1 respuesta sin leer' : '$n respuestas sin leer';

  static String botonResponderA(String nombre) =>
      nombre.isEmpty ? 'Responder' : 'Responder a $nombre';
  static const String botonEnviarRespuesta = 'Enviar';
  static const String enviandoRespuesta = 'Enviando…';
  static const String etiquetaRespuesta = 'Tu respuesta';

  /// Se dice antes de escribir, no después: quien responde tiene que saber a
  /// quién le llega, y que sus compañeros no lo verán.
  static String ayudaRespuesta(String nombre) => nombre.isEmpty
      ? 'Solo la verá quien envió el aviso.'
      : 'Solo la verá $nombre, que envió el aviso.';
  static String ayudaContestar(String nombre) =>
      'Solo la verá $nombre.';

  static const String tu = 'Tú';
  static const String respuestaEnviada = 'Respuesta enviada.';
  static const String respuestaSinHora = 'Enviando…';
  static const String conversacionTitulo = 'Conversación';
  static String sobreElAviso(String titulo) => 'Sobre «$titulo»';
  static const String verConversaciones = 'Ver las conversaciones';

  static const String seccionBitacora = 'Bitácora';
  static const String seccionBitacoraTitulo = 'Bitácora del sistema';
  static const String seccionBitacoraDescripcion =
      'Consultar el registro inmutable de todo evento del sistema, filtrable '
      'por fecha, tipo de evento, actor y mensaje.';

  static const String iteracion12 = 'Llega en la iteración 1.2';
  static const String iteracion20 = 'Llega en la versión 2.0';
  static const String iteracion13 = 'Llega en la iteración 1.3';
  static const String iteracion14 = 'Llega en la iteración 1.4';

  // --- Administración de usuarios ------------------------------------------
  static const String pestanaInvitaciones = 'Invitaciones';
  static const String pestanaUsuarios = 'Usuarios';
  static const String botonInvitar = 'Invitar';
  static const String botonRevocar = 'Revocar';
  static const String botonCancelar = 'Cancelar';
  static const String botonCerrar = 'Cerrar';
  static const String botonVerDetalle = 'Ver detalle';
  static const String tituloInvitar = 'Invitar a una persona';
  static const String tituloCargaMasiva = 'Carga masiva por CSV';
  static const String tituloLineasRechazadas = 'Líneas rechazadas';
  static const String modoUnaAUna = 'Una a una';
  static const String modoCsv = 'CSV';
  static const String etiquetaNombre = 'Nombre';
  static const String etiquetaRol = 'Rol';
  static const String ayudaCsv =
      'Una línea por persona, con el formato «correo,rol,nombre». El '
      'encabezado es opcional. Una línea inválida no aborta la carga: se '
      'rechaza esa sola y se informa con su número.';
  static const String sinInvitaciones = 'Todavía no hay ninguna invitación.';
  static const String sinUsuarios =
      'Todavía no hay ningún usuario dado de alta.';
  static const String invitacionConsumida = 'ya usada';
  static const String invitacionPendiente = 'sin usar';
  static const String invitacionRevocada = 'Invitación revocada.';
  static const String usuarioDesactivado = 'desactivada';
  static const String rolCambiado = 'Rol actualizado.';
  static const String autorizacionActualizada = 'Autorización actualizada.';
  static const String cuentaReactivada = 'Cuenta reactivada.';
  static const String cuentaDesactivada = 'Cuenta desactivada.';
  static const String cuentaActiva = 'Cuenta activa';
  static const String cuentaActivaAyuda =
      'Desactivar no borra nada: la persona deja de recibir mensajes y su '
      'historial se conserva íntegro.';
  static const String autorizacionUrgentes = 'Puede emitir alertas urgentes';
  static const String autorizacionUrgentesAyuda =
      'Autorización que concede el coordinador, según el documento 01';
  static const String autorizacionRecurrentes =
      'Puede crear mensajes recurrentes';
  static const String errorOperacion = 'No se pudo completar:';
  static const String errorCargarDatos = 'No se pudieron cargar los datos';

  static String confirmarRevocar(String correo) =>
      '¿Revocar la invitación de $correo? Podrá volver a invitarse después.';
  /// Resumen de una carga, contando cada cosa por su nombre.
  ///
  /// Antes decía «N invitaciones creadas» con el total de líneas válidas, así
  /// que volver a cargar una lista de doscientos correos anunciaba doscientas
  /// altas aunque ciento noventa ya estuvieran. Quien carga necesita saber
  /// **qué cambió**, no cuántas líneas se leyeron.
  static String resumenCarga({
    required int creadas,
    required int actualizadas,
    required int yaEntraron,
    required int rechazadas,
    int deOtraSede = 0,
    int agregadas = 0,
  }) {
    final List<String> partes = <String>[];
    if (agregadas > 0) {
      partes.add(
        agregadas == 1
            ? '1 agregada a la facultad'
            : '$agregadas agregadas a la facultad',
      );
    }
    if (creadas > 0) {
      partes.add(creadas == 1 ? '1 invitación nueva' : '$creadas invitaciones nuevas');
    }
    if (actualizadas > 0) {
      partes.add(
        actualizadas == 1 ? '1 actualizada' : '$actualizadas actualizadas',
      );
    }
    if (yaEntraron > 0) {
      partes.add(
        yaEntraron == 1 ? '1 sin tocar porque ya entró' : '$yaEntraron sin tocar porque ya entraron',
      );
    }
    if (deOtraSede > 0) {
      partes.add(
        '$deOtraSede sin tocar porque ${deOtraSede == 1 ? 'tiene' : 'tienen'} '
        'invitación de otra sede o facultad',
      );
    }
    if (rechazadas > 0) {
      partes.add(rechazadas == 1 ? '1 rechazada' : '$rechazadas rechazadas');
    }
    if (partes.isEmpty) {
      return 'No había nada que cargar.';
    }
    return '${partes.join(' · ')}.';
  }

  static const String explicacionDeOtraSede =
      'Estos correos tienen una invitación pendiente de otra sede o facultad, '
      'así que no se tocó. Cuando la persona entre, se la puede agregar: a otra '
      'sede, un superadministrador; a otra facultad, invitándola de nuevo.';

  // ── Coordinar una facultad (RF-FAC-06, 2.0.17) ───────────────────────────
  static const String destinatariosMiFacultad = 'Toda mi facultad';
  static const String coordinaTitulo = 'Coordina una facultad';
  static const String coordinaNinguna = 'Ninguna';
  static const String coordinaExplicacion =
      'Verá el panel solo con esa facultad: su gente, sus grupos, sus avisos y '
      'su bitácora. Puede dar clases en otra. No cambia roles ni cuentas.';
  static const String coordinaGuardada =
      'Guardado. Lo verá la próxima vez que abra SIAN.';
  static String coordinaDe(String nombre) => 'Facultades que coordina $nombre';
  static String cambiarCoordinacionDe(String nombre) =>
      'Cambiar qué facultades coordina $nombre';
  static String coordinadorDe(Iterable<String> facultades) =>
      'Coordina ${facultades.join(', ')}';
  static const String invitarAMiFacultad =
      'Entra como catedrático de su facultad. Si ya está en la sede, se la '
      'agrega a la facultad.';
  static const String tituloSinTocar = 'Correos que no se tocaron';

  /// Lo que vale para la cuenta entera, no para una sede (2.0.15).
  static const String cuentaTambienEnOtraSede =
      'También está en otra sede: lo cambia un superadministrador.';
  static const String cuentaDeSuperadministrador =
      'Es superadministrador: lo cambia otro superadministrador.';
  static const String tituloYaEntraron = 'Correos que ya habían entrado';
  static const String explicacionYaEntraron =
      'Estas personas ya usaron su invitación, así que no se tocó. Para '
      'cambiarles el rol, hazlo desde la lista de usuarios: ahí sí les cambia '
      'el rol de verdad.';

  // --- Bitácora ------------------------------------------------------------
  static const String filtroTipoEvento = 'Tipo de evento';
  static const String bitacoraVacia = 'No hay asientos para ese filtro.';

  // --- Bandeja del catedrático ---------------------------------------------
  static const String bandejaTitulo = 'Mis mensajes';
  static const String bandejaVacia = 'No tienes mensajes todavía.';
  static const String bandejaError = 'No se pudo cargar tu historial';
  static const String bandejaPendienteUno =
      'Tienes 1 alerta urgente sin confirmar';
  static const String bandejaPendienteDetalle =
      'Las alertas urgentes siguen visibles hasta que las confirmes.';
  static const String botonConfirmarLectura = 'Confirmar lectura';
  static const String confirmacionEnIteracion14 =
      'La confirmación la escribe el servidor, y llega en la iteración 1.4.';
  static const String etiquetaUrgente = 'URGENTE';

  static String bandejaPendienteVarios(int cantidad) =>
      'Tienes $cantidad alertas urgentes sin confirmar';

  static const String estadoPendiente = 'Pendiente';
  static const String estadoEntregado = 'Entregado';
  static const String estadoAbierto = 'Abierto';
  static const String estadoConfirmado = 'Confirmado';
  static const String estadoFallido = 'Falló la entrega';
  static const String estadoDescartado = 'Descartado';

  // --- Google (RF-AUT-01) --------------------------------------------------
  static const String botonEntrarConGoogle = 'Entrar con Google';
  static const String separadorO = 'o';
  static const String errorGoogleCancelado =
      'Se cerró la ventana de Google antes de terminar.';
  static const String errorGoogleBloqueado =
      'El navegador bloqueó la ventana de Google. Permite las ventanas '
      'emergentes de este sitio e inténtalo otra vez.';

  // --- Notificaciones (RF-USR-09, RES-05, RES-07) ---------------------------
  static const String botonActivarNotificaciones = 'Activar notificaciones';
  static const String notificacionPruebaEnviada =
      'Te enviamos una notificación de prueba. Si no llega, algo falla en el '
      'canal y conviene decirlo antes de que haya un aviso real que perder.';

  static const String notifActivasTitulo = 'Notificaciones activas';
  static const String notifPendientesTitulo = 'Activa las notificaciones';
  static const String notifPendientesDetalle =
      'Sin ellas no recibirás avisos ni alertas urgentes. Es un solo toque.';
  static const String notifDenegadasTitulo = 'Notificaciones bloqueadas';
  static const String notifInstalarTitulo = 'Ábrela desde la pantalla de inicio';

  // --- Guardar una imagen (U-3) ----------------------------------------------
  static const String guardarImagen = 'Guardar imagen';
  static const String guardandoImagen = 'Preparando la imagen…';
  static const String imagenNoSeGuardo =
      'No se pudo guardar la imagen. Inténtalo de nuevo.';

  // --- Copiar un aviso (U-1) --------------------------------------------------
  static const String botonCopiar = 'Copiar';
  static const String copiarTodo = 'Copiar título y mensaje';
  static const String copiarTitulo = 'Copiar solo el título';
  static const String copiarMensaje = 'Copiar solo el mensaje';
  static const String copiado = 'Copiado';

  // --- Uso en segundo plano en Android (13/09/2026) -------------------------
  static const String segundoPlanoTitulo =
      'Un ajuste más para que los avisos lleguen al momento';
  static const String segundoPlanoPorQue =
      'Si Android no deja trabajar a SIAN en segundo plano, los avisos pueden '
      'quedarse retenidos y aparecer tarde, todos juntos.';
  static const String segundoPlanoPaso1 =
      'Mantén presionado el icono de SIAN y toca «Información de la app».';
  static const String segundoPlanoPaso2 =
      'Entra en «Batería» o «Uso de batería de la app».';
  static const String segundoPlanoPaso3 =
      'Activa «Permitir uso en segundo plano». En algunos teléfonos se llama '
      '«Sin restricciones».';
  static const String segundoPlanoNoAnular =
      'Si una notificación trae el botón «Anular suscripción», no lo toques: '
      'dejarías de recibir avisos.';
  static const String botonSegundoPlanoListo = 'Ya lo activé';

  /// Habla de ESTA pestaña, no del teléfono.
  ///
  /// Decía «sin ese paso no llegará ninguna», que es una afirmación sobre el
  /// dispositivo — y era falsa para quien ya la tenía instalada y sí recibía
  /// avisos. Un mensaje que asegura que el sistema no funciona, cuando
  /// funciona, gasta la confianza que hará falta el día que de verdad falle.
  static const String notifInstalarDetalle =
      'Estás viendo SIAN en una pestaña de Safari, y ahí iPhone no permite '
      'notificaciones. Si ya añadiste SIAN a la pantalla de inicio, ábrela '
      'desde ese icono y recibirás los avisos con normalidad. Si aún no lo '
      'hiciste, es el único paso que falta.';
  static const String notifSinSoporteTitulo =
      'Este navegador no puede notificarte';
  static const String notifSinSoporteIos =
      'Tu versión de iOS es anterior a la 16.4, que es desde donde Apple '
      'permite notificaciones web. Podrás leer tus mensajes al abrir la '
      'aplicación, pero no te avisará.';
  static const String notifSinSoporteNavegador =
      'Podrás leer tus mensajes al abrir la aplicación, pero no te avisará. '
      'Prueba con Chrome, Edge, Firefox o Safari.';

  static String notifActivasDetalle(String navegador) =>
      'Recibirás avisos y alertas urgentes en este dispositivo ($navegador).';

  /// RES-07 — dónde se revierte un permiso denegado, que cambia en cada
  /// navegador. Sin esta indicación, «bloqueado» es un callejón sin salida.
  static String comoRevertirPermiso(String navegador) => switch (navegador) {
    'Chrome' || 'Brave' || 'Vivaldi' || 'Opera' =>
      'Pulsa el icono de candado a la izquierda de la dirección → '
          'Configuración del sitio → Notificaciones → Permitir. Luego recarga.',
    'Edge' =>
      'Pulsa el candado junto a la dirección → Permisos para este sitio → '
          'Notificaciones → Permitir. Luego recarga.',
    'Firefox' =>
      'Pulsa el candado junto a la dirección → Conexión segura → Más '
          'información → Permisos → Notificaciones. Luego recarga.',
    'Safari' =>
      'Ve a Ajustes de Safari → Sitios web → Notificaciones → busca este '
          'sitio y elige Permitir. Luego recarga.',
    _ =>
      'Busca los permisos de este sitio en los ajustes de tu navegador y '
          'permite las notificaciones. Luego recarga la página.',
  };

  static const String botonCerrarAviso = 'Cerrar';

  // --- Composición y envío (ronda 4, iteración 1.3) --------------------------
  static const int limiteTitulo = 80;
  /// Desde 1.6: la notificación lleva un resumen y la bandeja el texto entero.
  static const int limiteCuerpo = 1000;

  static const String redactarTitulo = 'Redactar aviso';
  static const String etiquetaTituloMensaje = 'Título';
  static const String etiquetaCuerpoMensaje = 'Mensaje';
  static const String etiquetaTipo = 'Clasificación';
  static const String tipoInformativo = 'Informativo';
  static const String tipoUrgente = 'Urgente';
  static const String tipoInformativoDetalle =
      'Aviso ordinario. Llega como una notificación normal.';
  static const String tipoUrgenteDetalle =
      'Alerta institucional. Se muestra con «URGENTE» delante y no se descarta sola.';
  static const String etiquetaDestinatarios = 'Destinatarios';
  static const String destinatariosTodos = 'Todos los catedráticos';
  static const String destinatariosGrupos = 'Grupos concretos';
  static const String destinatariosPersonas = 'Personas concretas';
  static const String destinatariosFacultades = 'Una o varias facultades';
  static const String buscarPersona = 'Buscar por nombre o correo';
  static const String personasSinCoincidencias = 'Nadie coincide con esa búsqueda.';
  static const String personasCargando = 'Cargando personas…';
  static const String personasFallo =
      'No se pudo cargar la lista de personas. Vuelve a intentarlo.';
  static const String validacionElijePersona = 'Elige al menos una persona.';
  static const String validacionElijeFacultad = 'Elige al menos una facultad.';
  static String quitarPersona(String nombre) => 'Quitar a $nombre';

  /// En la confirmación de un envío individual: A QUIÉN va, con nombres.
  /// Equivocarse de persona es el error caro de este modo.
  static String confirmarPara(List<String> nombres) {
    const int maximo = 12;
    if (nombres.length <= maximo) {
      return 'Va a: ${nombres.join(', ')}.';
    }
    final int resto = nombres.length - maximo;
    return 'Va a: ${nombres.take(maximo).join(', ')} y $resto '
        '${resto == 1 ? 'persona' : 'personas'} más.';
  }
  static const String exigirConfirmacion = 'Exigir confirmación de lectura';
  static const String exigirConfirmacionDetalle =
      'El catedrático tendrá que confirmar que lo leyó. Deja constancia con valor probatorio.';
  static const String botonEnviarAhora = 'Enviar ahora';
  static const String botonRevisarDestinatarios = 'Revisar destinatarios';

  static const String sinGruposTodavia =
      'No hay grupos creados. Puedes enviar a todos los catedráticos.';
  static const String noPuedeUrgentes =
      'Tu cuenta no tiene autorización para emitir alertas urgentes. Pídesela a la coordinación.';

  static const String validacionTituloObligatorio = 'El título es obligatorio.';
  static const String validacionCuerpoObligatorio =
      'El mensaje no puede ir vacío.';
  static const String validacionElijeGrupo = 'Elige al menos un grupo.';

  static String validacionTituloLargo(int actual) =>
      'El título tiene $actual caracteres y el máximo son $limiteTitulo.';
  static String validacionCuerpoLargo(int actual) =>
      'El mensaje tiene $actual caracteres y el máximo son $limiteCuerpo.';
  static String contador(int actual, int maximo) => '$actual / $maximo';

  // Conteo previo (RF-USR-07)
  static const String confirmarEnvioTitulo = 'Antes de enviar';
  static const String confirmarUrgenteTitulo = '¿Enviar una ALERTA URGENTE?';
  static const String botonConfirmarEnvio = 'Sí, enviar';
  static const String botonConfirmarUrgente = 'Sí, enviar la alerta urgente';
  static const String urgenteAdvertencia =
      'Sonará en el teléfono de cada catedrático, aunque tengan la aplicación cerrada. '
      'Un aviso enviado no se puede editar ni borrar.';
  static const String contandoDestinatarios = 'Contando destinatarios…';

  static String conteoDestinatarios(int total) => total == 1
      ? 'Este aviso llegará a 1 persona.'
      : 'Este aviso llegará a $total personas.';
  static String conteoExcluidos(int cuantos) => cuantos == 1
      ? '1 persona queda fuera:'
      : '$cuantos personas quedan fuera:';

  /// Se dice aquí, antes de enviar, y no después en un reporte.
  ///
  /// Quien queda fuera NO genera entrega: no aparecerá como «pendiente de
  /// confirmar» en un reporte que nadie podría cerrar. Pero el emisor tiene
  /// que saberlo mientras aún puede cambiar los destinatarios.
  static const String exclusionNoQuedaPendiente =
      'No se les crea entrega, así que no aparecerán como pendientes en el '
      'reporte.';
  static String motivoExclusion(String motivo, int cuantos) => switch (motivo) {
    'CUENTA_DESACTIVADA' => '$cuantos con la cuenta desactivada',
    'SIN_PERFIL' => '$cuantos sin perfil en el sistema',
    'ROL_NO_RECIBE' =>
      '$cuantos por su rol: solo los catedráticos reciben avisos',
    'OTRA_SEDE' => '$cuantos que ya no son de esta sede',
    'FUERA_DE_LA_FACULTAD' => '$cuantos que ya no tienen la facultad del grupo',
    _ => '$cuantos por «$motivo»',
  };

  static const String envioSinDestinatarios =
      'Nadie recibiría este mensaje. Revisa los destinatarios.';

  static String envioCorrecto(int entregados, int total) =>
      'Enviado. Llegó a $entregados de $total.';
  static String envioConFallos(int entregados, int total, int fallidos) =>
      'Enviado a $entregados de $total. $fallidos sin entregar: '
      'revisa en la bitácora quién no tiene dispositivo registrado.';
  static const String envioFallido =
      'No se pudo enviar. Nada quedó registrado.';

  // --- Adjuntos: nota de voz e imagen (RF-MSG-03, 04, 07, 08) ---------------
  static const String etiquetaAdjuntos = 'Nota de voz e imagen';
  static const String adjuntosDetalle =
      'Opcionales. La voz sirve cuando escribir con prisa no es realista, '
      'y la imagen para un plano o una indicación visual.';
  static const String vozGrabar = 'Grabar nota de voz';
  static const String imagenElegir = 'Adjuntar imagen';
  static const String quitarAdjunto = 'Quitar';

  static const String vozSinSoporte =
      'Este navegador no puede grabar audio. Puedes adjuntar una imagen.';
  static const String vozSinContenido =
      'No se grabó nada. Comprueba que el micrófono funciona.';
  static const String vozMuyPesada =
      'La grabación pesa más de 2 MB. Graba una nota más corta.';
  static const String vozCortadaPorLimite =
      'Se detuvo al llegar al máximo de 60 segundos. La grabación se conservó.';

  static String vozDetener(int segundos) => 'Detener · ${segundos}s';
  static String vozRestantes(int segundos) => segundos <= 10
      ? 'Quedan $segundos segundos'
      : 'Máximo 60 segundos · quedan $segundos';
  static String vozAdjunta(int segundos) => 'Nota de voz · ${segundos}s';

  static String explicarFalloVoz(FalloGrabacion f) => switch (f) {
    FalloGrabacion.sinSoporte =>
      'Este navegador no puede grabar audio. Prueba con Chrome o Safari.',
    FalloGrabacion.permisoDenegado =>
      'No diste permiso al micrófono. Búscalo en los ajustes del sitio, '
          'permítelo y vuelve a intentarlo.',
    FalloGrabacion.sinMicrofono => 'No se encontró ningún micrófono conectado.',
    FalloGrabacion.error =>
      'No se pudo iniciar la grabación. Inténtalo de nuevo.',
  };

  static String explicarRechazoImagen(String motivo) => switch (motivo) {
    'VACIA' => 'Ese archivo está vacío.',
    'MUY_PESADA' => 'La imagen pesa más de 5 MB. Elige una más ligera.',
    'FORMATO' => 'Solo se admiten imágenes JPEG, PNG o WebP.',
    _ => 'No se pudo adjuntar esa imagen.',
  };

  static String pesoLegible(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static const String subiendoAdjuntos = 'Subiendo adjuntos…';

  /// Lo que un aviso trae, dicho en la fila plegada.
  ///
  /// Sustituye a la vista previa del cuerpo: una línea cortada a media frase
  /// casi nunca resume el aviso, y saber que hay una nota de voz sí ayuda a
  /// decidir cuál abrir primero.
  /// Filtro de la pantalla de entregas. El número va en la propia pestaña:
  /// «Pendientes (3)» dice de un vistazo si hay algo que perseguir.
  static String filtroTodos(int n) => 'Todos ($n)';
  static String filtroPendientes(int n) => 'Pendientes ($n)';
  static String filtroCompletos(int n) => 'Completos ($n)';
  static const String entregasSinEsteEstado =
      'No hay avisos en este estado.';

  /// Pestañas de la bandeja. El número va dentro: un filtro sin contador
  /// obliga a entrar para descubrir que está vacío.
  static String filtroBandeja(String cual, int n) => switch (cual) {
    'sinLeer' => 'Sin leer ($n)',
    'sinConfirmar' => 'Sin confirmar ($n)',
    'leidos' => 'Leídos ($n)',
    _ => 'Todos ($n)',
  };

  /// Una bandeja vacía tiene que decir POR QUÉ lo está: si no, se lee como que
  /// algo se perdió, cuando es justo lo contrario.
  static String filtroVacio(String cual) => switch (cual) {
    'sinLeer' => 'Está al día: no tiene mensajes sin abrir.',
    'sinConfirmar' => 'No tiene nada pendiente de confirmar.',
    'leidos' => 'Todavía no ha terminado con ningún mensaje.',
    _ => 'No hay mensajes.',
  };

  static const String filtroVerTodos = 'Ver todos los mensajes';

  static const String traeVoz = 'Nota de voz';
  static const String traeImagen = 'Imagen';

  /// Quién firma el aviso.
  ///
  /// Ante un mensaje que pide salir del edificio, saber quién lo manda es
  /// parte de decidir si obedecerlo. Y en las listas del emisor —entregas,
  /// programados— es lo primero que se pregunta cuando varias personas
  /// comparten el panel.
  static String enviadoPor(String nombre) => 'De $nombre';

  /// Un botón que ya no puede añadir nada lo dice en su etiqueta. Pulsarlo y
  /// que no pase nada es peor que no ofrecerlo.
  static const String vozAlMaximo = 'Ya van 2 notas de voz';
  static const String imagenAlMaximo = 'Ya van 3 imágenes';
  static const String adjuntosMuyPesados =
      'Los adjuntos sumarían más de 10 MB. Quita alguno: con una conexión '
      'mala, un mensaje así no llega.';

  /// El orden importa, y quien redacta tiene que saber que importa.
  static String adjuntosOrden(String peso) =>
      'Se verán en este orden. En total, $peso.';

  /// Por qué el botón de enviar no se puede pulsar ahora mismo.
  ///
  /// Lo dice el propio botón. Uno gris y mudo deja a la persona intentándolo
  /// sin saber qué le falta.
  static const String adjuntoAMedias = 'Termina el adjunto antes de enviar';

  /// Qué va adjunto, dicho en la confirmación previa al envío.
  ///
  /// Enviar es irreversible, así que lo que se lleva el mensaje tiene que
  /// verse ANTES, junto al número de destinatarios y por la misma razón: es la
  /// última ocasión de notar que falta algo que se creía puesto.
  static const String resumenSinAdjuntos = 'Va solo con texto.';

  /// Dice **cuántos** de cada cosa, no solo que los hay.
  ///
  /// Con varios adjuntos, «va con imagen» no permite notar que falta la
  /// segunda, que es justo lo que este resumen existe para evitar.
  static String resumenAdjuntos({required int voces, required int imagenes}) {
    String plural(int n, String uno, String varios) =>
        n == 1 ? '1 $uno' : '$n $varios';

    final List<String> partes = <String>[
      if (voces > 0) plural(voces, 'nota de voz', 'notas de voz'),
      if (imagenes > 0) plural(imagenes, 'imagen', 'imágenes'),
    ];
    return 'Va con ${partes.join(' y ')}.';
  }

  /// Una subida que falla dice CUÁL falló.
  ///
  /// «No se pudo enviar» deja a la persona sin saber si repetir el mensaje
  /// entero o solo volver a adjuntar.
  static const String falloSubidaVoz =
      'No se pudo subir la nota de voz, así que no se envió nada. '
      'Vuelve a intentarlo.';
  static const String falloSubidaImagen =
      'No se pudo subir la imagen, así que no se envió nada. '
      'Vuelve a intentarlo o quita la imagen para enviar el resto.';

  // --- Grupos de destinatarios (RF-USR-03, RF-USR-04, DT-08) ----------------
  static const String grupoNuevo = 'Nuevo grupo';
  static const String grupoEditar = 'Editar grupo';
  static const String grupoNombre = 'Nombre del grupo';
  static const String grupoDescripcion = 'Descripción (opcional)';
  static const String grupoBuscar = 'Buscar por nombre o correo';
  static const String grupoQuitarTodos = 'Quitar todos';
  static const String grupoGuardar = 'Guardar';
  static const String grupoGuardando = 'Guardando…';
  static const String grupoDesactivar = 'Desactivar';
  static const String grupoReactivar = 'Reactivar';
  static const String grupoDesactivarTitulo = '¿Desactivar el grupo?';
  static const String grupoSinElegibles =
      'No hay personas disponibles. Invítalas primero desde Usuarios.';
  static const String grupoNinguno =
      'Todavía no hay grupos. Créalos para poder enviar avisos a un conjunto '
      'concreto de catedráticos en vez de a todos.';
  static const String grupoErrorGuardar =
      'No se pudo guardar el grupo. Inténtalo de nuevo.';
  static const String grupoValidacionNombre = 'El grupo necesita un nombre.';
  static const String grupoValidacionSinMiembros =
      'Elige al menos una persona. Un grupo vacío no le llegaría a nadie.';

  static String grupoMiembros(int cuantos) =>
      cuantos == 1 ? '1 miembro' : '$cuantos miembros';
  static String grupoInactivo(int cuantos) =>
      'Desactivado · ${grupoMiembros(cuantos)}';
  static String grupoElegidos(int cuantos) =>
      cuantos == 0 ? 'Nadie elegido todavía' : '$cuantos elegidos';
  static String grupoRozaElLimite(int maximo) =>
      'Este grupo se acerca al máximo de $maximo miembros.';
  static String grupoDesactivarAviso(String nombre) =>
      'No se borra: «$nombre» dejará de aparecer al redactar, pero se conserva '
      'para que los avisos ya enviados sigan diciendo a quién fueron. '
      'Puedes reactivarlo cuando quieras.';

  // --- Detalle del mensaje (RF-ENT-07, 08, 09) ------------------------------
  static const String detalleTitulo = 'Detalle del aviso';
  static const String detalleNotaDeVoz = 'Nota de voz';
  static const String detalleImagen = 'Imagen adjunta';
  static const String detalleSinAdjuntos = 'Este aviso es solo de texto.';
  // --- Programación y recurrencia (RF-PRG-02..11) ---------------------------
  static const String cuandoEnviar = '¿Cuándo se envía?';
  static const String cuandoAhora = 'Ahora mismo';
  static const String cuandoProgramado = 'En una fecha y hora';
  static const String cuandoRecurrente = 'Repetido cada cierto tiempo';
  static const String elegirFecha = 'Elegir fecha';
  static const String elegirHora = 'Elegir hora';
  static const String botonProgramar = 'Programar envío';
  static const String programandoEnvio = 'Programando…';

  static const String repetirCada = 'Repetir cada';
  static const String repetirDesde = 'Desde';
  static const String repetirHasta = 'Hasta';
  static const String repetirHora = 'A las';
  static const String repetirDias = 'Solo estos días';
  static const String repetirTodosLosDias = 'Sin restricción: todos los días';
  static const String vistaPreviaTitulo = 'Próximas ocurrencias';
  static const String vistaPreviaCalcular = 'Ver las próximas fechas';
  static const String vistaPreviaCalculando = 'Calculando…';
  static const String vistaPreviaVacia =
      'Ese patrón no produce ninguna fecha. Revisa el rango, los días y la hora.';
  static const String vistaPreviaPorQue =
      'Un patrón de repetición es fácil de equivocar. Diez fechas concretas '
      'contestan lo que ninguna descripción contesta.';
  static const String vistaPreviaObligatoria =
      'Mira las próximas fechas antes de programar la repetición.';

  static const String validacionFechaObligatoria = 'Elige la fecha y la hora.';
  static const String validacionFechaPasada =
      'Esa fecha y hora ya pasaron. Elige un momento futuro.';
  static const String validacionRangoInvalido =
      'La fecha de fin tiene que ser posterior a la de inicio.';
  static const String recurrenciaFinObligatoria =
      'Toda repetición necesita una fecha de fin. Sin ella sería un envío sin '
      'freno esperando a que alguien se acuerde de pararlo.';

  static String diaSemanaCorto(int dia) => switch (dia) {
    1 => 'Lun',
    2 => 'Mar',
    3 => 'Mié',
    4 => 'Jue',
    5 => 'Vie',
    6 => 'Sáb',
    _ => 'Dom',
  };

  static String programadoCorrecto(String cuando) =>
      'Programado. Saldrá el $cuando.';
  static String recurrenteCorrecto(String primera) =>
      'Repetición programada. La primera vez será el $primera.';

  // --- Lista de programados (RF-PRG-10, 11) ---------------------------------
  static const String programadosTitulo = 'Mensajes programados';
  static const String programadosVacia =
      'No hay nada programado. Los envíos que dejes preparados aparecerán aquí, '
      'con su próxima fecha.';
  static const String accionSuspender = 'Suspender';
  static const String accionReanudar = 'Reanudar';
  static const String accionCancelar = 'Cancelar';
  static const String cancelarTitulo = '¿Cancelar la programación?';

  /// El botón de descartar el diálogo NO puede decir «Cancelar».
  ///
  /// En el diálogo de cancelar una programación habría dos botones diciendo
  /// lo mismo con significados opuestos: uno cancela la programación y el
  /// otro cancela la cancelación. Se nombra por lo que hace.
  static const String noCancelarNada = 'No, dejarla activa';
  static const String cancelarAviso =
      'Cancelar es definitivo: la programación se detiene y no se puede '
      'retomar. Si solo quieres pausarla, usa Suspender.';
  static const String suspenderAviso =
      'Se detiene sin perderse. Puedes reanudarla cuando quieras.';
  static const String yaEnviadoNoSeToca =
      'Ya se envió. Lo enviado no se cancela ni se edita.';

  static String proximaSalida(String cuando) => 'Próxima salida: $cuando';

  static const String destinatariosTodosCorto = 'A todos los catedráticos';
  static const String destinatariosIndividual = 'A personas concretas';
  static const String destinatariosFacultadCorto = 'A una o varias facultades';
  static const String llevaNotaDeVoz = 'Nota de voz';
  static const String llevaImagenAdjunta = 'Imagen';
  static const String pideConfirmacion = 'Pide confirmación';

  static String destinatariosGruposCorto(List<String> nombres) =>
      nombres.isEmpty
      ? 'A grupos'
      : nombres.length == 1
      ? 'Al grupo ${nombres.first}'
      : 'A ${nombres.length} grupos: ${nombres.join(', ')}';
  static String estadoProgramacion(String estado) => switch (estado) {
    'PROGRAMADO' => 'Programado',
    'RECURRENTE_PENDIENTE' => 'Repitiéndose',
    'SUSPENDIDO' => 'Suspendido',
    'CANCELADO' => 'Cancelado',
    'ENVIADO' => 'Enviado',
    'ENVIADO_CON_FALLOS' => 'Enviado con fallos',
    'AGOTADO' => 'Repeticiones agotadas',
    'EN_ENVIO' => 'Enviando…',
    'FALLIDO' => 'Falló',
    _ => estado,
  };

  // --- Confirmación de lectura (RF-CNF-01..07) ------------------------------
  static const String confirmandoLectura = 'Confirmando…';
  static const String confirmacionHecha =
      'Confirmado. Queda constancia de que lo leíste.';
  static const String confirmacionYaHecha =
      'Este mensaje ya estaba confirmado. Una confirmación no se repite.';
  static const String confirmarTitulo = '¿Confirmar que lo leíste?';
  static const String confirmarAviso =
      'Queda registrado con tu nombre, la hora exacta y este dispositivo. '
      'No se puede deshacer.';
  static const String confirmarSi = 'Sí, lo leí';

  static const String entregasTitulo = 'Reporte de entregas';
  static const String entregasVacia =
      'Todavía no hay mensajes enviados. Aquí verás quién recibió cada aviso y '
      'quién lo confirmó.';

  // --- Resumen de la semana en Entregas (DT-07, M-1) --------------------------

  static const String resumenTitulo = 'Últimos 7 días';

  static String resumenEntrega(int porcentaje, int entregados, int total) =>
      'Llegó al $porcentaje % ($entregados de $total)';

  /// Cada combinación de singular y plural, escrita entera.
  ///
  /// Nada de armar la frase por trozos: «Los 1 catedráticos» ya se leyó una vez
  /// al revés en la pantalla de Alcance, y un resumen que obliga a releer se
  /// entiende por las palabras sueltas, no por la frase.
  static String resumenDetalle(int avisos, int sinEntregar) {
    final String enviados = avisos == 1 ? '1 aviso enviado' : '$avisos avisos enviados';
    if (sinEntregar == 0) {
      return avisos == 1
          ? '$enviados, y llegó a todos.'
          : '$enviados, y llegaron a todos.';
    }
    final String faltan = sinEntregar == 1
        ? '1 entrega no llegó'
        : '$sinEntregar entregas no llegaron';
    return '$enviados · $faltan.';
  }

  static String resumenConfirmacion(int porcentaje, int avisos) => avisos == 1
      ? 'Confirmado por el $porcentaje % en el aviso que lo pedía.'
      : 'Confirmado por el $porcentaje % en los $avisos avisos que lo pedían.';

  /// Lo que se dice cuando no hubo avisos en la semana.
  ///
  /// No es un estado neutro. Cuanto más tiempo pasa sin mandar nada, más
  /// registros caducan sin que nadie se entere: el 7 de septiembre de 2026, tras
  /// ocho días de silencio, un aviso no llegó al 23 % (DT-22). Por eso, cuando
  /// hace tiempo que no se envía, se sugiere mirar Alcance antes del próximo.
  static String resumenSinAvisos(int? dias) {
    if (dias == null) {
      return 'Todavía no se ha enviado ningún aviso.';
    }
    return 'No se envió ningún aviso esta semana; el último fue hace $dias días. '
        'Antes del próximo conviene revisar Alcance: en semanas de silencio es '
        'cuando más registros caducan.';
  }

  static const String resumenMirarAlcance =
      'En Alcance está quién no los recibe y qué pedirle a cada uno.';
  static String enviadoEl(String cuando) => 'Enviado el $cuando';
  static String ultimaSalidaEl(String cuando) => 'Última salida el $cuando';
  static const String sinFechaDeEnvio = 'Todavía sin enviar';

  static const String verQuienFalta = 'Ver quién falta';
  static const String ocultarQuienFalta = 'Ocultar la lista';
  static const String cargandoDestinatarios = 'Cargando destinatarios…';
  static const String nadiePendiente = 'Todos confirmaron.';
  static const String estadoNoLeLlego = 'No le llegó';
  static const String estadoSinConfirmar = 'Sin confirmar';
  static const String errorDetalleEntregas =
      'No se pudo cargar la lista de destinatarios.';
  static const String detalleFallidosPrimero =
      'Primero quienes no lo recibieron, después quienes no lo han '
      'confirmado. Los dos casos se resuelven distinto.';

  static const String entregasSinConfirmacion =
      'Este aviso no exigía confirmación.';

  /// La apertura, dicha con el peso que tiene y no más.
  ///
  /// ──────────────────────────────────────────────────────────────────────────
  /// «Abrió» NO es «confirmó», y el reporte no puede insinuar que sí.
  /// ──────────────────────────────────────────────────────────────────────────
  ///
  /// Abrir dice que la aplicación mostró el mensaje delante de la persona.
  /// Confirmar dice que esa persona declaró haberlo leído, con su nombre y la
  /// hora. Lo primero es un indicio; lo segundo, evidencia. Escribirlos con la
  /// misma contundencia sería convertir uno en el otro.
  static String entregasAbiertos(int abiertos, int total, int porcentaje) =>
      'Abierto por $abiertos de $total · $porcentaje %';

  static String entregasSinAbrir(int cuantos) => cuantos == 1
      ? '1 lo recibió y no lo ha abierto'
      : '$cuantos lo recibieron y no lo han abierto';

  static const String entregasAbrirNoEsConfirmar =
      'Abrir no es confirmar: indica que el mensaje se mostró, no que alguien '
      'declarara haberlo leído.';

  static const String detalleNoAbrio = 'No lo ha abierto';
  static const String detalleAbrio = 'Lo abrió';
  static const String detalleAbrioSinConfirmar = 'Lo abrió, sin confirmar';

  static String entregasResumen(int entregados, int total) =>
      'Entregado a $entregados de $total';
  static String entregasConfirmados(
    int confirmados,
    int total,
    int porcentaje,
  ) => 'Confirmado por $confirmados de $total · $porcentaje %';
  static String entregasPendientes(int cuantos) =>
      cuantos == 1 ? 'Falta 1 por confirmar' : 'Faltan $cuantos por confirmar';

  // --- Búsqueda y paginación ------------------------------------------------
  static const String volverArriba = 'Volver arriba';
  static const String etiquetaSinLeer = 'Sin leer';
  static const String etiquetaSinConfirmar = 'Falta confirmar';
  static const String verDetalle = 'Ver detalle';
  static const String ocultarDetalle = 'Ocultar';
  static const String plegarTodo = 'Plegar todo';
  static const String desplegarTodo = 'Desplegar todo';

  static const String buscarMensajes = 'Buscar en título y mensaje';
  static const String buscarBitacora = 'Buscar en la bitácora';
  static const String buscarProgramados = 'Buscar por título o grupo';
  static const String buscarEntregas = 'Buscar por título o grupo';
  static const String buscarLimpiar = 'Limpiar búsqueda';
  static const String verMas = 'Ver más';
  static const String cargandoMas = 'Cargando…';

  static String sinResultados(String termino) =>
      'Nada coincide con «$termino».';
  static String mostrandoDe(int mostrados, int total) =>
      'Mostrando $mostrados de $total';
  static String coincidencias(int cuantas) =>
      cuantas == 1 ? '1 coincidencia' : '$cuantas coincidencias';

  static const String imagenTocarParaVer = 'Ver imagen adjunta';
  static const String imagenCargando = 'Cargando imagen…';
  static const String imagenTocarParaAmpliar = 'Toca para ampliar';

  static const String detalleErrorAdjunto =
      'No se pudo cargar el adjunto. Revisa tu conexión.';

  // --- Instructivo de instalación en iOS (RES-05, R-02) ---------------------
  static const String ingresoInstalarTitulo = 'Instálala en tu iPhone';
  static const String ingresoInstalarDetalle =
      'En iPhone no hay botón de instalar: se hace desde Compartir, en Safari. '
      'Sin ese paso no te llegará ninguna notificación. Toca para ver cómo.';

  static const String instalarTitulo = 'Instala SIAN en tu iPhone';
  static const String instalarPorQue =
      'En iPhone, las notificaciones solo llegan si añades la aplicación a la '
      'pantalla de inicio. Sin este paso no recibirás ninguna alerta, ni '
      'siquiera las urgentes.';
  static const String instalarIosAntiguo =
      'Tu versión de iOS parece anterior a la 16.4. Las notificaciones web '
      'necesitan esa versión o superior; considera actualizar el sistema.';
  static const String botonYaLoHice = 'Ya lo hice';
  static const String botonSeguirSinInstalar = 'Seguir sin instalar';
  static const String avisoSeguirSinInstalar =
      'Podrás leer tus mensajes al abrir la aplicación, pero no te avisará de '
      'nada.';

  static String instalarSoloSafari(String navegador) =>
      'Estás usando $navegador. En iPhone, solo Safari puede añadir una '
      'aplicación a la pantalla de inicio: abre este mismo enlace en Safari.';

  static const List<({int numero, String texto, IconData icono})>
  pasosInstalacionIos = <({int numero, String texto, IconData icono})>[
    (
      numero: 1,
      texto: 'Abre este sitio en Safari, si no lo estás ya.',
      icono: Icons.public,
    ),
    (
      numero: 2,
      texto:
          'Pulsa el botón Compartir, el cuadrado con la flecha hacia arriba.',
      icono: Icons.ios_share,
    ),
    (
      numero: 3,
      texto: 'Desliza y elige «Añadir a pantalla de inicio».',
      icono: Icons.add_to_home_screen,
    ),
    (
      numero: 4,
      texto: 'Confirma con «Añadir».',
      icono: Icons.check_circle_outline,
    ),
    (
      numero: 5,
      texto: 'Abre SIAN desde el icono nuevo y activa las notificaciones.',
      icono: Icons.notifications_active_outlined,
    ),
  ];

  // --- Modo demostración (solo emuladores) ---------------------------------
  static const String demoTitulo = 'Modo demostración';
  static const String demoSubtitulo =
      'Solo con emuladores. Entra con una cuenta sembrada para recorrer los '
      'casos de uso. No es una cuenta de invitado: pasa por el mismo inicio de '
      'sesión y las mismas reglas de seguridad.';
  static const String demoErrorSinSemilla =
      'No se pudo entrar. ¿Ejecutaste «npm run seed:dev» con los emuladores '
      'corriendo?';

  static const String demoCoordinador =
      'Todo el panel: usuarios, grupos, mensajes, entregas y bitácora';
  static const String demoAdministradora1 =
      'Emisora autorizada para urgentes, sin acceso a usuarios ni bitácora';
  static const String demoAdministradora2 =
      'Emisora sin autorización para urgentes: compara con la anterior';
  static const String demoCatedratico =
      'Bandeja de mensajes recibidos, con datos reales de Firestore';
  static const String demoAuditor =
      'Solo lectura: bitácora y entregas, sin poder emitir nada';

  // --- Estado del sistema --------------------------------------------------
  static const String tituloEstado = 'Estado del sistema';
  static const String subtituloEstado =
      'Iteración 1.1 completada. La autenticación llega en la 1.2.';

  static const String cimientosListos = 'Cimientos';
  static const String cimientosDetalle =
      'Dominio, reglas de seguridad e integración continua';

  static const String flutterListo = 'Aplicación Flutter';
  static const String flutterDetalle = 'Compila y sirve como PWA instalable';

  static const String firebasePendiente = 'Firebase';
  static const String firebaseDetalleEmulador =
      'Apuntando a los emuladores locales';
  static const String firebaseDetalleNube = 'Apuntando al proyecto en la nube';
  static const String firebaseDetallePendiente =
      'Sin configurar: falta ejecutar flutterfire configure';
  static const String firebaseDetalleFallido = 'No arrancó';

  static const String autenticacionPendiente = 'Autenticación';
  static const String autenticacionDetalle =
      'Google y correo/contraseña — iteración 1.2';

  static const String notificacionesPendiente = 'Notificaciones';
  static const String notificacionesDetalle =
      'Envío inmediato y recepción — iteración 1.3';

  static const String programacionPendiente = 'Programación y recurrencia';
  static const String programacionDetalle =
      'Despachador y confirmación de lectura — iteración 1.4';

  // --- Etiquetas de estado -------------------------------------------------
  static const String listo = 'Listo';
  static const String pendiente = 'Pendiente';
  static const String enCurso = 'En curso';

  // --- Avisos --------------------------------------------------------------
  static const String avisoEmuladorSinPush =
      'Los emuladores no entregan notificaciones push reales. FCM no tiene '
      'emulador: la llegada al dispositivo solo se verifica desplegando.';

  // ── Catálogos (2.0 · RF-CAT-01, RF-SED-06, RF-FAC-01) ──────────────────────
  static const String seccionCatalogos = 'Catálogos';
  static const String seccionCatalogosTitulo = 'Catálogos';
  static const String seccionCatalogosDescripcion =
      'Las listas de las que se elige en el resto de SIAN: las facultades que '
      'ofrece su sede y, para el superadministrador, las sedes y la lista de '
      'facultades de la UMG.';
  static const String catalogoFacultadesExplicacion =
      'Sirven para enviar un aviso a toda una facultad y para ordenar los grupos.';
  static const String catalogoSedesExplicacion =
      'Cada sede tiene su propia gente, sus grupos y sus avisos. Solo el '
      'superadministrador las mantiene.';
  static String catalogoFacultadesDe(String sede) => 'Facultades de $sede';
  static const String catalogoSedes = 'Sedes';
  static String catalogoAgregar(String elemento) => 'Agregar $elemento';
  static String catalogoBuscar(String elemento) => 'Buscar $elemento';
  static String catalogoVacio(String elemento) =>
      'Todavía no hay ninguna $elemento. Use «Agregar $elemento».';
  static const String catalogoNoSePudoLeer =
      'No se pudo leer la lista. Revise la conexión y vuelva a abrir esta sección.';
  static const String catalogoNoSeGuardo =
      'No se pudo guardar el cambio. Inténtelo de nuevo.';
  static const String catalogoActiva = 'Activa';
  static const String catalogoInactiva = 'Inactiva: no se ofrece para elegir';
  static String catalogoCambiarNombre(String nombre) =>
      'Cambiar el nombre de «$nombre»';
  static const String catalogoNombre = 'Nombre';
  static const String catalogoNombreAyuda =
      'Como se verá en las listas. Se puede cambiar después.';
  static const String catalogoNombreCorto =
      'Escriba un nombre de al menos 2 caracteres.';
  static String catalogoDesactivarTitulo(String nombre) =>
      '¿Desactivar «$nombre»?';
  static String catalogoDesactivarExplicacion(String elemento) =>
      'Dejará de ofrecerse para elegir. Lo ya registrado conserva su nombre, y '
      'puede reactivar esta $elemento cuando quiera.';
  static String catalogoReactivarTitulo(String nombre) =>
      '¿Reactivar «$nombre»?';
  static String catalogoReactivarExplicacion(String elemento) =>
      'Volverá a ofrecerse para elegir, tal como estaba.';

  // ── Sede de trabajo (2.0 · RF-SED-04) ─────────────────────────────────────
  static String sedeDeTrabajo(String sede) => 'Sede de trabajo: $sede. Cambiar';

  // ── Facultades en grupos y usuarios (2.0 · RF-FAC-01, RF-FAC-03) ─────────
  static const String grupoFacultad = 'Facultad (opcional)';
  static const String grupoSinFacultad = 'Sin facultad';
  static const String filtroTodasLasFacultades = 'Todas las facultades';
  static const String usuarioFacultades = 'Facultades';
  static const String usuarioSinFacultad = 'Sin facultad';
  static const String usuarioCambiar = 'Cambiar';
  static String usuarioCambiarFacultadesDe(String nombre) =>
      'Cambiar las facultades de $nombre';
  static String usuarioFacultadesDe(String nombre) => 'Facultades de $nombre';
  static const String usuarioFacultadesGuardadas = 'Facultades actualizadas.';

  // ── Personas y sedes (2.0.1 · RF-SED-02, RF-SED-06) ──────────────────────
  static const String personasYSedes = 'Personas y sedes';
  static const String personasYSedesExplicacion =
      'En qué sedes está cada persona y con qué rol en cada una. Lo de dentro '
      'de cada sede (facultades, grupos) lo mantiene su coordinación.';
  static const String administracionGeneral = 'Superadministrador';
  static const String administracionGeneralAyuda =
      'Crea las sedes y pone a la gente en ellas. Solo lo designa otro '
      'superadministrador.';
  static const String botonSedes = 'Sedes';
  static String cambiarSedesDe(String nombre) => 'Cambiar las sedes de $nombre';
  static String sedesDe(String nombre) => 'Sedes de $nombre';
  static String rolEn(String sede) => 'Rol en $sede';
  static const String sedesAlMenosUna =
      'Tiene que quedar en al menos una sede. Si ya no debe usar SIAN, '
      'desactive su cuenta en Usuarios.';
  static const String sedesGuardadas =
      'Sedes actualizadas. La persona las verá la próxima vez que abra SIAN.';
  static const String sedesSoloAdministracionGeneral =
      'Las sedes, y en qué sede está cada persona, los mantiene el '
      'superadministrador.';
  static const String invitarFacultades =
      'Facultades con que entra (opcional). Entra en la sede donde está trabajando.';
  static const String adminGeneralPropia =
      'El suyo lo cambia otro superadministrador.';
  static const String adminGeneralSinPanel =
      'Un catedrático no tiene panel de administración: no podría ejercerlo.';
  static const String adminGeneralDada =
      'Designado superadministrador. Lo verá la próxima vez que abra SIAN.';
  static const String adminGeneralQuitada = 'Ya no es superadministrador.';

  // ── Bloques de Catálogos (2.0.3) ──────────────────────────────────────────
  /// «2 facultades activas · 1 inactiva», o «Cargando…».
  static String resumenCatalogo(
    List<ElementoCatalogo>? elementos,
    String uno,
    String varios,
  ) {
    if (elementos == null) {
      return 'Cargando…';
    }
    final int activas = elementos.where((ElementoCatalogo e) => e.activa).length;
    final int inactivas = elementos.length - activas;
    if (elementos.isEmpty) {
      return 'Ninguna $uno todavía';
    }
    final String a =
        '$activas ${activas == 1 ? '$uno activa' : '$varios activas'}';
    return inactivas == 0
        ? a
        : '$a · $inactivas ${inactivas == 1 ? 'inactiva' : 'inactivas'}';
  }

  static String resumenPersonas(int? total) => total == null
      ? 'Cargando…'
      : '$total ${total == 1 ? 'persona' : 'personas'} en todas las sedes';

  // ── El catedrático en varias sedes (2.0.8) ───────────────────────────────
  static String estaEnSede(String sede) => 'Está en la sede $sede';
  static String susFacultades(List<String> facultades) => facultades.length == 1
      ? 'Facultad: ${facultades.single}'
      : 'Facultades: ${facultades.join(', ')}';
  static const String cambiarDeSede = 'Cambiar de sede';
  static String pendienteEnOtraSede(
    String sede, {
    required int sinLeer,
    required int urgentes,
  }) {
    final String leer = sinLeer == 1 ? '1 sin leer' : '$sinLeer sin leer';
    final String urg = urgentes == 0
        ? ''
        : urgentes == 1
        ? ', 1 urgente sin confirmar'
        : ', $urgentes urgentes sin confirmar';
    return 'En $sede: $leer$urg. Ver';
  }

  static String paraFacultades(List<String> facultades) =>
      'Para: ${facultades.join(', ')}';

  // ── Grupos coherentes con la sede y la facultad (2.0.7) ──────────────────
  static String grupoMiembrosFuera(int n, {required bool conFacultad}) {
    final String donde = conFacultad
        ? 'de esta sede con la facultad del grupo'
        : 'de esta sede';
    return n == 1
        ? 'Un miembro ya no es $donde. No recibirá los avisos del grupo.'
        : '$n miembros ya no son $donde. No recibirán los avisos del grupo.';
  }

  static const String grupoQuitarlos = 'Quitarlos';
  static const String grupoSoloDeLaFacultad =
      'Solo aparecen las personas de esta sede que tienen la facultad del grupo.';

  // ── Catálogo único de facultades y lo que ofrece cada sede (2.0.6) ────────
  static const String catalogoFacultadesUnico = 'Facultades de la UMG';
  static const String catalogoFacultadesUnicoExplicacion =
      'La lista única de facultades. Cada facultad existe una sola vez y es la '
      'misma en todas las sedes; cada sede elige de aquí las que ofrece. Solo '
      'el superadministrador la mantiene.';
  static const String ofertaPorSede = 'Facultades que ofrece cada sede';
  static const String ofertaSede = 'Sede';
  static const String ofertaExplicacion =
      'Marque las facultades que ofrece la sede. A cada persona solo se le '
      'pueden asignar las que su sede ofrece. Si falta una facultad, pídasela '
      'al superadministrador: él la agrega a la lista de la UMG.';
  static const String ofertaCatalogoVacio =
      'La lista de facultades de la UMG está vacía. El superadministrador la '
      'llena en «Facultades de la UMG».';
  static const String ofertaDesactivadaEnCatalogo =
      'Desactivada en la lista de la UMG';
  static String ofertaOfrecida(String facultad, String sede) =>
      '$facultad: se ofrece en $sede.';
  static String ofertaRetirada(String facultad, String sede) =>
      '$facultad: ya no se ofrece en $sede.';
  static String resumenOferta(List<ElementoCatalogo>? ofrecidas) {
    if (ofrecidas == null) {
      return 'Cargando…';
    }
    final int n = ofrecidas.where((ElementoCatalogo e) => e.activa).length;
    return n == 0
        ? 'Ninguna facultad ofrecida'
        : '$n ${n == 1 ? 'facultad ofrecida' : 'facultades ofrecidas'}';
  }

  static String facultadesEnSede(String sede) => 'Facultades en $sede';
  static String sedeSinFacultades(String sede) =>
      '$sede no ofrece facultades todavía.';

  // ── Todo de una persona en Usuarios (2.0.4) ───────────────────────────────
  static const String usuariosEstaSede = 'Esta sede';
  static const String usuariosTodasLasSedes = 'Todas las sedes';
  static const String usuarioSedes = 'Sedes';
  static const String usuarioDeOtraSede = 'de otra sede';
  static String nombreDeRol(String rol) => switch (rol) {
    'COORDINADOR' => 'Coordinador',
    'ADMINISTRADORA' => 'Administradora',
    'AUDITOR' => 'Auditor',
    'CATEDRATICO' => 'Catedrático',
    _ => rol,
  };
}
