import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../../core/audio/app_sound.dart';
import '../../../core/content/prompts.dart';
import '../../../core/help/how_to_play.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/players/players_controller.dart';
import '../../../core/settings/app_feedback.dart';
import '../../../core/settings/settings_controller.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../../prompt_deck/level_chips.dart';
import '../de_quien_es_store.dart';
import '../de_quien_es_texts.dart';
import '../domain/de_quien_es_engine.dart';
import 'de_quien_es_widgets.dart';

/// Preparación: reglas, quién juega y tema (sorteado, otro o libre).
class DeQuienEsSetupScreen extends ConsumerStatefulWidget {
  const DeQuienEsSetupScreen({super.key});

  @override
  ConsumerState<DeQuienEsSetupScreen> createState() => _DeQuienEsSetupScreenState();
}

class _DeQuienEsSetupScreenState extends ConsumerState<DeQuienEsSetupScreen> {
  late Set<String> _selected;
  DqeTopic? _topic;
  bool _free = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(dqeSetupProvider).playerIds;
    _selected = saved != null
        ? {...saved}
        : {for (final p in ref.read(playersProvider)) p.id};
    // Sortea el primer tema en cuanto el mazo está cargado.
    ref.listenManual(dqeTopicsProvider, (_, next) {
      final topics = next.asData?.value;
      if (topics != null && _topic == null) _redraw(topics);
    }, fireImmediately: true);
    _ready = true;
  }

  DqeSetup get _setup => ref.read(dqeSetupProvider);

  /// Niveles con los que se sortea. Solo se ofrecen si el mazo tiene más de uno; si no, Suave.
  Set<PromptLevel> _levels(List<DqeTopic> topics) =>
      _levelsOf(topics).length > 1 ? _setup.levels : const {PromptLevel.suave};

  Set<PromptLevel> _levelsOf(List<DqeTopic> topics) => {
    for (final t in topics) t.level,
  };

  void _redraw(List<DqeTopic> topics, {bool other = false}) {
    final t = drawTopic(
      topics,
      levels: _levels(topics),
      used: ref.read(dqeUsedProvider),
      exceptId: other ? _topic?.id : null,
      random: ref.read(dqeRandomProvider),
    );
    if (t == null && other) return; // no hay otro: se queda el actual
    _topic = t;
    if (_ready && mounted) setState(() {});
  }

  void _update(DqeSetup Function(DqeSetup) f) {
    ref.read(dqeSetupProvider.notifier).set(f(_setup.copyWith(playerIds: {..._selected})));
  }

  void _toggle(Player p) {
    AppFeedback.selection();
    setState(() {
      if (!_selected.remove(p.id)) _selected.add(p.id);
    });
    _update((s) => s);
  }

  Future<void> _toggleLevel(PromptLevel level, List<DqeTopic> topics) async {
    final levels = {..._setup.levels};
    if (!levels.contains(level)) {
      final ok = await ensureLevelAllowed(context, ref, level);
      if (!ok || !mounted) return;
      levels.add(level);
    } else {
      levels.remove(level);
    }
    if (levels.isEmpty) return; // siempre queda un nivel activo
    _update((s) => s.copyWith(levels: levels));
    _redraw(topics);
  }

  void _start(List<Player> chosen) {
    _update((s) => s);
    final topic = _free ? null : _topic;
    final result = ref
        .read(dqeGameProvider.notifier)
        .start(players: chosen, topic: topic?.text, topicId: topic?.id);
    if (result == DqeStart.ok) {
      playSound(AppSound.tap);
      context.push('$kDeQuienEsPath/write');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(settingsProvider.select((s) => s.consequenceMode));
    final players = ref.watch(playersProvider);
    final setup = ref.watch(dqeSetupProvider);
    final topicsAsync = ref.watch(dqeTopicsProvider);
    final topics = topicsAsync.asData?.value;

    final ids = {for (final p in players) p.id};
    _selected.retainAll(ids);
    final chosen = [
      for (final p in players)
        if (_selected.contains(p.id)) p,
    ];
    final enough = chosen.length >= DeQuienEsGame.minPlayers;
    final tooMany = chosen.length > DeQuienEsGame.maxPlayers;

    final showLevels = topics != null && _levelsOf(topics).length > 1;
    final canOther =
        topics != null &&
        !_free &&
        drawTopic(
              topics,
              levels: _levels(topics),
              exceptId: _topic?.id,
            ) !=
            null;

    String buttonLabel;
    VoidCallback? onPressed;
    if (!enough) {
      buttonLabel = 'Elige al menos ${DeQuienEsGame.minPlayers} jugadores';
    } else if (tooMany) {
      buttonLabel = 'Como mucho ${DeQuienEsGame.maxPlayers} jugadores';
    } else if (topics == null) {
      buttonLabel = topicsAsync.hasError
          ? 'No se pudieron cargar los temas'
          : 'Barajando temas…';
    } else if (!_free && _topic == null) {
      buttonLabel = 'No hay temas con estos niveles';
    } else {
      buttonLabel = 'Empezar a escribir';
      onPressed = () => _start(chosen);
    }

    return Scaffold(
      appBar: AppBar(
        title: const AppTitle('¿De quién es?'),
        actions: const [HowToPlayButton(kDeQuienEsId)],
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _RulesCard(rules: DqeTexts.rules(mode)),
            const _SectionTitle('Tema'),
            _TopicCard(
              text: _free ? null : _topic?.text,
              free: _free,
              loading: topics == null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: canOther
                        ? () {
                            AppFeedback.selection();
                            _redraw(topics, other: true);
                          }
                        : null,
                    icon: AppIcon.shuffle.widget(size: 20),
                    label: const Text('Otro tema'),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tema libre'),
              subtitle: const Text('Sin tema: cada uno escribe lo que quiera'),
              value: _free,
              onChanged: (v) {
                AppFeedback.selection();
                setState(() => _free = v);
              },
            ),
            const _SectionTitle('¿Quién juega?'),
            if (players.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Forma la cuadra para empezar.',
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
            if (!enough || tooMany)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  tooMany
                      ? 'Se juega como mucho con ${DeQuienEsGame.maxPlayers} '
                            '(ahora: ${chosen.length}).'
                      : 'Hacen falta al menos ${DeQuienEsGame.minPlayers} jugadores '
                            '(ahora: ${chosen.length}).',
                  style: const TextStyle(color: GameColors.mutedText),
                ),
              ),
            if (showLevels) ...[
              const _SectionTitle('Nivel de los temas'),
              LevelChips(
                levels: setup.levels,
                color: deQuienEsAccent,
                onToggle: (l) => _toggleLevel(l, topics),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: onPressed,
          child: Text(buttonLabel, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Las reglas, siempre a la vista (también la norma de reírse y que se apunta cada uno).
class _RulesCard extends StatelessWidget {
  const _RulesCard({required this.rules});

  final List<String> rules;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GameIcon(kDeQuienEsId, size: 32),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Reglas',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Viñetas dibujadas, no "1.": ese número es el de la hoja de ayuda.
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 7, right: 10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.brass,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(width: 6, height: 6),
                    ),
                  ),
                  Expanded(child: Text(r)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// Papeleta con el tema sorteado.
class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.text, required this.free, required this.loading});

  final String? text;
  final bool free;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final String shown;
    if (free) {
      shown = 'Tema libre';
    } else if (loading) {
      shown = '…';
    } else {
      shown = text ?? 'Sin tema posible';
    }
    return Semantics(
      label: 'Tema: $shown',
      excludeSemantics: true,
      child: TicketCard(
        padding: const EdgeInsets.all(20),
        child: Center(child: SlabText(shown, size: 22, color: infiltradoInk)),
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
