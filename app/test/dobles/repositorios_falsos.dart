/// Dobles de prueba en memoria.
///
/// Documento 02, sección 3: el patrón Repository existe precisamente para
/// «permitir pruebas con repositorios en memoria». Ninguna prueba de este
/// paquete toca la red, Firebase ni un emulador.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:sian/domain/repositorios.dart';
import 'package:sian/core/navegador.dart';
import 'package:sian/infrastructure/firebase/repositorio_administracion.dart';
import 'package:sian/infrastructure/firebase/repositorio_dispositivos.dart';
import 'package:sian/infrastructure/firebase/repositorio_adjuntos.dart';
import 'package:sian/infrastructure/firebase/repositorio_envio.dart';
import 'package:sian/infrastructure/firebase/repositorio_grupos.dart';
import 'package:sian/infrastructure/firebase/repositorio_programacion.dart';
import 'package:sian/domain/rol.dart';
import 'package:sian/domain/sesion.dart';
import 'package:sian/infrastructure/firebase/repositorio_respuestas.dart';
import 'package:sian/infrastructure/firebase/repositorio_catalogos.dart';

class RepositorioSesionFalso implements RepositorioSesion {
  RepositorioSesionFalso({Sesion inicial = const SesionAnonima()})
    : _ultima = inicial;

  final StreamController<Sesion> _controlador =
      StreamController<Sesion>.broadcast();

  /// Último estado emitido.
  ///
  /// Un `broadcast` no guarda nada: quien se suscriba después de una emisión
  /// no la recibe jamás. Firebase sí entrega el estado actual al suscribirse,
  /// así que el doble tiene que hacer lo mismo o mentiría sobre el
  /// comportamiento que imita.
  Sesion _ultima;

  /// Credenciales aceptadas: correo → sesión resultante.
  final Map<String, Sesion> credenciales = <String, Sesion>{};

  /// Registro de lo ocurrido, para poder afirmar sobre ello.
  final List<String> correosIntentados = <String>[];
  final List<String> correosRecuperados = <String>[];
  int vecesQueSalio = 0;

  /// Rechazo sin reconocer. Misma regla que el repositorio real: una sesión
  /// anónima que llega tras un rechazo no lo borra, porque la credencial
  /// desaparece precisamente a causa del rechazo.
  SesionRechazada? _rechazoSinReconocer;

  /// ¿Queda credencial viva en «Firebase»?
  ///
  /// ──────────────────────────────────────────────────────────────────────
  /// Un rechazo deja al cliente SIN credencial.
  /// ──────────────────────────────────────────────────────────────────────
  ///
  /// El servidor borra la credencial recién creada para no dejar cuentas
  /// huérfanas. Importa reproducirlo porque `authStateChanges` solo avisa de
  /// **cambios**: cerrar una sesión que ya estaba cerrada no emite nada, y
  /// este doble tiene que callarse igual que Firebase o dejaría pasar
  /// justamente el fallo que dejó muerto el botón «Volver al inicio de
  /// sesión».
  bool _hayCredencial = false;

  /// Empuja un estado de sesión, como si Firebase hubiera cambiado.
  void emitir(Sesion sesion) {
    Sesion efectiva = sesion;

    if (sesion is SesionRechazada) {
      _rechazoSinReconocer = sesion;
      _hayCredencial = false;
    } else if (sesion is SesionActiva) {
      _rechazoSinReconocer = null;
      _hayCredencial = true;
    } else if (sesion is SesionAnonima) {
      _hayCredencial = false;
      if (_rechazoSinReconocer != null) {
        efectiva = _rechazoSinReconocer!;
      }
    }

    _ultima = efectiva;
    if (_controlador.hasListener) {
      _controlador.add(efectiva);
    }
  }

  @override
  Stream<Sesion> observar() async* {
    yield _ultima;
    yield* _controlador.stream;
  }

