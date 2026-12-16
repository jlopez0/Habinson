import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_icons.dart';
import '../../app/theme.dart';
import '../../core/content/prompts.dart';
import '../../core/settings/app_feedback.dart';
import '../../core/consequences/adult_dialog.dart';
import 'game_colors.dart';

/// Pide confirmar +18 antes de activar [PromptLevel.atrevido] con el diálogo único
/// (D35). Confirmar activa también Tragos; "Seguir sin +18" deja Puntos y el nivel apagado.
/// Devuelve `true` si el nivel se puede activar.
Future<bool> ensureLevelAllowed(
  BuildContext context,
  WidgetRef ref,
  PromptLevel level,
) async {
  if (level != PromptLevel.atrevido) return true;
  return ensureAdult(context, ref);
}

/// Icono dibujado del nivel + su nombre. Es la etiqueta de los chips de nivel y
/// del distintivo de la carta. El icono es decorativo: el texto da el sentido.
class LevelLabel extends StatelessWidget {
  const LevelLabel(this.level, {super.key, this.iconSize = 20, this.style});

  final PromptLevel level;
  final double iconSize;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: LevelIcon(level.id, size: iconSize)),
        const SizedBox(width: 6),
        Flexible(child: Text(level.label, style: style)),
      ],
    );
  }
}

/// Selector de niveles común a los mazos y al Infiltrado: chips con check, selección múltiple.
/// Los niveles se combinan; quien lo usa decide qué hacer si no queda ninguno.
class LevelChips extends StatelessWidget {
  const LevelChips({
    super.key,
    required this.levels,
    required this.color,
    required this.onToggle,
  });

  final Set<PromptLevel> levels;
  final Color color;
  final ValueChanged<PromptLevel> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final level in PromptLevel.values)
              FilterChip(
                key: ValueKey('level-${level.name}'),
                label: LevelLabel(level),
                selected: levels.contains(level),
                showCheckmark: true,
                checkmarkColor: AppColors.text,
                selectedColor: color.withValues(alpha: 0.3),
                side: BorderSide(
                  color: levels.contains(level) ? gameAccent(color) : AppColors.outline,
                ),
                onSelected: (_) {
                  AppFeedback.selection();
                  onToggle(level);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Mezclad los niveles a gusto.',
          style: TextStyle(color: GameColors.mutedText, fontSize: 13),
        ),
      ],
    );
  }
}
