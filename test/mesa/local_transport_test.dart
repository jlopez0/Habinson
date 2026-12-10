import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/local_transport.dart';
import 'package:habinson/core/mesa/table_game.dart';

/// Estado del juego de prueba: un contador publico y un secreto por asiento.
class _S {
  const _S(this.total, this.secrets, this.gone, this.seed);
  final int total;
  final Map<String, int> secrets;
  final Set<String> gone;
  final int seed;
}

/// Accion: sumar [n] al total y fijar el secreto de quien actua. `n < 0` se
/// rechaza.
class _Add {
  const _Add(this.n);
  final int n;
}

/// Vista: lo publico mas el secreto del propio asiento (nunca el de otros).
class _V {
  const _V(this.total, this.mySecret, [this.seed = 0]);
  final int total;
  final int? mySecret;
  final int seed;
}

class _CounterGame extends TableGame<_S, _Add, _V> {
  @override
  String get gameId => 'contador';
  @override
  int get version => 1;

  @override
  _S start(TableConfig c, List<Seat> seats, Random rng) =>
      _S(0, {for (final s in seats) s.id: 0}, const {}, rng.nextInt(1000));

  @override
  _S apply(_S s, SeatId by, _Add action) {
    if (action.n < 0) throw const RejectedAction('negativo');
    return _S(s.total + action.n, {...s.secrets, by: action.n}, s.gone, s.seed);
  }

  @override
  _S onSeatGone(_S s, SeatId seat) =>
      _S(s.total, s.secrets, {...s.gone, seat}, s.seed);

  @override
  _V viewFor(_S s, SeatId seat) =>
      _V(s.total + s.gone.length, s.secrets[seat], s.seed);

  @override
  Object? actionToJson(_Add a) => {'n': a.n};
  @override
  _Add actionFromJson(Object? json) => _Add((json! as Map)['n'] as int);
  @override
  Object? viewToJson(_V v) => {'total': v.total, 'mySecret': v.mySecret};
  @override
  _V viewFromJson(Object? json) {
    final m = json! as Map;
    return _V(m['total'] as int, m['mySecret'] as int?);
  }
}

const _seats = [Seat(id: 'ana', name: 'Ana'), Seat(id: 'beto', name: 'Beto')];

LocalTransport<_S, _Add, _V> _make({int seed = 7, String me = 'ana'}) =>
    LocalTransport(
      game: _CounterGame(),
      config: const TableConfig(),
      seats: _seats,
      rng: Random(seed),
      me: me,
    );

/// Deja correr la cola de eventos para que lleguen las emisiones de los streams.
Future<void> _pump() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('LocalTransport', () {
    test('un oyente nuevo recibe de inmediato la vista actual', () async {
      final t = _make();
      final v = await t.views.first;
      expect(v.total, 0);
      expect(v.mySecret, 0);
      await t.close();
    });

    test(
      'send aplica la accion como el asiento actual y emite su vista',
      () async {
        final t = _make();
        final seen = <_V>[];
        final sub = t.views.listen(seen.add);
        await t.send(const _Add(5));
        await _pump();
        expect(seen.last.total, 5);
        expect(seen.last.mySecret, 5);
        await sub.cancel();
        await t.close();
      },
    );

    test('cada asiento ve solo su secreto al pasar el movil', () async {
      final t = _make();
      await t.send(const _Add(5)); // lo hace Ana
      t.switchTo('beto');
      await t.send(const _Add(9)); // lo hace Beto
      final vBeto = await t.views.first;
      expect(t.me, 'beto');
      expect(vBeto.total, 14);
      expect(vBeto.mySecret, 9, reason: 'Beto ve el suyo, no el de Ana');
      t.switchTo('ana');
      final vAna = await t.views.first;
      expect(vAna.mySecret, 5, reason: 'Ana ve el suyo, no el de Beto');
      await t.close();
    });

    test(
      'una accion rechazada lanza RejectedAction y no cambia nada',
      () async {
        final t = _make();
        final seen = <_V>[];
        final sub = t.views.listen(seen.add);
        await _pump();
        final before = seen.length;
        await expectLater(
          t.send(const _Add(-1)),
          throwsA(isA<RejectedAction>()),
        );
        await _pump();
        expect(seen.length, before, reason: 'no se emite vista nueva');
        expect((await t.views.first).total, 0);
        await sub.cancel();
        await t.close();
      },
    );

    test('el Random sembrado llega a start y es reproducible', () async {
      final a = (await _make(seed: 42).views.first).seed;
      final b = (await _make(seed: 42).views.first).seed;
      final c = (await _make(seed: 43).views.first).seed;
      expect(a, b);
      expect(a, isNot(c));
    });

    test('markSeatGone aplica onSeatGone, marca el asiento y emite', () async {
      final t = _make();
      final seenViews = <_V>[];
      final seenRosters = <Roster>[];
      final s1 = t.views.listen(seenViews.add);
      final s2 = t.roster.listen(seenRosters.add);
      await _pump();
      t.markSeatGone('beto');
      await _pump();
      expect(seenViews.last.total, 1, reason: 'onSeatGone se aplico');
      expect(
        seenRosters.last.seats.firstWhere((s) => s.id == 'beto').connected,
        isFalse,
      );
      expect(
        seenRosters.last.seats.firstWhere((s) => s.id == 'ana').connected,
        isTrue,
      );
      await s1.cancel();
      await s2.cancel();
      await t.close();
    });

    test('el roster inicial llega a un oyente nuevo', () async {
      final t = _make();
      final r = await t.roster.first;
      expect(r.seats.map((s) => s.id), ['ana', 'beto']);
      expect(r.seats.every((s) => s.connected), isTrue);
      await t.close();
    });

    test('switchTo con un asiento desconocido lanza ArgumentError', () {
      final t = _make();
      expect(() => t.switchTo('zoe'), throwsArgumentError);
    });

    test('markSeatGone con un asiento desconocido lanza ArgumentError', () {
      final t = _make();
      expect(() => t.markSeatGone('zoe'), throwsArgumentError);
    });

    test('el asiento inicial debe existir', () {
      expect(() => _make(me: 'zoe'), throwsArgumentError);
    });

    test('tras close, send lanza StateError y los streams terminan', () async {
      final t = _make();
      await t.close();
      await expectLater(t.send(const _Add(1)), throwsStateError);
      expect(await t.views.toList(), isEmpty);
    });

    test('los codecs del juego hacen ida y vuelta', () {
      final g = _CounterGame();
      expect(g.actionFromJson(g.actionToJson(const _Add(3))).n, 3);
      expect(g.viewFromJson(g.viewToJson(const _V(4, 2))).mySecret, 2);
    });
  });
}
