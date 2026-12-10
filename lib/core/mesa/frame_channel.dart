// Canal de tramas abstracto (plan §3.6, B3.1). Dart puro: solo `dart:*`.
//
// El anfitrion y el invitado hablan sobre esta interfaz y no saben si debajo
// hay un WebSocket (B4) o una pareja en memoria (tests y UI). Una trama es de
// texto (saludo en claro: hola, clave, rechazo) o binaria (frame cifrado por
// `SecureChannel`).
import 'dart:async';
import 'dart:typed_data';

/// Tamano maximo de una trama de texto (el saludo en claro).
const int kMaxTextoSaludo = 4096;

/// Tamano maximo de una trama binaria (un mensaje cifrado).
const int kMaxTramaBinaria = 64 * 1024;

sealed class Frame {
  const Frame();
}

/// Trama de texto: solo el saludo en claro.
class TextFrame extends Frame {
  const TextFrame(this.text);
  final String text;
}

/// Trama binaria: un mensaje cifrado (`contador || cifrado || mac`).
class BinaryFrame extends Frame {
  const BinaryFrame(this.bytes);
  final Uint8List bytes;
}

/// Un extremo de una conexion de la Mesa.
abstract class FrameChannel {
  /// Identifica al otro extremo para limitar intentos (la IP en B4).
  String get remoteId;

  /// Tramas recibidas. Termina (onDone) cuando la conexion se cierra.
  Stream<Frame> get frames;

  /// Pruebas de vida del transporte que no son tramas (el pong del ping de
  /// `dart:io`, B4). Cualquier trama recibida ya cuenta como vida.
  Stream<void> get alive;

  /// Envia una trama. Falla con [StateError] si el canal esta cerrado.
  Future<void> send(Frame frame);

  /// Cierra el canal; [frames] termina en los dos extremos.
  Future<void> close();

  bool get isClosed;
}

/// Extremo de una pareja en memoria. Entrega asincrona, en orden.
class MemoryFrameChannel implements FrameChannel {
  MemoryFrameChannel._(this.remoteId);

  /// Crea la pareja `(anfitrion, invitado)`. [remoteIdOfGuest] es lo que ve el
  /// anfitrion como identidad del invitado (p. ej. su IP).
  static (MemoryFrameChannel, MemoryFrameChannel) pair({
    String remoteIdOfGuest = 'invitado',
    String remoteIdOfHost = 'anfitrion',
  }) {
    final host = MemoryFrameChannel._(remoteIdOfGuest);
    final guest = MemoryFrameChannel._(remoteIdOfHost);
    host._peer = guest;
    guest._peer = host;
    return (host, guest);
  }

  @override
  final String remoteId;

  late final MemoryFrameChannel _peer;
  final _in = StreamController<Frame>();
  final _alive = StreamController<void>.broadcast();
  bool _closed = false;

  @override
  Stream<Frame> get frames => _in.stream;

  @override
  Stream<void> get alive => _alive.stream;

  @override
  bool get isClosed => _closed;

  @override
  Future<void> send(Frame frame) async {
    if (_closed) throw StateError('canal cerrado');
    if (!_peer._in.isClosed) _peer._in.add(frame);
  }

  /// Simula un pong del transporte en el otro extremo.
  void signalAliveToPeer() => _peer._alive.add(null);

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _peer._closeIncoming();
    await _in.close();
  }

  void _closeIncoming() {
    if (_closed) return;
    _closed = true;
    _in.close();
  }
}
