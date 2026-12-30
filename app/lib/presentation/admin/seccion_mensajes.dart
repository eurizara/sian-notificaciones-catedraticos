/// SIAN — Composición y envío inmediato (RF-MSG-01, 02, 06, 12, 13; RF-PRG-01).
///
/// ────────────────────────────────────────────────────────────────────────────
/// Enviar es irreversible. La pantalla está construida alrededor de eso.
/// ────────────────────────────────────────────────────────────────────────────
///
/// RN-03 dice que un mensaje enviado no se edita ni se borra. Así que lo que
/// aquí importa no es escribir cómodo, sino **no equivocarse**: el conteo real
/// de destinatarios antes de confirmar (RF-USR-07), la segunda confirmación
/// para una alerta urgente (RF-MSG-13), y contadores de caracteres que avisan
/// antes de que el servidor rechace.
///
/// Nada de lo que se comprueba aquí se da por bueno en el servidor. La Function
/// vuelve a validar longitudes, autorización y doble confirmación: una
/// comprobación hecha solo en la interfaz es un defecto de seguridad.
library;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/proveedores_grupos.dart';
import '../../application/proveedores_programacion.dart';
import '../../core/audio/grabacion.dart';
import '../../core/audio/grabadora.dart';
import '../../core/plataforma/selector_archivo.dart';
import '../../domain/sesion.dart';
import '../../infrastructure/firebase/repositorio_adjuntos.dart';
import '../../infrastructure/firebase/repositorio_grupos.dart';
import '../../infrastructure/firebase/repositorio_envio.dart';
import 'adjuntos_mensaje.dart';
import 'programador.dart';
import '../shared/tema.dart';
import 'borrador_prefijado.dart';
import 'plantillas.dart';
import '../../infrastructure/firebase/repositorio_plantillas.dart';
import '../shared/textos.dart';
import '../../application/proveedores_catalogos.dart';
import '../../application/proveedores_sede.dart';
import '../../infrastructure/firebase/repositorio_catalogos.dart';

final Provider<RepositorioEnvio> repositorioEnvioProvider =
    Provider<RepositorioEnvio>((Ref ref) => RepositorioEnvio());

/// A quién se puede elegir en un envío individual (U-6). Se pide al abrir el
/// modo «Personas concretas» y se descarta al salir de la sección.
///
/// Mira la sede de trabajo (2.0.7): al cambiar de sede con la sección abierta
/// seguía ofreciendo la gente de la anterior.
final FutureProvider<List<PersonaDestinataria>> personasDestinatariasProvider =
    FutureProvider.autoDispose<List<PersonaDestinataria>>((Ref ref) {
      ref.watch(sedeDeTrabajoProvider);
      return ref.read(repositorioEnvioProvider).personas();
    });

/// Todos, unos grupos o unas personas concretas (RF-USR-06).
enum ModoDestino { todos, grupos, personas, facultades }

final Provider<RepositorioAdjuntos> repositorioAdjuntosProvider =
    Provider<RepositorioAdjuntos>((Ref ref) => RepositorioAdjuntos());

/// Las de verdad, con otro nombre porque los campos que las reciben ya ocupan
/// el suyo.
const Grabadora Function() crearGrabadoraReal = crearGrabadora;
const Future<ArchivoElegido?> Function() elegirImagenReal = elegirImagen;

class SeccionMensajes extends ConsumerStatefulWidget {
  const SeccionMensajes({
    this.crearGrabadora = crearGrabadoraReal,
    this.elegirImagen = elegirImagenReal,
    super.key,
  });

  /// Cómo se graba y cómo se elige la imagen.
  ///
  /// ──────────────────────────────────────────────────────────────────────────
  /// Se inyectan aquí, y no solo en el panel, para poder probar el envío
  /// CON adjuntos de punta a punta.
  /// ──────────────────────────────────────────────────────────────────────────
  ///
  /// Antes el panel recibía las suyas por omisión y no había forma de llegar a
  /// ellas desde fuera: una prueba podía adjuntar cosas al panel aislado, o
  /// pulsar enviar sin adjuntos, pero nunca las dos a la vez. Justo en ese
  /// hueco vivía el defecto de que una imagen adjuntada junto a una nota de
  /// voz no llegaba a subirse.
  final Grabadora Function() crearGrabadora;
  final Future<ArchivoElegido?> Function() elegirImagen;

  @override
  ConsumerState<SeccionMensajes> createState() => _SeccionMensajesState();
}

/// Con qué cara sale el aviso flotante del envío.
///
/// Nace de DT-24: antes solo había «normal» y «error», y un envío con fallos
/// parciales caía en «error». Rojo, en esta aplicación, es lo urgente y lo que
/// salió mal — así que el color decía «no se envió» mientras el texto decía
/// «enviado a 19 de 20». Ganaba el color.
enum TonoAviso {
  /// Salió como se esperaba.
  correcto,

  /// Salió, pero hay algo que mirar. Ni celebración ni alarma.
  atencion,

  /// No salió.
  error,
}

