// Controlador de la Mesa (plan B6.1, D29 y D31). Riverpod.
//
// Une la sala del anfitrion (`HostSession`) o el invitado (`ClientCore`) con la
// UI: un unico estado (`MesaState`), el token de reconexion guardado 2 h y la
// pantalla encendida solo en el anfitrion con la sala abierta. La red, el
// almacen y la pantalla son inyectables; en tests, `MesaRedMemoria`.
//
// Nada de lo que pasa por aqui se guarda salvo el token propio y el ultimo
// nombre (`mesa.token.v1`, `mesa.nombre.v1`); nunca nombres de otros jugadores.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../consequences/consequences.dart';
import '../storage.dart';
import 'client_core.dart';
import 'host_session.dart';
import 'memory_transport.dart';
import 'mesa_flag.dart';
import 'mesa_red_ws.dart';
import 'mesa_state.dart';
import 'protocol.dart';
import 'room_code.dart';
import 'table_game.dart';

// --- Dependencias inyectables ----------------------------------------------------

/// La red de la Mesa: sockets reales (B4.1). Con la Mesa apagada nadie la lee
/// (el controlador la pide al usarla); en tests, `MesaRedMemoria`.
final mesaRedProvider = Provider<MesaRed>((ref) => MesaRedWs());

/// Solo se guarda el token propio y el ultimo nombre.
final mesaAlmacenProvider = Provider<MesaAlmacen>(
  (ref) => PreferenciasMesaAlmacen(ref.watch(sharedPreferencesProvider)),
);

/// Pantalla encendida (`wakelock_plus`).
final pantallaEncendidaProvider =
    Provider<PantallaEncendida>((ref) => const WakelockPlusPantalla());

final mesaRelojProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Un tick por segundo para que el anfitrion revise los plazos (15 s sin
/// respuesta = sin conexion). Inyectable para probarlo sin esperar.
final mesaTickProvider = Provider<Stream<void>>(
  (ref) => Stream<void>.periodic(const Duration(seconds: 1)),
);

final mesaControllerProvider = NotifierProvider<MesaController, MesaState>(
  MesaController.new,
);

class PreferenciasMesaAlmacen implements MesaAlmacen {
  const PreferenciasMesaAlmacen(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? leer(String clave) => _prefs.getString(clave);

  @override
  Future<void> escribir(String clave, String valor) =>
      _prefs.setString(clave, valor);

  @override
  Future<void> borrar(String clave) => _prefs.remove(clave);
}

class WakelockPlusPantalla implements PantallaEncendida {
  const WakelockPlusPantalla();

  @override
  Future<void> encender() => WakelockPlus.enable();

  @override
  Future<void> apagar() => WakelockPlus.disable();
}

// --- Controlador -----------------------------------------------------------------

class MesaController extends Notifier<MesaState> {
  // La red se lee al usarla: sin ella enchufada (Mesa apagada) el controlador
  // sigue pudiendo existir.
  late final MesaRed _red = ref.read(mesaRedProvider);
  late MesaAlmacen _almacen;
  late PantallaEncendida _pantalla;
  late DateTime Function() _reloj;
  late Stream<void> _tick;
  bool _vivo = true;

  // Anfitrion.
  MesaAnfitrionAbierto? _abierta;
  HostSession? _sesion;
  bool _avisoEnFichas = false;
  String? _direccion;
  bool _encendida = false;
  StreamSubscription<MesaInfo>? _subCambios;
  StreamSubscription<void>? _subTick;

  // Invitado.
  ClientCore? _cliente;
  MesaEnlace? _enlace;
  StreamSubscription<MesaEnlaceEstado>? _subEnlace;
  RoomCode? _codigoMesa;
  String? _juegoActual;
  bool _saliendo = false;
  final List<StreamSubscription<Object?>> _subsCliente = [];

  @override
  MesaState build() {
    _almacen = ref.read(mesaAlmacenProvider);
    _pantalla = ref.read(pantallaEncendidaProvider);
    _reloj = ref.read(mesaRelojProvider);
    _tick = ref.read(mesaTickProvider);
    ref.onDispose(_liberar);
    _purgarTokenCaducado();
    return const MesaSinMesa();
  }

  // --- Lectura -------------------------------------------------------------------

  /// Sala del anfitrion (para la UI de la sala: "Quitar", "Seguir sin").
  HostSession? get sesion => _sesion;

  /// Invitado actual (para `ClientTransport` y la UI).
  ClientCore? get cliente => _cliente;

  String? nombreGuardado() => _almacen.leer(kMesaNombreKey);

  /// Token guardado de la mesa [codigo], si sigue vigente. Si caduco, lo borra.
  MesaTokenGuardado? tokenVigente(String codigo) {
    final t = MesaTokenGuardado.decode(_almacen.leer(kMesaTokenKey));
    if (t == null) return null;
    if (!t.vigente(_reloj())) {
      unawaited(_almacen.borrar(kMesaTokenKey));
      return null;
    }
    final pedido = RoomCode.parse(codigo)?.format() ?? codigo.toUpperCase();
    return t.codigo == pedido ? t : null;
  }

  // --- Anfitrion -----------------------------------------------------------------

  /// Abre una mesa. Con la Mesa apagada, o si ya hay una, no hace nada.
  Future<void> abrir({
    required String nombre,
    required ConsequenceMode modo,
    required Map<String, int> juegos,
  }) async {
    if (!ref.read(mesaEnabledProvider) || !_libre) return;
    _poner(const MesaCreando(MesaRol.anfitrion));
    final limpio = nombre.trim();
    try {
      final abierta = await _red.abrir(
        nombre: limpio,
        juegos: juegos,
        modo: modoDeMesa(modo),
      );
      if (!_vivo) {
        unawaited(abierta.cerrar());
        return;
      }
      final sesion = abierta.session;
      _abierta = abierta;
      _sesion = sesion;
      _avisoEnFichas = mesaAvisaFichas(modo);
      _direccion = abierta.direccion;
      _subCambios = sesion.changes.listen(_onCambiosAnfitrion);
      _subTick = _tick.listen((_) {
        unawaited(sesion.tick().catchError((Object _) {}));
      });
      await _encender();
      unawaited(_almacen.escribir(kMesaNombreKey, limpio));
      _poner(MesaSala(
        rol: MesaRol.anfitrion,
        codigo: sesion.core.code.format(),
        info: sesion.mesaInfo,
        avisoEnFichas: _avisoEnFichas,
        direccion: _direccion,
      ));
    } on MesaRedError catch (e) {
      _poner(MesaError(e.motivo));
    } catch (e) {
      _poner(MesaError(MesaErrorMotivo.noSePudoAbrir, detalle: '$e'));
    }
  }

  /// Arranca una partida. Solo el anfitrion, desde la sala.
  HostTransport<S, A, V> empezar<S, A, V>(
    TableGame<S, A, V> game, {
    TableConfig config = const TableConfig(),
  }) {
    final s = state;
    final sesion = _sesion;
    if (s is! MesaSala || s.rol != MesaRol.anfitrion || sesion == null) {
      throw StateError('solo el anfitrion puede empezar, desde la sala');
    }
    final t = sesion.empezar<S, A, V>(game, config: config);
    _poner(MesaEnPartida(
      rol: MesaRol.anfitrion,
      codigo: s.codigo,
      info: sesion.mesaInfo,
      juego: game.gameId,
    ));
    return t;
  }

  /// Termina la partida y vuelve a la sala (anfitrion).
  void terminar() {
    final s = state;
    final sesion = _sesion;
    if (s is! MesaEnPartida || s.rol != MesaRol.anfitrion || sesion == null) {
      return;
    }
    sesion.terminar();
    _poner(MesaSala(
      rol: MesaRol.anfitrion,
      codigo: s.codigo,
      info: sesion.mesaInfo,
      avisoEnFichas: _avisoEnFichas,
      direccion: _direccion,
    ));
  }

  /// "Quitar de la mesa".
  Future<void> quitar(String asiento) async => _sesion?.quitar(asiento);

  /// "Seguir sin X".
  void seguirSin(String asiento) => _sesion?.seguirSin(asiento);

  /// Cierra la mesa: avisa a todos, apaga la pantalla y vuelve a sin mesa.
  Future<void> cerrarMesa() async {
    final abierta = _abierta;
    if (abierta == null) return;
    _soltarAnfitrion();
    await _apagar();
    await abierta.cerrar();
    _poner(const MesaSinMesa());
  }

  // --- Invitado ------------------------------------------------------------------

  /// Entra en la mesa [codigo] (lo tecleado; [ip] solo en la opcion avanzada).
  /// Con un token vigente de esa misma mesa, recupera su asiento.
  Future<void> unirse({
    required String codigo,
    required String nombre,
    required Map<String, int> juegos,
    String? ip,
  }) async {
    if (!ref.read(mesaEnabledProvider) || !_libre) return;
    final code = RoomCode.parse(codigo);
    if (code == null) {
      _poner(const MesaError(MesaErrorMotivo.codigoNoValido));
      return;
    }
    _poner(const MesaCreando(MesaRol.invitado));
    final limpio = nombre.trim();
    unawaited(_almacen.escribir(kMesaNombreKey, limpio));
    _soltarInvitado();
    unawaited(_cliente?.close());
    final cliente = ClientCore(
      code: code,
      nombre: limpio,
      juegos: juegos,
      token: tokenVigente(code.format())?.token,
    );
    _cliente = cliente;
    _codigoMesa = code;
    _soltarEnlace();
    _enlace = _red.unir(cliente, code, ip: ip);
    _suscribir(cliente);
    await _conectar(cliente);
  }

  /// Vuelve a entrar con el mismo token tras perder la conexion.
  Future<void> reconectar() async {
    final s = state;
    final cliente = _cliente;
    if (s is! MesaCerrada ||
        s.cierre != MesaCierre.conexionPerdida ||
        cliente == null ||
        _enlace == null) {
      return;
    }
    _poner(const MesaCreando(MesaRol.invitado));
    await _conectar(cliente);
  }

  /// Transporte de este movil para jugar [game] como invitado.
  ClientTransport<A, V> transporteInvitado<A, V>(
    TableGame<dynamic, A, V> game,
  ) {
    final c = _cliente;
    if (c == null) throw StateError('no hay mesa a la que estar unido');
    return ClientTransport<A, V>(c, game);
  }

  /// El anfitrion termina la partida y vuelve a la sala ([terminar]). Un
  /// invitado no la termina: el anfitrion avisa en `mesa.enPartida` y el estado
  /// vuelve solo a la sala; para irse, [salir].
  void volverASala() => terminar();

  /// Se va de la mesa (sin cerrar la del anfitrion) y vuelve a sin mesa.
  Future<void> salir() async {
    final c = _cliente;
    if (c == null) return;
    _saliendo = true;
    _soltarInvitado();
    await c.salir();
    // Se va por su voluntad: el token ya no sirve para nada.
    unawaited(_almacen.borrar(kMesaTokenKey));
    _soltarEnlace();
    await c.close();
    _poner(const MesaSinMesa());
  }

  // --- Comun ---------------------------------------------------------------------

  /// Vuelve a sin mesa desde un error o una mesa cerrada.
  void reiniciar() {
    if (!_libre) return;
    _soltarInvitado();
    _soltarEnlace();
    unawaited(_cliente?.close());
    _cliente = null;
    _poner(const MesaSinMesa());
  }

  bool get _libre =>
      state is MesaSinMesa || state is MesaCerrada || state is MesaError;

  void _poner(MesaState s) {
    if (_vivo) state = s;
  }

  // --- Anfitrion: interno ----------------------------------------------------------

  void _onCambiosAnfitrion(MesaInfo info) {
    final s = state;
    if (s is MesaSala && s.rol == MesaRol.anfitrion) {
      _poner(s.conInfo(info));
    } else if (s is MesaEnPartida && s.rol == MesaRol.anfitrion) {
      _poner(s.conInfo(info));
    }
  }

  void _soltarAnfitrion() {
    unawaited(_subCambios?.cancel());
    unawaited(_subTick?.cancel());
    _subCambios = null;
    _subTick = null;
    _abierta = null;
    _sesion = null;
  }

  Future<void> _encender() async {
    if (_encendida) return;
    _encendida = true;
    try {
      await _pantalla.encender();
    } catch (_) {
      // Sin wakelock la mesa funciona igual: solo se apagaria la pantalla.
    }
  }

  Future<void> _apagar() async {
    if (!_encendida) return;
    _encendida = false;
    try {
      await _pantalla.apagar();
    } catch (_) {}
  }

  // --- Invitado: interno -----------------------------------------------------------

  void _suscribir(ClientCore c) {
    _juegoActual = null;
    _saliendo = false;
    _subsCliente
      ..add(c.mesas.listen((_) => _refrescarInvitado()))
      ..add(c.vistas.listen((v) {
        _juegoActual = v.juego;
        _refrescarInvitado();
      }))
      ..add(c.cierres.listen(_onCierreInvitado));
  }

  void _soltarInvitado() {
    for (final s in _subsCliente) {
      unawaited(s.cancel());
    }
    _subsCliente.clear();
    unawaited(_subEnlace?.cancel());
    _subEnlace = null;
  }

  /// Corta el enlace (y su reconexion automatica).
  void _soltarEnlace() {
    unawaited(_subEnlace?.cancel());
    _subEnlace = null;
    unawaited(_enlace?.cerrar());
    _enlace = null;
  }

  Future<void> _conectar(ClientCore cliente) async {
    _juegoActual = null;
    final enlace = _enlace;
    if (enlace == null) return;
    final code = cliente.code;
    try {
      await _subEnlace?.cancel();
      _subEnlace = enlace.estado.listen(_onEstadoEnlace);
      await enlace.conectar();
      if (!_vivo) return;
      final token = cliente.token;
      if (token != null) {
        await _almacen.escribir(
          kMesaTokenKey,
          MesaTokenGuardado.nuevo(
            token: token,
            codigo: code.format(),
            ahora: _reloj(),
          ).encode(),
        );
      }
      _refrescarInvitado();
    } on MesaRedError catch (e) {
      _poner(MesaError(e.motivo));
    } on ConexionRechazada catch (e) {
      _poner(MesaError(motivoDeRechazo(e.motivo), detalle: e.motivo));
    } catch (e) {
      _poner(MesaError(MesaErrorMotivo.noSeEncuentra, detalle: '$e'));
    }
  }

  /// Recalcula el estado del invitado a partir de lo ultimo recibido.
  void _refrescarInvitado() {
    final c = _cliente;
    final code = _codigoMesa;
    final info = c?.mesa;
    if (c == null ||
        code == null ||
        info == null ||
        c.estado != ClientEstado.enMesa) {
      return;
    }
    final s = state;
    if (s is! MesaCreando && s is! MesaSala && s is! MesaEnPartida) return;
    // El anfitrion avisa de si hay partida en `mesa` (`enPartida`, `juego`).
    final juego = info.enPartida ? (info.juego ?? _juegoActual ?? '') : null;
    _poner(juego == null
        ? MesaSala(rol: MesaRol.invitado, codigo: code.format(), info: info)
        : MesaEnPartida(
            rol: MesaRol.invitado,
            codigo: code.format(),
            info: info,
            juego: juego,
          ));
  }

  void _onCierreInvitado(String motivo) {
    if (_saliendo) return;
    final cierre = MesaCierre.deMotivo(motivo);
    if (cierre == MesaCierre.conexionPerdida && (_enlace?.reconectaSolo ?? false)) {
      // El enlace reintenta solo (2 min): la pantalla sigue, con "Reconectando".
      _marcarReconectando(true);
      return;
    }
    if (cierre != MesaCierre.conexionPerdida) {
      unawaited(_almacen.borrar(kMesaTokenKey));
    }
    _poner(MesaCerrada(cierre));
  }

  /// Cambios del enlace tras sentarse: al volver, se rehace el estado con lo
  /// ultimo recibido; si se rinde, la mesa queda cerrada por conexion perdida.
  void _onEstadoEnlace(MesaEnlaceEstado e) {
    if (_saliendo) return;
    switch (e) {
      case MesaEnlaceEstado.conectado:
        _refrescarInvitado();
      case MesaEnlaceEstado.reconectando:
        _marcarReconectando(true);
      case MesaEnlaceEstado.perdido:
      case MesaEnlaceEstado.cerrado:
        final s = state;
        final reconectando = (s is MesaSala && s.reconectando) ||
            (s is MesaEnPartida && s.reconectando);
        if (reconectando) _poner(const MesaCerrada(MesaCierre.conexionPerdida));
    }
  }

  void _marcarReconectando(bool r) {
    final s = state;
    if (s is MesaSala && s.rol == MesaRol.invitado) {
      _poner(s.conReconectando(r));
    } else if (s is MesaEnPartida && s.rol == MesaRol.invitado) {
      _poner(s.conReconectando(r));
    }
  }

  // --- Mantenimiento -----------------------------------------------------------------

  void _purgarTokenCaducado() {
    final raw = _almacen.leer(kMesaTokenKey);
    if (raw == null) return;
    final t = MesaTokenGuardado.decode(raw);
    if (t == null || !t.vigente(_reloj())) {
      unawaited(_almacen.borrar(kMesaTokenKey));
    }
  }

  /// Al destruir el controlador: cierra la sala, suelta al invitado y apaga la
  /// pantalla. No puede esperar (es sincrono).
  void _liberar() {
    _vivo = false;
    final abierta = _abierta;
    _soltarAnfitrion();
    unawaited(_apagar());
    if (abierta != null) unawaited(abierta.cerrar());
    _soltarInvitado();
    _soltarEnlace();
    unawaited(_cliente?.close());
    _cliente = null;
  }
}
