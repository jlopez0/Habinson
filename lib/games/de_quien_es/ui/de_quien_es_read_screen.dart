import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart' show TicketCard;
import '../../../core/audio/app_sound.dart';
import '../../../core/consequences/consequence_banner.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/consequences/retos_filter.dart';
import '../../../core/players/player.dart';
import '../../../core/players/players_controller.dart';
import '../../../core/settings/app_feedback.dart';
import '../../../core/settings/settings_controller.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../../../core/content/prompts.dart';
import '../de_quien_es_store.dart';
import '../de_quien_es_texts.dart';
import '../domain/de_quien_es_engine.dart';
import 'de_quien_es_widgets.dart';

/// Lee un secreto, el grupo señala a la vez fuera del móvil, alguien toca al más señalado
/// (o "Sin mayoría") y la app arbitra. Solo un acierto revela al autor.
class DeQuienEsReadScreen extends ConsumerStatefulWidget {
  const DeQuienEsReadScreen({super.key});

  @override
  ConsumerState<DeQuienEsReadScreen> createState() => _DeQuienEsReadScreenState();
}

class _DeQuienEsReadScreenState extends ConsumerState<DeQuienEsReadScreen> {
  String? _selected;

  void _vote(String? target) {
    AppFeedback.medium();
    playSound(AppSound.card);
    ref.read(dqeGameProvider.notifier).vote(target);
    setState(() => _selected = null);
  }

  void _next() {
    AppFeedback.light();
    playSound(AppSound.tap);
    ref.read(dqeGameProvider.notifier).next();
    if (ref.read(dqeGameProvider)!.game.phase == DqePhase.finished) {
      context.pushReplacement('$kDeQuienEsPath/result');
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(dqeGameProvider);
    if (run == null) return const DqeNoGame();
    final game = run.game;
    if (game.phase == DqePhase.writing) return const DqeNoGame();
    // Al terminar se pasa al marcador: mientras sale la pantalla, nada que enseñar.
    if (game.phase == DqePhase.finished) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final byId = {for (final p in ref.watch(playersProvider)) p.id: p};
    Player playerOf(String id) => byId[id] ?? Player(id: id, name: '?', colorIndex: 0);
    final mode = ref.watch(settingsProvider.select((s) => s.consequenceMode));

    final Widget body;
    if (game.phase == DqePhase.reading) {
      body = _Reading(
        game: game,
        mode: mode,
        playerOf: playerOf,
        selected: _selected,
        onSelect: (id) {
          AppFeedback.selection();
          setState(() => _selected = id);
        },
        onConfirm: () => _vote(_selected),
        onNoMajority: () => _vote(null),
      );
    } else {
      body = _Verdict(
        game: game,
        mode: mode,
        playerOf: playerOf,
        onNext: _next,
      );
    }

    return DqeLeaveGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              children: [
                InfiltradoTopBar(title: 'Secreto ${game.readNumber}'),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El secreto en un boleto, con el tema encima y el recordatorio de la norma debajo.
class _SecretTicket extends StatelessWidget {
  const _SecretTicket({required this.game, required this.stub});

  final DeQuienEsGame game;
  final String? stub;

  @override
  Widget build(BuildContext context) => TicketCard(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
    stub: stub == null
        ? null
        : Text(
            stub!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: infiltradoInk,
              fontWeight: FontWeight.w600,
            ),
          ),
    child: Column(
      children: [
        if (game.topic != null) ...[
          Text(
            game.topic!.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: infiltradoInkMuted,
              letterSpacing: 1.1,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          game.currentSecret,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: infiltradoInk,
            fontSize: 22,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _Reading extends StatelessWidget {
  const _Reading({
    required this.game,
    required this.mode,
    required this.playerOf,
    required this.selected,
    required this.onSelect,
    required this.onConfirm,
    required this.onNoMajority,
  });

  final DeQuienEsGame game;
  final ConsequenceMode mode;
  final Player Function(String) playerOf;
  final String? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onConfirm;
  final VoidCallback onNoMajority;

  @override
  Widget build(BuildContext context) {
    final sel = selected;
    return InfiltradoBody(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: sel == null ? null : onConfirm,
            child: Text(
              sel == null ? 'Elige a quién señaláis' : 'Señalar a ${playerOf(sel).name}',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onNoMajority, child: const Text('Sin mayoría')),
        ],
      ),
      children: [
        _SecretTicket(game: game, stub: DqeTexts.laughReminder(mode)),
        const SizedBox(height: 16),
        const Text(
          '¿De quién es? A la de tres, todos señalan. Después, tocad al más señalado.',
          textAlign: TextAlign.center,
          style: TextStyle(color: GameColors.mutedText, fontSize: 16),
        ),
        const SizedBox(height: 12),
        for (final id in game.candidates)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DqeTargetTile(
              player: playerOf(id),
              selected: selected == id,
              onTap: () => onSelect(id),
            ),
          ),
      ],
    );
  }
}

class _Verdict extends ConsumerWidget {
  const _Verdict({
    required this.game,
    required this.mode,
    required this.playerOf,
    required this.onNext,
  });

  final DeQuienEsGame game;
  final ConsequenceMode mode;
  final Player Function(String) playerOf;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = game.verdict;
    final last = game.readNumber == game.players.length;
    final adult = ref.watch(settingsProvider.select((s) => s.adultConfirmed));
    final retoPools = RetoPools.fromPrompts(
      ref.watch(promptsProvider('assets/content/es/retos.json')).asData?.value,
      adultConfirmed: adult,
    );

    final String stamp;
    final String headline;
    final Widget consequence;
    switch (v.kind) {
      case DqeVerdictKind.hit:
        final author = playerOf(v.revealedAuthorId!).name;
        stamp = 'ACIERTO';
        headline = 'Sí, era $author';
        consequence = ConsequenceBanner(
          losses: {author: DeQuienEsGame.hitPenalty},
          mode: mode,
          retoPools: retoPools,
          inCup: false,
        );
      case DqeVerdictKind.miss:
        final name = playerOf(v.guessedId!).name;
        stamp = 'FALLO';
        headline = 'No era $name';
        consequence = _Norm(DqeTexts.missNorm(mode, name));
      case DqeVerdictKind.noMajority:
        stamp = 'FALLO';
        headline = 'Nadie tenía mayoría';
        consequence = const _Norm(DqeTexts.noMajorityNorm);
    }

    return InfiltradoBody(
      footer: FilledButton(
        onPressed: onNext,
        child: Text(last ? 'Ver marcador' : 'Siguiente secreto'),
      ),
      children: [
        InfiltradoStamp(stamp),
        const SizedBox(height: 16),
        SlabText(headline, size: 28),
        const SizedBox(height: 16),
        _SecretTicket(game: game, stub: null),
        const SizedBox(height: 16),
        consequence,
      ],
    );
  }
}

class _Norm extends StatelessWidget {
  const _Norm(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
