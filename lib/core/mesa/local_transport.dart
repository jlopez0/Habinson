// Transporte de mesa para un solo móvil (docs/PLAN_MULTIDISPOSITIVO.md §3.6):
// todos los asientos comparten el dispositivo y las reglas viven en memoria.
// Sin red ni dart:io.

import 'dart:async';
import 'dart:math';

import 'table_game.dart';

/// Lo que ve la interfaz de un asiento: sus vistas, la lista de asientos y
/// una vía para enviar acciones.
abstract class TableTransport<A, V> {
  /// Asiento al que sirve este transporte.
  SeatId get me;

  /// Vistas de [me]. Un oyente nuevo recibe primero la vista actual.
  Stream<V> get views;

  /// Asientos y su conexión. Un oyente nuevo recibe primero el estado actual.
  Stream<Roster> get roster;

  /// Envía una acción de [me]. Lanza [RejectedAction] si las reglas la
  /// rechazan; en ese caso el estado no cambia.
  Future<void> send(A action);
}

/// Todos los asientos en un móvil ("pasar el móvil"). Aplica las acciones
/// directamente sobre un [TableGame] en memoria.
class LocalTransport<S, A, V> implements TableTransport<A, V> {
  LocalTransport({
    required TableGame<S, A, V> game,
    required TableConfig config,
    required List<Seat> seats,
    required Random rng,
    required SeatId me,
  }) : _game = game,
       _seats = List.of(seats),
       _me = me {
    _requireSeat(me);
    _state = game.start(config, List.unmodifiable(seats), rng);
  }

  final TableGame<S, A, V> _game;
  final List<Seat> _seats;
  late S _state;
  SeatId _me;
  bool _closed = false;

  final _viewCtrl = StreamController<V>.broadcast(sync: true);
  final _rosterCtrl = StreamController<Roster>.broadcast(sync: true);

  @override
  SeatId get me => _me;

  @override
  Stream<V> get views =>
      _replaying(_viewCtrl.stream, () => _game.viewFor(_state, _me));

  @override
  Stream<Roster> get roster =>
      _replaying(_rosterCtrl.stream, () => Roster(List.unmodifiable(_seats)));

  @override
  Future<void> send(A action) async {
    _requireOpen();
    _state = _game.apply(_state, _me, action);
    _emitView();
  }

  /// Pasa el móvil a otro asiento. Los oyentes de [views] reciben su vista.
  void switchTo(SeatId seat) {
    _requireOpen();
    _requireSeat(seat);
    _me = seat;
    _emitView();
  }

  /// "Seguir sin X": el asiento se marca desconectado y las reglas lo apartan.
  void markSeatGone(SeatId seat) {
    _requireOpen();
    final i = _requireSeat(seat);
    _seats[i] = _seats[i].copyWith(connected: false);
    _state = _game.onSeatGone(_state, seat);
    _rosterCtrl.add(Roster(List.unmodifiable(_seats)));
    _emitView();
  }

  /// Cierra los streams. Después, [send] lanza [StateError].
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _viewCtrl.close();
    await _rosterCtrl.close();
  }

  void _emitView() => _viewCtrl.add(_game.viewFor(_state, _me));

  int _requireSeat(SeatId seat) {
    final i = _seats.indexWhere((s) => s.id == seat);
    if (i < 0) throw ArgumentError.value(seat, 'seat', 'Asiento desconocido');
    return i;
  }

  void _requireOpen() {
    if (_closed) throw StateError('La mesa está cerrada');
  }

  /// Emite primero el valor actual y luego los cambios. Si la mesa ya está
  /// cerrada, el stream termina sin emitir.
  Stream<T> _replaying<T>(Stream<T> source, T Function() current) {
    return Stream<T>.multi((c) {
      if (_closed) {
        c.close();
        return;
      }
      c.add(current());
      final sub = source.listen(c.add, onDone: c.close);
      c.onCancel = sub.cancel;
    });
  }
}
