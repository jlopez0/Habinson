import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/mascot.dart';
import '../../../app/theme.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/settings/app_feedback.dart';
import '../../infiltrado/ui/infiltrado_widgets.dart';
import '../../prompt_deck/game_colors.dart';
import '../cifras_logic.dart';
import '../cifras_store.dart';
import '../cifras_texts.dart';
import '../domain/cifras_table.dart';
import 'cifras_widgets.dart';

/// Final de la partida: clasificación (con los puntos solo en Puntos, D19) y
/// salida. Lo que le tocaba a cada uno ya se dijo ronda a ronda.
class CifrasResultScreen extends ConsumerWidget {
  const CifrasResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(cifrasPartidaProvider);
    if (p == null) return const CifrasNoPartida();

    final sinCuadra = p.jugadores.isEmpty;
    final pocos = p.view?.fin == CifrasFin.pocosJugadores;
    final podio = sinCuadra ? const <CifrasPuesto>[] : cifrasPodio(p.totales);
    final ganadores = [
      for (final x in podio)
        if (x.puesto == 1) p.nombre(x.id),
    ];
    final fichas = p.modo == ConsequenceMode.puntos;

    void otra() {
      AppFeedback.light();
      ref.read(cifrasPartidaProvider.notifier).salir();
      // Se llegó con pushReplacement desde la partida: debajo está la preparación.
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/game/$kCifrasId');
      }
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AppTitle(CifrasTexts.resultadoTitulo),
      ),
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
                    Center(
                      child: sinCuadra || ganadores.isEmpty
                          ? AppIcon.target.widget(size: 64)
                          : const Jockey(pose: JockeyPose.celebra, size: 88),
                    ),
                    const SizedBox(height: 12),
                    SlabText(
                      sinCuadra ? CifrasTexts.finSinCuadra : CifrasTexts.finDePartida,
                      size: 24,
                    ),
                    if (pocos) ...[
                      const SizedBox(height: 6),
                      const Text(
                        CifrasTexts.pocosJugadores,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: GameColors.mutedText, fontSize: 16),
                      ),
                    ],
                    if (ganadores.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        CifrasTexts.mejorOjo(ganadores),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ],
                    if (podio.isNotEmpty) ...[
                      const CifrasSeccion(CifrasTexts.clasificacion),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Column(
                            children: [
                              for (final x in podio)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      MedalIcon(x.puesto, size: 28),
                                      const SizedBox(width: 10),
                                      PlayerAvatar(p.jugador(x.id), size: 28),
                                      const SizedBox(width: 10),
                                      // Nombre y puntos en columna: con letra grande no
                                      // se estrechan el uno al otro.
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.nombre(x.id),
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                            if (fichas)
                                              Text(
                                                CifrasTexts.totalPuntos(x.total),
                                                style: const TextStyle(
                                                  color: GameColors.mutedText,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: otra, child: const Text(CifrasTexts.otraPartida)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  ref.read(cifrasPartidaProvider.notifier).salir();
                  context.go('/');
                },
                child: const Text(CifrasTexts.menu),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
