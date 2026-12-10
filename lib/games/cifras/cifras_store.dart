import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/consequences/consequences.dart';
import '../../core/mesa/local_transport.dart';
import '../../core/mesa/table_game.dart';
import '../../core/players/player.dart';
import '../../core/session/session_controller.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/storage.dart';
import 'cifras_data.dart';
import 'cifras_logic.dart';
import 'domain/cifras_scoring.dart';
import 'domain/cifras_table.dart';

/// Identificador del juego (el mismo que su `GameModule` y su ruta).
const kCifrasId = 'cifras';

/// Rondas que se ofrecen en la preparación (por defecto, [kCifrasRondas]).
const kCifrasRondasOpciones = [4, 8, 12];

/// Modo de consecuencias que usa el juego: Sorbos solo con la edad confirmada
/// (`adultConfirmed`); sin ella se juega en Fichas.
final cifrasModoProvider = Provider<ConsequenceMode>((ref) {
  final s = ref.watch(settingsProvider);
  if (s.consequenceMode == ConsequenceMode.sorbos && !s.adultConfirmed) {
    return ConsequenceMode.puntos;
  }
  return s.consequenceMode;
});

/// Fuente de azar inyectable (los tests la fijan con una semilla).
final cifrasRandomProvider = Provider<Random>((ref) => Random());

/// Configuración de la partida (clave `cifras.setup.v1`).
class CifrasSetup {
  const CifrasSetup({
    this.playerIds,
    this.mecanica = CifrasMecanica.aOjo,
    this.rondas = kCifrasRondas,
    this.rapido = false,
  });

  /// Jugadores elegidos. `null` = nunca se ha configurado (se eligen todos).
  final Set<String>? playerIds;
  final CifrasMecanica mecanica;
  final int rondas;

  /// "A viva voz": nadie teclea. Solo M1 y M2.
  final bool rapido;

  CifrasSetup copyWith({
    Set<String>? playerIds,
    CifrasMecanica? mecanica,
    int? rondas,
    bool? rapido,
  }) => CifrasSetup(
    playerIds: playerIds ?? this.playerIds,
    mecanica: mecanica ?? this.mecanica,
    rondas: rondas ?? this.rondas,
    rapido: rapido ?? this.rapido,
  );

  Map<String, dynamic> toJson() => {
    'players': ?playerIds?.toList(),
    'mecanica': mecanica.name,
    'rondas': rondas,
    'rapido': rapido,
  };

  factory CifrasSetup.fromJson(Map<String, dynamic> j) {
    final nombre = j['mecanica'];
    final rondas = j['rondas'];
    return CifrasSetup(
      playerIds: (j['players'] as List?)?.whereType<String>().toSet(),
      mecanica: CifrasMecanica.values.firstWhere(
        (m) => m.name == nombre,
        orElse: () => CifrasMecanica.aOjo,
      ),
      rondas: kCifrasRondasOpciones.contains(rondas) ? rondas as int : kCifrasRondas,
      rapido: j['rapido'] == true,
    );
  }
}

final cifrasSetupProvider = NotifierProvider<CifrasSetupController, CifrasSetup>(
  CifrasSetupController.new,
);

class CifrasSetupController extends Notifier<CifrasSetup> {
  static const _key = 'cifras.setup.v1';

  @override
  CifrasSetup build() {
    final raw = ref.read(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const CifrasSetup();
    try {
      return CifrasSetup.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const CifrasSetup();
    }
  }

  void set(CifrasSetup s) {
    state = s;
    ref.read(sharedPreferencesProvider).setString(_key, jsonEncode(s.toJson()));
  }
}

/// Resultado de intentar empezar una partida.
enum CifrasInicio { ok, pocosJugadores, sinCartas, mecanicaNoDisponible }

/// Instantánea de la partida en curso: lo que pintan las pantallas.
///
/// En el modo normal (se teclea o se vota en secreto) manda [view], la vista del
/// asiento [activo] (el que tiene el móvil). Con [tapado] se enseña "pasa el
/// móvil a X" y la vista no se pinta. En "a viva voz" manda [rapida].
class CifrasPartida {
  const CifrasPartida({
    required this.id,
    required this.mecanica,
    required this.modo,
    required this.jugadores,
    this.view,
    this.activo,
    this.tapado = false,
    this.item,
    this.rapida,
  });

