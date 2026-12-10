// Sala del anfitrion (plan §3.2-§3.5, B3.1). Dart puro: solo `dart:*`,
// `cryptography` (via secure_channel) y archivos puros de `lib/core/mesa/`.
//
// `HostCore` no sabe de sockets: recibe conexiones como [FrameChannel] y hace
// el saludo (hola -> clave), descifra `presentar`, reparte asientos y tokens,
// rechaza (version, llena, en_partida, codigo, espera), reconecta con token,
// quita asientos y vigila el tiempo con un reloj inyectable (se llama a
// [tick] desde fuera; la UI o el transporte real lo harán con un `Timer`).
//
// Incluye el minimo de partida que hace falta para probar la sala y la
// privacidad: [startGame] arranca un `TableGame`, aplica acciones de los
// asientos, descarta ids repetidos, difunde a cada asiento SOLO su vista y
// llama a `onSeatGone` en "Seguir sin X" y en "Quitar de la mesa". El asiento
// del propio anfitrion (`kHostSeatId`) no tiene canal: B3.2 lo conecta con
// [vistaDe] y [aplicarAccion].
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'frame_channel.dart';
import 'name_filter.dart' as filtro;
import 'protocol.dart';
import 'room_code.dart';
import 'secure_channel.dart';
import 'table_game.dart';

/// Devuelve `true` si el nombre no se admite (insultos...). Inyectable; por
/// defecto, el filtro de `name_filter.dart` (`nombreVetado`).
typedef NombreVetado = bool Function(String nombre);

/// Asientos como maximo, anfitrion incluido.
const int kMaxAsientos = 10;

/// Sin tramas ni pong durante este tiempo, el asiento pasa a desconectado.
const Duration kSinRespuesta = Duration(seconds: 15);

/// Plazo para completar `presentar` desde que se acepta la conexion. Cuenta
/// desde la aceptacion, no desde la ultima senal (el ping no lo prorroga).
const Duration kPlazoPresentar = Duration(seconds: 10);

/// Conexiones aceptadas sin asiento a la vez; las que sobran se cierran.
const int kMaxPendientes = 12;

/// Codigos fallidos seguidos desde una misma IP antes de pedir espera.
const int kFallosParaEspera = 5;

/// Duracion de la espera tras [kFallosParaEspera] fallos.
const Duration kEsperaPorFallos = Duration(seconds: 30);

/// Asiento del anfitrion.
const String kHostSeatId = 's0';

/// Colores de asiento (ARGB), asignados por orden al primer libre.
const List<int> kColoresAsiento = [
  0xFFE57373, 0xFF64B5F6, 0xFF81C784, 0xFFFFB74D, 0xFFBA68C8,
  0xFF4DB6AC, 0xFFF06292, 0xFFA1887F, 0xFFFFD54F, 0xFF90A4AE,
];

class _Seat {
  _Seat({
    required this.id,
    required this.name,
    required this.color,
    required this.token,
    required this.juegos,
    this.isHost = false,
  });

  final String id;
  final String name;
  final int color;
  String token;
  Map<String, int> juegos;
  final bool isHost;
  bool removed = false;
  _Conn? conn;
  final LinkedHashSet<String> accionesVistas = LinkedHashSet();

  bool get connected => isHost || conn != null;
}

class _Conn {
  _Conn(this.ch, this.lastSeen) : acceptedAt = lastSeen;
  final FrameChannel ch;
  final DateTime acceptedAt;
  DateTime lastSeen;
  SecureChannel? sec;
  _Seat? seat;
  bool closing = false;
  bool closed = false;
  int seq = 0;
  Future<void> chain = Future.value();
  Future<void> sendChain = Future.value();
  StreamSubscription<Frame>? framesSub;
  StreamSubscription<void>? aliveSub;
}

class _Fallos {
  int n = 0;
  DateTime? hasta;
}

/// Reglas de una partida de cualquier juego, sin tipos genericos.
abstract class _Run {
  String get gameId;
  int get gv;
  int get n;
  Vista vista(SeatId seat);
  String? apply(SeatId by, Accion a);
  void gone(SeatId seat);
}

class _RunImpl<S, A, V> implements _Run {
  _RunImpl(this.game, this.state);

  final TableGame<S, A, V> game;
  S state;

  @override
  int n = 0;

  @override
  String get gameId => game.gameId;

