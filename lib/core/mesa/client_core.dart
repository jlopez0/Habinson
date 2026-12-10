// Invitado de la Mesa (plan §3.4-§3.5, B3.2). Dart puro: solo `dart:*`,
// `cryptography` (via secure_channel) y archivos puros de `lib/core/mesa/`.
//
// `ClientCore` no sabe de sockets: habla sobre un [FrameChannel]. Hace el
// saludo (hola -> clave), se presenta (nombre, token, juegos) y espera la
// bienvenida. Despues guarda la ultima `mesa` y la ultima `vista` (instantanea
// completa, nunca diferencias), envia acciones con un id unico y avisa de los
// `error_accion`. Si el canal se pierde sin `fin` ni `quitado`, el cierre es
// `conexion_perdida` y se puede volver a llamar a [connect] con un canal nuevo:
// reutiliza el token y el anfitrion devuelve la vista actual.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'frame_channel.dart';
import 'protocol.dart';
import 'room_code.dart';
import 'secure_channel.dart';

/// El anfitrion no deja entrar (rechazo, `fin` antes de la bienvenida) o la
/// conexion se cierra antes de sentarse. [motivo] es el `wire` del rechazo
/// (`version`, `llena`, `en_partida`, `codigo`, `espera`), el motivo del `fin`
/// (`nombre_invalido`, `nombre_no_permitido`...) o `sin_conexion`.
class ConexionRechazada implements Exception {
  const ConexionRechazada(this.motivo);

  final String motivo;

  @override
  String toString() => 'ConexionRechazada: $motivo';
}

enum ClientEstado { inicial, conectando, enMesa, cerrado }

/// Reconstruye el JSON de la vista que entiende `TableGame.viewFromJson` a
/// partir del mensaje `vista`.
///
/// Convencion (la misma que `HostCore`): si el juego devuelve
/// `{fase, publico, privado}`, `privado` viaja no vacio y se reconstruye
/// entero; si devuelve ya la vista proyectada para el asiento (cifras,
/// Infiltrado), viaja entera en `publico` y `privado` va vacio.
Map<String, dynamic> vistaAJson(Vista v) {
  if (v.privado.isEmpty) return v.publico;
  return {'fase': v.fase, 'publico': v.publico, 'privado': v.privado};
}

class ClientCore {
  ClientCore({
    required this.code,
    required this.nombre,
    required Map<String, int> juegos,
    String? token,
    this.app = '1.0.0+1',
    Random? random,
  })  : juegos = Map.unmodifiable(juegos),
        _token = token,
        _random = random ?? Random.secure();

  final RoomCode code;
  final String nombre;

  /// Juegos instalados: id -> `gv`.
  final Map<String, int> juegos;
  final String app;
  final Random _random;

  String? _token;
  String? _asiento;
  MesaInfo? _mesa;
  Vista? _vista;
  ClientEstado _estado = ClientEstado.inicial;
  String? _motivoCierre;

  FrameChannel? _ch;
  SecureChannel? _sec;
  SecureKeyPair? _kp;
  Completer<void>? _bienvenida;
  StreamSubscription<Frame>? _sub;
  int _seq = 0;
  int _idN = 0;
  Future<void> _chain = Future.value();
  Future<void> _sendChain = Future.value();

  final _mesas = StreamController<MesaInfo>.broadcast(sync: true);
  final _vistas = StreamController<Vista>.broadcast(sync: true);
  final _errores = StreamController<ErrorAccion>.broadcast(sync: true);
  final _cierres = StreamController<String>.broadcast(sync: true);

  // --- Lectura -------------------------------------------------------------

  /// Asiento (`s1`...), una vez recibida la bienvenida.
  String? get asiento => _asiento;

  /// Token de reconexion; `null` tras "Quitar de la mesa".
  String? get token => _token;

  /// Ultima `mesa` recibida.
  MesaInfo? get mesa => _mesa;

  /// Ultima `vista` recibida (instantanea completa).
  Vista? get vista => _vista;

  ClientEstado get estado => _estado;

  /// Por que se cerro la ultima conexion: `quitado`, `mesa_cerrada` (u otro
  /// motivo de `fin`), `conexion_perdida` o `salio`.
  String? get motivoCierre => _motivoCierre;