  final String id;
  final CifrasMecanica mecanica;
  final ConsequenceMode modo;

  /// Los jugadores de la partida, en el orden de la mesa.
  final List<Player> jugadores;
  final CifrasView? view;

  /// Quien tiene el móvil (modo normal).
  final SeatId? activo;
  final bool tapado;

  /// La carta de la ronda con su valor (solo para el revelado: nunca se pinta
  /// antes de `revelado`).
  final CifraItem? item;
  final CifrasRapida? rapida;

  bool get rapido => rapida != null;

  bool get terminada =>
      rapida != null ? rapida!.terminada : view?.fase == CifrasFase.fin;

  String nombre(String id) {
    for (final p in jugadores) {
      if (p.id == id) return p.name;
    }
    return '?';
  }

  Player jugador(String id) => jugadores.firstWhere(
    (p) => p.id == id,
    orElse: () => Player(id: id, name: '?', colorIndex: 0),
  );

  /// Acumulado por jugador, en el orden de la mesa.
  Map<String, int> get totales {
    if (rapida != null) return rapida!.totales;
    final v = view;
    if (v == null) return const {};
    return {for (final j in v.jugadores) j.id: j.total};
  }

  CifrasPartida copyWith({
    CifrasView? view,
    SeatId? activo,
    bool? tapado,
    CifraItem? item,
    CifrasRapida? rapida,
  }) => CifrasPartida(
    id: id,
    mecanica: mecanica,
    modo: modo,
    jugadores: jugadores,
    view: view ?? this.view,
    activo: activo ?? this.activo,
    tapado: tapado ?? this.tapado,
    item: item ?? this.item,
    rapida: rapida ?? this.rapida,
  );
}

final cifrasPartidaProvider = NotifierProvider<CifrasStore, CifrasPartida?>(
  CifrasStore.new,
);

/// Lleva una partida de un móvil: `CifrasTable` sobre un `LocalTransport` (el
/// móvil se pasa de asiento en asiento) o, a viva voz, un `CifrasRapida`.
///
/// El asiento activo sale de la vista (es pública): en la elección del Sabio,
/// el Sabio; al responder, el primero que falta. Cada vez que cambia, el móvil
/// vuelve a taparse. Sin puntos en la Copa (`scoresCup` es falso).
class CifrasStore extends Notifier<CifrasPartida?> {
  LocalTransport<CifrasState, CifrasAccion, CifrasView>? _t;
  Map<String, CifraItem> _porId = const {};
  int _contador = 0;
  bool _ocupado = false;

  @override
  CifrasPartida? build() {
    ref.onDispose(_cerrar);
    return null;
  }

  void _cerrar() {
    final t = _t;
    _t = null;
    if (t != null) t.close();
  }

