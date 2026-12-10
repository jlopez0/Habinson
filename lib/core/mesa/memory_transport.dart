// Transportes de mesa sobre una sala en memoria (plan §3.6, B3.2). Dart puro.
//
// [HostTransport] es el asiento del anfitrion (`s0`) y [ClientTransport] el de
// un invitado: los dos implementan `TableTransport`, asi que la interfaz de un
// juego no distingue entre pasar el movil (`LocalTransport`) y una mesa. Los
// ayudantes [unirEnMemoria] y [conectarEnMemoria] unen un invitado a una
// [HostSession] con una pareja de `MemoryFrameChannel` (tests y UI de prueba;
// los sockets reales llegan en B4).
import 'dart:async';

import 'client_core.dart';
import 'frame_channel.dart';
import 'host_core.dart';
import 'host_session.dart';
import 'local_transport.dart';
import 'protocol.dart';
import 'room_code.dart';
import 'table_game.dart';

/// Emite primero el valor actual (si lo hay) y luego los cambios.
Stream<T> _replaying<T>(Stream<void> cambios, T? Function() actual) {
  return Stream<T>.multi((c) {
    final ahora = actual();
    if (ahora != null) c.add(ahora);
    final sub = cambios.listen(
      (_) {
        final v = actual();
        if (v != null) c.add(v);
      },
      onDone: c.close,
    );
    c.onCancel = sub.cancel;
  });
}

/// Separa el JSON de una accion en `(tipo, datos)` para el mensaje `accion`.
(String, Map<String, dynamic>) _partirAccion(Object? json) {
  if (json is! Map || json['t'] is! String) {
    throw ArgumentError.value(json, 'actionToJson', 'debe ser {t: ..., ...}');
  }
  final datos = Map<String, dynamic>.from(json)..remove('t');
  return (json['t'] as String, datos);
}

/// Asiento del anfitrion: aplica sus acciones directamente sobre las reglas y
/// recibe su propia vista, nunca el estado entero.
class HostTransport<S, A, V> implements TableTransport<A, V> {
  HostTransport(this._core, this._game);

  final HostCore _core;
  final TableGame<S, A, V> _game;

  /// Compartido por todos los transportes: el anfitrion descarta en silencio las
  /// acciones con un id ya visto en el asiento, y la pantalla puede crear un
  /// transporte nuevo (se vuelve a montar, o empieza otra partida) sobre la misma
  /// sala. Con un contador por instancia, su primera accion repetiria `host-0`.
  static int _siguiente = 0;

  @override
  SeatId get me => kHostSeatId;

  @override
  Stream<V> get views => _replaying<V>(_core.viewChanges, _vistaActual);

  @override
  Stream<Roster> get roster =>
      _replaying<Roster>(_core.changes, () => _core.roster);

  @override
  Future<void> send(A action) async {
    final (tipo, datos) = _partirAccion(_game.actionToJson(action));
    final motivo = _core.aplicarAccion(
      me,
      Accion(
        id: 'host-${_siguiente++}',
        juego: _game.gameId,
        gv: _game.version,
        tipoAccion: tipo,
        datos: datos,
      ),
    );
    if (motivo != null) throw RejectedAction(motivo);
  }

  V? _vistaActual() {
    final v = _core.vistaDe(me);
    if (v == null || v.juego != _game.gameId) return null;
    return _game.viewFromJson(vistaAJson(v));
  }
}

/// Asiento de un invitado: manda intenciones al anfitrion y recibe su vista.
///
/// A diferencia de `LocalTransport`, [send] no puede lanzar [RejectedAction]:
/// el anfitrion contesta el rechazo despues, con `error_accion`, que sale en
/// [errores]. [send] solo espera a que la accion salga.
class ClientTransport<A, V> implements TableTransport<A, V> {
  ClientTransport(this._core, this._game);

  final ClientCore _core;
  final TableGame<dynamic, A, V> _game;

  @override
  SeatId get me => _core.asiento!;

  @override
  Stream<V> get views => Stream<V>.multi((c) {
        V? decodificar(Vista? v) => v == null || v.juego != _game.gameId
            ? null
            : _game.viewFromJson(vistaAJson(v));
        // Terminada la partida (`mesa.enPartida` false) la ultima vista ya no
        // vale: no se entrega a quien se suscriba despues.
        final enPartida = _core.mesa?.enPartida ?? true;
        final actual = enPartida ? decodificar(_core.vista) : null;
        if (actual != null) c.add(actual);
        final sub = _core.vistas.listen(
          (v) {
            final d = decodificar(v);
            if (d != null) c.add(d);
          },
          onDone: c.close,
        );
        c.onCancel = sub.cancel;
      });

  @override
  Stream<Roster> get roster => Stream<Roster>.multi((c) {
        Roster deMesa(MesaInfo m) => Roster([
              for (final a in m.asientos)
                Seat(id: a.id, name: a.nombre, connected: a.conectado),
            ]);
        final actual = _core.mesa;
        if (actual != null) c.add(deMesa(actual));
        final sub = _core.mesas.listen((m) => c.add(deMesa(m)), onDone: c.close);
        c.onCancel = sub.cancel;
      });

  /// Acciones que las reglas del anfitrion han rechazado.
  Stream<ErrorAccion> get errores => _core.errores;

  @override
  Future<void> send(A action) async {
    final (tipo, datos) = _partirAccion(_game.actionToJson(action));
    await _core.enviarAccion(
      juego: _game.gameId,
      gv: _game.version,
      tipo: tipo,
      datos: datos,
    );
  }
}

/// Une un invitado nuevo a [session] por una pareja de canales en memoria y
/// espera a que se siente. Lanza [ConexionRechazada] si no entra. [code] solo
/// se pasa para probar un codigo equivocado.
Future<ClientCore> unirEnMemoria(
  HostSession session, {
  required String nombre,
  required Map<String, int> juegos,
  RoomCode? code,
  String? token,
  String remoteId = 'invitado',
}) async {
  final client = ClientCore(
    code: code ?? session.core.code,
    nombre: nombre,
    juegos: juegos,
    token: token,
  );
  await conectarEnMemoria(session, client, remoteId: remoteId);
  return client;
}

/// Abre un canal en memoria nuevo entre [session] y [client] (p. ej. para
/// reconectar con su token) y espera la bienvenida.
Future<void> conectarEnMemoria(
  HostSession session,
  ClientCore client, {
  String remoteId = 'invitado',
}) async {
  final (host, guest) = MemoryFrameChannel.pair(remoteIdOfGuest: remoteId);
  session.aceptar(host);
  await client.connect(guest);
}
