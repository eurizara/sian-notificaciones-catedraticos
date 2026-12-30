/// SIAN — Estado de la sesión.
///
/// Modelado como jerarquía sellada: cada estado posible es un tipo, y el
/// `switch` que los consume falla en compilación si aparece uno nuevo sin
/// atender. Un booleano `estaAutenticado` no distinguiría «cargando» de
/// «rechazado», que es justo lo que la interfaz necesita separar.
library;

import 'rol.dart';

/// Usuario con sesión válida y rol reconocido.
class UsuarioSesion {
  const UsuarioSesion({
    required this.uid,
    required this.correo,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.puedeEmitirUrgentes = false,
    this.puedeCrearRecurrentes = false,
    this.recibeAvisos = false,
    this.adminGeneral = false,
    this.sedes = const <String, Rol>{},
    this.coordinaFacultades = const <String, List<String>>{},
    this.soloFacultades,
  });

  final String uid;
  final String correo;
  final String nombre;
  final Rol rol;
  final bool activo;

  /// Autorización fina que el coordinador concede a una administradora
  /// (documento 05, sección 2.1). El servidor la vuelve a comprobar.
  final bool puedeEmitirUrgentes;
  final bool puedeCrearRecurrentes;

  /// Si esta persona recibe avisos, según decidió el coordinador.
  ///
  /// Va aparte del rol porque son dos ejes distintos: qué puedes hacer en el
  /// sistema, y si eres destinatario. Un catedrático nombrado administrador
  /// académico sigue dando clases y tiene que enterarse de una evacuación.
  final bool recibeAvisos;

  /// Administración general (2.0, RF-SED-06): mantiene las sedes y asigna a sus
  /// coordinadores. Es una bandera, no un rol. El servidor lo vuelve a mirar.
  final bool adminGeneral;

  /// Sus sedes con el rol en cada una, tal como vienen en el token (2.0). Vacío
  /// en un token de antes de la 2.0: equivale a `bdm` con [rol].
  final Map<String, Rol> sedes;

  /// Facultades que coordina en cada sede (RF-FAC-06, 2.0.17), de su perfil.
  /// Aparte del rol: en esa sede es catedrático.
  final Map<String, List<String>> coordinaFacultades;

  /// Con [enSede]: si allí coordina solo unas facultades, cuáles. Nulo: su rol
  /// vale en toda la sede. El servidor lo decide por su cuenta (`quienPide`).
  final List<String>? soloFacultades;

  /// Las claves `sede/facultad` con que se piden sus listas (`ambitos`).
  List<String>? ambitosEn(String sede) =>
      soloFacultades?.map((String f) => '$sede/$f').toList();

  /// La sede donde trabaja por omisión: la inicial si pertenece a ella, si no
  /// la primera. Es el mismo criterio que `sedePrincipal` en el servidor.
  String get sedePrincipal {
    if (sedes.isEmpty || sedes.containsKey(sedeInicial)) {
      return sedeInicial;
    }
    return (sedes.keys.toList()..sort()).first;
  }

  /// Su rol en una sede (2.0.13). Sin sedes en el token, el de siempre.
  Rol rolEn(String sede) => sedes[sede] ?? rol;

  /// ¿Coordina esa sede? Falso si no es suya (2.0.15): [rolEn] no sirve para
  /// preguntarlo, porque de una sede ajena devuelve el rol de siempre.
  bool coordina(String sede) =>
      (sedes.isEmpty ? <String, Rol>{sedeInicial: rol} : sedes)[sede] ==
      Rol.coordinador;

  /// La misma persona con el rol que tiene en [sede] (2.0.13).
  ///
  /// La aplicación decidía qué mostrar —panel o bandeja, qué secciones— con
  /// [rol], que es el de su sede principal. Quien coordina en Villa Nueva y da
  /// clases en Boca del Monte no veía el panel en Villa Nueva; y al revés, veía
  /// un panel que las reglas (2.0-f) le negarían. Lo que se ve depende de la
  /// sede donde se trabaja.
  ///
  /// Quien allí es catedrático y coordina una facultad ve el panel de
  /// coordinación, limitado a ella por [soloFacultades] (RF-FAC-06).
  UsuarioSesion enSede(String sede) {
    final Rol suyo = rolEn(sede);
    final List<String> aCargo = suyo == Rol.catedratico
        ? coordinaFacultades[sede] ?? const <String>[]
        : const <String>[];
    return _conRol(
      aCargo.isEmpty ? suyo : Rol.coordinador,
      aCargo.isEmpty ? null : aCargo,
    );
  }

  UsuarioSesion _conRol(Rol rol, List<String>? solo) => UsuarioSesion(
    uid: uid,
    correo: correo,
    nombre: nombre,
    rol: rol,
    coordinaFacultades: coordinaFacultades,
    soloFacultades: solo,
    activo: activo,
    puedeEmitirUrgentes: puedeEmitirUrgentes,
    puedeCrearRecurrentes: puedeCrearRecurrentes,
    recibeAvisos: recibeAvisos,
    adminGeneral: adminGeneral,
    sedes: sedes,
  );
}

/// La sede con que nació SIAN, Boca del Monte (ADR-009).
const String sedeInicial = 'bdm';

/// Por qué se rechazó un intento de entrada.
enum MotivoRechazo {
  /// El correo no está en la lista blanca institucional (RF-AUT-03).
  fueraDeListaBlanca,

  /// La cuenta existe pero fue desactivada (RF-AUT-08, RN-10).
  cuentaDesactivada,

  /// El token no trae rol. Suele significar que los claims se sembraron
  /// después de emitir el token: hace falta refrescarlo (anexo del documento
  /// 06).
  sinRolEnElToken,
}

sealed class Sesion {
  const Sesion();
}

/// Todavía no se sabe: se está resolviendo el token o el perfil.
class SesionCargando extends Sesion {
  const SesionCargando();
}

/// Nadie ha entrado.
class SesionAnonima extends Sesion {
  const SesionAnonima();
}

/// Sesión válida y operativa.
class SesionActiva extends Sesion {
  const SesionActiva(this.usuario);

  final UsuarioSesion usuario;
}

/// Autenticó contra el proveedor, pero el sistema no lo admite.
class SesionRechazada extends Sesion {
  const SesionRechazada({required this.motivo, required this.correo});

  final MotivoRechazo motivo;
  final String correo;
}
