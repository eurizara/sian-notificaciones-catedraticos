/// SIAN — Resolución de la sesión contra Firebase.
///
/// Traduce lo que dicen Firebase Authentication y Firestore al vocabulario del
/// dominio (`Sesion`). Es la frontera: de aquí hacia adentro nadie sabe que
/// existe Firebase (RNF-19).
library;

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/plataforma/consola.dart';
import '../../domain/repositorios.dart';
import '../../domain/rol.dart';
import '../../domain/sesion.dart';

class RepositorioSesionFirebase implements RepositorioSesion {
  RepositorioSesionFirebase({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  /// Rechazo que la persona todavía no ha reconocido.
  ///
  /// ────────────────────────────────────────────────────────────────────────
  /// Un rechazo NO se borra porque la credencial desaparezca.
  /// ────────────────────────────────────────────────────────────────────────
  ///
  /// Al rechazar un acceso no autorizado, el servidor **borra la credencial
  /// recién creada** para no dejar cuentas huérfanas. Firebase detecta la
  /// desaparición y emite «sesión anónima» casi a la vez que llega el rechazo.
  /// Sin esta memoria, el segundo evento pisaba al primero y la persona volvía
  /// al formulario sin enterarse de nada.
  ///
  /// La credencial desaparece **a causa** del rechazo, así que su desaparición
  /// no puede ser motivo para dejar de explicarlo. Se limpia únicamente cuando
  /// se cierra sesión de forma explícita, que es lo que hace el botón «Volver
  /// al inicio de sesión» — es decir, cuando ya se leyó el motivo (RF-AUT-03).
  SesionRechazada? _rechazoSinReconocer;

  /// Estados de sesión que decide la aplicación, no Firebase.
  ///
  /// ────────────────────────────────────────────────────────────────────────
  /// Firebase no avisa de un cierre de sesión que ya estaba cerrado.
  /// ────────────────────────────────────────────────────────────────────────
  ///
  /// `authStateChanges` emite ante un **cambio**. Al llegar a la pantalla de
  /// rechazo la credencial ya no existe —el servidor la borró, o la borró
  /// `_resolver`—, así que el `signOut` del botón «Volver al inicio de sesión»
  /// no cambiaba nada y no producía ningún evento: la pantalla se quedaba
  /// donde estaba y el botón parecía muerto.
  ///
  /// Este canal permite **afirmar** el resultado en vez de esperar a que
  /// Firebase lo note. Salir tiene una postcondición, y es que después la
  /// sesión es anónima.
  final StreamController<Sesion> _decididosAqui =
      StreamController<Sesion>.broadcast();

  /// Traza del flujo de sesión, visible en la consola del navegador.
  ///
  /// No es andamio temporal. El flujo de entrada es el único del sistema que
  /// atraviesa tres servicios —Auth, una Function y Firestore— y cuando falla
  /// lo hace en el navegador de otra persona. Sin estas líneas, cada
  /// diagnóstico vuelve a ser adivinanza; con ellas se ve en qué paso exacto
  /// se desvía. Cuesta una llamada por cambio de sesión.
  void _trazar(String paso, [Map<String, Object?> datos = const {}]) {
    final String extra = datos.entries
        .map((MapEntry<String, Object?> e) => '${e.key}=${e.value}')
        .join(' ');
    consolaError('SIAN.sesion $paso ${extra.isEmpty ? '' : '| $extra'}');
  }

  /// Emite el estado de sesión cada vez que cambia la autenticación.
  @override
  Stream<Sesion> observar() async* {
    yield const SesionCargando();

    await for (final _EventoSesion evento in _eventos()) {
      if (evento is _SesionAfirmada) {
        yield evento.sesion;
        continue;
      }

      final User? usuario = (evento as _CambioDeAuth).usuario;

      if (usuario == null) {
        yield _rechazoSinReconocer ?? const SesionAnonima();
        continue;
      }

      yield const SesionCargando();
      final Sesion resuelta = await _resolver(usuario);

      if (resuelta is SesionRechazada) {
        _rechazoSinReconocer = resuelta;
      } else if (resuelta is SesionActiva) {
        // Alguien entró de verdad: lo anterior deja de importar.
        _rechazoSinReconocer = null;
      }

      yield resuelta;
    }
  }

  /// Une las dos fuentes que pueden cambiar la sesión: Firebase y la propia
  /// aplicación.
  ///
  /// El canal intermedio no es adorno. `await for` pausa su suscripción
  /// mientras resuelve un evento —y resolver uno implica una llamada a una
  /// Function y dos lecturas—, y un `StreamController` que no es de difusión
  /// **encola** lo que llegue durante esa pausa. Así se conserva el orden y no
  /// se solapan dos resoluciones, que es justo lo que daba el `await for`
  /// original sobre un único origen.
  Stream<_EventoSesion> _eventos() {
    late final StreamController<_EventoSesion> canal;
    StreamSubscription<User?>? deFirebase;
    StreamSubscription<Sesion>? deLaApp;

    canal = StreamController<_EventoSesion>(
      onListen: () {
        deFirebase = _auth.authStateChanges().listen(
          (User? usuario) => canal.add(_CambioDeAuth(usuario)),
          onError: canal.addError,
          // Firebase manda: si su flujo termina, aquí no queda nada que
          // observar. El canal propio no puede sostener el de sesión solo.
          onDone: canal.close,
        );
        deLaApp = _decididosAqui.stream.listen(
          (Sesion sesion) => canal.add(_SesionAfirmada(sesion)),
        );
      },
      onCancel: () async {
        await deFirebase?.cancel();
        await deLaApp?.cancel();
      },
    );

    return canal.stream;
  }

  /// Convierte un usuario autenticado en una sesión del dominio.
  ///
  /// El paso decisivo es la llamada a `activarSesion`: hasta que esa Function
  /// responde, la credencial no vale nada. Es ella quien comprueba la lista
  /// blanca, crea el perfil en el primer acceso y siembra los custom claims
  /// (RF-AUT-03, ADR-008).
  Future<Sesion> _resolver(User usuario) async {
    final String correo = usuario.email ?? '';

    try {
      await _functions.httpsCallable('activarSesion').call<Object?>();
    } on FirebaseFunctionsException catch (e) {
      final Sesion rechazo = _interpretarRechazo(e, correo);
      // La credencial ya no sirve de nada: si el servidor no la borró —caso
      // de cuenta desactivada—, al menos se cierra la sesión local para que
      // el siguiente intento parta de cero.
      await _auth.signOut().catchError((_) {});
      return rechazo;
    } on Object {
      // Un fallo de red no es un rechazo. Se trata como sesión sin resolver
      // en lugar de acusar a nadie de no estar autorizado.
      return SesionRechazada(
        motivo: MotivoRechazo.sinRolEnElToken,
        correo: correo,
      );
    }

    // `forceRefresh` no es opcional: los claims acaban de sembrarse desde el
    // servidor y el token en memoria todavía no los trae. Es la causa de «el
    // token de sesión no trae el rol» del anexo del documento 06.
    final IdTokenResult token = await usuario.getIdTokenResult(true);
    final Rol? rol = Rol.desdeClaim(token.claims?['rol']);

    if (rol == null) {
      return SesionRechazada(
        motivo: MotivoRechazo.sinRolEnElToken,
        correo: correo,
      );
    }

    final DocumentSnapshot<Map<String, dynamic>> perfil = await _firestore
        .doc('usuarios/${usuario.uid}')
        .get();

    if (!perfil.exists) {
      return SesionRechazada(
        motivo: MotivoRechazo.fueraDeListaBlanca,
        correo: correo,
      );
    }

    final Map<String, dynamic> datos = perfil.data() ?? <String, dynamic>{};

    // El perfil manda sobre el token para `activo`: el token puede llevar
    // hasta una hora emitido, y una desactivación tiene que notarse antes.
    if (datos['activo'] != true) {
      return SesionRechazada(
        motivo: MotivoRechazo.cuentaDesactivada,
        correo: correo,
      );
    }

    return SesionActiva(
      UsuarioSesion(
        uid: usuario.uid,
        correo: (datos['correo'] as String?) ?? correo,
        nombre: (datos['nombre'] as String?) ?? correo,
        rol: rol,
        activo: true,
        puedeEmitirUrgentes: datos['puedeEmitirUrgentes'] == true,
        puedeCrearRecurrentes: datos['puedeCrearRecurrentes'] == true,
        // Ausente en un perfil antiguo: se cae al valor por omisión del rol,
        // que es cómo se comportó el sistema antes de que existiera.
        recibeAvisos: datos['recibeAvisos'] is bool
            ? datos['recibeAvisos'] as bool
            : rol.recibeMensajes,
        adminGeneral: token.claims?['adminGeneral'] == true,
        sedes: sedesDelToken(token.claims?['sedes']),
        coordinaFacultades: coordinaDelPerfil(datos['membresias']),
      ),
    );
  }

  /// Traduce el error de la Function al motivo del dominio.
  Sesion _interpretarRechazo(FirebaseFunctionsException e, String correo) {
    final Object? detalles = e.details;
    final String motivo = detalles is Map
        ? (detalles['motivo'] as String? ?? '')
        : '';

    return SesionRechazada(
      motivo: motivo == 'CUENTA_DESACTIVADA'
          ? MotivoRechazo.cuentaDesactivada
          : MotivoRechazo.fueraDeListaBlanca,
      correo: correo,
    );
  }

  /// Inicio de sesión con correo y contraseña (RF-AUT-02).
  @override
  Future<void> entrarConCorreo({
    required String correo,
    required String contrasena,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: correo.trim().toLowerCase(),
      password: contrasena,
    );
  }

  /// Recuperación de contraseña por correo (RF-AUT-05).
  @override
  Future<void> recuperarContrasena(String correo) async {
    await _auth.sendPasswordResetEmail(email: correo.trim().toLowerCase());
  }

  /// Inicio de sesión con Google (RF-AUT-01).
  ///
  /// Se usa ventana emergente y no redirección: la redirección pierde el
  /// estado de la aplicación y, en iOS instalado como PWA, saca a la persona
  /// de la aplicación y no siempre la devuelve.
  @override
  Future<void> entrarConGoogle() async {
    _trazar('google:intento');
    final GoogleAuthProvider proveedor = GoogleAuthProvider()
      // Fuerza el selector de cuenta: en un equipo compartido, entrar con la
      // sesión de Google de la persona anterior sería un accidente serio.
      ..setCustomParameters(<String, String>{'prompt': 'select_account'});

    await _auth.signInWithPopup(proveedor);
  }

  /// Registro con correo y contraseña (RF-AUT-02).
  ///
  /// Crear la credencial **no** concede acceso: el alta solo se completa si
  /// ese correo ya estaba en la lista blanca, y si no lo está el servidor
  /// borra la credencial recién creada (RF-AUT-03).
  @override
  Future<void> registrarConCorreo({
    required String correo,
    required String contrasena,
  }) async {
    await _auth.createUserWithEmailAndPassword(
      email: correo.trim().toLowerCase(),
      password: contrasena,
    );
  }

  /// Cierre de sesión explícito (RF-AUT-07).
  ///
  /// Es también el punto donde se da por reconocido un rechazo: quien pulsa
  /// «Volver al inicio de sesión» ya leyó el motivo.
  @override
  Future<void> salir() async {
    _rechazoSinReconocer = null;
    await _auth.signOut();

    // Se afirma el resultado en lugar de esperarlo. Si la credencial ya no
    // existía —y viniendo de un rechazo nunca existe—, Firebase no emite
    // nada, y sin esta línea salir no tenía ningún efecto visible.
    _decididosAqui.add(const SesionAnonima());
  }

  /// Libera el canal propio. La aplicación vive lo que vive el repositorio,
  /// así que en la práctica solo lo usan las pruebas.
  Future<void> cerrar() => _decididosAqui.close();
}

/// Lo que puede cambiar la sesión.
///
/// Sellada y con dos casos: o lo dice Firebase, o lo decide la aplicación.
/// Tenerlos separados evita la confusión que causó el fallo original, donde
/// «no hay usuario» y «alguien pidió salir» eran indistinguibles.
sealed class _EventoSesion {
  const _EventoSesion();
}

class _CambioDeAuth extends _EventoSesion {
  const _CambioDeAuth(this.usuario);
  final User? usuario;
}

class _SesionAfirmada extends _EventoSesion {
  const _SesionAfirmada(this.sesion);
  final Sesion sesion;
}

/// Qué facultades coordina en cada sede (RF-FAC-06), de las membresías de su
/// perfil. Lo que no tiene la forma esperada se descarta.
Map<String, List<String>> coordinaDelPerfil(Object? membresias) {
  final Map<String, List<String>> r = <String, List<String>>{};
  if (membresias is Map) {
    membresias.forEach((Object? sede, Object? m) {
      final Object? c = m is Map ? m['coordina'] : null;
      if (sede is String && c is List && c.isNotEmpty) {
        r[sede] = c.whereType<String>().toList();
      }
    });
  }
  return r;
}

/// Las sedes del token: `sedeId` → rol (2.0). Lo que no tiene forma válida se
/// descarta; un token sin `sedes` da un mapa vacío, que significa `bdm`.
Map<String, Rol> sedesDelToken(Object? crudo) {
  final Map<String, Rol> sedes = <String, Rol>{};
  if (crudo is Map) {
    for (final MapEntry<Object?, Object?> e in crudo.entries) {
      final Rol? rol = Rol.desdeClaim(e.value);
      final String id = '${e.key}';
      if (rol != null && RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,30}[a-z0-9])?$').hasMatch(id)) {
        sedes[id] = rol;
      }
    }
  }
  return sedes;
}

