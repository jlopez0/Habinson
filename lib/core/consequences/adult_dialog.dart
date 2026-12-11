import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/settings_controller.dart';
import 'consequence_texts.dart';
import 'consequences.dart';
import 'sorbos_flag.dart';

/// Aviso breve al activar Tragos (sin bloquear).
void showTragosModerationNotice(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(const SnackBar(content: Text(moderationOnActivate)));
}

/// Único diálogo +18 (D35): lo usan el selector de modo y el nivel Atrevido.
///
/// Si la edad ya está confirmada devuelve `true` sin preguntar. "Tengo 18 o más" la
/// confirma y activa Tragos (por defecto, si la compilación lo permite). "Seguir sin +18"
/// deja Puntos y devuelve `false`.
Future<bool> ensureAdult(BuildContext context, WidgetRef ref) async {
  if (ref.read(settingsProvider).adultConfirmed) return true;
  final alcohol = ref.read(sorbosEnabledProvider);
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text(adultDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(alcohol ? adultDialogBody : adultDialogBodyNoAlcohol),
          const SizedBox(height: 8),
          Text(alcohol ? adultDialogFallback : adultDialogFallbackNoAlcohol),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(adultDialogDecline),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(adultDialogConfirm),
        ),
      ],
    ),
  );
  final controller = ref.read(settingsProvider.notifier);
  if (ok != true) {
    controller.setConsequenceMode(ConsequenceMode.puntos);
    return false;
  }
  controller.confirmAdult();
  if (ref.read(sorbosEnabledProvider)) {
    controller.setConsequenceMode(ConsequenceMode.tragos);
    if (context.mounted) showTragosModerationNotice(context);
  }
  return true;
}
