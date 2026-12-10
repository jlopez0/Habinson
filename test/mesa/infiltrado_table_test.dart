// Reglas de mesa de El Infiltrado (docs/PLAN_MULTIDISPOSITIVO.md, B8.1).
// Dart puro: se prueba con tools/dart_test_puro.ps1.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/infiltrado/domain/infiltrado_engine.dart';
import 'package:habinson/games/infiltrado/mesa/infiltrado_table.dart';

const _ids = ['a', 'b', 'c', 'd', 'e', 'f'];
const _palabra = 'Zarzaparrilla';
const _categoria = 'Bebidas';

List<Seat> _seats(int n) => [
  for (var i = 0; i < n; i++) Seat(id: _ids[i], name: 'Jugador ${_ids[i]}'),
];

final _t = InfiltradoTable();

TableConfig _cfg({int infiltrados = 1, int debate = 0}) => InfiltradoConfig(
  palabra: _palabra,
  categoria: _categoria,
  infiltrados: infiltrados,
  debateSegundos: debate,
).toTableConfig();

InfiltradoState _start({
  int jugadores = 4,
  int infiltrados = 1,
  int seed = 1,
  List<Seat>? seats,
}) => _t.start(
  _cfg(infiltrados: infiltrados),
  seats ?? _seats(jugadores),
  Random(seed),
);

InfiltradoState _hacer(InfiltradoState s, SeatId by, InfiltradoAccion a) =>
    _t.apply(s, by, a);

/// Todos confirman su tarjeta y alguien abre la votación.
InfiltradoState _aVotacion(InfiltradoState s) {
  for (final id in s.activos) {
    s = _hacer(s, id, const InfiltradoListo());
  }
  return _hacer(s, s.activos.first, const InfiltradoEmpezarVotacion());
}

InfiltradoState _votan(InfiltradoState s, Map<SeatId, SeatId> votos) {
  for (final e in votos.entries) {
    s = _hacer(s, e.key, InfiltradoVotar(e.value));
  }
  return s;
}

SeatId _imp(InfiltradoState s) => s.deal.impostors.first;
List<SeatId> _civ(InfiltradoState s) => s.deal.civils.toList();

String _json(InfiltradoView v) => jsonEncode(_t.viewToJson(v));

String _vistaJson(InfiltradoState s, SeatId id) => _json(_t.viewFor(s, id));

void _rechaza(void Function() f, String motivo) {
  expect(
    f,
    throwsA(
      isA<RejectedAction>().having((e) => e.reason, 'reason', motivo),
    ),
  );
}

/// Una partida de 4 con el infiltrado acusado y en su última oportunidad.
InfiltradoState _hastaUltimaOportunidad({int jugadores = 4}) {
  var s = _aVotacion(_start(jugadores: jugadores));
  final imp = _imp(s);
  final votos = <SeatId, SeatId>{};
  for (final id in s.activos) {
    votos[id] = id == imp ? _civ(s).first : imp;
  }
  s = _votan(s, votos);
  expect(s.fase, InfiltradoFase.ultimaOportunidad);
  return s;
}

