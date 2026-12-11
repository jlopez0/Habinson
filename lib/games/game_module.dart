import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../app/app_icons.dart';
import '../core/consequences/consequences.dart';
import '../core/mesa/local_transport.dart' show TableTransport;
import '../core/mesa/table_game.dart';

/// Ajustes que un juego pide en la sala de la Mesa antes de empezar (mecánica,
/// rondas...). Dibuja los controles y avisa con [alCambiar] de la configuración
/// elegida, o de `null` mientras no se pueda empezar (mazo sin cargar, pocos
/// asientos). [jugadores] son los asientos conectados ahora y [modo] el de la mesa
/// (solo `puntos` por ahora; Tragos llega a la Mesa en la fase 4).
typedef MesaAjustesBuilder =
    Widget Function(
      BuildContext context, {
      required ConsequenceMode modo,
      required int jugadores,
      required ValueChanged<TableConfig?> alCambiar,
    });

/// Contrato de un juego. Para añadir un juego nuevo:
/// 1. Crea su carpeta en `lib/games/<juego>/` con una clase que implemente esto.
/// 2. Añádelo a la lista de `registry.dart`.
/// El menú principal y las rutas se generan automáticamente.
abstract class GameModule {
  const GameModule();

  /// Identificador único; la ruta de entrada es `/game/<id>`.
  String get id;
  String get title;
  String get subtitle;
  Color get color;

  /// Icono del juego (duotono, ver `GameIcon`). Se resuelve por [id].
  Widget icon(double size) => GameIcon(id, size: size);

  /// `true` si el juego anota puntos en la Copa de la noche (llama a `award`). Por defecto
  /// no: solo suman los juegos en los que la app sabe quién gana o pierde por persona
  /// (hoy Carrera e Infiltrado). Lo vigila `test/cup_guard_test.dart`.
  bool get scoresCup => false;

  /// `false` si el juego no se ofrece con el modo de consecuencias [mode] (hoy todos se
  /// ofrecen en todos los modos). El menú lo oculta y su ruta redirige a `/`.
  bool availableIn(ConsequenceMode mode) => true;

  String get path => '/game/$id';

  /// Pantalla de entrada del juego.
  Widget buildEntry(BuildContext context);

  /// Subrutas relativas a [path] (p. ej. `play` → `/game/<id>/play`).
  List<RouteBase> get subRoutes => const [];

  /// Reglas de mesa del juego (la Mesa, D29 y D31). `null` por defecto: el juego no
  /// aparece en la Mesa. Si no es `null`, [buildSeat] debe devolver la pantalla de
  /// asiento. Su `gameId` coincide con [id].
  TableGame<dynamic, dynamic, dynamic>? get tableGame => null;

  /// Ajustes de la sala antes de empezar en la Mesa (B7.2). `null` por defecto: el
  /// juego empieza sin ajustes, con `TableConfig()` vacío.
  MesaAjustesBuilder? get mesaAjustes => null;

  /// Pantalla de un asiento de la Mesa, sobre [transport] (el del anfitrión o el de
  /// un invitado: el juego no los distingue). `null` por defecto.
  Widget? buildSeat(
    BuildContext context,
    TableTransport<dynamic, dynamic> transport,
  ) => null;
}
