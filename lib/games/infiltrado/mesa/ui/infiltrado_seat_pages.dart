import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_icons.dart';
import '../../../../app/mascot.dart';
import '../../../../app/theme.dart';
import '../../../../core/consequences/consequence_banner.dart';
import '../../../../core/consequences/consequences.dart';
import '../../../../core/consequences/retos_filter.dart';
import '../../../../core/content/prompts.dart';
import '../../../../core/mesa/mesa_texts.dart';
import '../../../../core/mesa/protocol.dart' show Asiento;
import '../../../../core/mesa/ui/seat_status.dart';
import '../../../../core/mesa/ui/secret_vote.dart';
import '../../../../core/settings/app_feedback.dart';
import '../../../prompt_deck/game_colors.dart';
import '../../domain/infiltrado_engine.dart' show InfiltradoRole;
import '../../ui/infiltrado_widgets.dart';
import '../infiltrado_mesa_texts.dart';
import '../infiltrado_table.dart';

/// Lo que necesita una página de asiento: la vista de este móvil, los asientos de
/// la mesa (nombres y colores), el modo y cómo enviar una acción.
class InfiltradoSeatDatos {
  const InfiltradoSeatDatos({
    required this.v,
    required this.asientos,
    required this.modo,
    required this.enviar,
    this.alVolverASala,
  });

  final InfiltradoView v;
  final List<Asiento> asientos;

  /// `puntos` o `retos`; nunca Sorbos en la Mesa (D31).
  final ConsequenceMode modo;
  final void Function(InfiltradoAccion accion) enviar;

  /// Solo en el móvil de quien abre la mesa: vuelve a la sala al acabar.
  final VoidCallback? alVolverASala;

  String nombre(String id) {
    for (final a in asientos) {
      if (a.id == id) return a.nombre;
    }
    return '?';
  }

  int color(String id) {
    for (final a in asientos) {
      if (a.id == id) return a.color;
    }
    return 0xFF90A4AE;
  }

  /// Este asiento sigue en la partida (no se le ha dicho "Seguir sin").
  bool get activo => v.jugadores.any((j) => j.id == v.yo && j.activo);

  Set<String> get activos => {
    for (final j in v.jugadores)
      if (j.activo) j.id,
  };

  bool get esInfiltrado => v.miRol == InfiltradoRole.impostor;
}

/// Cuerpo desplazable con un pie fijo (el botón de la fase).
class _Pagina extends StatelessWidget {
  const _Pagina({required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
      if (footer != null) ...[const SizedBox(height: 8), footer!],
    ],
  );
}

/// La página que toca según la fase de la vista de este asiento.
class InfiltradoSeatPagina extends StatelessWidget {
  const InfiltradoSeatPagina({super.key, required this.datos});

  final InfiltradoSeatDatos datos;

  @override
  Widget build(BuildContext context) {
    final v = datos.v;
    if (v.fase == InfiltradoFase.resultado) {
      return v.aborto != null ? _Aborto(datos) : _Resultado(datos);
    }
    if (!datos.activo) return _Fuera(datos);
    return switch (v.fase) {
      InfiltradoFase.revelacion => _Revelacion(datos),
      InfiltradoFase.debate => _Debate(datos),
      InfiltradoFase.votacion => _Votacion(datos),
      InfiltradoFase.ultimaOportunidad =>
        v.acusado == v.yo ? _Adivinar(datos) : _EsperaAdivinar(datos),
      InfiltradoFase.resultado => const SizedBox.shrink(),
    };
  }
}

// ---------------------------------------------------------------------------
// Piezas comunes
// ---------------------------------------------------------------------------

/// Quién falta por actuar y, a quien abre la mesa, "Seguir sin X".
class _Estado extends StatelessWidget {
  const _Estado(
    this.d, {
    required this.esperados,
    this.esVoto = false,
    this.etiqueta,
  });

  final InfiltradoSeatDatos d;
  final Set<String> esperados;
  final bool esVoto;
  final String? etiqueta;