  /// Arranca una partida con [jugadores] (en el orden en que se pasa el móvil).
  /// Sin jugadores solo se juega a viva voz y sin puntos.
  Future<CifrasInicio> empezar({
    required List<Player> jugadores,
    required CifrasSetup setup,
    required ConsequenceMode modo,
    required List<CifraItem> items,
  }) async {
    _cerrar();
    state = null;
    final mecanica = setup.mecanica;
    if (items.isEmpty) return CifrasInicio.sinCartas;
    if (!CifrasMecanica.disponiblesEn(modo).contains(mecanica)) {
      return CifrasInicio.mecanicaNoDisponible;
    }
    final sinCuadra = jugadores.isEmpty;
    final rapido = mecanica != CifrasMecanica.farol && (setup.rapido || sinCuadra);
    // El farol necesita cuadra; M1 y M2 sin cuadra solo se juegan a viva voz.
    if (sinCuadra ? mecanica == CifrasMecanica.farol : !mecanica.admite(jugadores.length)) {
      return CifrasInicio.pocosJugadores;
    }
    final rng = ref.read(cifrasRandomProvider);
    final ahora = ref.read(sessionClockProvider)();
    final id = '$kCifrasId-${ahora.microsecondsSinceEpoch}-${_contador++}';

    if (rapido) {
      state = CifrasPartida(
        id: id,
        mecanica: mecanica,
        modo: modo,
        jugadores: List.unmodifiable(jugadores),
        rapida: CifrasRapida.start(
          mecanica: mecanica,
          jugadores: [for (final p in jugadores) p.id],
          items: items,
          rng: rng,
          rondas: setup.rondas,
          anioMaximo: ahora.year,
        ),
      );
      return CifrasInicio.ok;
    }

    _porId = {for (final i in items) i.id: i};
    final config = CifrasConfig(
      mecanica: mecanica,
      items: items,
      rondas: setup.rondas,
      modo: modo,
      anioMaximo: ahora.year,
    );
    try {
      _t = LocalTransport(
        game: CifrasTable(),
        config: config.toTableConfig(),
        seats: [for (final p in jugadores) Seat(id: p.id, name: p.name)],
        rng: rng,
        me: jugadores.first.id,
      );
    } on ArgumentError {
      return CifrasInicio.pocosJugadores;
    }
    state = CifrasPartida(
      id: id,
      mecanica: mecanica,
      modo: modo,
      jugadores: List.unmodifiable(jugadores),
    );
    await _sincronizar();
    return CifrasInicio.ok;
  }

  /// Lee la vista, pasa el móvil al asiento que toca y lo tapa.
  Future<void> _sincronizar() async {
    final t = _t;
    final actual = state;
    if (t == null || actual == null) return;
    var v = await t.views.first;
    final activo = cifrasActivoDe(v);
    if (activo != null && t.me != activo) {
      t.switchTo(activo);
      v = await t.views.first;
    }
    if (!identical(t, _t)) return;
    state = actual.copyWith(
      view: v,
      activo: activo ?? t.me,
      tapado: activo != null,
      item: _porId[v.carta.id],
    );
  }

  Future<void> _enviar(CifrasAccion accion) async {
    final t = _t;
    if (t == null || _ocupado) return;
    _ocupado = true;
    try {
      await t.send(accion);
      await _sincronizar();
    } on RejectedAction {
      // Doble toque o acción fuera de fase: el estado no cambia.
    } on StateError {
      // La partida se cerró mientras se esperaba.
    } finally {
      _ocupado = false;
    }
  }

  /// El asiento activo ya tiene el móvil: se destapa su pantalla.
  void destapar() {
    final p = state;
    if (p != null && p.tapado) state = p.copyWith(tapado: false);
  }

  Future<void> responder(double valor) => _enviar(CifrasResponder(valor));
  Future<void> votarMasMenos(MasMenos voto) => _enviar(CifrasVotarMasMenos(voto));
  Future<void> elegirFarol(bool esFarol) => _enviar(CifrasElegirFarol(esFarol));
  Future<void> votarFarol(VotoFarol voto) => _enviar(CifrasVotarFarol(voto));
  Future<void> revelar() => _enviar(const CifrasRevelar());
  Future<void> continuar() => _enviar(const CifrasContinuar());

  // --- A viva voz ---------------------------------------------------------

  void revelarValor() {
    final p = state;
    final r = p?.rapida;
    if (p == null || r == null || r.fase != CifrasRapidaFase.pregunta) return;
    state = p.copyWith(rapida: r.revelar());
  }

  /// Anota los puntos de la ronda (`valor` → `resultado`).
  void anotar(Map<String, int> puntos) {
    final p = state;
    final r = p?.rapida;
    if (p == null || r == null || r.fase != CifrasRapidaFase.valor || r.sinCuadra) {
      return;
    }
    state = p.copyWith(rapida: r.anotar(puntos));
  }

  void siguienteRapida() {
    final p = state;
    final r = p?.rapida;
    if (p == null || r == null) return;
    final vale = r.fase == CifrasRapidaFase.resultado ||
        (r.fase == CifrasRapidaFase.valor && r.sinCuadra);
    if (!vale) return;
    state = p.copyWith(rapida: r.siguiente());
  }

  /// Cierra la partida y la olvida.
  void salir() {
    _cerrar();
    state = null;
  }
}