class _SeccionMensajesState extends ConsumerState<SeccionMensajes> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _titulo = TextEditingController();
  final TextEditingController _cuerpo = TextEditingController();

  bool _urgente = false;
  bool _requiereConfirmacion = false;

  /// Lo que traía entre corchetes la plantilla cargada (RF-MSG-14). Mientras
  /// quede alguno en el texto, no se deja enviar: un simulacro «el [día] a las
  /// [hora]» no le sirve a nadie.
  Set<String> _marcadores = <String>{};
  ModoDestino _modo = ModoDestino.todos;

  /// Facultades elegidas en el modo «Facultad» (2.0, RF-FAC-02).
  final Set<String> _facultadesElegidas = <String>{};
  final Set<String> _gruposElegidos = <String>{};

  /// Las facultades a las que se limita quien coordina solo unas (RF-FAC-06).
  List<String>? get _solo => ref.read(usuarioEnSedeProvider)?.soloFacultades;

  /// Para esa persona «Todos» no existe: su «todos» es su facultad.
  ModoDestino get _modoReal => _modo == ModoDestino.todos && _solo != null
      ? ModoDestino.facultades
      : _modo;

  /// Con una sola, ya va elegida.
  Set<String> get _facultadesReales {
    final List<String>? solo = _solo;
    return _facultadesElegidas.isEmpty && solo != null && solo.length == 1
        ? solo.toSet()
        : _facultadesElegidas;
  }

  /// En el orden en que se eligieron: así se leen en la confirmación.
  final Map<String, PersonaDestinataria> _personasElegidas =
      <String, PersonaDestinataria>{};
  AdjuntosEnCurso _adjuntos = const AdjuntosEnCurso();
  EleccionEnvio _cuando = const EleccionEnvio(modo: ModoEnvio.ahora);
  bool _enviando = false;
  bool _subiendo = false;

  /// Identificador del mensaje que se está redactando, reservado antes de
  /// enviarlo y soltado al vaciar el formulario.
  ///
  /// Es la mitad cliente de la protección contra el envío duplicado (DT-24):
  /// mientras no cambie, el `create` del servidor rechaza un segundo envío del
  /// mismo formulario.
  String? _idReservado;

  /// Hay un adjunto a medias: grabando, o leyendo la imagen recién elegida.
  ///
  /// ──────────────────────────────────────────────────────────────────────────
  /// Con esto en marcha, enviar está prohibido.
  /// ──────────────────────────────────────────────────────────────────────────
  ///
  /// Lo que está a medias todavía no forma parte del mensaje. Enviar en ese
  /// momento produce lo peor que puede pasar aquí: un aviso que sale **sin la
  /// nota de voz que se estaba grabando**, sin error y sin aviso. Quien lo
  /// mandó cree que mandó audio; quien lo recibe ve texto suelto. Y RN-03 dice
  /// que un mensaje enviado no se edita.
  bool _adjuntoAMedias = false;

  @override
  void initState() {
    super.initState();
    // Los contadores tienen que moverse mientras se escribe, no al validar.
    _titulo.addListener(_repintar);
    _cuerpo.addListener(_repintar);
    // Alcance pudo haber dejado un aviso preparado antes de abrir esta sección.
    WidgetsBinding.instance.addPostFrameCallback((_) => _tomarBorrador());
  }

  void _repintar() {
    if (mounted) {
      setState(() {});
    }
  }

  /// Recoge el aviso que preparó otra sección (1.6): las personas, y el texto
  /// sugerido solo si el formulario está vacío —nunca pisa lo escrito—.
  void _tomarBorrador() {
    if (!mounted) {
      return;
    }
    final BorradorPrefijado? b = ref
        .read(borradorPrefijadoProvider.notifier)
        .tomar();
    if (b == null) {
      return;
    }
    setState(() {
      _modo = ModoDestino.personas;
      _personasElegidas
        ..clear()
        ..addEntries(<MapEntry<String, PersonaDestinataria>>[
          for (final PersonaDestinataria p in b.personas) MapEntry(p.uid, p),
        ]);
      if (_titulo.text.trim().isEmpty && b.titulo.isNotEmpty) {
        _titulo.text = b.titulo;
      }
      if (_cuerpo.text.trim().isEmpty && b.cuerpo.isNotEmpty) {
        _cuerpo.text = b.cuerpo;
      }
    });
  }

  @override
  void dispose() {
    _titulo.dispose();
    _cuerpo.dispose();
    super.dispose();
  }

  Destinatarios _destinatarios() => switch (_modoReal) {
    ModoDestino.todos => const Destinatarios.todos(),
    ModoDestino.grupos => Destinatarios.grupos(_gruposElegidos.toList()),
    ModoDestino.personas => Destinatarios.individual(
      _personasElegidas.keys.toList(),
    ),
    ModoDestino.facultades => Destinatarios.facultades(
      _facultadesReales.toList(),
    ),
  };

  /// Flujo completo de envío: validar, contar, confirmar y despachar.

  /// Flujo completo de envío: validar, contar, confirmar y despachar.
  Future<void> _intentarEnviar() async {
    // Antes que nada, y aunque el botón ya esté deshabilitado: un envío que
    // sale mientras se graba pierde la nota de voz para siempre.
    if (_adjuntoAMedias) {
      _avisar(Textos.adjuntoAMedias, tono: TonoAviso.error);
      return;
    }
    if (!(_formulario.currentState?.validate() ?? false)) {
      return;
    }
    if (_modo == ModoDestino.grupos && _gruposElegidos.isEmpty) {
      _avisar(Textos.validacionElijeGrupo, tono: TonoAviso.error);
      return;
    }
    if (_modo == ModoDestino.personas && _personasElegidas.isEmpty) {
      _avisar(Textos.validacionElijePersona, tono: TonoAviso.error);
      return;
    }
    if (_modoReal == ModoDestino.facultades && _facultadesReales.isEmpty) {
      _avisar(Textos.validacionElijeFacultad, tono: TonoAviso.error);
      return;
    }

    // Programar exige fecha; repetir exige haber mirado las próximas. Sin lo
    // segundo, RF-PRG-09 sería un botón decorativo.
    if (_cuando.modo == ModoEnvio.programado && _cuando.fecha == null) {
      _avisar(Textos.validacionFechaObligatoria, tono: TonoAviso.error);
      return;
    }
    if (_cuando.modo == ModoEnvio.recurrente) {
      if (_cuando.patron == null) {
        _avisar(Textos.validacionRangoInvalido, tono: TonoAviso.error);
        return;
      }
      if (!_cuando.vistaPreviaVista) {
        _avisar(Textos.vistaPreviaObligatoria, tono: TonoAviso.error);
        return;
      }
    }

    setState(() => _enviando = true);

    try {
      // Primero el conteo. Enseñar «esto va a 47 personas» antes de pulsar es
      // la única oportunidad de detectar que el grupo elegido no era el que se
      // creía: después ya no hay vuelta atrás.
      final ConteoDestinatarios conteo = await ref
          .read(repositorioEnvioProvider)
          .contar(_destinatarios());

      if (!mounted) {
        return;
      }

      if (conteo.total == 0) {
        _avisar(Textos.envioSinDestinatarios, tono: TonoAviso.error);
        return;
      }

      final bool confirmado = await _confirmar(conteo);
      if (!confirmado || !mounted) {
        return;
      }

      // El identificador se reserva SIEMPRE, no solo cuando hay adjuntos.
      //
      // ────────────────────────────────────────────────────────────────────────
      // Es lo que impide que el mismo aviso salga dos veces (DT-24).
      // ────────────────────────────────────────────────────────────────────────
      //
      // El servidor crea el mensaje con `create`, que falla si el documento ya
      // existe. Mientras el formulario no se vacíe, este identificador es el
      // mismo, así que un segundo envío del mismo texto lo rechaza el servidor
      // en vez de crear un mensaje nuevo. `_limpiar()` lo suelta, y por eso
      // repetir un aviso a propósito —escribiéndolo de nuevo— sigue siendo
      // posible.
      //
      // Antes solo se reservaba con adjuntos, y salía la paradoja de que un
      // aviso con una nota de voz estaba protegido y uno de solo texto no.
      _idReservado ??= ref.read(repositorioAdjuntosProvider).reservarIdMensaje();
      final String mensajeId = _idReservado!;
      final List<AdjuntoSubido> subidos = <AdjuntoSubido>[];

      if (_adjuntos.hayAlgo) {
        setState(() => _subiendo = true);
        // Las reglas de Storage dependen de la ruta `mensajes/{id}/…`, así que
        // los adjuntos se suben contra este identificador antes de que el
        // mensaje exista.
        final RepositorioAdjuntos adj = ref.read(repositorioAdjuntosProvider);

        // ────────────────────────────────────────────────────────────────────
        // SE SUBEN EN EL ORDEN EN QUE SE ADJUNTARON, Y SE MANDAN EN ESE ORDEN.
        // ────────────────────────────────────────────────────────────────────
        //
        // Es un `for` secuencial y no subidas en paralelo. Ir en paralelo sería
        // más rápido, pero el orden de llegada lo decidiría la red: la imagen
        // pequeña terminaría antes que la nota de voz que iba delante, y el
        // receptor las vería al revés de como se pusieron.
        //
        // Cada subida dice CUÁL falló. Con un «no se pudo enviar» a secas,
        // quien lo recibe no sabe si repetir el mensaje entero o solo volver a
        // adjuntar, y sobre todo no sabe que el fallo fue del adjunto.
        //
        // Y falla el envío completo a propósito: mandar el aviso sin la imagen
        // que lo explica es peor que no mandarlo, porque nadie se entera de
        // que falta.
        for (int i = 0; i < _adjuntos.piezas.length; i++) {
          final AdjuntoEnCurso pieza = _adjuntos.piezas[i];
          try {
            subidos.add(
              switch (pieza) {
                final VozEnCurso v => await adj.subirVoz(
                  mensajeId: mensajeId,
                  bytes: v.grabacion.bytes,
                  tipoMime: v.grabacion.tipoMime,
                  duracionSeg: v.grabacion.duracionSeg,
                  orden: i + 1,
                ),
                final ImagenEnCurso im => await adj.subirImagen(
                  mensajeId: mensajeId,
                  bytes: im.archivo.bytes,
                  tipoMime: im.archivo.tipoMime,
                  nombreOriginal: im.archivo.nombre,
                  orden: i + 1,
                ),
              },
            );
          } on Object catch (_) {
            if (mounted) {
              _avisar(
                pieza is VozEnCurso
                    ? Textos.falloSubidaVoz
                    : Textos.falloSubidaImagen,
                tono: TonoAviso.error,
              );
            }
            return;
          }
        }
        if (mounted) {
          setState(() => _subiendo = false);
        }
      }

      // Programado o recurrente: no se despacha nada ahora, se encola.
      if (!_cuando.esAhora) {
        await ref
            .read(repositorioProgramacionProvider)
            .programar(
              titulo: _titulo.text,
              cuerpo: _cuerpo.text,
              urgente: _urgente,
              requiereConfirmacion: _requiereConfirmacion,
              destinatarios: _destinatarios().aMapa(),
              ejecutarEn: _cuando.fecha,
              recurrencia: _cuando.patron,
              confirmacionUrgente: _urgente,
              mensajeId: mensajeId,
              adjuntos: subidos,
            );

        if (!mounted) {
          return;
        }
        _avisar(
          _cuando.modo == ModoEnvio.recurrente
              ? Textos.recurrenteCorrecto(_cuando.patron!.horaDelDia)
              : Textos.programadoCorrecto('${_cuando.fecha}'),
        );
        _limpiar();
        return;
      }

      final ResultadoEnvio r = await ref
          .read(repositorioEnvioProvider)
          .enviarInmediato(
            titulo: _titulo.text,
            cuerpo: _cuerpo.text,
            urgente: _urgente,
            requiereConfirmacion: _requiereConfirmacion,
            destinatarios: _destinatarios(),
            // Solo llega en true si la persona pasó por el segundo diálogo.
            confirmacionUrgente: _urgente,
            mensajeId: mensajeId,
            adjuntos: subidos,
          );

      if (!mounted) {
        return;
      }

      // ────────────────────────────────────────────────────────────────────────
      // SE VACÍA SIEMPRE QUE EL MENSAJE SE HAYA CREADO, CON FALLOS O SIN ELLOS.
      // ────────────────────────────────────────────────────────────────────────
      //
      // Antes solo se vaciaba en el envío perfecto, y eso mandó avisos por
      // duplicado a veinte catedráticos (DT-24). Con un destinatario fallido
      // —alguien en pestaña, un token muerto— el formulario se quedaba con el
      // texto escrito y el acuse era un aviso rojo de seis segundos: se leía
      // como «no se envió», y quien enviaba volvía a pulsar.
      //
      // Un fallo parcial no es un envío fallido. El mensaje existe, quedó
      // registrado y la mayoría lo recibió; reenviarlo no arregla nada, porque
      // a quien le falló le volverá a fallar por el mismo motivo.
      _limpiar();

      _avisar(
        r.huboFallos
            ? Textos.envioConFallos(r.entregados, r.total, r.fallidos)
            : Textos.envioCorrecto(r.entregados, r.total),
        // Rojo, no. En esta aplicación el rojo es lo urgente y lo que salió
        // mal, y un envío con fallos parciales no es ninguna de las dos cosas:
        // es información que hay que mirar. El texto ya lo dice bien —«Enviado
        // a 19 de 20»—; era el color el que contradecía al texto.
        tono: r.huboFallos ? TonoAviso.atencion : TonoAviso.correcto,
      );
    } on FirebaseFunctionsException catch (e) {
      // El mensaje del servidor es el bueno: explica en lenguaje llano por qué
      // no se envió, y lo escribió el dominio.
      if (mounted) {
        _avisar(e.message ?? Textos.envioFallido, tono: TonoAviso.error);
      }
    } on Object catch (_) {
      if (mounted) {
        _avisar(Textos.envioFallido, tono: TonoAviso.error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _enviando = false;
          _subiendo = false;
        });
      }
    }
  }

  void _limpiar() {
    _titulo.clear();
    _cuerpo.clear();
    _marcadores = <String>{};
    // Se suelta el identificador: lo que venga después es un mensaje nuevo y
    // tiene derecho a su propio sitio, aunque el texto sea idéntico. Sin esto,
    // repetir un aviso a propósito quedaría bloqueado para siempre (DT-24).
    _idReservado = null;
    setState(() {
      _urgente = false;
      _requiereConfirmacion = false;
      _adjuntos = const AdjuntosEnCurso();
      _cuando = const EleccionEnvio(modo: ModoEnvio.ahora);
    });
  }

  void _avisar(String texto, {TonoAviso tono = TonoAviso.correcto}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        // Blanco explícito: el color por omisión del texto de un aviso
        // emergente es el del fondo inverso, que en el tema oscuro es casi
        // negro — y sobre estos rellenos no se leería.
        content: Text(
          texto,
          style: const TextStyle(color: PaletaSian.sobreFondo),
        ),
        backgroundColor: switch (tono) {
          TonoAviso.correcto => PaletaSian.de(context).fondoConfirmado,
          // Dorado oscurecido: 5.03:1 con blanco encima, que cumple AA para
          // texto normal (RNF-13). Y no se confunde con el rojo de urgente.
          TonoAviso.atencion => PaletaSian.de(context).fondoDorado,
          TonoAviso.error => PaletaSian.de(context).fondoUrgente,
        },
        duration: const Duration(seconds: 6),
      ),
    );
  }

  /// Confirmación previa, con el conteo real delante.
  ///
  /// Para una alerta urgente son **dos** pasos distintos (RF-MSG-13): el botón
  /// de enviar no cuenta como confirmación. Un pulsar de más en el sitio
  /// equivocado no puede hacer sonar el teléfono de doscientas personas.
  Future<bool> _confirmar(ConteoDestinatarios conteo) async {
    final bool primera = await _dialogo(
      titulo: Textos.confirmarEnvioTitulo,
      contenido: _ResumenConteo(
        conteo: conteo,
        urgente: _urgente,
        adjuntos: _adjuntos,
        // En un envío individual se dice A QUIÉN, con nombres: equivocarse
        // de persona es el error caro de este modo (U-6).
        nombres: _modo == ModoDestino.personas
            ? <String>[
                for (final PersonaDestinataria p in _personasElegidas.values)
                  p.visible,
              ]
            : null,
      ),

      botonConfirmar: Textos.botonConfirmarEnvio,
      peligroso: false,
    );

    if (!primera || !_urgente || !mounted) {
      return primera;
    }

    return _dialogo(
      titulo: Textos.confirmarUrgenteTitulo,
      contenido: const Text(Textos.urgenteAdvertencia),
      botonConfirmar: Textos.botonConfirmarUrgente,
      peligroso: true,
    );
  }

  /// Nulo si no queda nada de la plantilla por completar en [texto].
  String? _sinCompletar(String texto) {
    final List<String> faltan = <String>[
      for (final String m in _marcadores)
        if (texto.contains(m)) m,
    ];
    return faltan.isEmpty ? null : Textos.plantillaFaltan(faltan);
  }

  Future<void> _usarPlantilla({required bool puedeUrgentes}) async {
    final Plantilla? p = await elegirPlantilla(context, puedeUrgentes: puedeUrgentes);
    if (p == null || !mounted) {
      return;
    }
    final bool hayTexto =
        _titulo.text.trim().isNotEmpty || _cuerpo.text.trim().isNotEmpty;
    if (hayTexto &&
        !await _dialogo(
          titulo: Textos.plantillaReemplazarTitulo,
          contenido: const Text(Textos.plantillaReemplazarDetalle),
          botonConfirmar: Textos.plantillaReemplazar,
          peligroso: false,
        )) {
      return;
    }
    setState(() {
      _titulo.text = p.titulo;
      _cuerpo.text = p.cuerpo;
      _urgente = p.urgente && puedeUrgentes;
      _requiereConfirmacion = p.requiereConfirmacion;
      _marcadores = marcadoresDe('${p.titulo}\n${p.cuerpo}');
    });
  }

  Future<void> _guardarPlantilla() async {
    final String? nombre = await pedirNombreDePlantilla(context);
    if (nombre == null || !mounted) {
      return;
    }
    final ScaffoldMessengerState avisos = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(repositorioPlantillasProvider)
          .guardar(
            Plantilla(
              nombre: nombre,
              titulo: _titulo.text,
              cuerpo: _cuerpo.text,
              urgente: _urgente,
              requiereConfirmacion: _requiereConfirmacion,
            ),
            sede: ref.read(sedeDeTrabajoProvider),
          );
      avisos.showSnackBar(
        SnackBar(content: Text(Textos.plantillaGuardada(nombre))),
      );
    } on Object {
      avisos.showSnackBar(
        const SnackBar(content: Text(Textos.plantillaNoSeGuardo)),
      );
    }
  }

  Future<bool> _dialogo({
    required String titulo,
    required Widget contenido,
    required String botonConfirmar,
    required bool peligroso,
  }) async {
    final bool? r = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => AlertDialog(
        title: Text(
          titulo,
          style: peligroso ? TextStyle(color: PaletaSian.de(context).urgente) : null,
        ),
        content: contenido,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text(Textos.botonCancelar),
          ),
          FilledButton(
            style: peligroso
                ? FilledButton.styleFrom(
                    backgroundColor: PaletaSian.de(context).fondoUrgente,
                    foregroundColor: PaletaSian.sobreFondo,
                  )
                : null,
            onPressed: () => Navigator.of(contexto).pop(true),
            child: Text(botonConfirmar),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // Al cambiar de sede, los grupos y facultades elegidos son de la otra: se
    // sueltan antes de que el servidor tenga que rechazarlos (2.0).
    ref.listen<String>(sedeDeTrabajoProvider, (String? antes, String ahora) {
      if (antes != null && antes != ahora) {
        setState(() {
          _gruposElegidos.clear();
          _facultadesElegidas.clear();
          if (_modo == ModoDestino.facultades) {
            _modo = ModoDestino.todos;
          }
        });
      }
    });
    // Si la sección ya estaba abierta cuando Alcance preparó el aviso.
    ref.listen<BorradorPrefijado?>(borradorPrefijadoProvider, (
      BorradorPrefijado? _,
      BorradorPrefijado? nuevo,
    ) {
      if (nuevo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _tomarBorrador());
      }
    });
    // Con el rol en la sede de trabajo (2.0.13).
    final UsuarioSesion? usuario = ref.watch(usuarioEnSedeProvider);
    // Se consulta la MATRIZ, no la bandera suelta: el coordinador puede
    // siempre, y la bandera existe para que él decida qué administradoras
    // pueden (documento 01, sección 2.2).
    final bool puedeUrgentes =
        usuario != null &&
        usuario.rol.puedeEmitirUrgentes(
          autorizacionFina: usuario.puedeEmitirUrgentes,
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  Textos.redactarTitulo,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: PaletaSian.de(context).primarioTexto,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () => _usarPlantilla(puedeUrgentes: puedeUrgentes),
                      icon: const Icon(Icons.description_outlined),
                      label: const Text(Textos.plantillaUsar),
                    ),
                    TextButton.icon(
                      onPressed:
                          _titulo.text.trim().isEmpty || _cuerpo.text.trim().isEmpty
                          ? null
                          : _guardarPlantilla,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text(Textos.plantillaGuardar),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _titulo,
                  // Se corta en el límite en vez de dejar escribir y rechazar
                  // después: descubrir a los 90 caracteres que sobran 10 es
                  // perder trabajo ya hecho.
                  inputFormatters: <TextInputFormatter>[
                    LengthLimitingTextInputFormatter(Textos.limiteTitulo),
                  ],
                  decoration: InputDecoration(
                    labelText: Textos.etiquetaTituloMensaje,
                    border: const OutlineInputBorder(),
                    counterText: Textos.contador(
                      _titulo.text.characters.length,
                      Textos.limiteTitulo,
                    ),
                  ),
                  validator: (String? v) => (v ?? '').trim().isEmpty
                      ? Textos.validacionTituloObligatorio
                      : _sinCompletar(v ?? ''),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _cuerpo,
                  minLines: 4,
                  maxLines: 8,
                  inputFormatters: <TextInputFormatter>[
                    LengthLimitingTextInputFormatter(Textos.limiteCuerpo),
                  ],
                  decoration: InputDecoration(
                    labelText: Textos.etiquetaCuerpoMensaje,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                    counterText: Textos.contador(
                      _cuerpo.text.characters.length,
                      Textos.limiteCuerpo,
                    ),
                  ),
                  validator: (String? v) => (v ?? '').trim().isEmpty
                      ? Textos.validacionCuerpoObligatorio
                      : _sinCompletar(v ?? ''),
                ),
                const SizedBox(height: 24),

                Programador(
                  eleccion: _cuando,
                  alCambiar: (EleccionEnvio e) => setState(() => _cuando = e),
                ),
                const SizedBox(height: 24),

                PanelAdjuntos(
                  adjuntos: _adjuntos,
                  alCambiar: (AdjuntosEnCurso a) =>
                      setState(() => _adjuntos = a),
                  alOcuparse: (bool ocupado) =>
                      setState(() => _adjuntoAMedias = ocupado),
                  crear: widget.crearGrabadora,
                  elegir: widget.elegirImagen,
                ),
                const SizedBox(height: 24),

                _Clasificacion(
                  urgente: _urgente,
                  puedeUrgentes: puedeUrgentes,
                  alCambiar: (bool v) => setState(() => _urgente = v),
                ),
                const SizedBox(height: 24),

                _Destinatarios(
                  modo: _modoReal,
                  soloFacultad: _solo != null,
                  elegidos: _gruposElegidos,
                  personas: _personasElegidas,
                  alCambiarModo: (ModoDestino m) => setState(() => _modo = m),
                  alAlternarGrupo: (String id) => setState(() {
                    if (!_gruposElegidos.remove(id)) {
                      _gruposElegidos.add(id);
                    }
                  }),
                  alAgregarPersona: (PersonaDestinataria p) =>
                      setState(() => _personasElegidas[p.uid] = p),
                  alQuitarPersona: (String uid) =>
                      setState(() => _personasElegidas.remove(uid)),
                  facultades: _facultadesReales,
                  alAlternarFacultad: (String id) => setState(() {
                    if (!_facultadesElegidas.remove(id)) {
                      _facultadesElegidas.add(id);
                    }
                  }),
                ),
                const SizedBox(height: 16),

                SwitchListTile(
                  value: _requiereConfirmacion,
                  onChanged: (bool v) =>
                      setState(() => _requiereConfirmacion = v),
                  title: const Text(Textos.exigirConfirmacion),
                  subtitle: const Text(Textos.exigirConfirmacionDetalle),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 24),

                // El botón dice POR QUÉ no se puede pulsar. Uno gris y mudo
                // deja a la persona intentándolo sin saber qué le falta.
                FilledButton.icon(
                  onPressed: _enviando || _adjuntoAMedias
                      ? null
                      : _intentarEnviar,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(88, 52),
                    backgroundColor: _urgente ? PaletaSian.de(context).fondoUrgente : null,
                    foregroundColor: _urgente ? PaletaSian.sobreFondo : null,
                  ),
                  icon: _enviando
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  label: Text(switch ((_enviando, _subiendo, _adjuntoAMedias)) {
                    (_, _, true) => Textos.adjuntoAMedias,
                    (_, true, _) => Textos.subiendoAdjuntos,
                    (true, _, _) => Textos.contandoDestinatarios,
                    _ => Textos.botonEnviarAhora,
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Informativo o urgente (RF-MSG-02), con la autorización fina aplicada.
class _Clasificacion extends StatelessWidget {
  const _Clasificacion({
    required this.urgente,
    required this.puedeUrgentes,
    required this.alCambiar,
  });

  final bool urgente;
  final bool puedeUrgentes;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(Textos.etiquetaTipo, style: tema.textTheme.titleSmall),
        const SizedBox(height: 8),
        RadioGroup<bool>(
          groupValue: urgente,
          onChanged: (bool? v) => alCambiar(v ?? false),
          child: Column(
            children: <Widget>[
              const RadioListTile<bool>(
                value: false,
                title: Text(Textos.tipoInformativo),
                subtitle: Text(Textos.tipoInformativoDetalle),
                contentPadding: EdgeInsets.zero,
              ),
              RadioListTile<bool>(
                value: true,
                // La interfaz respeta la autorización fina, y el servidor la vuelve
                // a exigir: deshabilitar el control no es una medida de seguridad.
                enabled: puedeUrgentes,
                title: Text(
                  Textos.tipoUrgente,
                  style: TextStyle(
                    color: puedeUrgentes ? PaletaSian.de(context).urgente : null,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  puedeUrgentes
                      ? Textos.tipoUrgenteDetalle
                      : Textos.noPuedeUrgentes,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A quién va (RF-USR-07).
class _Destinatarios extends ConsumerWidget {
  const _Destinatarios({
    required this.modo,
    required this.elegidos,
    required this.personas,
    required this.alCambiarModo,
    required this.alAlternarGrupo,
    required this.alAgregarPersona,
    required this.alQuitarPersona,
    required this.facultades,
    required this.alAlternarFacultad,
    this.soloFacultad = false,
  });

  /// Coordina una facultad: no se le ofrece toda la sede (RF-FAC-06).
  final bool soloFacultad;

  final Set<String> facultades;
  final ValueChanged<String> alAlternarFacultad;
  final ModoDestino modo;
  final Set<String> elegidos;
  final Map<String, PersonaDestinataria> personas;
  final ValueChanged<ModoDestino> alCambiarModo;
  final ValueChanged<String> alAlternarGrupo;
  final ValueChanged<PersonaDestinataria> alAgregarPersona;
  final ValueChanged<String> alQuitarPersona;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData tema = Theme.of(context);
    // RF-FAC-04: con menos de dos facultades no se ofrece elegir facultad.
    final bool porFacultad = ref.watch(hayFacultadesParaElegirProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(Textos.etiquetaDestinatarios, style: tema.textTheme.titleSmall),
        const SizedBox(height: 8),
        RadioGroup<ModoDestino>(
          groupValue: modo,
          onChanged: (ModoDestino? v) => alCambiarModo(v ?? ModoDestino.todos),
          child: Column(
            children: <Widget>[
              if (!soloFacultad)
                const RadioListTile<ModoDestino>(
                  value: ModoDestino.todos,
                  title: Text(Textos.destinatariosTodos),
                  contentPadding: EdgeInsets.zero,
                )
              else
                const RadioListTile<ModoDestino>(
                  value: ModoDestino.facultades,
                  title: Text(Textos.destinatariosMiFacultad),
                  contentPadding: EdgeInsets.zero,
                ),
              const RadioListTile<ModoDestino>(
                value: ModoDestino.grupos,
                title: Text(Textos.destinatariosGrupos),
                contentPadding: EdgeInsets.zero,
              ),
              const RadioListTile<ModoDestino>(
                value: ModoDestino.personas,
                title: Text(Textos.destinatariosPersonas),
                contentPadding: EdgeInsets.zero,
              ),
              if (porFacultad && !soloFacultad)
                const RadioListTile<ModoDestino>(
                  value: ModoDestino.facultades,
                  title: Text(Textos.destinatariosFacultades),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
        if (modo == ModoDestino.grupos)
          _Grupos(elegidos: elegidos, alAlternar: alAlternarGrupo),
        if (modo == ModoDestino.personas)
          SelectorDePersonas(
            elegidas: personas,
            alAgregar: alAgregarPersona,
            alQuitar: alQuitarPersona,
          ),
        if (modo == ModoDestino.facultades && porFacultad)
          _Facultades(elegidas: facultades, alAlternar: alAlternarFacultad),
      ],
    );
  }
}

/// Elegir una o varias facultades de la sede (2.0, RF-FAC-02).
class _Facultades extends ConsumerWidget {
  const _Facultades({required this.elegidas, required this.alAlternar});

  final Set<String> elegidas;
  final ValueChanged<String> alAlternar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ElementoCatalogo> lista =
        ref.watch(facultadesActivasProvider).value ??
        const <ElementoCatalogo>[];
    return Wrap(
      spacing: 8,
      children: <Widget>[
        for (final ElementoCatalogo f in lista)
          FilterChip(
            label: Text(f.nombre),
            selected: elegidas.contains(f.id),
            onSelected: (_) => alAlternar(f.id),
          ),
      ],
    );
  }
}

class _Grupos extends ConsumerWidget {
  const _Grupos({required this.elegidos, required this.alAlternar});

  final Set<String> elegidos;
  final ValueChanged<String> alAlternar;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(gruposActivosProvider)
      .when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: LinearProgressIndicator(),
        ),
        error: (Object e, StackTrace _) => Text('$e'),
        data: (List<GrupoDetalle> lista) => lista.isEmpty
            ? const Padding(
                padding: EdgeInsets.only(left: 16, top: 8),
                child: Text(Textos.sinGruposTodavia),
              )
            : Wrap(
                spacing: 8,
                children: <Widget>[
                  for (final GrupoDetalle g in lista)
                    FilterChip(
                      label: Text('${g.nombre} (${g.totalMiembros})'),
                      selected: elegidos.contains(g.id),
                      onSelected: (_) => alAlternar(g.id),
                    ),
                ],
              ),
      );
}

/// Elegir personas concretas, de 1 a n (U-6, RF-USR-06).
///
/// A veces no hay un grupo que sirva y hace falta escribirle a una o dos
/// personas puntuales. Se busca por nombre o correo; las elegidas quedan como
/// fichas que se pueden quitar, y la confirmación dirá sus nombres.
class SelectorDePersonas extends ConsumerStatefulWidget {
  const SelectorDePersonas({
    required this.elegidas,
    required this.alAgregar,
    required this.alQuitar,
    super.key,
  });

  final Map<String, PersonaDestinataria> elegidas;
  final ValueChanged<PersonaDestinataria> alAgregar;
  final ValueChanged<String> alQuitar;

  @override
  ConsumerState<SelectorDePersonas> createState() => _SelectorDePersonasState();
}

class _SelectorDePersonasState extends ConsumerState<SelectorDePersonas> {
  final TextEditingController _busqueda = TextEditingController();

  /// Cuántas coincidencias se enseñan a la vez: con más, se sigue escribiendo.
  static const int _maximo = 8;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (widget.elegidas.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final PersonaDestinataria p in widget.elegidas.values)
                  InputChip(
                    label: Text(p.visible),
                    onDeleted: () => widget.alQuitar(p.uid),
                    deleteButtonTooltipMessage: Textos.quitarPersona(p.visible),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _busqueda,
            decoration: const InputDecoration(
              labelText: Textos.buscarPersona,
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          ref
              .watch(personasDestinatariasProvider)
              .when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(Textos.personasCargando),
                ),
                error: (Object _, StackTrace _) => const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(Textos.personasFallo),
                ),
                data: (List<PersonaDestinataria> todas) {
                  final List<PersonaDestinataria> coinciden = filtrarPersonas(
                    todas,
                    _busqueda.text,
                    excluir: widget.elegidas.keys.toSet(),
                  );
                  if (_busqueda.text.trim().isEmpty) {
                    return const SizedBox.shrink();
                  }
                  if (coinciden.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        Textos.personasSinCoincidencias,
                        style: tema.textTheme.bodySmall,
                      ),
                    );
                  }
                  return Column(
                    children: <Widget>[
                      for (final PersonaDestinataria p in coinciden.take(
                        _maximo,
                      ))
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.person_add_alt_1_outlined),
                          title: Text(p.visible),
                          subtitle: p.nombre.isEmpty ? null : Text(p.correo),
                          onTap: () {
                            widget.alAgregar(p);
                            _busqueda.clear();
                            setState(() {});
                          },
                        ),
                    ],
                  );
                },
              ),
        ],
      ),
    );
  }
}