  @override
  Future<void> entrarConCorreo({
    required String correo,
    required String contrasena,
  }) async {
    correosIntentados.add(correo);
    final Sesion? resultado = credenciales[correo.trim().toLowerCase()];
    if (resultado == null) {
      throw StateError('credenciales no válidas');
    }
    emitir(resultado);
  }

  /// Correos que el doble acepta registrar. Los demás se rechazan, como haría
  /// la lista blanca.
  final Set<String> correosInvitados = <String>{};

  final List<String> correosRegistrados = <String>[];

  /// Sesión que devuelve el inicio con Google, si se configuró.
  Sesion? resultadoGoogle;
  int vecesQueEntroConGoogle = 0;

  @override
  Future<void> entrarConGoogle() async {
    vecesQueEntroConGoogle += 1;
    final Sesion? r = resultadoGoogle;
    if (r != null) {
      emitir(r);
    }
  }

  @override
  Future<void> registrarConCorreo({
    required String correo,
    required String contrasena,
  }) async {
    final String normalizado = correo.trim().toLowerCase();
    correosRegistrados.add(normalizado);

    if (!correosInvitados.contains(normalizado)) {
      // Igual que en producción: la credencial se crea, pero el servidor la
      // rechaza y la borra por no estar en la lista blanca.
      emitir(
        SesionRechazada(
          motivo: MotivoRechazo.fueraDeListaBlanca,
          correo: normalizado,
        ),
      );
      return;
    }

    final Sesion? resultado = credenciales[normalizado];
    if (resultado != null) {
      emitir(resultado);
    }
  }

  @override
  Future<void> recuperarContrasena(String correo) async {
    correosRecuperados.add(correo);
  }

  @override
  Future<void> salir() async {
    vecesQueSalio += 1;
    _rechazoSinReconocer = null;

    // Si no quedaba credencial, Firebase no emite nada: no hay cambio que
    // anunciar. Callarse aquí es lo fiel, y es lo que obliga a que volver del
    // rechazo funcione sin depender de un evento que nunca llega.
    if (_hayCredencial) {
      emitir(const SesionAnonima());
    }
  }

  Future<void> cerrar() => _controlador.close();
}

class RepositorioBandejaFalso implements RepositorioBandeja {
  RepositorioBandejaFalso(this.mensajes);

  List<MensajeRecibido> mensajes;

  /// UIDs con los que se consultó el historial. Sirve para verificar que la
  /// bandeja pide **su** historial y no el de otro.
  final List<String> uidsConsultados = <String>[];

  /// Firestore no devuelve una lista y se calla: la reemite cada vez que algo
  /// cambia. Imitarlo importa porque hay comportamiento —qué desaparece de la
  /// pantalla y cuándo— que solo se manifiesta en esa segunda emisión.
  // ignore: close_sinks — lo cierra cada prueba en su `tearDown`.
  final StreamController<List<MensajeRecibido>> _cambios =
      StreamController<List<MensajeRecibido>>.broadcast();

  /// Empuja una versión nueva del historial, como si el servidor hubiera
  /// cambiado un estado.
  void emitir(List<MensajeRecibido> nuevos) {
    mensajes = nuevos;
    if (_cambios.hasListener) {
      _cambios.add(nuevos);
    }
  }

  /// Cambia el estado de un mensaje y reemite, que es lo que hace el servidor
  /// cuando alguien abre o confirma.
  void cambiarEstado(String mensajeId, String estado) {
    emitir(
      mensajes
          .map(
            (MensajeRecibido m) => m.mensajeId == mensajeId
                ? MensajeRecibido(
                    mensajeId: m.mensajeId,
                    titulo: m.titulo,
                    cuerpo: m.cuerpo,
                    tipo: m.tipo,
                    estado: estado,
                    requiereConfirmacion: m.requiereConfirmacion,
                    emisor: m.emisor,
                    entregadoEn: m.entregadoEn,
                    abiertoEn: m.abiertoEn,
                    confirmadoEn: m.confirmadoEn,
                    adjuntos: m.adjuntos,
                  )
                : m,
          )
          .toList(),
    );
  }

  Future<void> cerrar() => _cambios.close();

