import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/mesa/local_transport.dart' show TableTransport;
import '../../core/mesa/table_game.dart' show TableGame;
import '../game_module.dart';
import 'mesa/infiltrado_table.dart';
import 'mesa/ui/infiltrado_mesa_opciones.dart';
import 'mesa/ui/infiltrado_seat_screen.dart';
import 'ui/infiltrado_result_screen.dart';
import 'ui/infiltrado_reveal_screen.dart';
import 'ui/infiltrado_setup_screen.dart';
import 'ui/infiltrado_vote_screen.dart';
import '../../app/theme.dart';

/// El Infiltrado: todos conocen la palabra menos uno. Se juega pasando el móvil.
class InfiltradoModule extends GameModule {
  const InfiltradoModule();

  @override
  String get id => 'infiltrado';
  @override
  String get title => 'El Infiltrado';
  @override
  String get subtitle => 'Todos saben la palabra. Uno, no';
  @override
  Color get color => AppColors.gameMostaza;

  @override
  bool get scoresCup => true;

  static final InfiltradoTable _tabla = InfiltradoTable();

  /// Reglas de la Mesa. `InfiltradoTable.start` pide en `TableConfig` la palabra y
  /// los infiltrados: los elige la sala con [mesaAjustes].
  @override
  TableGame<dynamic, dynamic, dynamic>? get tableGame => _tabla;

  @override
  MesaAjustesBuilder? get mesaAjustes =>
      (context, {required modo, required jugadores, required alCambiar}) =>
          InfiltradoMesaOpciones(
            modo: modo,
            jugadores: jugadores,
            alCambiar: alCambiar,
          );

  @override
  Widget? buildSeat(
    BuildContext context,
    TableTransport<dynamic, dynamic> transport,
  ) => InfiltradoSeatScreen(transport: transport);

  @override
  Widget buildEntry(BuildContext context) => const InfiltradoSetupScreen();

  @override
  List<RouteBase> get subRoutes => [
    GoRoute(path: 'reveal', builder: (_, _) => const InfiltradoRevealScreen()),
    GoRoute(path: 'vote', builder: (_, _) => const InfiltradoVoteScreen()),
    GoRoute(path: 'result', builder: (_, _) => const InfiltradoResultScreen()),
  ];
}
