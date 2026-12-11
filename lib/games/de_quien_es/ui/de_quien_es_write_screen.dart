import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart' show TicketCard;
import '../../../core/audio/app_sound.dart';
import '../../../core/players/player.dart';
import '../../../core/players/players_controller.dart';
import '../../../core/settings/app_feedback.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../de_quien_es_store.dart';
import '../domain/de_quien_es_engine.dart';
import 'de_quien_es_widgets.dart';

/// Cada jugador recibe el móvil y escribe su secreto. La app guarda quién lo escribió,
/// pero no lo enseña hasta el veredicto de un acierto. Al guardar, la pantalla se oculta
/// (vuelve a la portada "pasa el móvil") antes de que lo vea el siguiente.
class DeQuienEsWriteScreen extends ConsumerStatefulWidget {
  const DeQuienEsWriteScreen({super.key});

  @override
  ConsumerState<DeQuienEsWriteScreen> createState() => _DeQuienEsWriteScreenState();
}

class _DeQuienEsWriteScreenState extends ConsumerState<DeQuienEsWriteScreen> {
  final _text = TextEditingController();
  bool _shown = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final clean = _text.text.trim();
    if (clean.isEmpty) return;
    AppFeedback.medium();
    playSound(AppSound.card);
    FocusManager.instance.primaryFocus?.unfocus();
    final controller = ref.read(dqeGameProvider.notifier);
    controller.submit(clean);
    _text.clear();
    final phase = ref.read(dqeGameProvider)!.game.phase;
    if (phase == DqePhase.reading) {
      context.pushReplacement('$kDeQuienEsPath/read');
      return;
    }
    setState(() => _shown = false);
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(dqeGameProvider);
    if (run == null) return const DqeNoGame();
    // Tras el último secreto se pasa a leer: mientras sale la pantalla, nada que enseñar.
    if (run.game.phase != DqePhase.writing) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final game = run.game;
    final byId = {for (final p in ref.watch(playersProvider)) p.id: p};
    final id = game.currentWriter;
    final player = byId[id] ?? Player(id: id, name: '?', colorIndex: 0);
    final n = game.writtenCount + 1;

    return DqeLeaveGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              children: [
                InfiltradoTopBar(title: 'Secretos', trailing: '$n/${game.players.length}'),
                Expanded(
                  child: _shown
                      ? _WriteView(
                          player: player,
                          topic: game.topic,
                          controller: _text,
                          last: n == game.players.length,
                          onChanged: () => setState(() {}),
                          onSave: _save,
                        )
                      : PassPhoneCover(
                          key: ValueKey('cover-$id'),
                          player: player,
                          heading: 'Pasa el móvil a',
                          progress: 'Jugador $n de ${game.players.length}',
                          buttonLabel: 'Soy ${player.name}, escribir mi secreto',
                          onContinue: () {
                            AppFeedback.medium();
                            playSound(AppSound.card);
                            setState(() => _shown = true);
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WriteView extends StatelessWidget {
  const _WriteView({
    required this.player,
    required this.topic,
    required this.controller,
    required this.last,
    required this.onChanged,
    required this.onSave,
  });

  final Player player;
  final String? topic;
  final TextEditingController controller;
  final bool last;
  final VoidCallback onChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final empty = controller.text.trim().isEmpty;
    return InfiltradoBody(
      footer: FilledButton(
        onPressed: empty ? null : onSave,
        child: Text(
          last ? 'Guardar y empezar a leer' : 'Guardar y ocultar',
          textAlign: TextAlign.center,
        ),
      ),
      children: [
        Text(
          '${player.name}, solo para ti',
          textAlign: TextAlign.center,
          style: const TextStyle(color: GameColors.mutedText, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        TicketCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'TEMA',
                style: TextStyle(
                  color: infiltradoInkMuted,
                  letterSpacing: 1.2,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              SlabText(topic ?? 'Tema libre', size: 20, color: infiltradoInk),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          maxLength: DeQuienEsGame.maxSecretLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          maxLines: 4,
          minLines: 3,
          autofocus: true,
          // Es un secreto: el teclado no lo corrige, no sugiere ni aprende de él.
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.newline,
          onChanged: (_) => onChanged(),
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: const InputDecoration(
            labelText: 'Tu secreto',
            hintText: 'Escríbelo sin que nadie mire',
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Nadie lo verá hasta que toque leerlo, y sin tu nombre.',
          textAlign: TextAlign.center,
          style: TextStyle(color: GameColors.mutedText),
        ),
      ],
    );
  }
}
