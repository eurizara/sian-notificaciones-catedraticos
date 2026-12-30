/// SIAN — Operaciones de administración.
///
/// Las **lecturas** van directas a Firestore, protegidas por las reglas. Las
/// **escrituras** pasan todas por Cloud Functions, sin excepción: crear una
/// invitación, cambiar un rol o desactivar una cuenta son actos con
/// consecuencias y con asiento en bitácora, y ninguno puede quedar a criterio
/// del cliente (RN-01, RNF-17).
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../core/sede_de_trabajo.dart';

/// Invitación tal como se muestra en el panel.
class InvitacionVista {
  const InvitacionVista({
    required this.correo,
    required this.rolAsignado,
    required this.nombre,
    required this.consumida,
    this.creadaEn,
    this.sedeId = 'bdm',
  });

  final String correo;
  final String rolAsignado;
  final String nombre;
  final bool consumida;
  final DateTime? creadaEn;

  /// La sede a la que invita (2.0.9). Sin el campo, la inicial.
  final String sedeId;
}

/// Usuario tal como se muestra en el panel.
class UsuarioVista {
  const UsuarioVista({
    required this.uid,
    required this.correo,
    required this.nombre,
    required this.rol,
    required this.activo,
    required this.puedeEmitirUrgentes,
    required this.recibeAvisos,
    required this.puedeCrearRecurrentes,
    this.membresias = const <String, Object?>{},
    this.adminGeneral = false,
  });

  /// Administración general (2.0, RF-SED-06).
  final bool adminGeneral;

  /// Sus sedes con el rol en cada una (2.0.1). Sin membresías, `bdm` con [rol].
  Map<String, String> get sedesConRol {
    if (membresias.isEmpty) {
      return <String, String>{'bdm': rol};
    }
    return <String, String>{
      for (final String s in membresias.keys) s: rolEn(s),
    };
  }

  /// Sus sedes, tal como están en el perfil (2.0). Vacío: de antes de la
  /// migración, es de `bdm` con [rol].
  final Map<String, Object?> membresias;

  Map<String, Object?>? _en(String sede) {
    final Object? m = membresias[sede];
    return m is Map ? m.cast<String, Object?>() : null;
  }

  /// ¿Pertenece a esa sede?
  bool perteneceA(String sede) =>
      membresias.isEmpty ? sede == 'bdm' : _en(sede) != null;

  /// Su rol en esa sede; el global si el perfil aún no tiene membresías.
  String rolEn(String sede) => (_en(sede)?['rol'] as String?) ?? rol;

  /// Las facultades que coordina en esa sede (RF-FAC-06).
  List<String> coordinaEn(String sede) =>
      ((_en(sede)?['coordina'] as List<Object?>?) ?? const <Object?>[])
          .map((Object? f) => '$f')
          .toList();

  /// Sus facultades en esa sede (RF-FAC-01).
  List<String> facultadesEn(String sede) =>
      ((_en(sede)?['facultades'] as List<Object?>?) ?? const <Object?>[])
          .map((Object? f) => '$f')
          .toList();

  final String uid;
  final String correo;
  final String nombre;
  final String rol;
  final bool activo;
  final bool puedeEmitirUrgentes;

  /// Si recibe avisos. Va aparte del rol: son dos ejes distintos.
  final bool recibeAvisos;
  final bool puedeCrearRecurrentes;
}

/// Asiento de bitácora tal como se muestra (RF-BIT-05).
class AsientoVista {
  const AsientoVista({
    required this.tipo,
    required this.actorCorreo,
    required this.actorRol,
    required this.entidad,
    required this.entidadId,
    required this.resumen,
    this.ocurridoEn,
    this.sedeId = 'bdm',
  });

  /// La sede del asiento (2.0.9). Sin el campo, la inicial.
  final String sedeId;

  final String tipo;
  final String actorCorreo;
  final String actorRol;
  final String entidad;
  final String entidadId;
  final String resumen;
  final DateTime? ocurridoEn;

  /// Los rechazos de acceso se destacan: son el evento que más interesa
  /// auditar (criterio de aceptación de RF-AUT-03).
  bool get esRechazo => tipo == 'SESION_RECHAZADA';
}

