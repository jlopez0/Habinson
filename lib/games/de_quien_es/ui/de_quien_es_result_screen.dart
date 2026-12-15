import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/mascot.dart';
import '../../../app/theme.dart';
import '../../../core/consequences/consequence_texts.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/consequences/cup_flag.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/players/players_controller.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/settings/settings_controller.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../de_quien_es_store.dart';
import '../de_quien_es_texts.dart';
import '../domain/de_quien_es_engine.dart';
import 'de_quien_es_widgets.dart';

/// Marcador de la partida: los puntos de cada uno, con los puntos secretos ya a la vista.
/// Los secretos ya se han borrado de memoria al llegar aquí.
class DeQuienEsResultScreen extends ConsumerWidget {
  const DeQuienEsResultScreen({super.key});

  /// Texto del marcador de una persona: "+2", "−1" o "0" ("puntos" solo en modo Puntos).
  static String scoreText(int score, ConsequenceMode mode) {
    final sign = score > 0 ? '+' : (score < 0 ? '−' : '');
    final n = '$sign${score.abs()}';
    if (mode != ConsequenceMode.puntos) return n;
    return score.abs() == 1 ? '$n punto' : '$n puntos';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(dqeGameProvider);
    if (run == null || run.game.phase != DqePhase.finished) {
      return const DqeNoGame();
    }
    final game = run.game;
    final mode = ref.watch(settingsProvider.select((s) => s.consequenceMode));
    final byId = {for (final p in ref.watch(playersProvider)) p.id: p};
    Player playerOf(String id) => byId[id] ?? Player(id: id, name: '?', colorIndex: 0);

    final scores = game.finalScores;
    // Orden estable: más puntos primero y, a igualdad, el de la partida.
    final ranked = [...game.players]
      ..sort((a, b) {
        final c = scores[b]!.compareTo(scores[a]!);
        return c != 0 ? c : game.players.indexOf(a).compareTo(game.players.indexOf(b));
      });

    final cupOn = ref.watch(cupEnabledProvider);
    final inCup = cupOn && ref.watch(sessionProvider.select((s) => s.hasRound(run.roundId)));

    return Scaffold(
      appBar: AppBar(title: const AppTitle('Marcador')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 8, bottom: 20),
                  children: [
                    const Center(child: Jockey(pose: JockeyPose.celebra, size: 88)),
                    const SizedBox(height: 12),
                    const SlabText('Se acabaron los secretos', size: 24),
                    const SizedBox(height: 6),
                    const Text(
                      'Quien suma, engañó al grupo. Quien resta, fue pillado.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GameColors.mutedText, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    for (final id in ranked)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              PlayerAvatar(playerOf(id), size: 36),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  playerOf(id).name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                scoreText(scores[id]!, mode),
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (DqeTexts.scoreLegend(mode) case final legend?) ...[
                      const SizedBox(height: 4),
                      Text(
                        legend,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GameColors.mutedText, fontSize: 13),
                      ),
                    ],
                    if (inCup) ...[
                      const SizedBox(height: 8),
                      Text(
                        cupNoteText(mode),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GameColors.mutedText, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(kDeQuienEsPath);
                  }
                },
                child: const Text('Otra partida'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (cupOn) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.push('/copa'),
                        child: const Text('Ver Copa'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Menú'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