  @override
  Stream<List<MensajeRecibido>> observarHistorial(String uid) async* {
    uidsConsultados.add(uid);
    yield mensajes;
    yield* _cambios.stream;
  }
}

/// Usuario de prueba con valores por omisión razonables.
UsuarioSesion usuarioDePrueba({
  required Rol rol,
  String uid = 'uid-1',
  String nombre = 'Persona de Prueba',
  String correo = 'prueba@umg.edu.gt',
  bool puedeEmitirUrgentes = false,
  bool puedeCrearRecurrentes = false,
  bool adminGeneral = false,
}) {
  return UsuarioSesion(
    uid: uid,
    correo: correo,
    nombre: nombre,
    rol: rol,
    activo: true,
    puedeEmitirUrgentes: puedeEmitirUrgentes,
    puedeCrearRecurrentes: puedeCrearRecurrentes,
    adminGeneral: adminGeneral,
  );
}

/// Copia un usuario cambiando solo si recibe avisos.
extension ConRecepcion on UsuarioSesion {
  UsuarioSesion conRecepcion(bool recibe) => UsuarioSesion(
    uid: uid,
    correo: correo,
    nombre: nombre,
    rol: rol,
    activo: activo,
    puedeEmitirUrgentes: puedeEmitirUrgentes,
    puedeCrearRecurrentes: puedeCrearRecurrentes,
    recibeAvisos: recibe,
  );
}

/// Doble del repositorio de administración.
///
/// Extiende el real en lugar de reimplementarlo: solo se sustituyen las
/// lecturas, que son las únicas que una prueba de widget necesita. Las
/// escrituras van a Cloud Functions y no se ejercitan aquí.
class RepositorioAdminFalso extends RepositorioAdministracion {
  RepositorioAdminFalso({
    this.invitaciones = const <InvitacionVista>[],
    this.usuarios = const <UsuarioVista>[],
    this.asientos = const <AsientoVista>[],
  });

  final List<InvitacionVista> invitaciones;
  final List<UsuarioVista> usuarios;
  final List<AsientoVista> asientos;

  /// Cambios de administración general pedidos (2.0.2).
  final List<({String uid, bool valor})> cambiosAdminGeneral =
      <({String uid, bool valor})>[];

  @override
  Future<void> cambiarAdminGeneral({required String uid, required bool valor}) async =>
      cambiosAdminGeneral.add((uid: uid, valor: valor));

  /// Lo que se pidió sobre coordinar facultades (RF-FAC-06).
  final List<String> coordinaciones = <String>[];

  @override
  Future<void> cambiarCoordinacion({
    required String uid,
    required List<String> facultades,
  }) async => coordinaciones.add('$uid ${facultades.join(',')}');

  /// Invitaciones pedidas, como «correo rol facultades».
  final List<String> invitadas = <String>[];

  @override
  Future<ResultadoCarga> crearInvitacion({
    required String correo,
    required String rol,
    String nombre = '',
    List<String> facultades = const <String>[],
  }) async {
    invitadas.add('$correo $rol ${facultades.join(',')}');
    return ResultadoCarga(
      creadas: 0,
      rechazadas: const <({int numero, String error})>[],
      agregadas: <String>[correo],
    );
  }

  @override
  Stream<List<InvitacionVista>> observarInvitaciones({String? sede, List<String>? ambitos}) =>
      Stream<List<InvitacionVista>>.value(invitaciones);

  @override
  Stream<List<UsuarioVista>> observarUsuarios({String? sede, List<String>? ambitos}) =>
      Stream<List<UsuarioVista>>.value(usuarios);

  @override
  Stream<List<AsientoVista>> observarBitacora({
    String? tipo,
    int limite = 100,
    String? sede,
    List<String>? ambitos,
  }) => Stream<List<AsientoVista>>.value(
    tipo == null || tipo.isEmpty
        ? asientos
        : asientos.where((AsientoVista a) => a.tipo == tipo).toList(),
  );
}

