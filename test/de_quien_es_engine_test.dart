import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/games/de_quien_es/domain/de_quien_es_engine.dart';

List<String> _ids(int n) => [for (var i = 1; i <= n; i++) 'p$i'];

/// Texto del secreto de [id]: único por jugador, para saber de quién es sin que
/// el motor lo diga.
String _text(String id) => 'secreto de $id';

String _authorOf(String text) => text.substring('secreto de '.length);

/// Partida con todos los secretos ya escritos, en fase de lectura.
DeQuienEsGame _read(int n, {int seed = 1, String? topic = 'Manías'}) {
  var g = DeQuienEsGame.start(
    players: _ids(n),
    topic: topic,
    random: Random(seed),
  );
  for (final id in _ids(n)) {
    g = g.submitSecret(_text(id));
  }
  return g;
}

void main() {
  group('inicio', () {
    test('admite de 3 a 10 jugadores', () {
      for (var n = 3; n <= 10; n++) {
        final g = DeQuienEsGame.start(players: _ids(n));
        expect(g.phase, DqePhase.writing, reason: '$n jugadores');
        expect(g.players, _ids(n));
      }
    });

    test('con menos de 3 o más de 10 jugadores lanza ArgumentError', () {
      expect(() => DeQuienEsGame.start(players: _ids(2)), throwsArgumentError);
      expect(() => DeQuienEsGame.start(players: const []), throwsArgumentError);
      expect(() => DeQuienEsGame.start(players: _ids(11)), throwsArgumentError);
    });

    test('ids de jugador repetidos lanzan ArgumentError', () {
      expect(
        () => DeQuienEsGame.start(players: ['a', 'b', 'a']),
        throwsArgumentError,
      );
    });

    test('el tema es opcional (tema libre) y se conserva', () {
      expect(DeQuienEsGame.start(players: _ids(3)).topic, isNull);
      expect(
        DeQuienEsGame.start(players: _ids(3), topic: 'Manías').topic,
        'Manías',
      );
    });

    test('un tema en blanco cuenta como tema libre', () {
      expect(DeQuienEsGame.start(players: _ids(3), topic: '  ').topic, isNull);
    });

    test('la lista de jugadores no se puede modificar desde fuera', () {
      final ids = _ids(3);
      final g = DeQuienEsGame.start(players: ids);
      ids.add('intruso');
      expect(g.players, _ids(3));
      expect(() => g.players.add('x'), throwsUnsupportedError);
    });
  });

  group('escribir', () {
    test('escribe cada jugador por turnos, en el orden de la partida', () {
      var g = DeQuienEsGame.start(players: _ids(3));
      expect(g.currentWriter, 'p1');
      g = g.submitSecret('uno');
      expect(g.phase, DqePhase.writing);
      expect(g.currentWriter, 'p2');
      g = g.submitSecret('dos');
      expect(g.currentWriter, 'p3');
      g = g.submitSecret('tres');
      expect(g.phase, DqePhase.reading);
    });

    test('un secreto vacío o solo con espacios no se admite', () {
      final g = DeQuienEsGame.start(players: _ids(3));
      expect(() => g.submitSecret(''), throwsArgumentError);
      expect(() => g.submitSecret('   \n '), throwsArgumentError);
    });

    test('el máximo son 140 caracteres tras recortar espacios', () {
      final g = DeQuienEsGame.start(players: _ids(3));
      expect(DeQuienEsGame.maxSecretLength, 140);
      expect(() => g.submitSecret('a' * 141), throwsArgumentError);
      expect(g.submitSecret('a' * 140).writtenCount, 1);
      expect(g.submitSecret('  ${'a' * 140}  ').writtenCount, 1);
    });

    test('el secreto se guarda recortado', () {
      var g = DeQuienEsGame.start(players: _ids(3), random: Random(1));
      for (final id in _ids(3)) {
        g = g.submitSecret('  hola $id \n');
      }
      expect(g.currentSecret, matches(RegExp(r'^hola p\d$')));
    });

    test('submitSecret es inmutable: el estado anterior no cambia', () {
      final g0 = DeQuienEsGame.start(players: _ids(3));
      final g1 = g0.submitSecret('uno');
      expect(g0.writtenCount, 0);
      expect(g0.currentWriter, 'p1');
      expect(g1.writtenCount, 1);
    });

    test('fuera de la fase de escritura lanza StateError', () {
      expect(() => _read(3).submitSecret('otro'), throwsStateError);
    });

    test('mientras se escribe no hay secreto que leer ni marcador', () {
      final g = DeQuienEsGame.start(
        players: _ids(3),
      ).submitSecret('uno');
      expect(() => g.currentSecret, throwsStateError);
      expect(() => g.finalScores, throwsStateError);
      expect(() => g.verdict, throwsStateError);
    });

    test('currentWriter solo existe al escribir', () {
      expect(() => _read(3).currentWriter, throwsStateError);
    });
  });

  group('leer: sorteo sin repetir', () {
    test('cada secreto sale exactamente una vez', () {
      for (var n = 3; n <= 10; n++) {
        var g = _read(n, seed: n);
        final seen = <String>[];
        while (g.phase != DqePhase.finished) {
          expect(g.phase, DqePhase.reading);
          seen.add(_authorOf(g.currentSecret));
          g = g.vote(null).next();
        }
        expect(seen.toSet(), _ids(n).toSet(), reason: '$n jugadores');
        expect(seen, hasLength(n), reason: '$n jugadores: sin repetidos');
      }
    });

    test('el orden no es el de los jugadores', () {
      final orders = <String>{};
      for (var seed = 0; seed < 30; seed++) {
        var g = _read(6, seed: seed);
        final order = <String>[];
        while (g.phase != DqePhase.finished) {
          order.add(_authorOf(g.currentSecret));
          g = g.vote(null).next();
        }
        orders.add(order.join(','));
      }
      expect(orders.length, greaterThan(5));
    });

    test('con la misma semilla el orden es el mismo', () {
      List<String> order(int seed) {
        var g = _read(7, seed: seed);
        final out = <String>[];
        while (g.phase != DqePhase.finished) {
          out.add(g.currentSecret);
          g = g.vote(null).next();
        }
        return out;
      }

      expect(order(42), order(42));
    });

    test('readNumber cuenta desde 1 el secreto en curso', () {
      var g = _read(3);
      expect(g.readNumber, 1);
      g = g.vote(null).next();
      expect(g.readNumber, 2);
      g = g.vote(null).next();
      expect(g.readNumber, 3);
    });

    test('currentSecret es el mismo en lectura y en veredicto', () {
      final g = _read(4);
      final text = g.currentSecret;
      expect(g.vote(null).currentSecret, text);
    });
  });

  group('votar y arbitrar', () {
    test('todos los jugadores son candidatos, también el autor', () {
      var g = _read(5);
      while (g.phase != DqePhase.finished) {
        expect(g.candidates, _ids(5));
        g = g.vote(null).next();
      }
    });

    test('acierto: se revela el autor y es quien se señaló', () {
      final g = _read(4);
      final author = _authorOf(g.currentSecret);
      final v = g.vote(author);
      expect(v.phase, DqePhase.verdict);
      expect(v.verdict.kind, DqeVerdictKind.hit);
      expect(v.verdict.guessedId, author);
      expect(v.verdict.revealedAuthorId, author);
    });

    test('fallo: solo se dice a quién se señaló, sin revelar el autor', () {
      final g = _read(4);
      final author = _authorOf(g.currentSecret);
      final other = _ids(4).firstWhere((p) => p != author);
      final v = g.vote(other);
      expect(v.verdict.kind, DqeVerdictKind.miss);
      expect(v.verdict.guessedId, other);
      expect(v.verdict.revealedAuthorId, isNull);
    });

    test('sin mayoría: nadie señalado y autor sin revelar', () {
      final v = _read(4).vote(null);
      expect(v.verdict.kind, DqeVerdictKind.noMajority);
      expect(v.verdict.guessedId, isNull);
      expect(v.verdict.revealedAuthorId, isNull);
    });

    test('votar a alguien que no juega lanza ArgumentError', () {
      expect(() => _read(3).vote('fantasma'), throwsArgumentError);
    });

    test('votar fuera de la fase de lectura lanza StateError', () {
      final g = _read(3);
      expect(() => g.vote(null).vote(null), throwsStateError);
      expect(
        () => DeQuienEsGame.start(players: _ids(3)).vote(null),
        throwsStateError,
      );
    });

    test('vote es inmutable: el estado anterior sigue en lectura', () {
      final g = _read(3);
      g.vote(null);
      expect(g.phase, DqePhase.reading);
      expect(() => g.verdict, throwsStateError);
    });

    test('next solo vale tras un veredicto', () {
      expect(() => _read(3).next(), throwsStateError);
    });
  });

  group('fichas', () {
    test('acierto: el autor paga 1; fallo y sin mayoría: el autor suma 2', () {
      // 4 jugadores: se juega una ronda de cada tipo y dos fallos.
      var g = _read(4, seed: 3);
      final expected = {for (final p in _ids(4)) p: 0};
      var step = 0;
      while (g.phase != DqePhase.finished) {
        final author = _authorOf(g.currentSecret);
        final other = _ids(4).firstWhere((p) => p != author);
        switch (step) {
          case 0: // acierto
            g = g.vote(author);
            expected[author] = expected[author]! - 1;
          case 1: // fallo
            g = g.vote(other);
            expected[author] = expected[author]! + 2;
          default: // sin mayoría
            g = g.vote(null);
            expected[author] = expected[author]! + 2;
        }
        g = g.next();
        step++;
      }
      expect(g.finalScores, expected);
    });

    test('todos fallan: cada autor suma 2 en secreto', () {
      var g = _read(5);
      while (g.phase != DqePhase.finished) {
        g = g.vote(null).next();
      }
      expect(g.finalScores, {for (final p in _ids(5)) p: 2});
    });

    test('todos aciertan: cada autor paga 1', () {
      var g = _read(5);
      while (g.phase != DqePhase.finished) {
        g = g.vote(_authorOf(g.currentSecret)).next();
      }
      expect(g.finalScores, {for (final p in _ids(5)) p: -1});
    });

    test('el marcador final incluye a todos los jugadores y es inmutable', () {
      var g = _read(3);
      while (g.phase != DqePhase.finished) {
        g = g.vote(null).next();
      }
      expect(g.finalScores.keys, _ids(3));
      expect(() => g.finalScores['p1'] = 99, throwsUnsupportedError);
    });

    test('las constantes de fichas son las de las reglas', () {
      expect(DeQuienEsGame.hitPenalty, 1);
      expect(DeQuienEsGame.missBonus, 2);
    });
  });

  group('el autor no se filtra', () {
    test('antes de un acierto ningún estado público nombra al autor', () {
      // Se juega toda la partida con fallos: en ningún estado debe poder
      // leerse quién escribió el secreto en curso ni ningún marcador.
      var g = _read(6, seed: 9);
      while (g.phase != DqePhase.finished) {
        final author = _authorOf(g.currentSecret);
        final other = _ids(6).firstWhere((p) => p != author);
        for (final s in [g, g.vote(other), g.vote(null)]) {
          expect(() => s.finalScores, throwsStateError);
          expect(s.toString(), isNot(contains(author)));
          expect(s.toString(), isNot(contains('secreto')));
          if (s.phase == DqePhase.verdict) {
            expect(s.verdict.revealedAuthorId, isNull);
            expect(s.verdict.toString(), isNot(contains(author)));
          }
        }
        g = g.vote(other).next();
      }
    });

    test('con acierto solo se revela el autor de ese secreto', () {
      var g = _read(4);
      final first = _authorOf(g.currentSecret);
      g = g.vote(first).next();
      // Tras el acierto, el siguiente secreto no arrastra nada del anterior.
      final v = g.vote(null);
      expect(v.verdict.revealedAuthorId, isNull);
    });

    test('un fallo no revela el autor ni al votar al tramposo dos veces', () {
      final g = _read(3);
      final author = _authorOf(g.currentSecret);
      final other = _ids(3).firstWhere((p) => p != author);
      final a = g.vote(other).verdict;
      final b = g.vote(other).verdict;
      expect(a.revealedAuthorId, isNull);
      expect(b.revealedAuthorId, isNull);
    });
  });

  group('fin de partida', () {
    test('tras el último veredicto, next termina la partida', () {
      var g = _read(3);
      g = g.vote(null).next();
      g = g.vote(null).next();
      expect(g.phase, DqePhase.reading);
      g = g.vote(null).next();
      expect(g.phase, DqePhase.finished);
    });

    test('al terminar se borran los secretos de memoria', () {
      var g = _read(3);
      expect(g.holdsSecrets, isTrue);
      while (g.phase != DqePhase.finished) {
        expect(g.holdsSecrets, isTrue);
        g = g.vote(null).next();
      }
      expect(g.holdsSecrets, isFalse);
      expect(() => g.currentSecret, throwsStateError);
      expect(g.toString(), isNot(contains('secreto')));
    });

    test('escribir ya guarda secretos en memoria', () {
      final g = DeQuienEsGame.start(players: _ids(3));
      expect(g.holdsSecrets, isFalse);
      expect(g.submitSecret('uno').holdsSecrets, isTrue);
    });

    test('terminada, no admite más acciones', () {
      var g = _read(3);
      while (g.phase != DqePhase.finished) {
        g = g.vote(null).next();
      }
      expect(() => g.vote(null), throwsStateError);
      expect(() => g.next(), throwsStateError);
      expect(() => g.submitSecret('x'), throwsStateError);
    });

    test('hasta el veredicto del último secreto no hay marcador', () {
      var g = _read(3);
      g = g.vote(null).next().vote(null).next();
      expect(() => g.finalScores, throwsStateError);
      expect(() => g.vote(null).finalScores, throwsStateError);
    });
  });
}
