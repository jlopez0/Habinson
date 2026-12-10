// Invitado de la Mesa sobre WebSocket (plan §3.5, D31, B4.1). Dart puro: solo
// `dart:*` y archivos puros de `lib/core/mesa/`.
//
// [WsClient] abre `ws://IP:puerto` y le da el canal a `ClientCore`, que hace
// el saludo y se sienta. Si la conexion se pierde sin `fin` ni `quitado`
// (pantalla bloqueada, Wi-Fi, el anfitrion pasa a segundo plano), reintenta
// cada [espera] durante [ventana] (2 min, §3.5): `ClientCore` reutiliza su
// token y el anfitrion le devuelve su asiento y la vista actual. Con `fin`,
// `quitado`, una salida voluntaria o un rechazo definitivo no reintenta.
//
// Texto en claro (`ws://`): ver el riesgo abierto del spike B0.1 en
// `ws_host.dart`.
import 'dart:async';
import 'dart:io';

import 'client_core.dart';
import 'ws_channel.dart';

enum WsEstado {
  /// Aun sin conectar.
  inicial,

  /// En la mesa.
  conectado,

  /// Conexion perdida: reintentando con el token.
  reconectando,

  /// Se acabo la ventana de reintentos sin volver a entrar.
  perdido,

  /// Cerrado para siempre (salida, `quitado`, `mesa_cerrada`, rechazo...).
  cerrado,
}

class WsClient {
  WsClient(
    this.core, {
    required this.host,
    this.port = kMesaPort,
    this.espera = const Duration(seconds: 2),
    this.ventana = const Duration(minutes: 2),
    this.connectTimeout = const Duration(seconds: 5),
    this.pingInterval = kPingInterval,
  });

  final ClientCore core;

  /// IP del anfitrion (la de su Wi-Fi o su punto de acceso).
  final String host;
  final int port;

  /// Pausa entre intentos de reconexion.
  final Duration espera;

  /// Cuanto tiempo se sigue reintentando tras perder la conexion.
  final Duration ventana;
  final Duration connectTimeout;
  final Duration pingInterval;

  final _estados = StreamController<WsEstado>.broadcast(sync: true);
  WsEstado _actual = WsEstado.inicial;
  StreamSubscription<String>? _cierres;
  bool _reconectando = false;
  bool _cerrado = false;

  WsEstado get actual => _actual;

  /// Cambios de estado (no repite el actual al escuchar).
  Stream<WsEstado> get estado => _estados.stream;

  /// Abre la conexion y se sienta. Lanza [ConexionRechazada] si el anfitrion
  /// no deja entrar, o [SocketException] / [WebSocketException] si no hay
  /// anfitrion en esa direccion (el primer intento no se reintenta). Tras
  /// sentarse, reconecta solo.
  Future<void> conectar() async {
    if (_cerrado) throw StateError('cliente cerrado');
    _cierres ??= core.cierres.listen(_onCierre);
    try {
      await _abrir();
    } catch (_) {
      _poner(WsEstado.cerrado);
      rethrow;
    }
    _poner(WsEstado.conectado);
  }

  /// Corta la conexion y no reintenta. Para salir de la mesa avisando al
  /// anfitrion, usar antes `ClientCore.salir`.
  Future<void> cerrar() async {
    if (_cerrado) return;
    _cerrado = true;
    await _cierres?.cancel();
    _cierres = null;
    final ch = core.canal;
    if (ch != null && !ch.isClosed) await ch.close();
    _poner(WsEstado.cerrado);
    await _estados.close();
  }

  Future<void> _abrir() async {
    final cli = HttpClient()..connectionTimeout = connectTimeout;
    final WebSocket ws;
    try {
      ws = await WebSocket.connect('ws://$host:$port', customClient: cli);
    } finally {
      cli.close();
    }
    final ch = WsFrameChannel(ws, remoteId: host, pingInterval: pingInterval);
    try {
      await core.connect(ch);
    } catch (_) {
      if (!ch.isClosed) await ch.close();
      rethrow;
    }
  }

  void _onCierre(String motivo) {
    if (_cerrado) return;
    if (motivo == 'conexion_perdida') {
      unawaited(_reconectar());
    } else {
      _poner(WsEstado.cerrado);
    }
  }

  Future<void> _reconectar() async {
    if (_reconectando) return;
    _reconectando = true;
    _poner(WsEstado.reconectando);
    final reloj = Stopwatch()..start();
    try {
      while (!_cerrado) {
        if (reloj.elapsed >= ventana) {
          _poner(WsEstado.perdido);
          return;
        }
        await Future<void>.delayed(espera);
        if (_cerrado) return;
        try {
          await _abrir();
          _poner(WsEstado.conectado);
          return;
        } on ConexionRechazada catch (e) {
          if (!_reintentable(e.motivo)) {
            _poner(WsEstado.cerrado);
            return;
          }
        } on Exception {
          // Sin red o el anfitrion aun no esta accesible (SocketException,
          // WebSocketException, HttpException, TimeoutException): se reintenta.
        }
      }
    } finally {
      _reconectando = false;
    }
  }

  static bool _reintentable(String motivo) =>
      motivo == 'espera' ||
      motivo == 'sin_conexion' ||
      motivo == 'conexion_perdida';

  void _poner(WsEstado e) {
    if (_actual == e) return;
    _actual = e;
    if (!_estados.isClosed) _estados.add(e);
  }
}
