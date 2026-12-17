import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../de_quien_es_store.dart';

const deQuienEsColor = AppColors.gameGranate;
const deQuienEsAccent = AppColors.gameGranateClaro;

/// Ruta de entrada del juego.
const kDeQuienEsPath = '/game/$kDeQuienEsId';

/// Envuelve una pantalla de partida: atrás (también el predictivo) pide confirmación y, si se
/// acepta, borra la partida (con sus secretos en memoria) y vuelve al menú.
class DqeLeaveGuard extends ConsumerWidget {
  const DqeLeaveGuard({super.key, required this.child});

  final Widget child;

  Future<void> _exit(BuildContext context, WidgetRef ref) async {
    if (await confirmLeaveInfiltrado(context) && context.mounted) {
      ref.read(dqeGameProvider.notifier).reset();
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _exit(context, ref);
    },
    child: child,
  );
}

/// Estado vacío cuando no hay partida (p. ej. tras reabrir la app).
class DqeNoGame extends StatelessWidget {
  const DqeNoGame({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppTitle('¿De quién es?')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameIcon(kDeQuienEsId, size: 56, semanticLabel: '¿De quién es?'),
              const SizedBox(height: 12),
              const Text(
                'Aquí no hay ningún secreto guardado.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go(kDeQuienEsPath),
                child: const Text('Preparar partida'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Casilla de una persona para señalarla: papel con borde burdeos y marca al elegirla.
class DqeTargetTile extends StatelessWidget {
  const DqeTargetTile({
    super.key,
    required this.player,
    required this.selected,
    required this.onTap,
  });

  final Player player;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Señalar a ${player.name}',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: AppColors.paper,
          border: Border.all(
            color: selected ? AppColors.burgundy : AppColors.brass,
            width: selected ? 3 : 1.5,
          ),
        ),
        child: Row(
          children: [
            PlayerAvatar(player, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                player.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: infiltradoInk,
                ),
              ),
            ),
            if (selected)
              AppIcon.check.widget(size: 28, color: AppColors.burgundy),
          ],
        ),
      ),
    ),
  );
}