/// Resultado de una carga masiva, con el detalle de lo rechazado.
///
/// Los tres primeros números son cosas distintas y por eso van separados:
/// crear una invitación, corregir una que todavía nadie usó, y toparse con una
/// que ya se usó no son el mismo suceso. Contarlas juntas —como se hacía— hacía
/// que recargar una lista completa anunciara altas que no ocurrieron.
class ResultadoCarga {
  const ResultadoCarga({
    required this.creadas,
    required this.rechazadas,
    this.actualizadas = 0,
    this.yaEntraron = const <String>[],
    this.deOtraSede = const <String>[],
    this.agregadas = const <String>[],
  });

  /// Ya estaban en la sede: se agregaron a la facultad (RF-FAC-06).
  final List<String> agregadas;

  /// No estaban en la lista blanca.
  final int creadas;

  /// Estaban, sin haber entrado todavía: se les actualizó rol y nombre.
  final int actualizadas;

  /// Estaban y ya entraron. No se tocaron.
  final List<String> yaEntraron;

  /// Tienen una invitación pendiente de otra sede. No se tocaron (2.0.15).
  final List<String> deOtraSede;

  /// Pares «número de línea → motivo».
  final List<({int numero, String error})> rechazadas;
}

/// Limita una consulta a unas facultades (`sede/facultad`, RF-FAC-06). Sin
/// [ambitos], la deja como estaba: toda la sede.
Query<Map<String, dynamic>> soloAmbitos(
  Query<Map<String, dynamic>> consulta,
  List<String>? ambitos,
) => ambitos == null
    ? consulta
    : consulta.where('ambitos', arrayContainsAny: ambitos);

