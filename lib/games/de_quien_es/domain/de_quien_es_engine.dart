import 'dart:math';

/// Motor puro de "¿De quién es?" (sin UI, sin Flutter).
///
/// Reglas:
/// - De [DeQuienEsGame.minPlayers] a [DeQuienEsGame.maxPlayers] jugadores. Cada uno
///   escribe un secreto (de 1 a [DeQuienEsGame.maxSecretLength] caracteres) pasando el móvil.
/// - Después se leen en orden aleatorio, sin repetir. Para cada secreto el grupo señala a
///   alguien (o "sin mayoría"). Todos los jugadores son candidatos, también el autor.
/// - Acierto: se revela el autor y paga [DeQuienEsGame.hitPenalty] punto.
/// - Fallo o sin mayoría: el autor NO se revela y suma [DeQuienEsGame.missBonus] puntos en
///   secreto. Lo que pagan los que votaron al señalado va por honor: la app no lo sabe.
/// - El marcador solo se puede leer al terminar, y al terminar se borran los secretos.
///
/// El estado es inmutable: cada acción devuelve un estado nuevo. El autor del secreto en
/// curso y los puntos acumuladas son privados: la única forma pública de conocer un autor es
/// [DqeVerdict.revealedAuthorId], que solo se rellena en un acierto.
enum DqePhase {
  /// Cada jugador escribe su secreto por turnos.
  writing,

  /// Se lee un secreto y el grupo señala a alguien.
  reading,

  /// Se ha arbitrado el secreto en curso.
  verdict,

  /// Se leyeron todos los secretos: queda el marcador.
  finished,
}

enum DqeVerdictKind { hit, miss, noMajority }

/// Lo que se puede enseñar tras señalar a alguien.
class DqeVerdict {
  const DqeVerdict._({
    required this.kind,
    required this.guessedId,
    required this.revealedAuthorId,
  });

  final DqeVerdictKind kind;

  /// El jugador señalado, o `null` si no hubo mayoría.
  final String? guessedId;

  /// El autor del secreto, solo en un acierto. Con fallo o sin mayoría es `null` siempre.
  final String? revealedAuthorId;

  @override
  String toString() => 'DqeVerdict(${kind.name}, guessed: $guessedId)';
}

class _Secret {
  const _Secret(this.author, this.text);
  final String author;
  final String text;
}

class DeQuienEsGame {
  DeQuienEsGame._({
    required List<String> players,
    required this.topic,
    required this.phase,
    required Random random,
    required List<_Secret> secrets,
    required int index,
    required Map<String, int> scores,
    DqeVerdict? verdict,
  }) : players = List.unmodifiable(players),
       _random = random,
       _secrets = List.unmodifiable(secrets),
       _index = index,
       _scores = Map.unmodifiable(scores),
       _verdict = verdict;

  static const minPlayers = 3;
  static const maxPlayers = 10;
  static const maxSecretLength = 140;

  /// Puntos que paga el autor cuando lo pillan.
  static const hitPenalty = 1;

  /// Puntos que suma en secreto el autor cuando no lo pillan.
  static const missBonus = 2;

  /// Empieza una partida. [topic] es el tema sorteado; `null` o en blanco = tema libre.
  factory DeQuienEsGame.start({
    required List<String> players,
    String? topic,
    Random? random,
  }) {
    if (players.length < minPlayers || players.length > maxPlayers) {
      throw ArgumentError.value(
        players.length,
        'players',
        'se juega de $minPlayers a $maxPlayers jugadores',
      );
    }
    if (players.toSet().length != players.length) {
      throw ArgumentError.value(players, 'players', 'ids repetidos');
    }
    final t = topic?.trim();
    return DeQuienEsGame._(
      players: players,
      topic: (t == null || t.isEmpty) ? null : t,
      phase: DqePhase.writing,
      random: random ?? Random(),
      secrets: const [],
      index: 0,
      scores: {for (final p in players) p: 0},
    );
  }

  /// Ids de jugador, en el orden en que se pasa el móvil.
  final List<String> players;

  /// Tema de la partida, o `null` si es libre.
  final String? topic;

  final DqePhase phase;

  final Random _random;

  /// En escritura, en orden de escritura; en lectura, ya barajados; al terminar, vacío.
  final List<_Secret> _secrets;
  final int _index;
  final Map<String, int> _scores;
  final DqeVerdict? _verdict;

  /// Candidatos a señalar: todos los jugadores, sin excluir a nadie.
  List<String> get candidates => players;