/// Quién coincide con lo escrito, por nombre o correo, sin tildes ni
/// mayúsculas. Lo ya elegido no se vuelve a ofrecer.
List<PersonaDestinataria> filtrarPersonas(
  List<PersonaDestinataria> todas,
  String busqueda, {
  Set<String> excluir = const <String>{},
}) {
  final String q = _sinTildes(busqueda.trim().toLowerCase());
  if (q.isEmpty) {
    return const <PersonaDestinataria>[];
  }
  return <PersonaDestinataria>[
    for (final PersonaDestinataria p in todas)
      if (!excluir.contains(p.uid) &&
          (_sinTildes(p.nombre.toLowerCase()).contains(q) ||
              p.correo.toLowerCase().contains(q)))
        p,
  ];
}

String _sinTildes(String s) => s
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u');

class _ResumenConteo extends StatelessWidget {
  const _ResumenConteo({
    required this.conteo,
    required this.urgente,
    required this.adjuntos,
    this.nombres,
  });

  final ConteoDestinatarios conteo;

  /// En un envío individual, a quién va.
  final List<String>? nombres;
  final bool urgente;
  final AdjuntosEnCurso adjuntos;

  @override
  Widget build(BuildContext context) {
    final ThemeData tema = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          Textos.conteoDestinatarios(conteo.total),
          style: tema.textTheme.titleMedium?.copyWith(
            color: urgente
                ? PaletaSian.de(context).urgente
                : PaletaSian.de(context).primarioTexto,
          ),
        ),
        if (nombres != null && nombres!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(Textos.confirmarPara(nombres!)),
        ],
        // ──────────────────────────────────────────────────────────────────
        // QUÉ SE LLEVA EL MENSAJE, DICHO ANTES DE QUE SEA IRREVERSIBLE.
        // ──────────────────────────────────────────────────────────────────
        //
        // Una imagen que se creía adjunta y no lo estaba no se descubre hasta
        // que alguien la echa de menos en la bandeja, y para entonces ya no
        // hay arreglo: RN-03 dice que un mensaje enviado no se edita. Aquí sí
        // hay arreglo, porque todavía se puede cancelar.
        //
        // Va junto al número de destinatarios porque es la misma idea: lo que
        // no se puede deshacer se enseña antes.
        const SizedBox(height: 12),
        Text(
          adjuntos.hayAlgo
              ? Textos.resumenAdjuntos(
                  voces: adjuntos.voces,
                  imagenes: adjuntos.imagenes,
                )
              : Textos.resumenSinAdjuntos,
          style: tema.textTheme.bodyMedium,
        ),

        // Quién queda fuera y por qué. «43 de 45» sin decir el motivo deja al
        // emisor sin saber si eso está bien o es un problema.
        if (conteo.excluidos > 0) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            Textos.conteoExcluidos(conteo.excluidos),
            style: tema.textTheme.bodyMedium,
          ),
          for (final MapEntry<String, int> m in conteo.motivos.entries)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Text(
                '· ${Textos.motivoExclusion(m.key, m.value)}',
                style: tema.textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 8),
          // Lo importante no es solo cuántos quedan fuera, sino que quedarse
          // fuera NO deja a nadie a medias en el reporte.
          Text(
            Textos.exclusionNoQuedaPendiente,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
