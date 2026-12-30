/// Coordinar una facultad (RF-FAC-06, 2.0.17).
///
/// Paty da clases en Sistemas y coordina Psicología, en Boca del Monte. Allí es
/// catedrática, pero ve el panel de coordinación, solo con Psicología.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sian/application/proveedores_catalogos.dart';
import 'package:sian/application/proveedores_grupos.dart';
import 'package:sian/application/proveedores_programacion.dart';
import 'package:sian/application/proveedores_sede.dart';
import 'package:sian/application/proveedores_sesion.dart';
import 'package:sian/domain/rol.dart';
import 'package:sian/domain/sesion.dart';
import 'package:sian/infrastructure/firebase/repositorio_administracion.dart';
import 'package:sian/infrastructure/firebase/repositorio_catalogos.dart';
import 'package:sian/infrastructure/firebase/repositorio_grupos.dart';
import 'package:sian/infrastructure/firebase/repositorio_sesion.dart';
import 'package:sian/presentation/admin/panel_admin.dart';
import 'package:sian/presentation/admin/seccion_grupos.dart';
import 'package:sian/presentation/admin/seccion_mensajes.dart';
import 'package:sian/presentation/admin/seccion_usuarios.dart';
import 'package:sian/presentation/shared/tema.dart';
import 'package:sian/presentation/shared/textos.dart';

import '../dobles/repositorios_falsos.dart';

const UsuarioSesion _paty = UsuarioSesion(
  uid: 'paty',
  correo: 'paty@umg.edu.gt',
  nombre: 'Paty',
  rol: Rol.catedratico,
  activo: true,
  recibeAvisos: true,
  sedes: <String, Rol>{'bdm': Rol.catedratico},
  coordinaFacultades: <String, List<String>>{
    'bdm': <String>['psi'],
  },
);

const UsuarioVista _ana = UsuarioVista(
  uid: 'ana',
  correo: 'ana@umg.edu.gt',
  nombre: 'Ana',
  rol: 'CATEDRATICO',
  activo: true,
  puedeEmitirUrgentes: false,
  recibeAvisos: true,
  puedeCrearRecurrentes: false,
  membresias: <String, Object?>{
    'bdm': <String, Object?>{
      'rol': 'CATEDRATICO',
      'facultades': <Object?>['psi'],
      'coordina': <Object?>['psi'],
    },
  },
);

