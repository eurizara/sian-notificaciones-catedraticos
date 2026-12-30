/// SIAN — Grupos de destinatarios (RF-USR-03, RF-USR-04).
///
/// Un repositorio propio y no un apartado del de administración: los grupos
/// los **escribe** la coordinación pero los **lee** también la pantalla de
/// redacción, y repartir eso entre dos repositorios obligaba a duplicar la
/// misma consulta en sitios que luego se desincronizan.
///
/// Las lecturas van directas a Firestore, protegidas por las reglas. Las
/// escrituras pasan todas por Cloud Functions: crear o modificar un grupo
/// cambia a quién le llega una alerta de emergencia, y eso deja asiento en
/// bitácora (RN-01, RF-BIT-01).
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../core/sede_de_trabajo.dart';
import 'repositorio_administracion.dart' show soloAmbitos;

/// Límites del dominio, duplicados aquí solo para avisar antes de llamar.
/// La fuente de verdad es el dominio de TypeScript.
abstract final class LimitesGrupo {
  static const int maxNombre = 60;
  static const int maxMiembros = 200;

  /// A partir de aquí conviene avisar (DT-08). No bloquea: llegar a 200 y
  /// descubrir el límite el día que hace falta agregar a alguien es peor que
  /// saberlo con 50 de margen.
  static const int umbralAviso = 150;
}

/// Alguien que puede meterse en un grupo.
///
/// Deliberadamente pobre: nombre y correo, nada más. Administrar grupos no
/// debería dar acceso al padrón de la institución con sus roles y sus
/// autorizaciones.
class Elegible {
  const Elegible({
    required this.uid,
    required this.nombre,
    required this.correo,
    this.facultades = const <String>[],
  });

  final String uid;
  final String nombre;
  final String correo;

  /// Sus facultades en la sede de trabajo (2.0.7): en un grupo de una
  /// facultad solo se ofrece a quien la tiene.
  final List<String> facultades;
}

/// Grupo tal como se muestra y se edita.
class GrupoDetalle {
  const GrupoDetalle({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.miembros,
    required this.activo,
    this.sedeId = 'bdm',
    this.facultadId,
  });

  /// La sede del grupo (2.0). Sin el campo, `bdm`.
  final String sedeId;

  /// La facultad a la que pertenece, si se eligió una (2.0, RF-FAC-03).
  final String? facultadId;
  final String id;
  final String nombre;
  final String descripcion;
  final List<String> miembros;
  final bool activo;

  int get totalMiembros => miembros.length;
  bool get rozaElLimite => totalMiembros >= LimitesGrupo.umbralAviso;
}

class RepositorioGrupos {
  RepositorioGrupos({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestoreDado = firestore,
       _functionsDado = functions;

  final FirebaseFirestore? _firestoreDado;
  final FirebaseFunctions? _functionsDado;

  late final FirebaseFirestore _db =
      _firestoreDado ?? FirebaseFirestore.instance;
  late final FirebaseFunctions _fn =
      _functionsDado ?? FirebaseFunctions.instance;

  /// Todos los grupos, activos e inactivos.
  ///
  /// Los inactivos se listan a propósito: un grupo desactivado sigue
  /// existiendo para el historial, y esconderlo haría creer que se borró.
  ///
  /// Con [sede], solo los de esa sede: la consulta la pide (2.0-f).
  /// Con [ambitos], los de esas facultades (RF-FAC-06).
  Stream<List<GrupoDetalle>> observarGrupos({
    String? sede,
    List<String>? ambitos,
  }) {
    final Query<Map<String, dynamic>> consulta = soloAmbitos(
      sede == null
          ? _db.collection('grupos')
          : _db.collection('grupos').where('sedeId', isEqualTo: sede),
      ambitos,
    );
    return consulta.snapshots().map((QuerySnapshot<Map<String, dynamic>> s) {
      final List<GrupoDetalle> lista = s.docs.map((
        QueryDocumentSnapshot<Map<String, dynamic>> d,
      ) {
        final Map<String, dynamic> x = d.data();
        return GrupoDetalle(
          id: d.id,
          sedeId: sedeDelDocumento(x),
          facultadId: x['facultadId'] as String?,
          nombre: (x['nombre'] as String?) ?? d.id,
          descripcion: (x['descripcion'] as String?) ?? '',
          miembros:
              (x['miembros'] as List<dynamic>?)
                  ?.map((dynamic m) => '$m')
                  .toList() ??
              <String>[],
          activo: x['activo'] != false,
        );
      }).toList();

      // Activos primero, y dentro de cada bloque por nombre: sobre los
      // activos es sobre los que se actúa.
      lista.sort((GrupoDetalle a, GrupoDetalle b) {
        if (a.activo != b.activo) {
          return a.activo ? -1 : 1;
        }
        return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
      });
      return lista;
    });
  }

  /// Quiénes se pueden meter en un grupo.
  ///
  /// Pasa por Cloud Function porque un administrador académico no puede leer
  /// `usuarios`: las reglas solo lo abren al coordinador y al auditor. Leerlo
  /// desde aquí devolvía `permission-denied` y dejaba el editor vacío sin
  /// explicar por qué.
  Future<List<Elegible>> elegibles() async {
    final HttpsCallableResult<Object?> r = await _fn
        .httpsCallable('destinatariosElegibles')
        .call<Object?>(conSede());

    final Map<Object?, Object?> d =
        (r.data as Map<Object?, Object?>?) ?? <Object?, Object?>{};
    final List<Object?> lista =
        (d['elegibles'] as List<Object?>?) ?? <Object?>[];

    return lista.map((Object? o) {
      final Map<Object?, Object?> m = (o as Map<Object?, Object?>?) ?? {};
      return Elegible(
        uid: (m['uid'] as String?) ?? '',
        nombre: (m['nombre'] as String?) ?? '',
        correo: (m['correo'] as String?) ?? '',
        facultades: ((m['facultades'] as List<Object?>?) ?? const <Object?>[])
            .map((Object? f) => '$f')
            .toList(),
      );
    }).toList();
  }

  /// Crea o modifica. Sin `grupoId` crea uno nuevo (RF-USR-03).
  Future<String> guardar({
    required String nombre,
    required String descripcion,
    required List<String> miembros,
    String? grupoId,

    /// La facultad del grupo (2.0, RF-FAC-03). Nulo: sin facultad.
    String? facultadId,
  }) async {
    final HttpsCallableResult<Object?> r = await _fn
        .httpsCallable('guardarGrupo')
        .call<Object?>(
          conSede(<String, Object?>{
            'grupoId': ?grupoId,
            'nombre': nombre,
            'descripcion': descripcion,
            'miembros': miembros,
            'facultadId': facultadId,
          }),
        );

    final Map<Object?, Object?> d =
        (r.data as Map<Object?, Object?>?) ?? <Object?, Object?>{};
    return (d['grupoId'] as String?) ?? '';
  }

  /// Activa o desactiva (RF-USR-04).
  ///
  /// No se borra: un grupo borrado dejaría los mensajes históricos apuntando
  /// a algo inexistente, y el reporte de un simulacro pasado tiene que poder
  /// decir a qué grupo se envió.
  Future<void> cambiarEstado({
    required String grupoId,
    required bool activo,
  }) async {
    await _fn
        .httpsCallable('cambiarEstadoGrupo')
        .call<Object?>(
          conSede(<String, Object?>{'grupoId': grupoId, 'activo': activo}),
        );
  }
}
