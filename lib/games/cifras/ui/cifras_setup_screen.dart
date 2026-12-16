import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../../core/audio/app_sound.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/help/how_to_play.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/players/players_controller.dart';
import '../../../core/settings/app_feedback.dart';
import '../../prompt_deck/game_colors.dart';
import '../cifras_data.dart';
import '../cifras_deck_provider.dart';
import '../cifras_store.dart';
import '../cifras_texts.dart';
import '../domain/cifras_table.dart';
import 'cifras_widgets.dart';

/// Preparación: jugadores, mecánica, rondas y si se responde en secreto o a
/// viva voz. Sin cuadra solo se juega a viva voz y sin puntos.
class CifrasSetupScreen extends ConsumerStatefulWidget {
  const CifrasSetupScreen({super.key});

  @override
  ConsumerState<CifrasSetupScreen> createState() => _CifrasSetupScreenState();
}

class _CifrasSetupScreenState extends ConsumerState<CifrasSetupScreen> {
  late Set<String> _selected;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(cifrasSetupProvider).playerIds;
    _selected = saved != null
        ? {...saved}
        : {for (final p in ref.read(playersProvider)) p.id};
  }

  void _update(CifrasSetup Function(CifrasSetup) f) {
    final s = ref.read(cifrasSetupProvider).copyWith(playerIds: {..._selected});
    ref.read(cifrasSetupProvider.notifier).set(f(s));
  }

  void _toggle(Player p) {
    AppFeedback.selection();
    setState(() {
      if (!_selected.remove(p.id)) _selected.add(p.id);
    });
    _update((s) => s);
  }

  Future<void> _start(
    List<Player> chosen,
    CifrasSetup setup,
    ConsequenceMode modo,
    List<CifraItem> items,
  ) async {
    if (_starting) return;
    setState(() => _starting = true);
    final result = await ref
        .read(cifrasPartidaProvider.notifier)
        .empezar(jugadores: chosen, setup: setup, modo: modo, items: items);
    if (!mounted) return;
    setState(() => _starting = false);
    if (result == CifrasInicio.ok) {
      playSound(AppSound.tap);
      context.push('/game/$kCifrasId/play');
    }
  }

  @override
  Widget build(BuildContext context) {
    final modo = ref.watch(cifrasModoProvider);
    final players = ref.watch(playersProvider);
    final saved = ref.watch(cifrasSetupProvider);
    final deck = ref.watch(cifrasDeckProvider);
    final items = deck.asData?.value.items;

    _selected.retainAll({for (final p in players) p.id});
    final chosen = [
      for (final p in players)
        if (_selected.contains(p.id)) p,
    ];
    final sinCuadra = players.isEmpty;
    final disponibles = CifrasMecanica.disponiblesEn(modo);
    bool jugable(CifrasMecanica m) =>
        sinCuadra ? m != CifrasMecanica.farol : m.admite(chosen.length);
    // La mecánica guardada puede no valer ahora (pocos jugadores, otro modo).
    final mecanica =
        disponibles.contains(saved.mecanica) && jugable(saved.mecanica)
        ? saved.mecanica
        : CifrasMecanica.aOjo;
    final puedeRapido = mecanica != CifrasMecanica.farol;
    final rapido = puedeRapido && (saved.rapido || sinCuadra);
    final setup = saved.copyWith(
      playerIds: {..._selected},
      mecanica: mecanica,
      rapido: rapido,
    );

    final aviso = CifrasTexts.avisoPocosJugadores(
      modo,
      mecanica,
      chosen.length,
    );

    final String etiqueta;
    VoidCallback? onPressed;
    if (!sinCuadra && !mecanica.admite(chosen.length)) {
      etiqueta = CifrasTexts.eligeAlMenos(mecanica.minJugadores);
    } else if (items == null) {
      etiqueta = deck.hasError
          ? CifrasTexts.errorCartas
          : CifrasTexts.barajando;
    } else if (items.isEmpty) {
      etiqueta = CifrasTexts.sinCartas;
    } else {
      etiqueta = CifrasTexts.empezar;
      onPressed = _starting ? null : () => _start(chosen, setup, modo, items);
    }

    final base = Theme.of(context);
    final tema = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: cifrasColor,
        onPrimary: onGameColor(cifrasColor),
      ),
      chipTheme: base.chipTheme.copyWith(
        checkmarkColor: cifrasAccent,
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.selected)
                ? cifrasAccent
                : AppColors.outline,
            width: s.contains(WidgetState.selected) ? 1.5 : 1,
          ),
        ),
      ),
    );

    return Theme(
      data: tema,
      child: Scaffold(
        appBar: AppBar(
          title: const AppTitle(CifrasTexts.titulo),
          actions: const [HowToPlayButton(CifrasTexts.ayudaId)],
        ),
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIcon.target.widget(size: 36),
                      const SizedBox(width: 12),
                      Expanded(child: Text(CifrasTexts.reglaGeneral(modo))),
                    ],
                  ),
                ),
              ),
              const _SectionTitle(CifrasTexts.quienJuega),
              if (sinCuadra)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    CifrasTexts.formaCuadra,
                    style: TextStyle(color: GameColors.mutedText),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in players)
                    FilterChip(
                      avatar: PlayerAvatar(p, size: 24),
                      label: Text(p.name),
                      selected: _selected.contains(p.id),
                      showCheckmark: false,
                      onSelected: (_) => _toggle(p),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              AddPlayerField(
                onAdded: (p) {
                  setState(() => _selected.add(p.id));
                  _update((s) => s);
                },
              ),
              if (!sinCuadra && chosen.length < 2)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    CifrasTexts.hacenFalta(2, chosen.length),
                    style: const TextStyle(color: GameColors.mutedText),
                  ),
                ),
              const _SectionTitle(CifrasTexts.mecanicaTitulo),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in disponibles)
                    ChoiceChip(
                      label: Text(CifrasTexts.mecanicaNombre(m)),
                      selected: mecanica == m,
                      onSelected: jugable(m)
                          ? (_) {
                              AppFeedback.selection();
                              _update((s) => s.copyWith(mecanica: m));
                            }
                          : null,
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  CifrasTexts.mecanicaReglas(mecanica, modo),
                  style: const TextStyle(
                    color: GameColors.mutedText,
                    fontSize: 14,
                  ),
                ),
              ),
              if (aviso != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    aviso,
                    style: const TextStyle(
                      color: GameColors.mutedText,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (!sinCuadra && !jugable(CifrasMecanica.farol))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${CifrasTexts.mecanicaNombre(CifrasMecanica.farol)}: '
                    '${CifrasTexts.necesita(CifrasMecanica.farol.minJugadores)}',
                    style: const TextStyle(
                      color: GameColors.mutedText,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (puedeRapido) ...[
                const _SectionTitle(CifrasTexts.comoSeResponde),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (valor, texto) in [
                      (false, CifrasTexts.enSecreto),
                      (true, CifrasTexts.aVivaVoz),
                    ])
                      ChoiceChip(
                        label: Text(texto),
                        selected: rapido == valor,
                        // Sin cuadra no hay a quién pasar el móvil.
                        onSelected: sinCuadra
                            ? null
                            : (_) {
                                AppFeedback.selection();
                                _update((s) => s.copyWith(rapido: valor));
                              },
                      ),
                  ],
                ),
                if (sinCuadra)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      CifrasTexts.sinCuadra,
                      style: TextStyle(
                        color: GameColors.mutedText,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
              const _SectionTitle(CifrasTexts.rondasTitulo),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in kCifrasRondasOpciones)
                    ChoiceChip(
                      label: Text(CifrasTexts.rondasLabel(n)),
                      selected: saved.rondas == n,
                      onSelected: (_) {
                        AppFeedback.selection();
                        _update((s) => s.copyWith(rondas: n));
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: onPressed,
            child: Text(etiqueta, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: GameColors.mutedText,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        fontSize: 12,
      ),
    ),
  );
}