/// Doble del repositorio de dispositivos.
///
/// Extiende el real y sustituye únicamente lo que habla con Firebase Cloud
/// Messaging, que no existe en la máquina virtual de las pruebas.
class RepositorioDispositivosFalso extends RepositorioDispositivos {
  RepositorioDispositivosFalso({
    required EntornoNavegador entorno,
    this.permiso = EstadoPermiso.pendiente,
    this.resultado,
  }) : super(entorno: entorno);

  EstadoPermiso permiso;
  ResultadoRegistro? resultado;
  int vecesQuePidioPermiso = 0;

  /// Mensajes que llegan con la aplicación en primer plano.
  ///
  /// El repositorio real devuelve `FirebaseMessaging.onMessage`, que en las
  /// pruebas no existe. Este controlador permite empujar uno a mano y
  /// comprobar que la aplicación lo hace visible — porque el navegador no lo
  /// hace, y durante una ronda entera nadie estaba escuchando.
  // ignore: close_sinks — lo cierra cada prueba en su `tearDown`.
  final StreamController<RemoteMessage> mensajes =
      StreamController<RemoteMessage>.broadcast();

  @override
  Stream<RemoteMessage> mensajesEnPrimerPlano() => mensajes.stream;

  /// Lo llama el `tearDown` de la prueba.
  Future<void> cerrar() => mensajes.close();

  @override
  Future<EstadoPermiso> consultarPermiso() async => permiso;

  /// Cuántas veces se pidió con notificación de prueba. Es lo que se disparaba
  /// de más al desplazar la pantalla.
  int vecesConPrueba = 0;

  @override
  Future<ResultadoRegistro> pedirPermisoYRegistrar({
    bool enviarPrueba = true,
  }) async {
    vecesQuePidioPermiso += 1;
    if (enviarPrueba) {
      vecesConPrueba += 1;
    }
    final ResultadoRegistro r =
        resultado ??
        const ResultadoRegistro(
          permiso: EstadoPermiso.concedido,
          registrado: true,
          puedeRecibir: true,
          pruebaEnviada: true,
        );
    permiso = r.permiso;
    refrescado = true;
    return r;
  }

  bool refrescado = false;

  @override
  bool get yaRefrescado => refrescado;
}

/// Doble del repositorio de envío: registra lo que se le pidió.
/// Doble de la subida a Cloud Storage.
///
/// Anota contra qué identificador subió cada cosa: los dos adjuntos de un
/// mismo mensaje tienen que compartirlo, porque las reglas de Storage cuelgan
/// de la ruta `mensajes/{id}/…` y el mensaje se crea después.
class RepositorioAdjuntosFalso extends RepositorioAdjuntos {
  int vecesQueSubioVoz = 0;
  int vecesQueSubioImagen = 0;
  String? idDeLaVoz;
  String? idDeLaImagen;
  int _siguiente = 0;

  /// Para comprobar que un adjunto que no sube no deja pasar el envío.
  bool fallaLaVoz = false;
  bool fallaLaImagen = false;

  @override
  String reservarIdMensaje() => 'reservado-${_siguiente++}';

  @override
  Future<AdjuntoSubido> subirVoz({
    required String mensajeId,
    required Uint8List bytes,
    required String tipoMime,
    required int duracionSeg,
    int orden = 1,
  }) async {
    vecesQueSubioVoz += 1;
    idDeLaVoz = mensajeId;
    if (fallaLaVoz) {
      throw StateError('la subida de la voz falló');
    }
    return AdjuntoSubido(
      tipo: 'AUDIO',
      ruta: 'mensajes/$mensajeId/$orden-voz.webm',
      bytes: bytes.length,
      tipoMime: tipoMime,
      duracionSeg: duracionSeg,
    );
  }