class RepositorioAdministracion {
  RepositorioAdministracion({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestoreDado = firestore,
       _functionsDado = functions;

  final FirebaseFirestore? _firestoreDado;
  final FirebaseFunctions? _functionsDado;

  // Resolución perezosa a propósito: construir el repositorio no debe tocar
  // Firebase. Así una prueba de widget puede sustituirlo por un doble sin que
  // el simple hecho de instanciarlo reviente por falta de inicialización.
  late final FirebaseFirestore _db =
      _firestoreDado ?? FirebaseFirestore.instance;
  late final FirebaseFunctions _fn =
      _functionsDado ?? FirebaseFunctions.instance;

  // --- Lecturas ------------------------------------------------------------

  /// Con [sede], solo las de esa sede: la consulta la pide, no se filtra
  /// después (2.0-f, para que las reglas puedan exigirla).
  /// Con [ambitos] (`sede/facultad`), solo las de esas facultades (RF-FAC-06).
  Stream<List<InvitacionVista>> observarInvitaciones({
    String? sede,
    List<String>? ambitos,
  }) {
    final Query<Map<String, dynamic>> consulta = soloAmbitos(
      sede == null
          ? _db.collection('invitaciones')
          : _db.collection('invitaciones').where('sedeId', isEqualTo: sede),
      ambitos,
    );
    return consulta.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> s,
    ) {
      final List<InvitacionVista> lista = s.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> d,
      ) {
        final Map<String, dynamic> x = d.data();
        return InvitacionVista(
          correo: d.id,
          rolAsignado: (x['rolAsignado'] as String?) ?? '',
          nombre: (x['nombre'] as String?) ?? '',
          consumida: x['consumida'] == true,
          creadaEn: (x['creadaEn'] as Timestamp?)?.toDate(),
          sedeId: sedeDelDocumento(x),
        );
      }).toList();

      // Sin invitar arriba: es sobre lo que hay que actuar.
      lista.sort((InvitacionVista a, InvitacionVista b) {
        if (a.consumida != b.consumida) {
          return a.consumida ? 1 : -1;
        }
        return a.correo.compareTo(b.correo);
      });
      return lista;
    });
  }

  /// Con [sede], la gente de esa sede (`sedesIds`, 2.0-f); sin ella, todas,
  /// que solo puede pedir el superadministrador.
  /// Con [ambitos], la de esas facultades (RF-FAC-06).
  Stream<List<UsuarioVista>> observarUsuarios({
    String? sede,
    List<String>? ambitos,
  }) {
    final Query<Map<String, dynamic>> consulta = ambitos != null
        ? soloAmbitos(_db.collection('usuarios'), ambitos)
        : sede == null
        ? _db.collection('usuarios')
        : _db.collection('usuarios').where('sedesIds', arrayContains: sede);
    return consulta.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> s,
    ) {
      final List<UsuarioVista> lista = s.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> d,
      ) {
        final Map<String, dynamic> x = d.data();
        return UsuarioVista(
          uid: d.id,
          correo: (x['correo'] as String?) ?? '',
          nombre: (x['nombre'] as String?) ?? '',
          rol: (x['rol'] as String?) ?? '',
          activo: x['activo'] == true,
          puedeEmitirUrgentes: x['puedeEmitirUrgentes'] == true,
          // Ausente en un perfil antiguo: se cae al valor por omisión del
          // rol, que es cómo se comportó el sistema hasta ahora.
          recibeAvisos: x['recibeAvisos'] is bool
              ? x['recibeAvisos'] as bool
              : (x['rol'] as String?) == 'CATEDRATICO',
          puedeCrearRecurrentes: x['puedeCrearRecurrentes'] == true,
          adminGeneral: x['adminGeneral'] == true,
          membresias: x['membresias'] is Map
              ? (x['membresias'] as Map<Object?, Object?>).map(
                  (Object? k, Object? v) => MapEntry<String, Object?>('$k', v),
                )
              : const <String, Object?>{},
        );
      }).toList();

      lista.sort(
        (UsuarioVista a, UsuarioVista b) => a.correo.compareTo(b.correo),
      );
      return lista;
    });
  }

  /// Bitácora, de lo más reciente a lo más antiguo (RF-BIT-05).
  Stream<List<AsientoVista>> observarBitacora({
    String? tipo,
    int limite = 100,
    String? sede,
    List<String>? ambitos,
  }) {
    Query<Map<String, dynamic>> consulta = _db.collection('bitacora');
    // 2.0-f: la sede va en la consulta. Con ella, los 100 últimos son los 100
    // últimos de esa sede, no los de todas recortados después.
    if (sede != null) {
      consulta = consulta.where('sedeId', isEqualTo: sede);
    }
    consulta = soloAmbitos(consulta, ambitos);
    if (tipo != null && tipo.isNotEmpty) {
      consulta = consulta.where('tipo', isEqualTo: tipo);
    }
    consulta = consulta.orderBy('ocurridoEn', descending: true).limit(limite);

    return consulta.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> s) =>
          s.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
            final Map<String, dynamic> x = d.data();
            return AsientoVista(
              tipo: (x['tipo'] as String?) ?? '',
              actorCorreo: (x['actorCorreo'] as String?) ?? '',
              actorRol: (x['actorRol'] as String?) ?? '',
              entidad: (x['entidad'] as String?) ?? '',
              entidadId: (x['entidadId'] as String?) ?? '',
              resumen: (x['resumen'] as String?) ?? '',
              ocurridoEn: (x['ocurridoEn'] as Timestamp?)?.toDate(),
              sedeId: sedeDelDocumento(x),
            );
          }).toList(),
    );
  }

  // --- Escrituras, todas vía Cloud Functions -------------------------------

  Future<ResultadoCarga> crearInvitacion({
    required String correo,
    required String rol,
    String nombre = '',
    /// Facultades de la sede con que entra (2.0.1). Vacía: ninguna.
    List<String> facultades = const <String>[],
  }) async {
    final HttpsCallableResult<Object?> r = await _fn
        .httpsCallable('crearInvitaciones')
        .call<Object?>(
          conSede(<String, Object?>{
            'correo': correo,
            'rol': rol,
            'nombre': nombre,
            if (facultades.isNotEmpty) 'facultades': facultades,
          }),
        );
    return _interpretarCarga(r.data);
  }

  Future<ResultadoCarga> cargarCsv(
    String csv, {
    List<String>? facultades,
  }) async {
    final HttpsCallableResult<Object?> r = await _fn
        .httpsCallable('crearInvitaciones')
        .call<Object?>(
          conSede(<String, Object?>{'csv': csv, 'facultades': ?facultades}),
        );
    return _interpretarCarga(r.data);
  }

  ResultadoCarga _interpretarCarga(Object? datos) {
    final Map<Object?, Object?> m =
        (datos as Map<Object?, Object?>?) ?? <Object?, Object?>{};
    final List<Object?> rechazadas =
        (m['rechazadas'] as List<Object?>?) ?? <Object?>[];

    return ResultadoCarga(
      creadas: (m['creadas'] as num?)?.toInt() ?? 0,
      actualizadas: (m['actualizadas'] as num?)?.toInt() ?? 0,
      yaEntraron: ((m['yaEntraron'] as List<Object?>?) ?? <Object?>[])
          .map((Object? e) => e?.toString() ?? '')
          .where((String e) => e.isNotEmpty)
          .toList(),
      agregadas: ((m['agregadas'] as List<Object?>?) ?? <Object?>[])
          .map((Object? e) => e?.toString() ?? '')
          .toList(),
      deOtraSede: ((m['deOtraSede'] as List<Object?>?) ?? <Object?>[])
          .map((Object? e) => e?.toString() ?? '')
          .where((String e) => e.isNotEmpty)
          .toList(),
      rechazadas: rechazadas.map((Object? e) {
        final Map<Object?, Object?> x =
            (e as Map<Object?, Object?>?) ?? <Object?, Object?>{};
        return (
          numero: (x['numero'] as num?)?.toInt() ?? 0,
          error: (x['error'] as String?) ?? '',
        );
      }).toList(),
    );
  }

  Future<void> revocarInvitacion(String correo) async {
    await _fn
        .httpsCallable('revocarInvitacion')
        .call<Object?>(conSede(<String, Object?>{'correo': correo}));
  }

  /// Las facultades de una persona en la sede de trabajo (2.0, RF-FAC-01).
  Future<void> cambiarFacultades({
    required String uid,
    required List<String> facultades,
  }) async {
    await _fn
        .httpsCallable('cambiarFacultades')
        .call<Object?>(
          conSede(<String, Object?>{'uid': uid, 'facultades': facultades}),
        );
  }

  /// Qué facultades coordina en la sede de trabajo (RF-FAC-06). Lista vacía:
  /// ninguna.
  Future<void> cambiarCoordinacion({
    required String uid,
    required List<String> facultades,
  }) async {
    await _fn
        .httpsCallable('cambiarCoordinacionDeFacultad')
        .call<Object?>(
          conSede(<String, Object?>{'uid': uid, 'facultades': facultades}),
        );
  }

  Future<void> cambiarRol({required String uid, required String rol}) async {
    await _fn
        .httpsCallable('cambiarRol')
        .call<Object?>(conSede(<String, Object?>{'uid': uid, 'rol': rol}));
  }

  /// Da o quita la administración general (2.0.2). La coordinación de la
  /// sede lo hace con gente de su sede; el servidor lo vuelve a comprobar.
  Future<void> cambiarAdminGeneral({
    required String uid,
    required bool valor,
  }) async {
    await _fn
        .httpsCallable('cambiarAdminGeneral')
        .call<Object?>(conSede(<String, Object?>{'uid': uid, 'valor': valor}));
  }

  Future<void> cambiarEstado({
    required String uid,
    required bool activo,
  }) async {
    await _fn
        .httpsCallable('cambiarEstadoUsuario')
        .call<Object?>(
          conSede(<String, Object?>{'uid': uid, 'activo': activo}),
        );
  }

  Future<void> cambiarAutorizaciones({
    required String uid,
    bool? puedeEmitirUrgentes,
    bool? puedeCrearRecurrentes,
    bool? recibeAvisos,
  }) async {
    await _fn
        .httpsCallable('cambiarAutorizacionesFinas')
        .call<Object?>(
          conSede(<String, Object?>{
            'uid': uid,
            'puedeEmitirUrgentes': ?puedeEmitirUrgentes,
            'puedeCrearRecurrentes': ?puedeCrearRecurrentes,
            'recibeAvisos': ?recibeAvisos,
          }),
        );
  }
}
