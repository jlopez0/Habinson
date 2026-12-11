import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/consequences/cup_flag.dart';
import '../../core/content/prompts.dart';
import '../../core/players/player.dart';
import '../../core/session/session_controller.dart';
import '../../core/storage.dart';
import 'domain/de_quien_es_engine.dart';

/// Identificador del juego en la Copa y en la ruta.
const kDeQuienEsId = 'de-quien-es';

const kDeQuienEsAsset = 'assets/content/es/de_quien_es.json';

/// Un tema del mazo: de qué van los secretos de la partida.
class DqeTopic {
  const DqeTopic({required this.id, required this.level, required this.text});

  final String id;
  final PromptLevel level;
  final String text;
}

/// Temas de reserva si no se puede leer `assets/content/es/de_quien_es.json`.
const List<DqeTopic> kFallbackTopics = [
  DqeTopic(id: 'dq_test_01', level: PromptLevel.suave, text: 'Una manía que te da vergüenza admitir'),
  DqeTopic(id: 'dq_test_02', level: PromptLevel.suave, text: 'La canción que escuchas a escondidas'),
  DqeTopic(id: 'dq_test_03', level: PromptLevel.suave, text: 'Un talento inútil que tienes'),
  DqeTopic(id: 'dq_test_04', level: PromptLevel.suave, text: 'Algo que nunca le has contado a nadie de esta mesa'),
];

/// Parsea `{ "version": 1, "items": [{id, nivel, texto}] }`, el formato de los demás mazos.
/// Ignora entradas incompletas o con nivel desconocido (nunca lanza por una).
List<DqeTopic> parseDqeTopics(String json) {
  final data = jsonDecode(json) as Map<String, dynamic>;
  final out = <DqeTopic>[];
  for (final raw in (data['items'] as List)) {
    if (raw is! Map<String, dynamic>) continue;
    final id = raw['id'];
    final text = raw['texto'];
    final level = PromptLevel.tryParse(raw['nivel'] as String?);
    if (id is! String || text is! String || level == null) continue;
    if (text.trim().isEmpty) continue;
    out.add(DqeTopic(id: id, level: level, text: text.trim()));
  }
  return out;
}

/// Temas del juego. Si el fichero no existe o está vacío usa [kFallbackTopics].
final dqeTopicsProvider = FutureProvider<List<DqeTopic>>((ref) async {
  try {
    final topics = parseDqeTopics(await rootBundle.loadString(kDeQuienEsAsset));
    if (topics.isNotEmpty) return topics;
  } catch (_) {
    // Sin fichero de contenido: se usa el mínimo de prueba.
  }
  return kFallbackTopics;
});

/// Sortea un tema de los [levels] elegidos. Nunca devuelve [exceptId] ("otro tema") y
/// prefiere los que no están en [used] (esta noche); si ya salieron todos, vuelve a sortear
/// entre todos. `null` si no hay ninguno posible.
DqeTopic? drawTopic(
  List<DqeTopic> topics, {
  required Set<PromptLevel> levels,
  Set<String> used = const {},
  String? exceptId,
  Random? random,
}) {
  final candidates = [
    for (final t in topics)
      if (levels.contains(t.level) && t.id != exceptId) t,
  ];
  if (candidates.isEmpty) return null;
  final fresh = [
    for (final t in candidates)
      if (!used.contains(t.id)) t,
  ];
  final pool = fresh.isNotEmpty ? fresh : candidates;
  return pool[(random ?? Random()).nextInt(pool.length)];
}

/// Configuración de la partida (clave `de-quien-es.setup.v1`). No guarda secretos ni temas.
class DqeSetup {
  const DqeSetup({this.playerIds, this.levels = const {PromptLevel.suave}});

  /// Jugadores elegidos. `null` = nunca se ha configurado (se eligen todos).
  final Set<String>? playerIds;
  final Set<PromptLevel> levels;

  DqeSetup copyWith({Set<String>? playerIds, Set<PromptLevel>? levels}) => DqeSetup(
    playerIds: playerIds ?? this.playerIds,
    levels: levels ?? this.levels,
  );