  /// Canal actual (para que el transporte o los tests lo corten).
  FrameChannel? get canal => _ch;

  Stream<MesaInfo> get mesas => _mesas.stream;
  Stream<Vista> get vistas => _vistas.stream;

  /// Acciones rechazadas por las reglas (`error_accion`).
  Stream<ErrorAccion> get errores => _errores.stream;

  /// Emite el motivo cada vez que se cierra la conexion tras sentarse.
  Stream<String> get cierres => _cierres.stream;

  // --- Conexion ------------------------------------------------------------

  /// Saluda por [ch], se presenta y espera la bienvenida. Con token guardado,
  /// recupera el asiento. Lanza [ConexionRechazada] si no entra.
  Future<void> connect(FrameChannel ch) async {
    if (_estado == ClientEstado.conectando || _estado == ClientEstado.enMesa) {
      throw StateError('ya hay una conexion abierta');
    }
    _estado = ClientEstado.conectando;
    _motivoCierre = null;
    _ch = ch;
    _sec = null;
    _seq = 0;
    _chain = Future.value();
    _sendChain = Future.value();
    final espera = _bienvenida = Completer<void>();
    _sub = ch.frames.listen(
      (f) {
        _chain = _chain.then((_) => _onFrame(f)).catchError((Object _) {
          return _cerrarConexion('protocolo', cerrarCanal: true);
        });
      },
      onDone: () {
        _chain = _chain
            .then((_) => _cerrarConexion('conexion_perdida'))
            .catchError((Object _) {});
      },
    );
    final kp = _kp = await SecureChannel.newKeyPair();
    try {
      await ch.send(TextFrame(encodeClear(Hola(
        app: app,
        protos: const [kProtocolVersion],
        cs: const [kCipherSuite],
        pk: base64.encode(kp.publicKey),
      ))));
    } on StateError {
      await _cerrarConexion('conexion_perdida');
    }
    return espera.future;
  }

  /// Envia una accion de este asiento. Devuelve su id. Con [id] se puede
  /// repetir una accion (el anfitrion descarta ids repetidos).
  Future<String> enviarAccion({
    required String juego,
    required int gv,
    required String tipo,
    Map<String, dynamic> datos = const {},
    String? id,
  }) async {
    final aid = id ?? _nuevoId();
    await _enviar(Accion(
      id: aid,
      juego: juego,
      gv: gv,
      tipoAccion: tipo,
      datos: datos,
    ));
    return aid;
  }

  /// Se va de la mesa (`adios`) y cierra el canal.
  Future<void> salir() async {
    if (_estado != ClientEstado.enMesa) return;
    await _enviar(const Adios());
    await _sendChain;
    await _cerrarConexion('salio', cerrarCanal: true);
  }

