// Reglas de mesa (docs/PLAN_MULTIDISPOSITIVO.md §3.3 y §3.6). Dart puro: sin
// Flutter ni dart:io, para que el mismo motor sirva al modo de un móvil y,
// más adelante, al anfitrión de una mesa en red.

import 'dart:math';

/// Identificador estable de un asiento de la mesa.
typedef SeatId = String;

/// Un asiento: un jugador sentado a la mesa.
class Seat {
  const Seat({required this.id, required this.name, this.connected = true});

  final SeatId id;
  final String name;

  /// `false` cuando el asiento se ha ido ("Seguir sin X").
  final bool connected;

  Seat copyWith({bool? connected}) =>
      Seat(id: id, name: name, connected: connected ?? this.connected);
}

/// Los asientos de la mesa y su estado de conexión.
class Roster {
  const Roster(this.seats);

  final List<Seat> seats;
}

/// Ajustes con los que arranca una partida. Cada juego define sus claves.
class TableConfig {
  const TableConfig({this.options = const {}});

  final Map<String, Object?> options;
}

/// Una acción que las reglas no admiten (fuera de turno, valor inválido...).
class RejectedAction implements Exception {
  const RejectedAction(this.reason);

  final String reason;

  @override
  String toString() => 'RejectedAction: $reason';
}

/// Reglas puras de un juego de mesa. `S` es el estado inmutable, `A` las
/// acciones (intenciones de un asiento) y `V` la vista de un asiento.
///
/// Las implementaciones no mutan `S`: cada transición devuelve un estado nuevo.
abstract class TableGame<S, A, V> {
  /// Identificador del juego (el mismo que su `GameModule`).
  String get gameId;

  /// Versión de las reglas (`gv` del protocolo): dos móviles solo juegan
  /// juntos si coincide.
  int get version;

  /// Estado inicial. Todo el azar sale de [rng], para poder sembrarlo en tests.
  S start(TableConfig c, List<Seat> seats, Random rng);

  /// Aplica [action] hecha por [by]. Lanza [RejectedAction] si no es válida.
  S apply(S s, SeatId by, A action);

  /// El asiento [seat] se ha ido y la partida sigue sin él.
  S onSeatGone(S s, SeatId seat);

  /// Proyección del estado para [seat]: parte pública más la privada de ese
  /// asiento. Lo secreto de otros asientos nunca aparece aquí.
  V viewFor(S s, SeatId seat);

  /// Codecs JSON de las acciones y las vistas.
  Object? actionToJson(A action);
  A actionFromJson(Object? json);
  Object? viewToJson(V view);
  V viewFromJson(Object? json);
}