  @override
  int get gv => game.version;

  @override
  Vista vista(SeatId seat) {
    final json = game.viewToJson(game.viewFor(state, seat));
    var fase = '';
    var publico = <String, dynamic>{};
    var privado = <String, dynamic>{};
    if (json is Map) {
      final m = Map<String, dynamic>.from(json);
      if (m['fase'] is String) fase = m['fase'] as String;
      if (m['publico'] is Map && m['privado'] is Map) {
        publico = Map<String, dynamic>.from(m['publico'] as Map);
        privado = Map<String, dynamic>.from(m['privado'] as Map);
      } else {
        // La vista ya esta proyectada para este asiento: viaja entera.
        publico = m;
      }
    }
    return Vista(
      juego: game.gameId,
      gv: game.version,
      n: n,
      fase: fase,
      publico: publico,
      privado: privado,
    );
  }

  @override
  String? apply(SeatId by, Accion a) {
    if (a.juego != game.gameId || a.gv != game.version) return 'juego';
    final A action;
    try {
      action = game.actionFromJson({...a.datos, 't': a.tipoAccion});
    } on RejectedAction catch (e) {
      return e.reason;
    } catch (_) {
      return 'accion_mal_formada';
    }
    try {
      state = game.apply(state, by, action);
    } on RejectedAction catch (e) {
      return e.reason;
    }
    n++;
    return null;
  }

  @override
  void gone(SeatId seat) {
    state = game.onSeatGone(state, seat);
    n++;
  }
}

class HostCore {
  HostCore({
    required this.code,
    required String hostName,
    required Map<String, int> hostGames,
    DateTime Function()? clock,
    Random? random,
    NombreVetado? nombreVetado,
    MesaModo modo = MesaModo.puntos,
  })  : hostGames = Map.unmodifiable(hostGames),
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure(),
        _vetado = nombreVetado ?? filtro.nombreVetado,
        _modo = modo {
    _seats.add(_Seat(
      id: kHostSeatId,
      name: _limpiarNombreHost(hostName),
      color: kColoresAsiento.first,
      token: '',
      juegos: const {},
      isHost: true,
    ));
  }

  final RoomCode code;

  /// Juegos del anfitrion: id -> `gv`.
  final Map<String, int> hostGames;

  final DateTime Function() _clock;
  final Random _random;
  final NombreVetado _vetado;
  MesaModo _modo;

  final List<_Seat> _seats = [];
  final List<_Conn> _conns = [];
  final Map<String, _Fallos> _fallos = {};
  _Run? _run;
  bool _closed = false;
  int _nextSeat = 1;

  final _changes = StreamController<MesaInfo>.broadcast();
  final _viewChanges = StreamController<void>.broadcast(sync: true);

  // --- Lectura -------------------------------------------------------------

  /// Avisa (sin datos) cada vez que cambia el estado de la partida: arranque,
  /// accion aplicada, "Seguir sin X" o "Quitar". La vista propia del anfitrion
  /// se lee con [vistaDe].
  Stream<void> get viewChanges => _viewChanges.stream;

  /// Cambia cuando entra, sale, se conecta o se desconecta alguien.
  Stream<MesaInfo> get changes => _changes.stream;

  MesaInfo get mesaInfo => MesaInfo(
        asientos: [
          for (final s in _seats)
            Asiento(
              id: s.id,
              nombre: s.name,
              color: s.color,
              conectado: s.connected && !s.removed,
            ),
        ],
        juegosComunes: _juegosComunes(),
        modo: _modo,
        enPartida: _run != null,
        juego: _run?.gameId,
      );

  Roster get roster => Roster([
        for (final s in _seats)
          Seat(id: s.id, name: s.name, connected: s.connected && !s.removed),
      ]);

  bool get enPartida => _run != null;

  MesaModo get modo => _modo;

  set modo(MesaModo m) {
    _modo = m;
    _notificar();
  }

  /// Vista actual de [seat] (para el asiento propio del anfitrion), o null.
  Vista? vistaDe(SeatId seat) => _run?.vista(seat);

  // --- Conexiones ----------------------------------------------------------