  @override
  Widget build(BuildContext context) => MesaSeatStatusMesa(
    yo: d.v.yo,
    respondieron: esperados.difference(d.v.pendientes.toSet()),
    esperados: esperados,
    esVoto: esVoto,
    etiquetaRespondio:
        etiqueta ??
        (esVoto
            ? MesaComponentTexts.yaHaVotado
            : MesaComponentTexts.yaRespondio),
    faseKey: '${d.v.fase.name}-${d.v.recuentos.length}',
  );
}

const _negrita16 = TextStyle(fontWeight: FontWeight.w700, fontSize: 16);
const _apagado = TextStyle(color: GameColors.mutedText, fontSize: 16);

/// La tarjeta de este asiento (categoría y palabra, o "Eres el infiltrado"). Sale
/// tapada: se destapa con un botón y se vuelve a tapar, para que no la vea quien
/// mira por encima del hombro.
class _Tarjeta extends StatefulWidget {
  const _Tarjeta(this.d);

  final InfiltradoSeatDatos d;

  @override
  State<_Tarjeta> createState() => _TarjetaState();
}

class _TarjetaState extends State<_Tarjeta> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final v = d.v;
    const label = TextStyle(
      color: infiltradoInkMuted,
      letterSpacing: 1.2,
      fontSize: 12,
      fontWeight: FontWeight.w800,
    );
    final infiltrado = d.esInfiltrado;
    final Widget contenido = !_visible
        ? Column(
            children: [
              ExcludeSemantics(child: AppIcon.detective.widget(size: 48)),
              const SizedBox(height: 8),
              const Text(
                InfiltradoMesaTexts.tarjetaOculta,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: infiltradoInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          )
        : Column(
            children: [
              Text(InfiltradoMesaTexts.categoria.toUpperCase(), style: label),
              const SizedBox(height: 4),
              SlabText(v.categoria, size: 24, color: infiltradoInk, fit: true),
              const SizedBox(height: 20),
              if (infiltrado) ...[
                AppIcon.detective.widget(
                  size: 48,
                  color: AppColors.burgundy,
                  semanticLabel: InfiltradoMesaTexts.eresInfiltrado,
                ),
                const SizedBox(height: 8),
                SlabText(
                  InfiltradoMesaTexts.eresInfiltrado,
                  size: 24,
                  color: AppColors.burgundy,
                ),
                const SizedBox(height: 8),
                const Text(
                  InfiltradoMesaTexts.pistaInfiltrado,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: infiltradoInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ] else if (v.palabra != null) ...[
                Text(InfiltradoMesaTexts.laPalabra.toUpperCase(), style: label),
                const SizedBox(height: 4),
                SlabText(v.palabra!, size: 34, color: infiltradoInk, fit: true),
                const SizedBox(height: 8),
                const Text(
                  InfiltradoMesaTexts.pistaCivil,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: infiltradoInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TicketCard(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: contenido,
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () {
            AppFeedback.medium();
            setState(() => _visible = !_visible);
          },
          child: Text(
            _visible
                ? InfiltradoMesaTexts.ocultarTarjeta
                : InfiltradoMesaTexts.verTarjeta,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// Quien se ha quedado fuera con "Seguir sin X".
class _Fuera extends StatelessWidget {
  const _Fuera(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) => const _Pagina(
    children: [
      SizedBox(height: 16),
      Text(
        InfiltradoMesaTexts.fueraDeLaPartida,
        textAlign: TextAlign.center,
        style: _negrita16,
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Revelación
// ---------------------------------------------------------------------------

class _Revelacion extends StatelessWidget {
  const _Revelacion(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final yaListo = !d.v.pendientes.contains(d.v.yo);
    return _Pagina(
      footer: yaListo
          ? null
          : FilledButton(
              onPressed: () {
                AppFeedback.light();
                d.enviar(const InfiltradoListo());
              },
              child: const Text(
                InfiltradoMesaTexts.listo,
                textAlign: TextAlign.center,
              ),
            ),
      children: [
        _Tarjeta(d),
        const SizedBox(height: 16),
        if (yaListo) ...[
          const Text(
            InfiltradoMesaTexts.listoEsperando,
            textAlign: TextAlign.center,
            style: _negrita16,
          ),
          const SizedBox(height: 12),
        ],
        _Estado(d, esperados: d.activos, etiqueta: InfiltradoMesaTexts.yaListo),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Debate
// ---------------------------------------------------------------------------

class _Debate extends StatelessWidget {
  const _Debate(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) => _Pagina(
    footer: d.v.puedeEmpezarVotacion
        ? FilledButton(
            onPressed: () {
              AppFeedback.medium();
              d.enviar(const InfiltradoEmpezarVotacion());
            },
            child: const Text(
              InfiltradoMesaTexts.aVotar,
              textAlign: TextAlign.center,
            ),
          )
        : null,
    children: [
      if (d.v.debateSegundos > 0) _Reloj(segundos: d.v.debateSegundos),
      const SizedBox(height: 8),
      const Text(
        InfiltradoMesaTexts.debateAyuda,
        textAlign: TextAlign.center,
        style: _apagado,
      ),
      const SizedBox(height: 16),
      _Tarjeta(d),
    ],
  );
}

/// Cuenta atrás local del debate (cada móvil cuenta la suya; no manda nada).
class _Reloj extends StatefulWidget {
  const _Reloj({required this.segundos});

  final int segundos;

  @override
  State<_Reloj> createState() => _RelojState();
}

class _RelojState extends State<_Reloj> {
  Timer? _timer;
  late int _quedan = widget.segundos;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _quedan--);
      if (_quedan <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _quedan < 0 ? 0 : _quedan;
    final tiempo = '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
    final fin = _quedan <= 0;
    return Semantics(
      liveRegion: fin,
      label: fin
          ? InfiltradoMesaTexts.seAcaboElTiempo
          : InfiltradoMesaTexts.tiempoRestante(tiempo),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          fin ? InfiltradoMesaTexts.tiempo : tiempo,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 64,
            fontWeight: FontWeight.w900,
            color: fin ? AppColors.danger : AppColors.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Votación
// ---------------------------------------------------------------------------

class _Votacion extends StatelessWidget {
  const _Votacion(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final v = d.v;
    final candidatos = v.candidatos;
    final opciones = [
      for (final j in v.jugadores)
        if (j.activo &&
            j.id != v.yo &&
            (candidatos == null || candidatos.contains(j.id)))
          MesaOpcionVoto(
            id: j.id,
            etiqueta: d.nombre(j.id),
            color: d.color(j.id),
          ),
    ];
    return _Pagina(
      children: [
        const Text(
          InfiltradoMesaTexts.votaTitulo,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        const SizedBox(height: 6),
        Text(
          candidatos == null
              ? InfiltradoMesaTexts.votaAyuda
              : InfiltradoMesaTexts.desempate([
                  for (final c in candidatos) d.nombre(c),
                ]),
          textAlign: TextAlign.center,
          style: _apagado,
        ),
        const SizedBox(height: 12),
        MesaSecretVote(
          // Un voto nuevo por votación: el desempate no hereda el anterior.
          key: ValueKey('voto-${v.recuentos.length}'),
          opciones: opciones,
          votoEnviado: v.miVoto,
          onVotar: (id) {
            AppFeedback.light();
            d.enviar(InfiltradoVotar(id));
          },
        ),
        const SizedBox(height: 12),
        _Estado(d, esperados: d.activos, esVoto: true),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Última oportunidad
// ---------------------------------------------------------------------------

/// El infiltrado pillado teclea la palabra. Lo escrito solo viaja al anfitrión.
class _Adivinar extends StatefulWidget {
  const _Adivinar(this.d);

  final InfiltradoSeatDatos d;

  @override
  State<_Adivinar> createState() => _AdivinarState();
}

class _AdivinarState extends State<_Adivinar> {
  final _texto = TextEditingController();
  bool _enviado = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _enviar(String? palabra) {
    if (_enviado) return;
    final limpia = palabra?.trim();
    AppFeedback.medium();
    setState(() => _enviado = true);
    widget.d.enviar(
      InfiltradoAdivinar(limpia == null || limpia.isEmpty ? null : limpia),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return _Pagina(
      footer: _enviado
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: () => _enviar(_texto.text),
                  child: const Text(InfiltradoMesaTexts.comprobar),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _enviar(null),
                  child: const Text(InfiltradoMesaTexts.niIdea),
                ),
              ],
            ),
      children: [
        Center(
          child: AppIcon.target.widget(
            size: 56,
            semanticLabel: InfiltradoMesaTexts.eresInfiltrado,
          ),
        ),
        const SizedBox(height: 12),
        SlabText(
          InfiltradoMesaTexts.eraElInfiltrado(d.nombre(d.v.yo)),
          size: 22,
        ),
        const SizedBox(height: 8),
        Text(
          InfiltradoMesaTexts.ultimaOportunidadPropia(d.v.categoria),
          textAlign: TextAlign.center,
          style: _apagado,
        ),
        const SizedBox(height: 16),
        if (_enviado)
          const Text(
            InfiltradoMesaTexts.enviado,
            textAlign: TextAlign.center,
            style: _negrita16,
          )
        else
          TextField(
            controller: _texto,
            autocorrect: false,
            maxLength: kInfiltradoMaxPalabra,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: _enviar,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: const InputDecoration(
              hintText: InfiltradoMesaTexts.palabraHint,
            ),
          ),
      ],
    );
  }
}

/// Los demás esperan a que el pillado juegue su última carta.
class _EsperaAdivinar extends StatelessWidget {
  const _EsperaAdivinar(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) {
    final acusado = d.v.acusado;
    final nombre = acusado == null ? '?' : d.nombre(acusado);
    return _Pagina(
      children: [
        Center(child: AppIcon.target.widget(size: 56)),
        const SizedBox(height: 12),
        SlabText(InfiltradoMesaTexts.eraElInfiltrado(nombre), size: 22),
        const SizedBox(height: 8),
        Text(
          InfiltradoMesaTexts.ultimaOportunidadAjena(nombre),
          textAlign: TextAlign.center,
          style: _apagado,
        ),
        const SizedBox(height: 16),
        if (acusado != null) _Estado(d, esperados: {acusado}),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Resultado
// ---------------------------------------------------------------------------

/// Pie común del final: quien abre vuelve a la sala; los demás esperan.
Widget? _pieFinal(InfiltradoSeatDatos d) => d.alVolverASala == null
    ? null
    : FilledButton(
        onPressed: d.alVolverASala,
        child: const Text(
          InfiltradoMesaTexts.volverALaSala,
          textAlign: TextAlign.center,
        ),
      );

Widget _esperaQuienAbre(InfiltradoSeatDatos d) {
  if (d.alVolverASala != null) return const SizedBox.shrink();
  final quienAbre = d.asientos.isEmpty ? '' : d.asientos.first.nombre;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      quienAbre.isEmpty
          ? InfiltradoMesaTexts.alVolverALaSala
          : MesaTexts.esperandoAQuienAbre(quienAbre),
      textAlign: TextAlign.center,
      style: const TextStyle(color: GameColors.mutedText),
    ),
  );
}

/// La ronda se cortó sin resultado: se fueron demasiados o el infiltrado.
class _Aborto extends StatelessWidget {
  const _Aborto(this.d);

  final InfiltradoSeatDatos d;

  @override
  Widget build(BuildContext context) => _Pagina(
    footer: _pieFinal(d),
    children: [
      Center(child: AppIcon.cancel.widget(size: 56)),
      const SizedBox(height: 12),
      Text(
        d.v.aborto == InfiltradoAborto.sinInfiltrado
            ? InfiltradoMesaTexts.abortoSinInfiltrado
            : InfiltradoMesaTexts.abortoPocos,
        textAlign: TextAlign.center,
        style: _negrita16,
      ),
      _esperaQuienAbre(d),
    ],
  );
}

class _Resultado extends ConsumerWidget {
  const _Resultado(this.d);

  final InfiltradoSeatDatos d;

  String _titular(InfiltradoResultadoView r) {
    if (!r.ganaInfiltrado) return InfiltradoMesaTexts.loHabeisPillado;
    if (r.acerto) return InfiltradoMesaTexts.aciertoLaPalabra;
    return InfiltradoMesaTexts.seEscapa;
  }

  String _detalle(InfiltradoResultadoView r) {
    final acusado = r.acusado;
    if (acusado == null) return InfiltradoMesaTexts.empateNadie;
    final n = d.nombre(acusado);
    if (!r.capturado) return InfiltradoMesaTexts.pasabaPorAlli(n);
    if (r.acerto) return InfiltradoMesaTexts.adivinoLaPalabra(n);
    return InfiltradoMesaTexts.buenOjo(n);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = d.v.resultado;
    if (r == null) return const SizedBox.shrink();

    // Los retos salen del mismo grupo en todos los móviles (sin los de +18, que
    // dependen del ajuste de cada uno): a quien le toca ve el mismo reto en todas
    // las pantallas.
    final retosPrompts = ref
        .watch(promptsProvider('assets/content/es/retos.json'))
        .asData
        ?.value;
    final retoPools = RetoPools.fromPrompts(
      retosPrompts,
      adultConfirmed: false,
    );
    final losses = {
      for (final e in r.deltas.entries)
        if (e.value < 0) d.nombre(e.key): -e.value,
    };
    final votos = <String, int>{};
    if (d.v.recuentos.isNotEmpty) {
      for (final objetivo in d.v.recuentos.last.values) {
        votos[objetivo] = (votos[objetivo] ?? 0) + 1;
      }
    }
    final filas = votos.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final nombresInfiltrados = [for (final id in r.impostores) d.nombre(id)];

    return _Pagina(
      footer: _pieFinal(d),
      children: [
        Semantics(
          label: r.ganaInfiltrado ? 'Gana el infiltrado' : 'Ganan los civiles',
          excludeSemantics: true,
          child: Center(
            child: r.ganaInfiltrado
                ? AppIcon.detective.widget(size: 64)
                : const Jockey(pose: JockeyPose.celebra, size: 88),
          ),
        ),
        const SizedBox(height: 12),
        InfiltradoStamp(
          r.ganaInfiltrado
              ? InfiltradoMesaTexts.selloInfiltrado
              : InfiltradoMesaTexts.selloSalvados,
        ),
        const SizedBox(height: 16),
        SlabText(_titular(r), size: 24),
        const SizedBox(height: 6),
        Text(_detalle(r), textAlign: TextAlign.center, style: _apagado),
        const SizedBox(height: 16),
        TicketCard(
          padding: const EdgeInsets.all(16),
          stub: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                InfiltradoMesaTexts.laPalabraEra(d.v.categoria),
                style: const TextStyle(
                  color: infiltradoInkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                r.palabra,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: infiltradoInk,
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombresInfiltrados.length == 1
                    ? InfiltradoMesaTexts.infiltradoEra
                    : InfiltradoMesaTexts.infiltradosEran,
                style: const TextStyle(
                  color: infiltradoInkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                nombresInfiltrados.join(' y '),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.burgundy,
                ),
              ),
            ],
          ),
        ),
        if (filas.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    InfiltradoMesaTexts.votos,
                    style: TextStyle(color: GameColors.mutedText),
                  ),
                  const SizedBox(height: 4),
                  for (final e in filas)
                    Row(
                      children: [
                        MesaAsientoPunto(color: d.color(e.key)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(d.nombre(e.key))),
                        Text(InfiltradoMesaTexts.nVotos(e.value)),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (losses.isEmpty)
          const Text(
            InfiltradoMesaTexts.nadiePaga,
            textAlign: TextAlign.center,
            style: TextStyle(color: GameColors.mutedText),
          )
        else
          ConsequenceBanner(
            losses: losses,
            mode: d.modo,
            retoPools: retoPools,
            inCup: false,
          ),
        _esperaQuienAbre(d),
      ],
    );
  }
}