  /// Espera a que se procesen las tramas ya entregadas (para pruebas).
  Future<void> settled() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
      await _chain;
      await _sendChain;
    }
  }

  /// Cierra la conexion (si la hay) y los streams.
  Future<void> close() async {
    if (_estado == ClientEstado.conectando || _estado == ClientEstado.enMesa) {
      await _cerrarConexion('salio', cerrarCanal: true);
    }
    if (_mesas.isClosed) return;
    await _mesas.close();
    await _vistas.close();
    await _errores.close();
    await _cierres.close();
  }

  // --- Tramas ----------------------------------------------------------------

  Future<void> _onFrame(Frame f) async {
    if (_estado == ClientEstado.cerrado) return;
    // Texto = saludo en claro (clave o rechazo, tambien tras la clave: el
    // rechazo `codigo` llega cuando el anfitrion no descifra el `presentar`).
    if (f is TextFrame) return _onClaro(f);
    if (_sec == null) {
      return _fallarEntrada(const ConexionRechazada('sin_conexion'));
    }
    return _onCifrada(f);
  }

  Future<void> _onClaro(TextFrame f) async {
    final MesaEnvelope env;
    try {
      env = decodeClear(f.text);
    } on ProtocolException {
      return _fallarEntrada(const ConexionRechazada('sin_conexion'));
    }
    final msg = env.msg;
    if (msg is Rechazo) {
      return _fallarEntrada(ConexionRechazada(msg.motivo.wire));
    }
    if (msg is! Clave || _sec != null) {
      return _fallarEntrada(const ConexionRechazada('sin_conexion'));
    }
    try {
      _sec = await SecureChannel.establish(
        local: _kp!.keyPair,
        remotePublicKey: base64.decode(msg.pk),
        code: code.letters,
        isHost: false,
      );
    } on SecureChannelException {
      return _fallarEntrada(const ConexionRechazada('sin_conexion'));
    } on FormatException {
      return _fallarEntrada(const ConexionRechazada('sin_conexion'));
    }
    await _enviar(Presentar(nombre: nombre, token: _token, juegos: juegos));
  }

  Future<void> _onCifrada(Frame f) async {
    if (f is! BinaryFrame) return _cerrarConexion('protocolo', cerrarCanal: true);
    final Uint8List plano;
    try {
      plano = await _sec!.open(f.bytes);
    } on SecureChannelException {
      return _cerrarConexion('protocolo', cerrarCanal: true);
    }
    final MesaMessage msg;
    try {
      msg = decodeSecure(plano).msg;
    } on ProtocolException {
      return _cerrarConexion('protocolo', cerrarCanal: true);
    }
    switch (msg) {
      case Bienvenida(:final asiento, :final token):
        _asiento = asiento;
        _token = token;
        _estado = ClientEstado.enMesa;
        final b = _bienvenida;
        if (b != null && !b.isCompleted) b.complete();
      case final MesaInfo m:
        _mesa = m;
        if (!_mesas.isClosed) _mesas.add(m);
      case final Vista v:
        _vista = v;
        if (!_vistas.isClosed) _vistas.add(v);
      case final ErrorAccion e:
        if (!_errores.isClosed) _errores.add(e);
      case Quitado():
        _token = null;
        await _cerrarConexion('quitado', cerrarCanal: true);
      case Fin(:final motivo):
        if (_estado != ClientEstado.enMesa) {
          return _fallarEntrada(ConexionRechazada(motivo));
        }
        await _cerrarConexion(motivo, cerrarCanal: true);
      default:
        // Lo que no toca a un invitado se ignora.
        break;
    }
  }

  // --- Ayudas ----------------------------------------------------------------

  /// Cifra y envia en orden (el contador del canal exige el orden exacto).
  Future<void> _enviar(MesaMessage m) {
    final sec = _sec;
    final ch = _ch;
    if (sec == null || ch == null || _estado == ClientEstado.cerrado) {
      return Future.value();
    }
    return _sendChain = _sendChain.then((_) async {
      final sellado = await sec.seal(encodeSecure(m, seq: _seq++));
      await ch.send(BinaryFrame(sellado));
    }).catchError((Object _) {});
  }

  /// Falla la conexion antes de la bienvenida.
  Future<void> _fallarEntrada(ConexionRechazada e) async {
    final b = _bienvenida;
    if (b != null && !b.isCompleted) b.completeError(e);
    await _cerrarConexion(null, cerrarCanal: true);
  }

  /// Cierra la conexion actual. Con [motivo] y tras sentarse, lo emite en
  /// [cierres].
  Future<void> _cerrarConexion(String? motivo, {bool cerrarCanal = false}) async {
    if (_estado == ClientEstado.cerrado) return;
    final estabaEnMesa = _estado == ClientEstado.enMesa;
    _estado = ClientEstado.cerrado;
    final b = _bienvenida;
    if (b != null && !b.isCompleted) {
      b.completeError(ConexionRechazada(motivo ?? 'sin_conexion'));
    }
    if (estabaEnMesa && motivo != null) {
      _motivoCierre = motivo;
      if (!_cierres.isClosed) _cierres.add(motivo);
    }
    final sub = _sub;
    _sub = null;
    await sub?.cancel();
    final ch = _ch;
    if (cerrarCanal && ch != null) {
      try {
        await ch.close();
      } catch (_) {}
    }
  }

  String _nuevoId() {
    final bytes = List.generate(8, (_) => _random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$hex-${_idN++}';
  }
}