  /// Atiende una conexion nueva. Su primera trama debe ser `hola`.
  void accept(FrameChannel ch) {
    if (_closed) {
      ch.close();
      return;
    }
    if (_conns.where((x) => x.seat == null && !x.closing).length >=
        kMaxPendientes) {
      ch.close();
      return;
    }
    final c = _Conn(ch, _clock());
    _conns.add(c);
    c.framesSub = ch.frames.listen(
      (f) {
        c.lastSeen = _clock();
        c.chain = c.chain.then((_) => _onFrame(c, f)).catchError((Object _) {
          return _cerrar(c, flush: false);
        });
      },
      onDone: () {
        c.chain = c.chain
            .then((_) => _cerrar(c, flush: false))
            .catchError((Object _) {});
      },
    );
    c.aliveSub = ch.alive.listen((_) => c.lastSeen = _clock());
  }

  /// Revisa los plazos: 15 s sin respuesta -> desconectado. Hay que llamarlo
  /// de vez en cuando (cada segundo basta).
  Future<void> tick() async {
    final now = _clock();
    final vencidas = [
      for (final c in _conns)
        if (!c.closing &&
            (now.difference(c.lastSeen) >= kSinRespuesta ||
                (c.seat == null &&
                    now.difference(c.acceptedAt) >= kPlazoPresentar)))
          c,
    ];
    _purgarFallos(now);
    for (final c in vencidas) {
      await _cerrar(c, flush: false);
    }
  }

  void _purgarFallos(DateTime now) {
    _fallos.removeWhere((_, f) {
      final hasta = f.hasta;
      return hasta != null && !now.isBefore(hasta);
    });
  }