  @override
  Future<AdjuntoSubido> subirImagen({
    required String mensajeId,
    required Uint8List bytes,
    required String tipoMime,
    required String nombreOriginal,
    int orden = 1,
  }) async {
    vecesQueSubioImagen += 1;
    idDeLaImagen = mensajeId;
    if (fallaLaImagen) {
      throw StateError('la subida de la imagen falló');
    }
    return AdjuntoSubido(
      tipo: 'IMAGEN',
      ruta: 'mensajes/$mensajeId/$orden-imagen.png',
      bytes: bytes.length,
      tipoMime: tipoMime,
    );
  }
}

class RepositorioEnvioFalso extends RepositorioEnvio {
  RepositorioEnvioFalso({this.conteo = 3, this.personasDisponibles = const <PersonaDestinataria>[]});

  final int conteo;

  /// Lo que devolvería `personasDestinatarias` (U-6).
  final List<PersonaDestinataria> personasDisponibles;

  /// Los destinatarios del último conteo, para comprobar a quién iba.
  Destinatarios? ultimosDestinatarios;

  @override
  Future<List<PersonaDestinataria>> personas() async => personasDisponibles;

  Map<String, int> motivos = <String, int>{};
  int excluidos = 0;

  int vecesQueConto = 0;
  int vecesQueEnvio = 0;
  bool? ultimaUrgente;
  bool? ultimaConfirmacionUrgente;
  String? ultimoTitulo;

  /// Identificadores reservados en cada envío, en orden.
  ///
  /// Es lo que permite comprobar la mitad cliente de DT-24: que el mismo
  /// formulario reserve uno solo, y que al vaciarse el siguiente sea otro.
  List<String?> idsReservados = <String?>[];

  String? get ultimoMensajeId => idsReservados.lastOrNull;

  /// Lo que se mandó, en el orden en que se mandó.
  List<AdjuntoSubido> ultimosAdjuntos = const <AdjuntoSubido>[];

  AdjuntoSubido? get ultimaVoz => ultimosAdjuntos
      .where((AdjuntoSubido a) => a.tipo == 'AUDIO')
      .firstOrNull;
  AdjuntoSubido? get ultimaImagen => ultimosAdjuntos
      .where((AdjuntoSubido a) => a.tipo == 'IMAGEN')
      .firstOrNull;
  ResultadoEnvio? resultado;

  @override
  Future<ConteoDestinatarios> contar(Destinatarios destinatarios) async {
    vecesQueConto += 1;
    ultimosDestinatarios = destinatarios;
    return ConteoDestinatarios(
      total: conteo,
      excluidos: excluidos,
      motivos: motivos,
    );
  }

  @override
  Future<ResultadoEnvio> enviarInmediato({
    required String titulo,
    required String cuerpo,
    required bool urgente,
    required bool requiereConfirmacion,
    required Destinatarios destinatarios,
    bool confirmacionUrgente = false,
    String? mensajeId,
    List<AdjuntoSubido> adjuntos = const <AdjuntoSubido>[],
  }) async {
    vecesQueEnvio += 1;
    idsReservados.add(mensajeId);
    ultimosAdjuntos = adjuntos;
    ultimaUrgente = urgente;
    ultimaConfirmacionUrgente = confirmacionUrgente;
    ultimoTitulo = titulo;

    return resultado ??
        ResultadoEnvio(
          mensajeId: 'm1',
          estado: 'ENVIADO',
          total: conteo,
          entregados: conteo,
          fallidos: 0,
        );
  }
}

/// Doble del repositorio de grupos.
///
/// Extiende el real: solo se sustituyen la lectura y las dos escrituras, que
/// es todo lo que una prueba de widget necesita.
class RepositorioGruposFalso extends RepositorioGrupos {
  RepositorioGruposFalso({
    this.grupos = const <GrupoDetalle>[],
    this.personas = const <Elegible>[],
  });

  final List<GrupoDetalle> grupos;

  /// Quiénes se pueden agrupar. Los devuelve el servidor ya filtrados: un
  /// administrador académico no puede leer el padrón.
  final List<Elegible> personas;

  /// Cuántas veces se pidió la lista: cambia de sede, se vuelve a pedir.
  int vecesQuePidioElegibles = 0;

