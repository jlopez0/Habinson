// Canal de tramas sobre un WebSocket de dart:io (plan §3.4, B4.1). Dart puro:
// solo `dart:*` y archivos puros de `lib/core/mesa/`.
//
// Lo usan [WsHost] (lado del anfitrion) y [WsClient] (lado del invitado). Una
// trama de texto del WebSocket es un [TextFrame] (saludo en claro) y una
// binaria, un [BinaryFrame] (mensaje cifrado).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'frame_channel.dart';

/// Puerto por defecto de la Mesa (D31). Es parte del contrato del protocolo.
const int kMesaPort = 47321;

/// Puertos de reserva tras [kMesaPort]: 47322 y 47323 si el anterior esta
/// ocupado.
const int kMesaPortReserva = 2;

/// Intervalo del ping de `dart:io` (§3.5). Si el otro extremo no contesta con
/// su pong en el intervalo siguiente, `dart:io` cierra el socket (~10 s).
const Duration kPingInterval = Duration(seconds: 5);

class WsFrameChannel implements FrameChannel {
  WsFrameChannel(
    this._ws, {
    required this.remoteId,
    Duration pingInterval = kPingInterval,
    this.maxTexto,
    this.maxBinaria,
  }) {
    _ws.pingInterval = pingInterval;
    _sub = _ws.listen(
      (Object? data) {
        if (_in.isClosed) return;
        final tam = data is String
            ? data.length
            : data is List<int>
                ? data.length
                : 0;
        final tope = data is String ? maxTexto : maxBinaria;
        if (tope != null && tam > tope) {
          // Trama desmedida: se corta la conexion sin entregarla.
          unawaited(close());
          return;
        }
        if (data is String) {
          _in.add(TextFrame(data));
        } else if (data is List<int>) {
          _in.add(BinaryFrame(
            data is Uint8List ? data : Uint8List.fromList(data),
          ));
        }
      },
      onError: (Object _) {},
      onDone: () => _terminar(),
    );
    // `dart:io` no expone los pong. Pero cierra el socket si el otro extremo
    // no contesta a dos pings seguidos, asi que mientras el socket siga
    // abierto el otro extremo esta vivo: se avisa cada segundo para que el
    // plazo de 15 s de `HostCore.tick` no desconecte a un invitado callado.
    _vida = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed && !_alive.isClosed) _alive.add(null);
    });
  }

  final WebSocket _ws;

  /// Tamano maximo de una trama de texto / binaria recibida (null = sin tope).
  final int? maxTexto;
  final int? maxBinaria;
  late final StreamSubscription<dynamic> _sub;
  late final Timer _vida;
  final _in = StreamController<Frame>();
  final _alive = StreamController<void>.broadcast();
  bool _closed = false;

  @override
  final String remoteId;

  /// Intervalo de ping del socket (para pruebas y diagnostico).
  Duration? get pingInterval => _ws.pingInterval;

  @override
  Stream<Frame> get frames => _in.stream;

  @override
  Stream<void> get alive => _alive.stream;

  @override
  bool get isClosed => _closed || _ws.readyState != WebSocket.open;

  @override
  Future<void> send(Frame frame) async {
    if (isClosed) throw StateError('canal cerrado');
    switch (frame) {
      case TextFrame(:final text):
        _ws.add(text);
      case BinaryFrame(:final bytes):
        _ws.add(bytes);
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _vida.cancel();
    try {
      // Si el otro extremo no completa el cierre, no esperamos mas de 2 s.
      await _ws.close(WebSocketStatus.normalClosure).timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          );
    } catch (_) {}
    _terminar();
  }

  void _terminar() {
    _closed = true;
    _vida.cancel();
    // Sin esperar: el future de `close()` de un controller sin oyente no
    // termina hasta que alguien escuche.
    if (!_in.isClosed) unawaited(_in.close());
    if (!_alive.isClosed) unawaited(_alive.close());
    unawaited(_sub.cancel());
  }
}