  Map<String, dynamic> toJson() => {
    'players': ?playerIds?.toList(),
    'levels': levels.map((l) => l.name).toList(),
  };

  factory DqeSetup.fromJson(Map<String, dynamic> j) {
    final levels = <PromptLevel>{
      for (final n in (j['levels'] as List? ?? const []))
        ?PromptLevel.tryParse(n as String?),
    };
    return DqeSetup(
      playerIds: (j['players'] as List?)?.cast<String>().toSet(),
      levels: levels.isEmpty ? const {PromptLevel.suave} : levels,
    );
  }
}

final dqeSetupProvider = NotifierProvider<DqeSetupController, DqeSetup>(
  DqeSetupController.new,
);

class DqeSetupController extends Notifier<DqeSetup> {
  static const _key = 'de-quien-es.setup.v1';

  @override
  DqeSetup build() {
    final raw = ref.read(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const DqeSetup();
    try {
      return DqeSetup.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const DqeSetup();
    }
  }

  void set(DqeSetup s) {
    state = s;
    ref.read(sharedPreferencesProvider).setString(_key, jsonEncode(s.toJson()));
  }
}

/// Fuente de azar inyectable (los tests la fijan con una semilla).
final dqeRandomProvider = Provider<Random>((ref) => Random());

/// Ids de temas ya usados esta noche, para no repetir hasta agotarlos.
final dqeUsedProvider = NotifierProvider<DqeUsedController, Set<String>>(
  DqeUsedController.new,
);

class DqeUsedController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String id) => state = {...state, id};
  void reset() => state = const {};
}

/// Partida en curso. Solo vive en memoria: ni los secretos ni la partida se guardan.
class DqeRun {
  const DqeRun({required this.roundId, required this.game});

  final String roundId;
  final DeQuienEsGame game;
}

enum DqeStart { ok, notEnoughPlayers, tooManyPlayers }

final dqeGameProvider = NotifierProvider<DqeGameController, DqeRun?>(
  DqeGameController.new,
);

class DqeGameController extends Notifier<DqeRun?> {
  int _counter = 0;

  @override
  DqeRun? build() => null;

  /// Empieza una partida. [players] son los jugadores elegidos, en el orden en que se pasa el
  /// móvil. [topic] es el texto del tema (`null` = tema libre); [topicId] lo apunta como usado.
  DqeStart start({
    required List<Player> players,
    required String? topic,
    String? topicId,
  }) {
    if (players.length < DeQuienEsGame.minPlayers) return DqeStart.notEnoughPlayers;
    if (players.length > DeQuienEsGame.maxPlayers) return DqeStart.tooManyPlayers;
    if (topicId != null) ref.read(dqeUsedProvider.notifier).add(topicId);
    final now = ref.read(sessionClockProvider)();
    state = DqeRun(
      roundId: '$kDeQuienEsId-${now.microsecondsSinceEpoch}-${_counter++}',
      game: DeQuienEsGame.start(
        players: [for (final p in players) p.id],
        topic: topic,
        random: ref.read(dqeRandomProvider),
      ),
    );
    return DqeStart.ok;
  }

  DeQuienEsGame get _game {
    final run = state;
    if (run == null) throw StateError('No hay partida en curso');
    return run.game;
  }

  void _set(DeQuienEsGame game) => state = DqeRun(roundId: state!.roundId, game: game);

  void submit(String text) => _set(_game.submitSecret(text));

  void vote(String? targetId) => _set(_game.vote(targetId));

  /// Siguiente secreto. Tras el último termina la partida y, con la Copa activa, anota las
  /// puntos de todos de una vez (el id de ronda evita duplicados). Con la Copa oculta (D26)
  /// no se anota nada.
  void next() {
    final game = _game.next();
    _set(game);
    if (game.phase == DqePhase.finished && ref.read(cupEnabledProvider)) {
      ref
          .read(sessionProvider.notifier)
          .award(state!.roundId, kDeQuienEsId, game.finalScores);
    }
  }

  /// Descarta la partida (y con ella los secretos que hubiera en memoria).
  void reset() => state = null;
}
