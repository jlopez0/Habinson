import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/mesa/client_core.dart';
import '../core/mesa/host_session.dart';
import '../core/mesa/local_transport.dart' show TableTransport;
import '../core/mesa/memory_transport.dart';
import '../core/mesa/mesa_controller.dart';
import '../core/mesa/mesa_state.dart';
import '../core/mesa/mesa_texts.dart';
import '../core/mesa/table_game.dart';
import '../core/mesa/ui/mesa_widgets.dart';
import '../games/game_module.dart';
import '../games/registry.dart';
import 'theme.dart';

/// Ruta `/mesa/juego/:id`: la partida de la Mesa vista desde este asiento. Busca el
/// juego en el registro (`tableGame`), monta el transporte de anfitrión o de
/// invitado y deja a `GameModule.buildSeat` la pantalla. Sin juego, sin pantalla de
/// asiento o sin partida en marcha, no se queda colgada: vuelve a la sala o al menú.
class MesaGameScreen extends ConsumerStatefulWidget {
  const MesaGameScreen({required this.gameId, super.key});

  final String gameId;

  @override
  ConsumerState<MesaGameScreen> createState() => _MesaGameScreenState();
}

class _MesaGameScreenState extends ConsumerState<MesaGameScreen> {
  TableTransport<dynamic, dynamic>? _transport;

  GameModule? get _modulo {
    for (final m in gameModules) {
      if (m.id == widget.gameId && m.tableGame != null) return m;
    }
    return null;
  }

  /// El transporte de este asiento, creado una vez por partida.
  TableTransport<dynamic, dynamic>? _transporte(TableGame<dynamic, dynamic, dynamic> juego) {
    final cached = _transport;
    if (cached != null) return cached;
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final HostSession? sesion = ctrl.sesion;
    final ClientCore? cliente = ctrl.cliente;
    if (sesion != null) {
      return _transport = HostTransport<dynamic, dynamic, dynamic>(sesion.core, juego);
    }
    if (cliente != null) {
      return _transport = ClientTransport<dynamic, dynamic>(cliente, juego);
    }
    return null;
  }

  Future<void> _salir(MesaState estado) async {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final anfitrion = estado is MesaEnPartida && estado.rol == MesaRol.anfitrion;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(anfitrion ? MesaTexts.cerrarTitulo : MesaTexts.salirTitulo),
        content: Text(anfitrion ? MesaTexts.cerrarCuerpo : MesaTexts.salirCuerpo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(MesaTexts.seguir),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(anfitrion ? MesaTexts.cerrarMesa : MesaTexts.salir),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (anfitrion) {
      await ctrl.cerrarMesa();
    } else {
      await ctrl.salir();
    }
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MesaState>(mesaControllerProvider, (_, s) {
      // La partida acabó (vuelta a la sala) o no hay mesa: no hay asiento que enseñar.
      if (s is MesaSala) context.go(MesaRutas.sala);
      if (s is MesaSinMesa) context.go('/');
    });
    final estado = ref.watch(mesaControllerProvider);
    final modulo = _modulo;
    final juego = modulo?.tableGame;
    final transporte = juego == null ? null : _transporte(juego);
    final asiento = transporte == null ? null : modulo!.buildSeat(context, transporte);
    if (asiento != null) return asiento;

    // Marcador: el juego aún no tiene pantalla de asiento (B7 y B8).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _salir(estado);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(modulo?.title ?? MesaTexts.salaTitulo)),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // TODO-CONTENIDO: texto definitivo; hoy solo se ve si un juego declara
                  // `tableGame` sin `buildSeat`.
                  const Text(
                    'Este juego aún no está listo para la Mesa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _salir(estado),
                    child: const Text(MesaTexts.salirDeLaMesa),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
