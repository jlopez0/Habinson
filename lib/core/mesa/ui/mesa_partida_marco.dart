// Marco de la pantalla de asiento de cualquier juego de la Mesa (B7.2): barra con
// la salida, confirmacion al salir (tambien con atras predictivo), aviso de
// reconexion y el mensaje de "la mesa se ha cerrado" si el invitado se queda sin
// mesa. `MesaGameScreen` solo dibuja este marco para su pantalla de relleno; un
// juego con `buildSeat` lo pone alrededor de su contenido.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../mesa_controller.dart';
import '../mesa_state.dart';
import '../mesa_texts.dart';
import 'mesa_widgets.dart';

class MesaPartidaMarco extends ConsumerWidget {
  const MesaPartidaMarco({super.key, required this.titulo, required this.child});

  /// Titulo de la barra (p. ej. "Ronda 3").
  final String titulo;

  /// El contenido del asiento. Se dibuja bajo la barra y dentro de `SafeArea`.
  final Widget child;

  Future<void> _salir(
    BuildContext context,
    WidgetRef ref,
    MesaState estado,
  ) async {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    if (estado is! MesaEnPartida && estado is! MesaSala) {
      // Cerrada, error o cargando: no hay nada que confirmar.
      ctrl.reiniciar();
      context.go('/');
      return;
    }
    final anfitrion = switch (estado) {
      MesaEnPartida(:final rol) || MesaSala(:final rol) =>
        rol == MesaRol.anfitrion,
      _ => false,
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(anfitrion ? MesaTexts.cerrarTitulo : MesaTexts.salirTitulo),
        content: Text(
          anfitrion ? MesaTexts.cerrarCuerpo : MesaTexts.salirCuerpo,
        ),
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
    if (ok != true || !context.mounted) return;
    if (anfitrion) {
      await ctrl.cerrarMesa();
    } else {
      await ctrl.salir();
    }
    if (context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(mesaControllerProvider);
    final reconectando = estado is MesaEnPartida && estado.reconectando;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _salir(context, ref, estado);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: MesaTexts.salirDeLaMesa,
            icon: AppIcon.close.widget(),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: AppTitle(titulo),
        ),
        body: SafeArea(
          child: switch (estado) {
            MesaCerrada(:final cierre) => _Cerrada(cierre: cierre),
            MesaCreando() => const MesaEspera(MesaTexts.buscandoMesa),
            _ => Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (reconectando)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: MesaPunto(
                        icono: AppIcon.info,
                        texto: MesaTexts.conexionPerdida,
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// El invitado se ha quedado sin mesa durante la partida.
class _Cerrada extends ConsumerWidget {
  const _Cerrada({required this.cierre});

  final MesaCierre cierre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final (titulo, cuerpo) = switch (cierre) {
      MesaCierre.quitado => (
        MesaTexts.teHanQuitadoTitulo,
        MesaTexts.teHanQuitadoCuerpo,
      ),
      MesaCierre.mesaCerrada => (
        MesaTexts.mesaCerradaTitulo,
        MesaTexts.mesaCerradaCuerpo,
      ),
      MesaCierre.conexionPerdida => (
        MesaTexts.conexionPerdida,
        MesaTexts.noSeEncuentraCuerpo,
      ),
    };
    final puedeReintentar = cierre == MesaCierre.conexionPerdida;
    void volver() {
      ctrl.reiniciar();
      context.go('/');
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MesaMensaje(
          icono: AppIcon.cancel,
          titulo: titulo,
          cuerpo: cuerpo,
          etiquetaPrincipal: puedeReintentar
              ? MesaTexts.reintentar
              : MesaTexts.volver,
          onPrincipal: puedeReintentar ? ctrl.reconectar : volver,
          etiquetaSecundaria: puedeReintentar ? MesaTexts.volver : null,
          onSecundaria: puedeReintentar ? volver : null,
        ),
      ],
    );
  }
}