  @override
  Future<List<Elegible>> elegibles() async {
    vecesQuePidioElegibles += 1;
    return personas;
  }

  int vecesQueGuardo = 0;
  String? ultimoNombre;
  List<String>? ultimosMiembros;
  String? ultimoGrupoId;
  String? ultimaFacultadId;

  final List<({String grupoId, bool activo})> cambiosDeEstado =
      <({String grupoId, bool activo})>[];

  @override
  Stream<List<GrupoDetalle>> observarGrupos({String? sede, List<String>? ambitos}) =>
      Stream<List<GrupoDetalle>>.value(grupos);

  @override
  Future<String> guardar({
    required String nombre,
    required String descripcion,
    required List<String> miembros,
    String? grupoId,
    String? facultadId,
  }) async {
    vecesQueGuardo += 1;
    ultimoNombre = nombre;
    ultimosMiembros = miembros;
    ultimoGrupoId = grupoId;
    ultimaFacultadId = facultadId;
    return grupoId ?? 'g-nuevo';
  }

  @override
  Future<void> cambiarEstado({
    required String grupoId,
    required bool activo,
  }) async {
    cambiosDeEstado.add((grupoId: grupoId, activo: activo));
  }
}

/// Doble del repositorio de programación y confirmación.
class RepositorioProgramacionFalso extends RepositorioProgramacion {
  RepositorioProgramacionFalso({
    this.programados = const <MensajeProgramado>[],
  });

  final List<MensajeProgramado> programados;

  final List<String> abiertos = <String>[];
  final List<String> confirmados = <String>[];
  final List<({String mensajeId, String accion})> cambios =
      <({String mensajeId, String accion})>[];

  /// Error que devolverá la próxima confirmación, si se configura.
  Exception? errorAlConfirmar;

  /// Autor con el que se restringió la consulta, si se restringió.
  ///
  /// Sirve para comprobar que un administrador académico pide SOLO los suyos:
  /// pedir todos no devuelve «los suyos», devuelve `permission-denied`.
  String? filtradoPor;

  /// La sede que pidió la última consulta (2.0-f).
  String? sedePedida;
  List<String>? ambitosPedidos;

  @override
  Stream<List<MensajeProgramado>> observarProgramados({
    String? soloDe,
    String? sede,
    List<String>? ambitos,
  }) {
    ambitosPedidos = ambitos;
    filtradoPor = soloDe;
    sedePedida = sede;
    return Stream<List<MensajeProgramado>>.value(programados);
  }

  @override
  Future<void> marcarAbierto(String mensajeId) async {
    abiertos.add(mensajeId);
  }

  @override
  Future<void> confirmarLectura({
    required String mensajeId,
    required String dispositivo,
  }) async {
    final Exception? e = errorAlConfirmar;
    if (e != null) {
      throw e;
    }
    confirmados.add(mensajeId);
  }

  @override
  Future<void> cambiar({
    required String mensajeId,
    required String accion,
  }) async {
    cambios.add((mensajeId: mensajeId, accion: accion));
  }

  /// Detalle que devolverá `detalleEntregas`.
  List<DestinatarioEntrega> detalle = const <DestinatarioEntrega>[];

  /// Cuántas veces se pidió. Sirve para comprobar que NO se pide hasta que
  /// alguien lo abre: son varias lecturas por mensaje.
  int vecesQuePidioDetalle = 0;

  @override
  Future<List<DestinatarioEntrega>> detalleEntregas(String mensajeId) async {
    vecesQuePidioDetalle += 1;
    return detalle;
  }
}

/// Doble del repositorio de respuestas (DT-27).
///
/// Guarda en memoria y emite al momento, como haría Firestore con la caché:
/// lo que se envía aparece en la conversación sin esperar al servidor.
class RepositorioRespuestasFalso extends RepositorioRespuestas {
  RepositorioRespuestasFalso({
    List<Hilo> hilosDelEmisor = const <Hilo>[],
    Map<String, Hilo> hilosPorMensaje = const <String, Hilo>{},
    Map<String, List<Turno>> turnos = const <String, List<Turno>>{},
  }) : _hilosDelEmisor = List<Hilo>.of(hilosDelEmisor),
       _hilosPorMensaje = Map<String, Hilo>.of(hilosPorMensaje),
       _turnos = <String, List<Turno>>{
         for (final MapEntry<String, List<Turno>> e in turnos.entries)
           e.key: List<Turno>.of(e.value),
       };

