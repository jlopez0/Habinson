import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../settings/settings_controller.dart';
import 'adult_dialog.dart';
import 'consequence_texts.dart';
import 'consequences.dart';
import 'sorbos_flag.dart';

/// Elige el modo. Tragos exige confirmar la edad una sola vez con el diálogo +18 único;
/// "Seguir sin +18" deja Puntos. Lo comparten Ajustes y la home.
Future<void> selectConsequenceMode(
  BuildContext context,
  WidgetRef ref,
  ConsequenceMode mode,
) async {
  final controller = ref.read(settingsProvider.notifier);
  // Compilación sin Tragos: ni diálogo +18 ni cambio de modo.
  if (mode == ConsequenceMode.tragos && !ref.read(sorbosEnabledProvider)) {
    return;
  }
  if (mode == ConsequenceMode.tragos) {
    final wasAdult = ref.read(settingsProvider).adultConfirmed;
    // Si el diálogo confirma, ya activa Tragos y muestra la moderación.
    if (!wasAdult) {
      await ensureAdult(context, ref);
      return;
    }
    controller.setConsequenceMode(mode);
    if (context.mounted) showTragosModerationNotice(context);
    return;
  }
  controller.setConsequenceMode(mode);
}

/// Selector Tragos / Puntos con su descripción.
///
/// [alwaysOfferSorbos] true (Ajustes): Tragos siempre sale y pide el +18 al elegirlo.
/// false (home): Tragos solo sale si ya se confirmó la edad (`adultConfirmed`).
/// [compact] quita el título y reduce el aire (home).
class ConsequenceModeSelector extends ConsumerWidget {
  const ConsequenceModeSelector({
    super.key,
    this.alwaysOfferSorbos = true,
    this.compact = false,
  });

  final bool alwaysOfferSorbos;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final showSorbos =
        ref.watch(sorbosEnabledProvider) &&
        (alwaysOfferSorbos || settings.adultConfirmed);
    var selected = settings.consequenceMode;
    if (selected == ConsequenceMode.tragos && !showSorbos) {
      selected = ConsequenceMode.puntos;
    }
    final modes = [
      if (showSorbos) ConsequenceMode.tragos,
      ConsequenceMode.puntos,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact) ...[
          const Text(
            'Qué hay en juego',
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontWeight: FontWeight.w700,
              fontSize: 20,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ConsequenceMode>(
            showSelectedIcon: false,
            segments: [
              for (final m in modes)
                ButtonSegment(
                  value: m,
                  label: Text(
                    consequenceModeLabel(m),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            selected: {selected},
            onSelectionChanged: (s) =>
                selectConsequenceMode(context, ref, s.first),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          consequenceModeDescription(selected),
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: compact ? 13 : 14,
          ),
        ),
      ],
    );
  }
}
