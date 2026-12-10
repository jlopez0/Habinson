// La red de la Mesa sobre sockets reales (plan B6.2, D31). Dart puro: solo
// `dart:*` y archivos puros de `lib/core/mesa/`.
//
// Junta lo que hizo B4.1: [WsHost] (anfitrion), [WsClient] (invitado, con su
// reconexion de 2 min) y `detectarDireccionMesa` (la IP de la Wi-Fi o del punto
// de acceso). El controlador solo ve [MesaRed] y [MesaEnlace].
//
// Anfitrion: elige su IP, genera el codigo con su ultimo octeto y abre el
// servidor en 47321 (o 47322 / 47323). Invitado: completa la subred con su
// propia IP (redes /24), o usa la IP que le den a mano, y prueba los 3
// puertos. Texto en claro (`ws://`): ver el riesgo abierto del spike B0.1 en
// `ws_host.dart`.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'client_core.dart';
import 'host_session.dart';
import 'mesa_state.dart';
import 'net_info.dart';
import 'protocol.dart';
import 'room_code.dart';
import 'ws_client.dart';
import 'ws_host.dart';

class MesaRedWs implements MesaRed {
  MesaRedWs({
    Future<DireccionMesa?> Function()? detectar,
    this.direccionDeEscucha,
    this.puerto = kMesaPort,
    this.espera = const Duration(seconds: 2),
    this.ventana = const Duration(minutes: 2),
    this.connectTimeout = const Duration(seconds: 4),
    this.pingInterval = kPingInterval,
    this.clock,
    this.random,
  }) : _detectar = detectar ?? detectarDireccionMesa;

  final Future<DireccionMesa?> Function() _detectar;

  /// Donde escucha el anfitrion (por defecto, todas las IPv4 del movil).
  final InternetAddress? direccionDeEscucha;

  /// Primer puerto; el anfitrion y el invitado prueban este y los 2 siguientes.
  final int puerto;
  final Duration espera;
  final Duration ventana;
  final Duration connectTimeout;
  final Duration pingInterval;
  final DateTime Function()? clock;
  final Random? random;

  @override
  Future<MesaAnfitrionAbierto> abrir({
    required String nombre,
    required Map<String, int> juegos,
    required MesaModo modo,
  }) async {
    final DireccionMesa? dir;
    try {
      dir = await _detectar();
    } on Exception {
      throw const MesaRedError(MesaErrorMotivo.sinWifi);
    }
    if (dir == null) throw const MesaRedError(MesaErrorMotivo.sinWifi);
    final session = HostSession(
      code: RoomCode.generate(
        lastOctet: dir.ultimoOcteto,
        random: random ?? Random.secure(),
      ),
      hostName: nombre,
      hostGames: juegos,
      clock: clock,
      modo: modo,
    );
    try {
      final host = await WsHost.bind(
        session,
        address: direccionDeEscucha,
        port: puerto,
        pingInterval: pingInterval,
        // Un solo temporizador: el tick lo da el controlador (mesaTickProvider).
        tickEvery: null,
      );
      return MesaAnfitrionWs._(host, dir.ip, puerto);
    } on WsBindException {
      await session.close();
      throw const MesaRedError(MesaErrorMotivo.noSePudoAbrir);
    }
  }

  @override
  MesaEnlace unir(ClientCore core, RoomCode codigo, {String? ip}) =>
      _EnlaceWs(this, core, codigo, ip);
}

/// Una mesa abierta sobre sockets.
class MesaAnfitrionWs implements MesaAnfitrionAbierto {
  MesaAnfitrionWs._(this.host, this._ip, this._puertoBase);

  final WsHost host;
  final String _ip;
  final int _puertoBase;

  @override
  HostSession get session => host.session;

  @override
  String? get direccion =>
      host.port == _puertoBase ? _ip : '$_ip:${host.port}';

  @override
  Future<void> cerrar() => host.close();
}

