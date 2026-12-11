import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/cup_flag.dart';
import 'package:habinson/core/content/prompts.dart';
import 'package:habinson/core/players/player.dart';
import 'package:habinson/core/session/session_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/de_quien_es/domain/de_quien_es_engine.dart';
import 'package:habinson/games/de_quien_es/de_quien_es_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

DqeTopic _t(String id, {PromptLevel level = PromptLevel.suave}) =>
    DqeTopic(id: id, level: level, text: 'Tema $id');

List<Player> _players(int n) => [
  for (var i = 1; i <= n; i++) Player(id: 'p$i', name: 'J$i', colorIndex: i),
];

Future<ProviderContainer> _container({
  bool cup = true,
  int seed = 1,
  Map<String, Object> prefsInit = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefsInit);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      sessionClockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 22)),
      cupEnabledProvider.overrideWithValue(cup),
      dqeRandomProvider.overrideWithValue(Random(seed)),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Escribe un secreto por jugador con el controlador y deja la partida en lectura.
void _writeAll(ProviderContainer c, int n) {
  final ctrl = c.read(dqeGameProvider.notifier);
  for (var i = 1; i <= n; i++) {
    ctrl.submit('secreto de p$i');
  }
}

void main() {
  group('parseDqeTopics', () {
    test('lee id, nivel y texto, y descarta lo incompleto', () {
      final topics = parseDqeTopics('''
{ "version": 1, "items": [
  { "id": "dq001", "nivel": "suave", "texto": "Una manía" },
  { "id": "dq002", "nivel": "picante", "texto": "Un secreto" },
  { "id": "dq003", "nivel": "raro", "texto": "Nivel desconocido" },
  { "id": "dq004", "nivel": "suave", "texto": "   " },
  { "id": "dq005", "nivel": "suave" },
  { "nivel": "suave", "texto": "Sin id" }
] }''');
      expect(topics.map((t) => t.id), ['dq001', 'dq002']);
      expect(topics.first.text, 'Una manía');
      expect(topics.last.level, PromptLevel.picante);
    });

    test('el mazo real se lee entero y sus ids son únicos', () {
      final topics = parseDqeTopics(
        File('assets/content/es/de_quien_es.json').readAsStringSync(),
      );
      expect(topics, isNotEmpty);
      expect(topics.map((t) => t.id).toSet().length, topics.length);
    });
  });

  group('drawTopic', () {
    final pool = [for (var i = 1; i <= 6; i++) _t('t$i')];

    test('sortea del nivel elegido', () {
      final mixed = [
        _t('s1'),
        _t('p1', level: PromptLevel.picante),
        _t('a1', level: PromptLevel.atrevido),
      ];
      for (var seed = 0; seed < 20; seed++) {
        final t = drawTopic(
          mixed,
          levels: {PromptLevel.picante},
          random: Random(seed),
        );
        expect(t!.id, 'p1');
      }
    });

    test('con la misma semilla sale el mismo tema', () {
      final a = drawTopic(pool, levels: {PromptLevel.suave}, random: Random(5));
      final b = drawTopic(pool, levels: {PromptLevel.suave}, random: Random(5));
      expect(a!.id, b!.id);
    });

    test('"otro tema" nunca repite el actual', () {
      var current = drawTopic(pool, levels: {PromptLevel.suave}, random: Random(1))!;
      final random = Random(2);
      for (var i = 0; i < 50; i++) {
        final next = drawTopic(
          pool,
          levels: {PromptLevel.suave},
          exceptId: current.id,
          random: random,
        )!;
        expect(next.id, isNot(current.id));
        current = next;
      }
    });

    test('prefiere los temas que no han salido esta noche', () {
      final used = {for (var i = 1; i <= 5; i++) 't$i'};
      for (var seed = 0; seed < 20; seed++) {
        final t = drawTopic(
          pool,
          levels: {PromptLevel.suave},
          used: used,
          random: Random(seed),
        );
        expect(t!.id, 't6');
      }
    });

    test('si ya salieron todos, vuelve a sortear entre todos', () {
      final used = {for (final t in pool) t.id};
      final t = drawTopic(
        pool,
        levels: {PromptLevel.suave},
        used: used,
        random: Random(3),
      );
      expect(t, isNotNull);
    });

    test('sin temas posibles devuelve null', () {
      expect(drawTopic(const [], levels: {PromptLevel.suave}), isNull);
      expect(
        drawTopic(pool, levels: {PromptLevel.atrevido}, random: Random(1)),
        isNull,
      );
      // Un único tema y es el actual: no hay "otro".
      expect(
        drawTopic([_t('solo')], levels: {PromptLevel.suave}, exceptId: 'solo'),
        isNull,
      );
    });
  });

  group('DqeSetup', () {
    test('ida y vuelta, y valores rotos vuelven a los de fábrica', () {
      const s = DqeSetup(
        playerIds: {'a', 'b'},
        levels: {PromptLevel.suave, PromptLevel.picante},
      );
      final back = DqeSetup.fromJson(s.toJson());
      expect(back.playerIds, {'a', 'b'});
      expect(back.levels, {PromptLevel.suave, PromptLevel.picante});
      expect(DqeSetup.fromJson({'levels': <String>[]}).levels, {
        PromptLevel.suave,
      });
      expect(DqeSetup.fromJson(const {}).playerIds, isNull);
    });
  });

  group('controlador', () {
    test('menos de 3 o más de 10 jugadores no empiezan', () async {
      final c = await _container();
      final ctrl = c.read(dqeGameProvider.notifier);
      expect(ctrl.start(players: _players(2), topic: null), DqeStart.notEnoughPlayers);
      expect(ctrl.start(players: _players(11), topic: null), DqeStart.tooManyPlayers);
      expect(c.read(dqeGameProvider), isNull);
      expect(ctrl.start(players: _players(10), topic: 'x'), DqeStart.ok);
      expect(c.read(dqeGameProvider)!.game.phase, DqePhase.writing);
    });

    test('empezar apunta el tema como usado esta noche', () async {
      final c = await _container();
      c
          .read(dqeGameProvider.notifier)
          .start(players: _players(3), topic: 'Tema t1', topicId: 't1');
      expect(c.read(dqeUsedProvider), {'t1'});
      c.read(dqeUsedProvider.notifier).reset();
      expect(c.read(dqeUsedProvider), isEmpty);
    });

    test('al terminar anota en la Copa las fichas finales, una sola vez', () async {
      final c = await _container();
      final ctrl = c.read(dqeGameProvider.notifier);
      ctrl.start(players: _players(3), topic: null);
      _writeAll(c, 3);
      for (var i = 0; i < 3; i++) {
        expect(c.read(sessionProvider).events, isEmpty, reason: 'nada hasta el final');
        ctrl.vote(null);
        ctrl.next();
      }
      final run = c.read(dqeGameProvider)!;
      expect(run.game.phase, DqePhase.finished);
      final events = c.read(sessionProvider).events;
      expect(events, hasLength(3));
      expect(events.every((e) => e.gameId == kDeQuienEsId), isTrue);
      expect({for (final e in events) e.playerId: e.delta}, run.game.finalScores);
      expect(events.every((e) => e.delta == 2), isTrue);
      // Repetir next (ya terminada) no duplica ni lanza.
      expect(() => ctrl.next(), throwsStateError);
      expect(c.read(sessionProvider).events, hasLength(3));
    });

    test('con la Copa oculta (D26) no se anota nada', () async {
      final c = await _container(cup: false);
      final ctrl = c.read(dqeGameProvider.notifier);
      ctrl.start(players: _players(3), topic: null);
      _writeAll(c, 3);
      for (var i = 0; i < 3; i++) {
        ctrl.vote(null);
        ctrl.next();
      }
      expect(c.read(dqeGameProvider)!.game.phase, DqePhase.finished);
      expect(c.read(sessionProvider).events, isEmpty);
    });

    test('un acierto resta 1 al autor en la Copa', () async {
      final c = await _container();
      final ctrl = c.read(dqeGameProvider.notifier);
      ctrl.start(players: _players(3), topic: null);
      _writeAll(c, 3);
      final authorOfFirst = (c.read(dqeGameProvider)!.game.currentSecret).split(' ').last;
      ctrl.vote(authorOfFirst);
      ctrl.next();
      for (var i = 0; i < 2; i++) {
        ctrl.vote(null);
        ctrl.next();
      }
      final byPlayer = {
        for (final e in c.read(sessionProvider).events) e.playerId: e.delta,
      };
      expect(byPlayer[authorOfFirst], -1);
      expect(byPlayer.values.where((d) => d == 2), hasLength(2));
    });

    test('los secretos no se guardan en disco ni en la Copa', () async {
      final c = await _container();
      final ctrl = c.read(dqeGameProvider.notifier);
      ctrl.start(players: _players(3), topic: 'Tema t1');
      _writeAll(c, 3);
      for (var i = 0; i < 3; i++) {
        ctrl.vote(null);
        ctrl.next();
      }
      final prefs = c.read(sharedPreferencesProvider);
      for (final key in prefs.getKeys()) {
        expect('$key=${prefs.get(key)}', isNot(contains('secreto')), reason: key);
      }
      expect(c.read(dqeGameProvider)!.game.holdsSecrets, isFalse);
    });

    test('reset borra la partida', () async {
      final c = await _container();
      final ctrl = c.read(dqeGameProvider.notifier);
      ctrl.start(players: _players(3), topic: null);
      ctrl.reset();
      expect(c.read(dqeGameProvider), isNull);
    });
  });
}