void main() {
  final RepositorioAdminFalso admin = RepositorioAdminFalso(
    usuarios: const <UsuarioVista>[_ana],
  );

  Future<ProviderContainer> montar(
    WidgetTester tester,
    Widget pantalla, {
    UsuarioSesion usuario = _paty,
    RepositorioEnvioFalso? envio,
  }) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sesionActualProvider.overrideWithValue(SesionActiva(usuario)),
          repositorioAdminProvider.overrideWithValue(admin),
          repositorioEnvioProvider.overrideWithValue(
            envio ?? RepositorioEnvioFalso(),
          ),
          repositorioGruposProvider.overrideWithValue(
            RepositorioGruposFalso(
              personas: const <Elegible>[
                Elegible(
                  uid: 'ana',
                  nombre: 'Ana',
                  correo: 'ana@umg.edu.gt',
                  facultades: <String>['psi'],
                ),
              ],
            ),
          ),
          fuenteFacultadesProvider.overrideWith(
            (Ref ref, String _) => FuenteCatalogoEnMemoria(<ElementoCatalogo>[
              const ElementoCatalogo(
                id: 'psi',
                nombre: 'Psicología',
                activa: true,
              ),
              const ElementoCatalogo(
                id: 'sis',
                nombre: 'Sistemas',
                activa: true,
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: TemaSian.claro(),
          home: Scaffold(body: pantalla),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byWidget(pantalla)));
  }

  test('en su sede actúa como coordinadora, limitada a su facultad', () {
    final UsuarioSesion u = _paty.enSede('bdm');
    expect(u.rol, Rol.coordinador);
    expect(u.soloFacultades, <String>['psi']);
    expect(u.ambitosEn('bdm'), <String>['bdm/psi']);
    // Para lo que es de la sede entera, no coordina.
    expect(u.coordina('bdm'), isFalse);
    // En otra sede, nada de esto.
    expect(_paty.enSede('villa-nueva').soloFacultades, isNull);
  });

  test('un rol de sede manda sobre la facultad', () {
    const UsuarioSesion u = UsuarioSesion(
      uid: 'x',
      correo: 'x',
      nombre: 'x',
      rol: Rol.coordinador,
      activo: true,
      sedes: <String, Rol>{'bdm': Rol.coordinador},
      coordinaFacultades: <String, List<String>>{
        'bdm': <String>['psi'],
      },
    );
    expect(u.enSede('bdm').soloFacultades, isNull);
  });

  test('qué coordina se lee del perfil; lo que no tiene forma se descarta', () {
    expect(
      coordinaDelPerfil(<String, Object?>{
        'bdm': <String, Object?>{
          'coordina': <Object?>['psi'],
        },
        'vn': <String, Object?>{'coordina': <Object?>[]},
        'mala': 'x',
      }),
      <String, List<String>>{
        'bdm': <String>['psi'],
      },
    );
    expect(coordinaDelPerfil(null), isEmpty);
  });

  test('su panel: sin Catálogos, que son de la sede; y con su bandeja', () {
    final List<String> secciones = seccionesParaUsuario(
      _paty.enSede('bdm'),
    ).map((SeccionAdmin s) => s.etiqueta).toList();
    expect(secciones, isNot(contains(Textos.seccionCatalogos)));
    expect(
      secciones,
      containsAll(<String>[
        Textos.seccionMisMensajes,
        Textos.seccionMensajes,
        Textos.seccionGrupos,
        Textos.seccionUsuarios,
        Textos.seccionEntregas,
        Textos.seccionBitacora,
      ]),
    );
  });

  test('sus listas se piden ya limitadas a su facultad', () async {
    final RepositorioProgramacionFalso repo = RepositorioProgramacionFalso();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        sesionActualProvider.overrideWithValue(const SesionActiva(_paty)),
        repositorioProgramacionProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    c.listen(programadosProvider, (_, _) {});
    await c.read(programadosProvider.future);
    expect(repo.ambitosPedidos, <String>['bdm/psi']);
    expect(repo.sedePedida, 'bdm');
    expect(c.read(ambitosDeTrabajoProvider), <String>['bdm/psi']);
  });

  testWidgets(
    'al redactar no se le ofrece toda la sede: su facultad, ya elegida',
    (WidgetTester tester) async {
      final RepositorioEnvioFalso envio = RepositorioEnvioFalso();
      await montar(tester, const SeccionMensajes(), envio: envio);
      expect(find.text(Textos.destinatariosTodos), findsNothing);
      expect(find.text(Textos.destinatariosMiFacultad), findsOneWidget);
      // Solo la suya, aunque la sede ofrezca más.
      expect(find.widgetWithText(FilterChip, 'Psicología'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Sistemas'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, Textos.etiquetaTituloMensaje),
        'Hola',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, Textos.etiquetaCuerpoMensaje),
        'Cuerpo',
      );
      await tester.ensureVisible(find.text(Textos.botonEnviarAhora));
      await tester.tap(find.text(Textos.botonEnviarAhora));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final Map<String, Object?> mapa = envio.ultimosDestinatarios!.aMapa();
      expect(mapa['modo'], 'FACULTAD');
      expect(mapa['facultadesIds'], <String>['psi']);
    },
  );

  testWidgets('sus grupos nacen en su facultad, y no hay «Sin facultad»', (
    WidgetTester tester,
  ) async {
    await montar(tester, const EditorGrupo());
    expect(find.text('Psicología'), findsOneWidget);
    await tester.tap(find.text('Psicología'));
    await tester.pumpAndSettle();
    expect(find.text(Textos.grupoSinFacultad), findsNothing);
    expect(find.text('Sistemas'), findsNothing);
  });

  testWidgets('a su gente le cambia la facultad, no el rol ni la cuenta', (
    WidgetTester tester,
  ) async {
    await montar(tester, const SeccionUsuarios());
    await tester.tap(find.text(Textos.pestanaUsuarios));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text(Textos.usuarioFacultades), findsOneWidget);
    expect(find.text(Textos.etiquetaRol), findsNothing);
    expect(find.text(Textos.cuentaActiva), findsNothing);
    expect(find.text(Textos.coordinaTitulo), findsNothing);
  });

  testWidgets(
    'invita a su facultad, sin elegir rol, y dice si solo la agregó',
    (WidgetTester tester) async {
      await montar(tester, const SeccionUsuarios());
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text(Textos.invitarAMiFacultad), findsOneWidget);
      expect(find.text(Textos.etiquetaRol), findsNothing);
      expect(find.widgetWithText(FilterChip, 'Sistemas'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, Textos.etiquetaCorreo),
        'beto@umg.edu.gt',
      );
      await tester.tap(find.widgetWithText(FilledButton, Textos.botonInvitar));
      await tester.pumpAndSettle();
      expect(admin.invitadas, <String>['beto@umg.edu.gt CATEDRATICO psi']);
      expect(find.text('1 agregada a la facultad.'), findsOneWidget);
    },
  );

  testWidgets(
    'la coordinación de la sede nombra a quien coordina una facultad',
    (WidgetTester tester) async {
      await montar(
        tester,
        const SeccionUsuarios(),
        usuario: usuarioDePrueba(rol: Rol.coordinador),
      );
      await tester.tap(find.text(Textos.pestanaUsuarios));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana'));
      await tester.pumpAndSettle();
      final Finder fila = find.widgetWithText(ListTile, Textos.coordinaTitulo);
      expect(
        find.descendant(of: fila, matching: find.text('Psicología')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: fila, matching: find.text(Textos.usuarioCambiar)),
      );
      await tester.pumpAndSettle();
      expect(find.text(Textos.coordinaExplicacion), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Sistemas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Textos.grupoGuardar));
      await tester.pumpAndSettle();
      expect(admin.coordinaciones, <String>['ana psi,sis']);
      expect(find.text(Textos.coordinaGuardada), findsOneWidget);
    },
  );
}