  /// `true` mientras haya algún texto de secreto en memoria.
  bool get holdsSecrets => _secrets.isNotEmpty;

  /// Secretos ya escritos.
  int get writtenCount => phase == DqePhase.writing ? _secrets.length : players.length;

  /// Jugador al que le toca escribir (solo en [DqePhase.writing]).
  String get currentWriter {
    if (phase != DqePhase.writing) {
      throw StateError('Ya no se está escribiendo');
    }
    return players[_secrets.length];
  }

  /// Posición del secreto en curso, desde 1 (en lectura o veredicto).
  int get readNumber {
    _requireSecret();
    return _index + 1;
  }

  /// Texto del secreto en curso (en lectura o veredicto). Nunca incluye al autor.
  String get currentSecret {
    _requireSecret();
    return _secrets[_index].text;
  }

  /// Veredicto del secreto en curso (solo en [DqePhase.verdict]).
  DqeVerdict get verdict {
    final v = _verdict;
    if (v == null) throw StateError('Aún no hay veredicto');
    return v;
  }

  /// Puntos de cada jugador. Solo se puede leer al terminar: antes revelaría quién suma
  /// los puntos secretos.
  Map<String, int> get finalScores {
    if (phase != DqePhase.finished) {
      throw StateError('El marcador solo se conoce al terminar');
    }
    return _scores;
  }

  void _requireSecret() {
    if (phase != DqePhase.reading && phase != DqePhase.verdict) {
      throw StateError('No hay ningún secreto en curso');
    }
  }

  /// Guarda el secreto del jugador al que le toca. Con el último pasa a lectura y baraja.
  DeQuienEsGame submitSecret(String text) {
    if (phase != DqePhase.writing) {
      throw StateError('Ya no se escriben secretos');
    }
    final clean = text.trim();
    if (clean.isEmpty) {
      throw ArgumentError.value(text, 'text', 'el secreto no puede estar vacío');
    }
    if (clean.length > maxSecretLength) {
      throw ArgumentError.value(
        clean.length,
        'text',
        'el secreto admite como mucho $maxSecretLength caracteres',
      );
    }
    final secrets = [..._secrets, _Secret(currentWriter, clean)];
    final done = secrets.length == players.length;
    return _copy(
      phase: done ? DqePhase.reading : DqePhase.writing,
      secrets: done ? (secrets..shuffle(_random)) : secrets,
    );
  }

  /// El grupo señala a [targetId] (`null` = sin mayoría) y la app arbitra.
  DeQuienEsGame vote(String? targetId) {
    if (phase != DqePhase.reading) {
      throw StateError('No hay un secreto esperando votación');
    }
    if (targetId != null && !players.contains(targetId)) {
      throw ArgumentError.value(targetId, 'targetId', 'no está en la partida');
    }
    final author = _secrets[_index].author;
    final hit = targetId != null && targetId == author;
    final scores = {..._scores};
    scores[author] = scores[author]! + (hit ? -hitPenalty : missBonus);
    return _copy(
      phase: DqePhase.verdict,
      scores: scores,
      verdict: DqeVerdict._(
        kind: hit
            ? DqeVerdictKind.hit
            : (targetId == null ? DqeVerdictKind.noMajority : DqeVerdictKind.miss),
        guessedId: targetId,
        revealedAuthorId: hit ? author : null,
      ),
    );
  }

  /// Pasa al siguiente secreto o, tras el último, termina y borra los secretos.
  DeQuienEsGame next() {
    if (phase != DqePhase.verdict) {
      throw StateError('Primero hay que arbitrar el secreto en curso');
    }
    if (_index + 1 >= _secrets.length) {
      return _copy(phase: DqePhase.finished, secrets: const [], verdict: null);
    }
    return _copy(phase: DqePhase.reading, index: _index + 1, verdict: null);
  }

  static const _keep = Object();

  DeQuienEsGame _copy({
    required DqePhase phase,
    List<_Secret>? secrets,
    int? index,
    Map<String, int>? scores,
    Object? verdict = _keep,
  }) => DeQuienEsGame._(
    players: players,
    topic: topic,
    phase: phase,
    random: _random,
    secrets: secrets ?? _secrets,
    index: index ?? _index,
    scores: scores ?? _scores,
    verdict: identical(verdict, _keep) ? _verdict : verdict as DqeVerdict?,
  );

  /// Sin secretos, autores ni puntos: es lo único que se imprime en logs y errores.
  @override
  String toString() => 'DeQuienEsGame(${phase.name})';
}