  /// Espera a que se procesen las tramas ya entregadas (para pruebas).
  Future<void> settled() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
      for (final c in List.of(_conns)) {
        await c.chain;
        await c.sendChain;
      }
    }
  }

  /// Cierra la mesa: avisa a todos y corta las conexiones.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final c in List.of(_conns)) {
      if (c.seat != null) await _enviar(c, const Fin(motivo: 'mesa_cerrada'));
      await _cerrar(c);
    }
    await _changes.close();
    await _viewChanges.close();
  }

  // --- Acciones del anfitrion -----------------------------------------------

  /// "Quitar de la mesa". En sala quita el asiento; en partida lo deja fuera
  /// (desconectado y sin token) y llama a `onSeatGone`.
  Future<void> quitar(SeatId seatId) async {
    final s = _buscar(seatId);
    if (s == null || s.isHost || s.removed) return;
    final c = s.conn;
    s.token = '';
    if (_run != null) {
      s.removed = true;
      _run!.gone(s.id);
    } else {
      _seats.remove(s);
    }
    if (c != null) {
      c.seat = null;
      s.conn = null;
      await _enviar(c, const Quitado());
      await _cerrar(c);
    }
    _notificar();
    _difundirVistas();
  }

  /// "Seguir sin X": las reglas apartan al asiento; sigue en la mesa y, si
  /// vuelve con su token, recupera su vista.
  void seguirSin(SeatId seatId) {
    final s = _buscar(seatId);
    if (_run == null || s == null || s.isHost || s.removed) return;
    _run!.gone(s.id);
    _difundirVistas();
  }

  /// Arranca una partida. El juego debe estar en [juegosComunes].
  void startGame<S, A, V>(
    TableGame<S, A, V> game, {
    TableConfig config = const TableConfig(),
    Random? rng,
  }) {
    if (_run != null) throw StateError('ya hay una partida');
    if (!_juegosComunes().contains(game.gameId) ||
        hostGames[game.gameId] != game.version) {
      throw StateError('${game.gameId} no es un juego comun de la mesa');
    }
    final seats = [
      for (final s in _seats)
        if (!s.removed) Seat(id: s.id, name: s.name, connected: s.connected),
    ];
    _run = _RunImpl<S, A, V>(
      game,
      game.start(config, List.unmodifiable(seats), rng ?? _random),
    );
    _notificar();
    _difundirVistas();
  }

  /// Termina la partida y vuelve a la sala.
  void endGame() {
    if (_run == null) return;
    _run = null;
    _seats.removeWhere((s) => s.removed);
    _notificar();
  }

  /// Aplica una accion de [by]. Devuelve el motivo si se rechaza, o null si se
  /// aplica o si el id estaba repetido (se descarta sin respuesta).
  String? aplicarAccion(SeatId by, Accion a) {
    final run = _run;
    final s = _buscar(by);
    if (run == null) return 'sin_partida';
    if (s == null || s.removed) return 'asiento_desconocido';
    if (s.accionesVistas.contains(a.id)) return null;
    s.accionesVistas.add(a.id);
    if (s.accionesVistas.length > 256) {
      s.accionesVistas.remove(s.accionesVistas.first);
    }
    final motivo = run.apply(by, a);
    if (motivo == null) _difundirVistas();
    return motivo;
  }

  // --- Manejo de tramas ------------------------------------------------------

  Future<void> _onFrame(_Conn c, Frame f) async {
    if (c.closing) return;
    if ((f is TextFrame && f.text.length > kMaxTextoSaludo) ||
        (f is BinaryFrame && f.bytes.length > kMaxTramaBinaria)) {
      return _cerrar(c, flush: false);
    }
    if (c.sec == null) return _onHola(c, f);
    return _onCifrada(c, f);
  }

  Future<void> _onHola(_Conn c, Frame f) async {
    if (f is! TextFrame) return _cerrar(c, flush: false);
    final MesaEnvelope env;
    try {
      env = decodeClear(f.text);
    } on ProtocolException catch (e) {
      if (e.error == ProtocolError.versionNoSoportada) {
        return _rechazar(c, RechazoMotivo.version);
      }
      return _cerrar(c, flush: false);
    }
    final hola = env.msg;
    if (hola is! Hola) return _cerrar(c, flush: false);
    if (_bloqueado(c.ch.remoteId)) {
      return _rechazar(c, RechazoMotivo.espera);
    }
    if (!hola.soportaV1) return _rechazar(c, RechazoMotivo.version);

    final Uint8List pk;
    try {
      pk = base64.decode(hola.pk);
    } on FormatException {
      return _cerrar(c, flush: false);
    }
    final mine = await SecureChannel.newKeyPair();
    try {
      c.sec = await SecureChannel.establish(
        local: mine.keyPair,
        remotePublicKey: pk,
        code: code.letters,
        isHost: true,
      );
    } on SecureChannelException {
      return _cerrar(c, flush: false);
    }
    await _enviarClaro(
      c,
      Clave(cs: kCipherSuite, pk: base64.encode(mine.publicKey)),
    );
  }

  Future<void> _onCifrada(_Conn c, Frame f) async {
    if (f is! BinaryFrame) return _cerrar(c, flush: false);
    final Uint8List plano;
    try {
      plano = await c.sec!.open(f.bytes);
    } on SecureChannelException {
      if (c.seat == null) {
        _registrarFallo(c.ch.remoteId);
        return _rechazar(c, RechazoMotivo.codigo);
      }
      return _cerrar(c, flush: false);
    }
    final MesaEnvelope env;
    try {
      env = decodeSecure(plano);
    } on ProtocolException {
      return _cerrar(c, flush: false);
    }
    final msg = env.msg;
    if (c.seat == null) {
      // Descifro bien: el codigo era el correcto.
      _fallos.remove(c.ch.remoteId);
      if (msg is Presentar) return _onPresentar(c, msg);
      return _cerrar(c, flush: false);
    }
    if (msg is Accion) {
      final motivo = aplicarAccion(c.seat!.id, msg);
      if (motivo != null) {
        await _enviar(c, ErrorAccion(id: msg.id, motivo: motivo));
      }
    } else if (msg is Adios) {
      final s = c.seat!;
      if (_run == null) _seats.remove(s);
      await _cerrar(c, flush: false);
    }
    // Cualquier otro tipo de un asiento ya sentado se ignora.
  }

  Future<void> _onPresentar(_Conn c, Presentar p) async {
    // 1) Reconexion con token valido: conserva el asiento, incluso en partida.
    final token = p.token;
    if (token != null && token.isNotEmpty) {
      for (final s in _seats) {
        if (!s.isHost && !s.removed && s.token == token) {
          return _reconectar(c, s, p);
        }
      }
    }
    // 2) Entrada nueva.
    if (_run != null) return _rechazar(c, RechazoMotivo.enPartida);
    if (_seats.length >= kMaxAsientos) {
      return _rechazar(c, RechazoMotivo.llena);
    }
    final nombre = normalizarNombre(p.nombre, [for (final s in _seats) s.name]);
    if (nombre == null) return _fin(c, 'nombre_invalido');
    if (_vetado(nombre)) {
      return _fin(c, 'nombre_no_permitido');
    }
    final s = _Seat(
      id: 's${_nextSeat++}',
      name: nombre,
      color: _colorLibre(),
      token: _nuevoToken(),
      juegos: Map.of(p.juegos),
    )
      ..conn = c;
    _seats.add(s);
    c.seat = s;
    await _enviar(c, Bienvenida(asiento: s.id, token: s.token));
    _notificar();
  }

  Future<void> _reconectar(_Conn c, _Seat s, Presentar p) async {
    final old = s.conn;
    s.juegos = Map.of(p.juegos);
    s.conn = c;
    c.seat = s;
    if (old != null) {
      old.seat = null;
      await _cerrar(old, flush: false);
    }
    await _enviar(c, Bienvenida(asiento: s.id, token: s.token));
    _notificar();
    final run = _run;
    if (run != null) await _enviar(c, run.vista(s.id));
  }

  // --- Ayudas ----------------------------------------------------------------

  _Seat? _buscar(SeatId id) {
    for (final s in _seats) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<String> _juegosComunes() {
    final out = <String>[
      for (final e in hostGames.entries)
        if (_seats.every((s) => s.isHost || s.removed || s.juegos[e.key] == e.value))
          e.key,
    ]..sort();
    return out;
  }

  int _colorLibre() {
    final usados = {for (final s in _seats) s.color};
    for (final c in kColoresAsiento) {
      if (!usados.contains(c)) return c;
    }
    return kColoresAsiento[_seats.length % kColoresAsiento.length];
  }

  String _nuevoToken() {
    final bytes = Uint8List.fromList(
      List.generate(16, (_) => _random.nextInt(256)),
    );
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static String _limpiarNombreHost(String n) =>
      normalizarNombre(n, const []) ?? 'Anfitrion';

  bool _bloqueado(String remote) {
    final f = _fallos[remote];
    final hasta = f?.hasta;
    if (hasta == null) return false;
    if (_clock().isBefore(hasta)) return true;
    _fallos.remove(remote);
    return false;
  }

  void _registrarFallo(String remote) {
    final f = _fallos.putIfAbsent(remote, _Fallos.new);
    f.n++;
    if (f.n >= kFallosParaEspera) f.hasta = _clock().add(kEsperaPorFallos);
  }

  Future<void> _enviarClaro(_Conn c, MesaMessage m) async {
    try {
      await c.ch.send(TextFrame(encodeClear(m)));
    } on StateError {
      // La conexion ya estaba cerrada.
    }
  }

  Future<void> _rechazar(_Conn c, RechazoMotivo motivo) async {
    await _enviarClaro(c, Rechazo(motivo));
    await _cerrar(c, flush: false);
  }

  Future<void> _fin(_Conn c, String motivo) async {
    await _enviar(c, Fin(motivo: motivo));
    await _cerrar(c);
  }

  /// Cifra y envia en orden (el contador del canal exige el orden exacto).
  Future<void> _enviar(_Conn c, MesaMessage m) {
    final sec = c.sec;
    if (sec == null || c.closing) return Future.value();
    return c.sendChain = c.sendChain.then((_) async {
      if (c.closed) return;
      final sellado = await sec.seal(encodeSecure(m, seq: c.seq++));
      await c.ch.send(BinaryFrame(sellado));
    }).catchError((Object _) {});
  }

  /// Cierra una conexion. Con [flush], antes se envia lo ya encolado.
  Future<void> _cerrar(_Conn c, {bool flush = true}) async {
    if (c.closing) return;
    c.closing = true;
    if (flush) await c.sendChain;
    c.closed = true;
    await c.framesSub?.cancel();
    await c.aliveSub?.cancel();
    try {
      await c.ch.close();
    } catch (_) {}
    _conns.remove(c);
    final s = c.seat;
    c.seat = null;
    if (s != null && s.conn == c) {
      s.conn = null;
      _notificar();
    }
  }

  void _notificar() {
    if (_closed) return;
    final info = mesaInfo;
    for (final c in List.of(_conns)) {
      if (c.seat != null) _enviar(c, info);
    }
    _changes.add(info);
  }

  void _difundirVistas() {
    final run = _run;
    if (run == null) return;
    for (final c in List.of(_conns)) {
      final s = c.seat;
      if (s != null) _enviar(c, run.vista(s.id));
    }
    if (!_viewChanges.isClosed) _viewChanges.add(null);
  }
}
