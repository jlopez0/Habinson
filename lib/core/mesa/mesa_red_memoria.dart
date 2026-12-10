// Red de la Mesa en memoria (plan B6.1). Dart puro. Para tests y pantallas de
// prueba: un solo anfitrion y los invitados que quieran, unidos por parejas de
// `MemoryFrameChannel` (cifrado real). Los sockets reales llegan con B4.1/B6.2.
import 'dart:async';
import 'dart:math';

import 'client_core.dart';
import 'frame_channel.dart';
import 'host_session.dart';
import 'mesa_state.dart';
import 'protocol.dart';
import 'room_code.dart';

class MesaRedMemoria implements MesaRed {
  MesaRedMemoria({DateTime Function()? clock, String codigo = 'KTR-37'})
      : _clock = clock,
        _codigo = RoomCode.parse(codigo)!;

  final DateTime Function()? _clock;
  final RoomCode _codigo;

  /// Sala abierta por [abrir] (la ultima).
  HostSession? session;

  /// Veces que se ha abierto una mesa, cerrado una y creado un canal.
  int abiertas = 0;
  int cerradas = 0;
  int conexiones = 0;

  /// Modo con el que se pidio abrir la ultima mesa.
  MesaModo? modoPedido;

  /// Como la red de sockets: si es `true`, un corte no cierra la mesa del
  /// invitado y el enlace avisa por [estados] (los tests los emiten a mano).
  bool reconecta = false;
  final estados = StreamController<MesaEnlaceEstado>.broadcast(sync: true);

  /// Si no es null, [abrir] / [conectar] lo lanzan.
  Object? falloAlAbrir;
  Object? falloAlConectar;

  @override
  Future<MesaAnfitrionAbierto> abrir({
    required String nombre,
    required Map<String, int> juegos,
    required MesaModo modo,
  }) async {
    final fallo = falloAlAbrir;
    if (fallo != null) throw fallo;
    abiertas++;
    modoPedido = modo;
    final s = session = HostSession(
      code: _codigo,
      hostName: nombre,
      hostGames: juegos,
      clock: _clock,
      random: Random(11),
      modo: modo,
    );
    return _Abierta(this, s);
  }

  @override
  MesaEnlace unir(ClientCore core, RoomCode codigo, {String? ip}) =>
      _Enlace(this, core);
}

/// Por defecto sin reconexion automatica: un corte es definitivo y se
/// reconecta a mano (ver [MesaRedMemoria.reconecta]).
class _Enlace implements MesaEnlace {
  _Enlace(this._red, this._core);

  final MesaRedMemoria _red;
  final ClientCore _core;

  @override
  bool get reconectaSolo => _red.reconecta;

  @override
  Stream<MesaEnlaceEstado> get estado => _red.estados.stream;

  @override
  Future<void> conectar() async {
    final fallo = _red.falloAlConectar;
    if (fallo != null) throw fallo;
    final s = _red.session;
    if (s == null) throw const MesaRedError(MesaErrorMotivo.noSeEncuentra);
    _red.conexiones++;
    final (host, guest) = MemoryFrameChannel.pair(remoteIdOfGuest: 'invitado');
    s.aceptar(host);
    await _core.connect(guest);
  }

  @override
  Future<void> cerrar() async {}
}

class _Abierta implements MesaAnfitrionAbierto {
  _Abierta(this._red, this.session);

  final MesaRedMemoria _red;

  @override
  final HostSession session;

  @override
  String? get direccion => null;

  @override
  Future<void> cerrar() {
    _red.cerradas++;
    return session.close();
  }
}