class _EnlaceWs implements MesaEnlace {
  _EnlaceWs(this._red, this._core, this._codigo, this._ip);

  final MesaRedWs _red;
  final ClientCore _core;
  final RoomCode _codigo;
  final String? _ip;

  final _estados = StreamController<MesaEnlaceEstado>.broadcast(sync: true);
  WsClient? _ws;
  StreamSubscription<WsEstado>? _sub;
  bool _cerrado = false;

  @override
  bool get reconectaSolo => true;

  @override
  Stream<MesaEnlaceEstado> get estado => _estados.stream;

  /// Host y puertos a probar.
  Future<({String host, List<int> puertos})> _destino() async {
    final base = _red.puerto;
    final tecleada = _ip == null ? null : leerDireccionTecleada(_ip);
    if (tecleada != null) {
      final p = tecleada.puerto;
      return (
        host: tecleada.ip,
        puertos: p != null
            ? [p]
            : [for (var i = 0; i <= kMesaPortReserva; i++) base + i],
      );
    }
    if (_ip != null && _ip.trim().isNotEmpty) {
      throw const MesaRedError(MesaErrorMotivo.noSeEncuentra);
    }
    final DireccionMesa? propia;
    try {
      propia = await _red._detectar();
    } on Exception {
      throw const MesaRedError(MesaErrorMotivo.sinWifi);
    }
    if (propia == null) throw const MesaRedError(MesaErrorMotivo.sinWifi);
    final o = propia.ip.split('.');
    return (
      host: '${o[0]}.${o[1]}.${o[2]}.${_codigo.lastOctet}',
      puertos: [for (var i = 0; i <= kMesaPortReserva; i++) base + i],
    );
  }

  @override
  Future<void> conectar() async {
    if (_cerrado) throw StateError('enlace cerrado');
    await _soltar();
    final destino = await _destino();
    for (final puerto in destino.puertos) {
      final ws = WsClient(
        _core,
        host: destino.host,
        port: puerto,
        espera: _red.espera,
        ventana: _red.ventana,
        connectTimeout: _red.connectTimeout,
        pingInterval: _red.pingInterval,
      );
      try {
        // `WebSocket.connect` no tiene plazo para el saludo HTTP: algo que
        // acepta la conexion y calla (otra app en el puerto) la dejaria
        // colgada. Se da el doble del plazo de conexion por puerto.
        await ws.conectar().timeout(_red.connectTimeout * 2);
      } on ConexionRechazada catch (e) {
        await ws.cerrar();
        // Algo que no habla el protocolo en ese puerto: prueba el siguiente.
        if (e.motivo == 'sin_conexion') continue;
        rethrow;
      } on Exception {
        // Nadie en ese puerto (SocketException, WebSocketException, tiempo).
        await ws.cerrar();
        continue;
      }
      if (_cerrado) {
        await ws.cerrar();
        return;
      }
      _ws = ws;
      _sub = ws.estado.listen(_reenviar);
      if (ws.actual != WsEstado.conectado) _reenviar(ws.actual);
      return;
    }
    throw const MesaRedError(MesaErrorMotivo.noSeEncuentra);
  }

  void _reenviar(WsEstado e) {
    final m = switch (e) {
      WsEstado.conectado => MesaEnlaceEstado.conectado,
      WsEstado.reconectando => MesaEnlaceEstado.reconectando,
      WsEstado.perdido => MesaEnlaceEstado.perdido,
      WsEstado.cerrado => MesaEnlaceEstado.cerrado,
      WsEstado.inicial => null,
    };
    if (m != null && !_estados.isClosed) _estados.add(m);
  }

  Future<void> _soltar() async {
    final sub = _sub;
    final ws = _ws;
    _sub = null;
    _ws = null;
    await sub?.cancel();
    await ws?.cerrar();
  }

  @override
  Future<void> cerrar() async {
    if (_cerrado) return;
    _cerrado = true;
    await _soltar();
    await _estados.close();
  }
}
