// Juegos que se pueden jugar en la Mesa, vistos desde las pantallas (B6.2).
//
// Las pantallas de la Mesa no conocen el registro de juegos: leen esta lista, que
// sale de `GameModule.tableGame` (B6.3). Sin ningun juego con reglas de mesa, la
// sala dice que no hay ningun juego comun.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../games/game_module.dart';
import '../../../games/registry.dart';
import '../mesa_controller.dart';
import '../table_game.dart';

class MesaJuegoDisponible {
  const MesaJuegoDisponible({
    required this.id,
    required this.nombre,
    required this.version,
    required this.empezar,
    this.ajustes,
    this.empezarCon,
  });

  /// Id del juego (`GameModule.id` y `TableGame.gameId`).
  final String id;

  /// Nombre que ve la gente al elegir.
  final String nombre;

  /// `gv`: version de sus reglas de mesa (`TableGame.version`).
  final int version;

  /// Arranca la partida desde la sala de quien abre la mesa, p. ej.
  /// `(c) => c.empezar(CifrasTable())`. Con los tipos concretos del juego. Es lo
  /// que se llama si el juego no tiene [ajustes].
  final void Function(MesaController controlador) empezar;

  /// Controles de la sala para elegir mecanica, rondas... (B7.2). `null`: el
  /// juego empieza sin ajustes. Con ajustes, la sala solo deja empezar cuando
  /// avisan de una configuracion.
  final MesaAjustesBuilder? ajustes;

  /// Arranca la partida con la configuracion que salio de [ajustes].
  final void Function(MesaController controlador, TableConfig config)?
      empezarCon;
}

/// Juegos de [modulos] que se pueden jugar en la Mesa: los que devuelven
/// `tableGame != null`, en el orden del registro.
List<MesaJuegoDisponible> mesaJuegosDe(Iterable<GameModule> modulos) => [
      for (final m in modulos)
        if (m.tableGame case final juego?)
          MesaJuegoDisponible(
            id: m.id,
            nombre: m.title,
            version: juego.version,
            empezar: (c) => c.empezar(juego),
            ajustes: m.mesaAjustes,
            empezarCon: (c, config) => c.empezar(juego, config: config),
          ),
    ];

/// Lo que ofrece la sala: los juegos del registro con reglas de mesa.
final mesaJuegosProvider = Provider<List<MesaJuegoDisponible>>(
  (ref) => mesaJuegosDe(gameModules),
);

/// Juegos instalados en este movil: id -> `gv` (lo que va en `presentar`).
Map<String, int> mesaJuegosInstalados(List<MesaJuegoDisponible> juegos) => {
      for (final j in juegos) j.id: j.version,
    };
