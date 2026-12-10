// Servidor WebSocket del anfitrion de la Mesa (plan §3.3 y §3.7, D31, B4.1).
// Dart puro: solo `dart:*` y archivos puros de `lib/core/mesa/`.
//
// Escucha en la IP de la Wi-Fi (o del punto de acceso) del movil anfitrion, en
// el puerto 47321 y, si esta ocupado, en 47322 y 47323. Cada conexion que
// sube a WebSocket se entrega a `HostSession.aceptar` como un
// [WsFrameChannel]; el ping de `dart:io` es de 5 s. Mientras funciona llama a
// `HostSession.tick` cada segundo (plazo de 15 s sin respuesta) salvo que se
// pase `tickEvery: null` (lo hace la app: el tick lo da el controlador).
//
// RIESGO ABIERTO (spike B0.1, sin hacer: necesita dos Android reales): esto
// usa `ws://` en claro. En Android release, `usesCleartextTraffic` por
// defecto es `false` con targetSdk >= 28 y, segun la documentacion, solo
// aplica al trafico de las pilas HTTP de Java/Android (HttpURLConnection,
// OkHttp...), no a los sockets de `dart:io`, que usan `Socket` nativo. Si el
// spike demuestra lo contrario, o iOS (ATS) lo bloquea, las salidas de §3.7
// son: `network_security_config` con texto en claro permitido (el contenido
// ya va cifrado, §3.8; esto no se toca aqui, el manifiesto es de B9/B10) o
// sockets TCP con tramas de longitud prefijada (cambiaria solo este archivo
// y `ws_channel.dart`). Hasta el spike, no esta verificado en un movil.
import 'dart:async';
import 'dart:io';

import 'frame_channel.dart';
import 'host_session.dart';
import 'ws_channel.dart';

export 'ws_channel.dart'
    show WsFrameChannel, kMesaPort, kMesaPortReserva, kPingInterval;

/// No se pudo abrir ningun puerto (el principal y los de reserva).
class WsBindException implements Exception {
  const WsBindException(this.puertos, this.causa);

  final List<int> puertos;
  final Object causa;

  @override
  String toString() => 'WsBindException: puertos $puertos ocupados ($causa)';
}

class WsHost {
  WsHost._(this.session, this._server, this._pingInterval, Duration? tickEvery) {
    _server.listen(_onRequest, onError: (Object _) {});
    if (tickEvery != null) {
      _tick = Timer.periodic(tickEvery, (_) => _hacerTick());
    }
  }

  /// Abre el servidor. Prueba [port], [port] + 1... hasta [port] + [reserva]
  /// y se queda con el primero libre. Con `port == 0` el sistema elige uno.
  /// [address] por defecto es todo IPv4 (la Wi-Fi y el punto de acceso).
  /// Lanza [WsBindException] si no hay ninguno libre.
  static Future<WsHost> bind(
    HostSession session, {
    InternetAddress? address,
    int port = kMesaPort,
    int reserva = kMesaPortReserva,
    Duration pingInterval = kPingInterval,
    Duration? tickEvery = const Duration(seconds: 1),
  }) async {
    final direccion = address ?? InternetAddress.anyIPv4;
    final puertos = port == 0
        ? [0]
        : [for (var i = 0; i <= reserva; i++) port + i];
    Object? ultimo;
    for (final p in puertos) {
      try {
        final server = await HttpServer.bind(direccion, p);
        return WsHost._(session, server, pingInterval, tickEvery);
      } on SocketException catch (e) {
        ultimo = e;
      }
    }
    throw WsBindException(puertos, ultimo!);
  }

  final HostSession session;
  final HttpServer _server;
  final Duration _pingInterval;
  Timer? _tick;
  final _canales = <WsFrameChannel>[];
  bool _ticking = false;
  bool _cerrado = false;

  /// Puerto en el que escucha (el que hay que dar a los invitados).
  int get port => _server.port;

  InternetAddress get address => _server.address;

  /// Conexiones abiertas ahora (para pruebas y diagnostico).
  List<WsFrameChannel> get canales =>
      List.unmodifiable(_canales.where((c) => !c.isClosed));

  /// Deja de aceptar conexiones nuevas; las abiertas siguen.
  Future<void> dejarDeEscuchar() => _server.close();

  Future<void> _onRequest(HttpRequest req) async {
    if (_cerrado || !WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = HttpStatus.notFound;
      unawaited(req.response.close().catchError((Object _) {}));
      return;
    }
    final remoto = req.connectionInfo?.remoteAddress.address ?? 'desconocido';
    try {
      final ws = await WebSocketTransformer.upgrade(req);
      final ch = WsFrameChannel(
        ws,
        remoteId: remoto,
        pingInterval: _pingInterval,
        maxTexto: kMaxTextoSaludo,
        maxBinaria: kMaxTramaBinaria,
      );
      _canales.add(ch);
      session.aceptar(ch);
      ws.done.whenComplete(() => _canales.remove(ch));
    } catch (_) {
      // Fallo al subir a WebSocket: la peticion ya esta cerrada.
    }
  }

  Future<void> _hacerTick() async {
    if (_ticking || _cerrado) return;
    _ticking = true;
    try {
      await session.tick();
    } catch (_) {
      // Un fallo de un tick no debe tirar el servidor; el siguiente reintenta.
    } finally {
      _ticking = false;
    }
  }

  /// Cierra la mesa: avisa a los invitados (`fin`), corta las conexiones y
  /// cierra el servidor.
  Future<void> close() async {
    if (_cerrado) return;
    _cerrado = true;
    _tick?.cancel();
    await session.close();
    await _server.close(force: true);
  }
}