  final List<Hilo> _hilosDelEmisor;
  final Map<String, Hilo> _hilosPorMensaje;
  final Map<String, List<Turno>> _turnos;

  final List<({String mensajeId, String texto, String turnoId, String? hiloUid})>
  enviados =
      <({String mensajeId, String texto, String turnoId, String? hiloUid})>[];
  final List<({String mensajeId, String? hiloUid})> leidos =
      <({String mensajeId, String? hiloUid})>[];

  /// Error que devolverá la próxima respuesta, si se configura. Se consume.
  Exception? errorAlResponder;

  /// Si se configura, la respuesta espera a que se complete: sirve para
  /// comprobar qué pasa mientras se envía.
  Completer<void>? esperaAlResponder;

  int _siguienteId = 0;

  @override
  String nuevoIdDeTurno() => 'turno${(_siguienteId++).toString().padLeft(8, '0')}';

  @override
  Stream<Hilo?> observarHilo(String mensajeId, String uid) =>
      Stream<Hilo?>.value(_hilosPorMensaje[mensajeId]);

  @override
  Stream<List<Turno>> observarTurnos(String mensajeId, String uid) =>
      Stream<List<Turno>>.value(
        _turnos['$mensajeId/$uid'] ?? const <Turno>[],
      );

  @override
  Stream<List<Hilo>> observarHilosDelEmisor(String emisorUid) =>
      Stream<List<Hilo>>.value(_hilosDelEmisor);

  @override
  Future<void> responder({
    required String mensajeId,
    required String texto,
    required String turnoId,
    String? hiloUid,
  }) async {
    enviados.add((
      mensajeId: mensajeId,
      texto: texto,
      turnoId: turnoId,
      hiloUid: hiloUid,
    ));
    final Completer<void>? espera = esperaAlResponder;
    if (espera != null) {
      await espera.future;
    }
    final Exception? e = errorAlResponder;
    if (e != null) {
      errorAlResponder = null;
      throw e;
    }
  }

  @override
  Future<void> marcarLeido({required String mensajeId, String? hiloUid}) async {
    leidos.add((mensajeId: mensajeId, hiloUid: hiloUid));
  }
}

/// Un catálogo en memoria (2.0): sedes o facultades para las pruebas.
class FuenteCatalogoEnMemoria implements FuenteCatalogo {
  FuenteCatalogoEnMemoria(this.elementos);

  List<ElementoCatalogo> elementos;
  final List<Map<String, Object?>> guardados = <Map<String, Object?>>[];

  @override
  Stream<List<ElementoCatalogo>> observar() =>
      Stream<List<ElementoCatalogo>>.value(ordenarCatalogo(elementos));

  @override
  Future<void> guardar({required String nombre, String? id, bool? activa}) async {
    guardados.add(<String, Object?>{'id': id, 'nombre': nombre, 'activa': activa});
  }
}


/// Lo que ofrece cada sede (2.0.6), en memoria. Con [rechazo], el servidor
/// no deja el cambio y responde ese mensaje.
class RepositorioOfertaEnMemoria extends RepositorioOfertaFacultades {
  RepositorioOfertaEnMemoria({this.rechazo});

  final String? rechazo;
  final List<String> pedidos = <String>[];

  @override
  Future<void> ofrecer({
    required String sedeId,
    required String facultadId,
    required bool ofrecer,
  }) async {
    pedidos.add('$sedeId $facultadId $ofrecer');
    final String? motivo = rechazo;
    if (motivo != null) {
      throw FirebaseFunctionsException(
        code: 'invalid-argument',
        message: motivo,
      );
    }
  }
}