void main() {
  group('start', () {
    test('identifica el juego y su version', () {
      expect(_t.gameId, 'infiltrado');
      expect(_t.version, 1);
    });

    test('reparte un infiltrado y deja la partida en la revelacion', () {
      final s = _start();
      expect(s.fase, InfiltradoFase.revelacion);
      expect(s.deal.impostors, hasLength(1));
      expect(s.deal.word, _palabra);
      expect(s.activos, ['a', 'b', 'c', 'd']);
      expect(s.aborto, isNull);
    });

    test('con la misma semilla reparte igual', () {
      expect(_start(seed: 7).deal.impostors, _start(seed: 7).deal.impostors);
    });

    test('con 5 jugadores admite 2 infiltrados', () {
      final s = _start(jugadores: 5, infiltrados: 2);
      expect(s.deal.impostors, hasLength(2));
    });

    test('menos de 3 asientos conectados lanza ArgumentError', () {
      expect(() => _start(jugadores: 2), throwsArgumentError);
      final seats = [
        const Seat(id: 'a', name: 'A'),
        const Seat(id: 'b', name: 'B'),
        const Seat(id: 'c', name: 'C', connected: false),
      ];
      expect(() => _start(seats: seats), throwsArgumentError);
    });

    test('2 infiltrados con 4 jugadores lanza ArgumentError', () {
      expect(() => _start(jugadores: 4, infiltrados: 2), throwsArgumentError);
    });

    test('config sin palabra o con tipos mal lanza ArgumentError', () {
      expect(
        () => _t.start(const TableConfig(), _seats(4), Random(1)),
        throwsArgumentError,
      );
      expect(
        () => _t.start(
          const TableConfig(
            options: {'palabra': 3, 'categoria': 'x', 'infiltrados': 1},
          ),
          _seats(4),
          Random(1),
        ),
        throwsArgumentError,
      );
    });

    test('un asiento desconectado al empezar queda fuera del reparto', () {
      final seats = [..._seats(4), const Seat(id: 'z', name: 'Z', connected: false)];
      final s = _start(seats: seats);
      expect(s.activos, ['a', 'b', 'c', 'd']);
      expect(s.deal.players, isNot(contains('z')));
      final v = _t.viewFor(s, 'z');
      expect(v.miRol, isNull);
      expect(v.palabra, isNull);
    });
  });

  group('revelacion', () {
    test('el civil ve palabra y categoria; el infiltrado solo la categoria', () {
      final s = _start();
      final civ = _t.viewFor(s, _civ(s).first);
      expect(civ.miRol, InfiltradoRole.civil);
      expect(civ.palabra, _palabra);
      expect(civ.categoria, _categoria);

      final imp = _t.viewFor(s, _imp(s));
      expect(imp.miRol, InfiltradoRole.impostor);
      expect(imp.palabra, isNull);
      expect(imp.categoria, _categoria);
      expect(_json(imp), isNot(contains(_palabra)));
    });

    test('el infiltrado no recibe la palabra en ninguna fase hasta el resultado', () {
      var s = _start(jugadores: 5, infiltrados: 2);
      final imps = s.deal.impostors.toList();
      void sinPalabra() {
        for (final i in imps) {
          expect(_vistaJson(s, i), isNot(contains(_palabra)), reason: '${s.fase}');
        }
      }

      sinPalabra();
      for (final id in s.activos) {
        s = _hacer(s, id, const InfiltradoListo());
      }
      sinPalabra();
      s = _hacer(s, 'a', const InfiltradoEmpezarVotacion());
      sinPalabra();
      final civ = _civ(s);
      final votos = {
        for (final id in s.activos) id: id == civ.first ? civ.last : civ.first,
      };
      final ultimo = votos.keys.last;
      s = _votan(s, {
        for (final e in votos.entries)
          if (e.key != ultimo) e.key: e.value,
      });
      expect(s.fase, InfiltradoFase.votacion);
      sinPalabra();
      s = _hacer(s, ultimo, InfiltradoVotar(votos[ultimo]!));
      expect(s.fase, InfiltradoFase.resultado);
      for (final i in imps) {
        expect(_vistaJson(s, i), contains(_palabra));
      }
    });

    test('la vista no revela quien es el otro infiltrado', () {
      final s = _start(jugadores: 5, infiltrados: 2);
      for (final id in s.activos) {
        final v = _t.viewFor(s, id);
        expect(v.resultado, isNull);
        expect(v.acusado, isNull);
      }
    });

    test('pendientes son los que aun no han confirmado', () {
      var s = _start();
      s = _hacer(s, 'b', const InfiltradoListo());
      expect(_t.viewFor(s, 'a').pendientes, ['a', 'c', 'd']);
    });

    test('cuando todos confirman pasa al debate', () {
      var s = _start();
      for (final id in ['a', 'b', 'c']) {
        s = _hacer(s, id, const InfiltradoListo());
        expect(s.fase, InfiltradoFase.revelacion);
      }
      s = _hacer(s, 'd', const InfiltradoListo());
      expect(s.fase, InfiltradoFase.debate);
    });

    test('confirmar dos veces se rechaza', () {
      final s = _hacer(_start(), 'a', const InfiltradoListo());
      _rechaza(() => _hacer(s, 'a', const InfiltradoListo()), 'ya_listo');
    });

    test('no se puede votar ni abrir la votacion en la revelacion', () {
      final s = _start();
      _rechaza(() => _hacer(s, 'a', const InfiltradoVotar('b')), 'fase_incorrecta');
      _rechaza(
        () => _hacer(s, 'a', const InfiltradoEmpezarVotacion()),
        'fase_incorrecta',
      );
    });

    test('un asiento desconocido se rechaza', () {
      _rechaza(
        () => _hacer(_start(), 'zz', const InfiltradoListo()),
        'asiento_desconocido',
      );
    });
  });

  group('debate', () {
    test('cualquier asiento activo abre la votacion', () {
      var s = _start();
      for (final id in s.activos) {
        s = _hacer(s, id, const InfiltradoListo());
      }
      expect(s.fase, InfiltradoFase.debate);
      s = _hacer(s, 'c', const InfiltradoEmpezarVotacion());
      expect(s.fase, InfiltradoFase.votacion);
      expect(s.candidatos, isNull);
    });

    test('el tiempo de debate llega a la vista', () {
      final s = _t.start(_cfg(debate: 180), _seats(4), Random(1));
      expect(_t.viewFor(s, 'a').debateSegundos, 180);
    });
  });

  group('votacion', () {
    test('el voto es secreto hasta el recuento', () {
      var s = _aVotacion(_start());
      final imp = _imp(s);
      final civ = _civ(s);
      s = _hacer(s, civ[0], InfiltradoVotar(imp));
      s = _hacer(s, civ[1], InfiltradoVotar(imp));

      // El que ha votado ve el suyo; los demas no ven ningun voto ajeno.
      expect(_t.viewFor(s, civ[0]).miVoto, imp);
      expect(_t.viewFor(s, civ[1]).miVoto, imp);
      expect(_t.viewFor(s, civ[2]).miVoto, isNull);
      expect(_t.viewFor(s, imp).miVoto, isNull);
      for (final id in s.activos) {
        final v = _t.viewFor(s, id);
        expect(v.recuentos, isEmpty);
        expect(v.pendientes, unorderedEquals([civ[2], imp]));
        final j = jsonDecode(_json(v)) as Map<String, dynamic>;
        expect(j.containsKey('votos'), isFalse);
      }
    });

    test('no se puede votar a uno mismo ni a quien no existe', () {
      final s = _aVotacion(_start());
      _rechaza(() => _hacer(s, 'a', const InfiltradoVotar('a')), 'voto_a_si_mismo');
      _rechaza(() => _hacer(s, 'a', const InfiltradoVotar('zz')), 'candidato_no_valido');
    });

    test('no se puede votar dos veces', () {
      final s = _hacer(_aVotacion(_start()), 'a', const InfiltradoVotar('b'));
      _rechaza(() => _hacer(s, 'a', const InfiltradoVotar('c')), 'ya_votado');
    });

    test('acusar a un civil: el infiltrado gana y cada civil pierde 1 ficha', () {
      var s = _aVotacion(_start());
      final imp = _imp(s);
      final civ = _civ(s);
      s = _votan(s, {
        civ[1]: civ[0],
        civ[2]: civ[0],
        imp: civ[0],
        civ[0]: imp,
      });
      expect(s.fase, InfiltradoFase.resultado);
      final r = _t.viewFor(s, civ[1]).resultado!;
      expect(r.acusado, civ[0]);
      expect(r.capturado, isFalse);
      expect(r.ganaInfiltrado, isTrue);
      expect(r.deltas, {
        imp: 0,
        for (final c in civ) c: -InfiltradoEngine.escapedPenalty,
      });
      expect(r.impostores, [imp]);
      expect(r.palabra, _palabra);
    });

    test('acusar al infiltrado abre la ultima oportunidad solo para el', () {
      final s = _hastaUltimaOportunidad();
      final imp = _imp(s);
      for (final id in s.activos) {
        final v = _t.viewFor(s, id);
        expect(v.fase, InfiltradoFase.ultimaOportunidad);
        expect(v.acusado, imp);
        expect(v.pendientes, [imp]);
        expect(v.resultado, isNull);
      }
      _rechaza(
        () => _hacer(s, _civ(s).first, const InfiltradoAdivinar('lo que sea')),
        'solo_adivina_el_acusado',
      );
    });

    test('la votacion cerrada se hace publica con el recuento', () {
      final s = _hastaUltimaOportunidad();
      final v = _t.viewFor(s, _civ(s).first);
      expect(v.recuentos, hasLength(1));
      expect(v.recuentos.first[_imp(s)], _civ(s).first); // voter -> objetivo
      expect(v.recuentos.first.values.where((t) => t == _imp(s)), hasLength(3));
    });
  });

  group('ultima oportunidad', () {
    test('acertar la palabra (sin tildes ni mayusculas) da la victoria al infiltrado', () {
      var s = _hastaUltimaOportunidad();
      final imp = _imp(s);
      s = _hacer(s, imp, const InfiltradoAdivinar('  zarzaparrilla '));
      expect(s.fase, InfiltradoFase.resultado);
      final r = _t.viewFor(s, 'a').resultado!;
      expect(r.capturado, isTrue);
      expect(r.acerto, isTrue);
      expect(r.ganaInfiltrado, isTrue);
      expect(r.deltas[imp], 0);
      for (final c in _civ(s)) {
        expect(r.deltas[c], -InfiltradoEngine.escapedPenalty);
      }
    });

    test('fallar o no responder: el infiltrado pierde 2 fichas', () {
      for (final palabra in <String?>['Banana-xyz', null]) {
        var s = _hastaUltimaOportunidad();
        final imp = _imp(s);
        s = _hacer(s, imp, InfiltradoAdivinar(palabra));
        final r = _t.viewFor(s, 'a').resultado!;
        expect(r.acerto, isFalse, reason: '$palabra');
        expect(r.ganaInfiltrado, isFalse);
        expect(r.deltas[imp], -InfiltradoEngine.caughtPenalty);
        for (final c in _civ(s)) {
          expect(r.deltas[c], 0);
        }
      }
    });

    test('la palabra tecleada no aparece en ninguna vista ajena', () {
      var s = _hastaUltimaOportunidad();
      final imp = _imp(s);
      s = _hacer(s, imp, const InfiltradoAdivinar('Banana-xyz'));
      for (final id in s.activos) {
        expect(_vistaJson(s, id), isNot(contains('Banana')), reason: id);
        expect(_vistaJson(s, id), isNot(contains('xyz')), reason: id);
      }
      // Solo se ve que fallo y cual era la palabra real.
      final r = _t.viewFor(s, _civ(s).first).resultado!;
      expect(r.acerto, isFalse);
      expect(r.palabra, _palabra);
    });

    test('palabra vacia o demasiado larga se rechaza', () {
      final s = _hastaUltimaOportunidad();
      final imp = _imp(s);
      _rechaza(() => _hacer(s, imp, const InfiltradoAdivinar('   ')), 'palabra_invalida');
      _rechaza(
        () => _hacer(s, imp, InfiltradoAdivinar('x' * 41)),
        'palabra_invalida',
      );
    });

    test('no se puede adivinar fuera de la ultima oportunidad', () {
      final s = _aVotacion(_start());
      _rechaza(
        () => _hacer(s, _imp(s), const InfiltradoAdivinar('x')),
        'fase_incorrecta',
      );
    });

    test('con la partida terminada no se admite nada', () {
      var s = _hastaUltimaOportunidad();
      s = _hacer(s, _imp(s), const InfiltradoAdivinar('x'));
      _rechaza(() => _hacer(s, 'a', const InfiltradoListo()), 'partida_terminada');
    });
  });

  group('desempate', () {
    InfiltradoState empate() {
      var s = _aVotacion(_start());
      final imp = _imp(s);
      final civ = _civ(s);
      // imp: 2 votos (civ[0], civ[2]) y civ[0]: 2 votos (imp, civ[1]).
      s = _votan(s, {
        imp: civ[0],
        civ[0]: imp,
        civ[1]: civ[0],
        civ[2]: imp,
      });
      return s;
    }

    test('un empate abre una segunda votacion solo entre los empatados', () {
      final s = empate();
      expect(s.fase, InfiltradoFase.votacion);
      expect(s.candidatos, {_imp(s), _civ(s).first});
      final v = _t.viewFor(s, 'a');
      expect(v.candidatos, unorderedEquals([_imp(s), _civ(s).first]));
      expect(v.miVoto, isNull);
      expect(v.recuentos, hasLength(1)); // el recuento del empate ya es publico
      expect(v.pendientes, unorderedEquals(s.activos));
    });

    test('en el desempate solo se puede votar a los empatados', () {
      final s = empate();
      final fuera = _civ(s)[1];
      _rechaza(
        () => _hacer(s, _civ(s)[2], InfiltradoVotar(fuera)),
        'candidato_no_valido',
      );
    });

    test('el desempate decide el acusado', () {
      var s = empate();
      final imp = _imp(s);
      final civ = _civ(s);
      s = _votan(s, {imp: civ[0], civ[0]: imp, civ[1]: imp, civ[2]: imp});
      expect(s.fase, InfiltradoFase.ultimaOportunidad);
      expect(_t.viewFor(s, 'a').acusado, imp);
      expect(_t.viewFor(s, 'a').recuentos, hasLength(2));
    });

    test('si vuelve a empatar nadie es acusado y gana el infiltrado', () {
      var s = empate();
      final imp = _imp(s);
      final civ = _civ(s);
      s = _votan(s, {imp: civ[0], civ[0]: imp, civ[1]: imp, civ[2]: civ[0]});
      expect(s.fase, InfiltradoFase.resultado);
      final r = _t.viewFor(s, 'a').resultado!;
      expect(r.acusado, isNull);
      expect(r.capturado, isFalse);
      expect(r.ganaInfiltrado, isTrue);
      expect(r.deltas[civ[0]], -InfiltradoEngine.escapedPenalty);
    });
  });

  group('onSeatGone', () {
    test('abandono a mitad de la votacion: se descartan sus votos y los dirigidos a el', () {
      var s = _aVotacion(_start(jugadores: 5));
      s = _votan(s, {'a': 'b', 'b': 'c', 'c': 'b'});
      s = _t.onSeatGone(s, 'b');
      expect(s.activos, ['a', 'c', 'd', 'e']);
      // a y c votaban a b: vuelven a estar pendientes. El voto de b se perdio.
      expect(_t.viewFor(s, 'a').miVoto, isNull);
      expect(_t.viewFor(s, 'c').miVoto, isNull);
      expect(_t.viewFor(s, 'a').pendientes, unorderedEquals(['a', 'c', 'd', 'e']));
      _rechaza(() => _hacer(s, 'b', const InfiltradoVotar('a')), 'asiento_ausente');
      _rechaza(() => _hacer(s, 'a', const InfiltradoVotar('b')), 'candidato_no_valido');
    });

    test('si el ultimo en votar se va, el recuento se hace con los demas', () {
      var s = _aVotacion(_start(jugadores: 5));
      final imp = _imp(s);
      final civ = _civ(s);
      // Todos votan al infiltrado menos civ[3], que es el que se va.
      for (final id in [civ[0], civ[1], civ[2]]) {
        s = _hacer(s, id, InfiltradoVotar(imp));
      }
      s = _hacer(s, imp, InfiltradoVotar(civ[0]));
      expect(s.fase, InfiltradoFase.votacion);
      s = _t.onSeatGone(s, civ[3]);
      expect(s.fase, InfiltradoFase.ultimaOportunidad);
      expect(_t.viewFor(s, 'a').acusado, imp);
    });

    test('el que se va no paga fichas', () {
      var s = _aVotacion(_start(jugadores: 5));
      final imp = _imp(s);
      final civ = _civ(s);
      s = _t.onSeatGone(s, civ[3]);
      // Acusan a civ[0]: el infiltrado gana y los civiles activos pagan.
      s = _votan(s, {
        imp: civ[0],
        civ[1]: civ[0],
        civ[2]: civ[0],
        civ[0]: imp,
      });
      final r = _t.viewFor(s, imp).resultado!;
      expect(r.deltas[civ[3]], 0);
      expect(r.deltas[civ[0]], -InfiltradoEngine.escapedPenalty);
    });

    test('si se va un candidato del desempate, se repite la primera votacion', () {
      var s = _aVotacion(_start(jugadores: 5));
      final imp = _imp(s);
      final civ = _civ(s);
      // Empate imp 2 - civ[0] 2 (+ civ[3] vota a civ[1]).
      s = _votan(s, {
        imp: civ[0],
        civ[0]: imp,
        civ[1]: civ[0],
        civ[2]: imp,
        civ[3]: civ[1],
      });
      expect(s.candidatos, isNotNull);
      s = _t.onSeatGone(s, civ[0]);
      expect(s.fase, InfiltradoFase.votacion);
      expect(s.candidatos, isNull);
      expect(_t.viewFor(s, imp).pendientes, unorderedEquals(s.activos));
    });

    test('quedar con menos de 3 jugadores aborta la partida', () {
      var s = _start();
      s = _t.onSeatGone(s, _civ(s)[0]);
      expect(s.aborto, isNull); // quedan 3: aun se puede jugar
      s = _t.onSeatGone(s, _civ(s)[1]);
      expect(s.fase, InfiltradoFase.resultado);
      expect(s.aborto, InfiltradoAborto.pocosJugadores);
      final v = _t.viewFor(s, _imp(s));
      expect(v.aborto, InfiltradoAborto.pocosJugadores);
      expect(v.resultado, isNull);
    });

    test('si se van todos los infiltrados no hay partida', () {
      var s = _start();
      s = _t.onSeatGone(s, _imp(s));
      expect(s.fase, InfiltradoFase.resultado);
      expect(s.aborto, InfiltradoAborto.sinInfiltrado);
    });

    test('con 2 infiltrados, irse uno no corta la partida', () {
      var s = _start(jugadores: 6, infiltrados: 2);
      final imps = s.deal.impostors.toList();
      s = _t.onSeatGone(s, imps.first);
      expect(s.aborto, isNull);
      expect(s.fase, InfiltradoFase.revelacion);
    });

    test('si se va el unico infiltrado en su ultima oportunidad, no hay partida', () {
      var s = _hastaUltimaOportunidad(jugadores: 5);
      expect(s.deal.impostors, hasLength(1));
      s = _t.onSeatGone(s, _imp(s));
      expect(s.aborto, InfiltradoAborto.sinInfiltrado);
    });

    test('con 2 infiltrados, si el acusado se va el otro sigue y se resuelve', () {
      var s = _aVotacion(_start(jugadores: 6, infiltrados: 2));
      final imps = s.deal.impostors.toList();
      final civ = _civ(s);
      final votos = {
        for (final id in s.activos) id: id == imps[0] ? civ[0] : imps[0],
      };
      s = _votan(s, votos);
      expect(s.fase, InfiltradoFase.ultimaOportunidad);
      s = _t.onSeatGone(s, imps[0]);
      expect(s.fase, InfiltradoFase.resultado);
      final r = _t.viewFor(s, civ[0]).resultado!;
      expect(r.capturado, isTrue);
      expect(r.acerto, isFalse);
      expect(r.ganaInfiltrado, isFalse);
      expect(r.deltas[imps[0]], 0); // quien se fue no paga
      expect(r.deltas[imps[1]], -InfiltradoEngine.caughtPenalty);
    });

    test('un asiento desconocido lanza ArgumentError y repetir no hace nada', () {
      final s = _start();
      expect(() => _t.onSeatGone(s, 'zz'), throwsArgumentError);
      final n = _t.onSeatGone(s, 'd');
      expect(identical(_t.onSeatGone(n, 'd'), n), isTrue);
    });

    test('irse durante la revelacion no bloquea a los demas', () {
      var s = _start(jugadores: 5);
      final quien = _civ(s).first;
      for (final id in s.activos.where((x) => x != quien)) {
        s = _hacer(s, id, const InfiltradoListo());
      }
      expect(s.fase, InfiltradoFase.revelacion);
      s = _t.onSeatGone(s, quien);
      expect(s.fase, InfiltradoFase.debate);
    });
  });

  group('inmutabilidad', () {
    test('apply no modifica el estado anterior', () {
      final s0 = _start();
      final s1 = _hacer(s0, 'a', const InfiltradoListo());
      expect(s0.listos, isEmpty);
      expect(s1.listos, {'a'});
    });
  });

  group('codecs', () {
    test('las acciones hacen ida y vuelta por JSON', () {
      for (final a in <InfiltradoAccion>[
        const InfiltradoListo(),
        const InfiltradoEmpezarVotacion(),
        const InfiltradoVotar('b'),
        const InfiltradoAdivinar('Paella'),
        const InfiltradoAdivinar(null),
      ]) {
        final j = jsonDecode(jsonEncode(_t.actionToJson(a)));
        final b = _t.actionFromJson(j);
        expect(b.runtimeType, a.runtimeType);
        expect(jsonEncode(_t.actionToJson(b)), jsonEncode(_t.actionToJson(a)));
      }
    });

    test('una accion mal formada se rechaza', () {
      for (final j in <Object?>[
        null,
        'listo',
        {'t': 'nada'},
        {'t': 'votar'},
        {'t': 'votar', 'objetivo': 3},
        {'t': 'adivinar', 'palabra': 3},
      ]) {
        _rechaza(() => _t.actionFromJson(j), 'accion_mal_formada');
      }
    });

    test('las vistas hacen ida y vuelta por JSON en todas las fases', () {
      var s = _start(jugadores: 5, infiltrados: 2);
      final vistas = <InfiltradoState>[s];
      for (final id in s.activos) {
        s = _hacer(s, id, const InfiltradoListo());
      }
      vistas.add(s);
      s = _hacer(s, 'a', const InfiltradoEmpezarVotacion());
      vistas.add(s);
      final imp = s.deal.impostors.first;
      s = _votan(s, {
        for (final id in s.activos) id: id == imp ? _civ(s).first : imp,
      });
      vistas.add(s);
      s = _hacer(s, imp, const InfiltradoAdivinar('otra'));
      vistas.add(s);
      for (final st in vistas) {
        for (final id in st.seatIds) {
          final v = _t.viewFor(st, id);
          final j = jsonDecode(jsonEncode(_t.viewToJson(v)));
          final v2 = _t.viewFromJson(j);
          expect(jsonEncode(_t.viewToJson(v2)), jsonEncode(_t.viewToJson(v)));
        }
      }
    });

    test('viewFor de un asiento desconocido lanza ArgumentError', () {
      expect(() => _t.viewFor(_start(), 'zz'), throwsArgumentError);
    });
  });
}
