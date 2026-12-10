import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/consequences/consequences.dart';
import '../../core/mesa/local_transport.dart' show TableTransport;
import '../../core/mesa/table_game.dart' show TableGame;
import '../game_module.dart';
import 'cifras_store.dart';
import 'cifras_texts.dart';
import 'domain/cifras_table.dart';
import 'mesa/cifras_mesa_opciones.dart';
import 'mesa/cifras_seat_screen.dart';
import 'ui/cifras_play_screen.dart';
import 'ui/cifras_result_screen.dart';
import 'ui/cifras_setup_screen.dart';
import 'ui/cifras_widgets.dart';

/// Juego de cifras en un móvil: cada carta esconde una cifra real y gana quien
/// más se acerca (M1 A ojo, M2 Más o menos y M3 El farol). Registrado en
/// `registry.dart`: ruta `/game/cifras`, sin Copa.
///
/// Nombre del juego: "Cifras Locas" (A ojo es solo la mecánica M1).
class CifrasModule extends GameModule {
  const CifrasModule();

  @override
  String get id => kCifrasId;
  @override
  String get title => CifrasTexts.titulo;
  @override
  String get subtitle => CifrasTexts.subtitulo;
  @override
  Color get color => cifrasColor;

  /// Los puntos son de la partida: no suman a la Copa (D26).
  @override
  bool get scoresCup => false;

  /// Se ofrece en los tres modos; en Retos sin las mecánicas de apuesta
  /// (`CifrasMecanica.disponiblesEn`).
  @override
  bool availableIn(ConsequenceMode mode) => true;

  static final CifrasTable _tabla = CifrasTable();

  /// Reglas de la Mesa (M1 a M3). `CifrasTable.start` pide en `TableConfig` el mazo
  /// y la mecánica: se eligen en la sala con [mesaAjustes].
  @override
  TableGame<dynamic, dynamic, dynamic>? get tableGame => _tabla;

  @override
  MesaAjustesBuilder? get mesaAjustes =>
      (context, {required modo, required jugadores, required alCambiar}) =>
          CifrasMesaOpciones(modo: modo, jugadores: jugadores, alCambiar: alCambiar);

  @override
  Widget? buildSeat(BuildContext context, TableTransport<dynamic, dynamic> transport) =>
      CifrasSeatScreen(transport: transport);

  @override
  Widget buildEntry(BuildContext context) => const CifrasSetupScreen();

  @override
  List<RouteBase> get subRoutes => [
    GoRoute(path: 'play', builder: (_, _) => const CifrasPlayScreen()),
    GoRoute(path: 'result', builder: (_, _) => const CifrasResultScreen()),
  ];
}
