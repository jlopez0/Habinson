// Reglas de mesa del juego de cifras (docs/PLAN_MULTIDISPOSITIVO.md, A2.3):
// CifrasTable para M1 A ojo, M2 Mas o menos y M3 El farol.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';

const _ids = ['a', 'b', 'c', 'd', 'e'];

List<Seat> _seats(int n) => [
  for (var i = 0; i < n; i++) Seat(id: _ids[i], name: 'Jugador ${_ids[i]}'),
];

/// Item con valor distintivo (para buscarlo en el JSON de una vista): los pares
/// son `log` (habitantes), los impares `lineal` (anos).
CifraItem _item(int i) {
  final lineal = i.isOdd;
  return CifraItem(
    id: 'cf_${(i + 1).toString().padLeft(4, '0')}',
    categoria: 'Geografía',
    pregunta: '¿Cuánto es el dato $i?',
    valor: lineal ? 1900.0 + i * 5 : 7000000.0 + i * 1000 + 321,
    unidad: lineal ? 'años' : 'habitantes',
    escala: lineal ? CifraEscala.lineal : CifraEscala.log,
    decimales: 0,
    fechaDato: '2024',
    volatil: CifraVolatil.fijo,
    fuente: 'Fuente $i',
    url: 'https://example.org/$i',
    verificado: true,
    verificadoEl: DateTime(2026, 12, 2),
  );
}

CifraItem _conEstable(CifraItem i) => CifraItem(
  id: i.id,
  categoria: i.categoria,
  pregunta: i.pregunta,
  valor: i.valor,
  unidad: i.unidad,
  escala: i.escala,
  decimales: i.decimales,
  fechaDato: i.fechaDato,
  estable: true,
  volatil: i.volatil,
  fuente: i.fuente,
  url: i.url,
  verificado: i.verificado,
  verificadoEl: i.verificadoEl,
);

List<CifraItem> _deck(int n) => [for (var i = 0; i < n; i++) _item(i)];

TableConfig _cfg(
  CifrasMecanica m, {
  int n = 20,
  int rondas = 8,
  ConsequenceMode modo = ConsequenceMode.puntos,
}) => CifrasConfig(
  mecanica: m,
  items: _deck(n),
  rondas: rondas,
  modo: modo,
  anioMaximo: 2026,
).toTableConfig();

final _t = CifrasTable();

CifrasState _start(
  CifrasMecanica m, {
  int jugadores = 3,
  int seed = 1,
  int n = 20,
  int rondas = 8,
}) => _t.start(_cfg(m, n: n, rondas: rondas), _seats(jugadores), Random(seed));

String _json(CifrasState s) => jsonEncode(s.toJson());

void _numeros(Object? j, Set<double> out) {
  if (j is num) {
    out.add(j.toDouble());
  } else if (j is Map) {
    for (final v in j.values) {
      _numeros(v, out);
    }
  } else if (j is List) {
    for (final v in j) {
      _numeros(v, out);
    }
  }
}

/// `true` si la vista serializada contiene el numero [x] en algun sitio.
bool _viewTiene(CifrasState s, String seat, double x) {
  final out = <double>{};
  _numeros(jsonDecode(jsonEncode(_t.viewToJson(_t.viewFor(s, seat)))), out);
  return out.contains(x);
}

Map<String, double> _respuestasM1(CifraItem item, List<String> ids) => {
  for (var i = 0; i < ids.length; i++)
    ids[i]: item.escala == CifraEscala.log
        ? item.valor * (1 + 0.15 * (i + 1))
        : item.valor + (i + 1) * 3,
};

void _suma(Map<String, int> acc, Map<String, int> d) =>
    d.forEach((k, v) => acc[k] = (acc[k] ?? 0) + v);

void main() {
  group('Configuracion', () {
    test('M1, M2 y M3 se ofrecen en los tres modos; ninguna es de apuesta', () {
      for (final modo in ConsequenceMode.values) {
        expect(
          CifrasMecanica.disponiblesEn(modo),
          [CifrasMecanica.aOjo, CifrasMecanica.masMenos, CifrasMecanica.farol],
          reason: '$modo',
        );
      }
      for (final m in CifrasMecanica.disponiblesEn(ConsequenceMode.retos)) {
        expect(m.apuesta, isFalse, reason: 'En Retos nunca hay apuestas: $m');
      }
    });

    test('minimo de jugadores por mecanica: 2, 2 y 3', () {
      expect(CifrasMecanica.aOjo.minJugadores, 2);
      expect(CifrasMecanica.masMenos.minJugadores, 2);
      expect(CifrasMecanica.farol.minJugadores, 3);
      expect(CifrasMecanica.farol.admite(2), isFalse);
      expect(CifrasMecanica.farol.admite(3), isTrue);
    });

    test('por defecto son 8 rondas', () {
      expect(kCifrasRondas, 8);
      final s = _t.start(
        CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(20),
        ).toTableConfig(),
        _seats(2),
        Random(1),
      );
      expect(s.rondasTotal, 8);
      expect(s.items, hasLength(8));
    });

    test('una mecanica no admitida por el modo se rechaza al leer la config', () {
      expect(
        () => CifrasConfig.fromTableConfig(
          const TableConfig(options: {'mecanica': 'inventada'}),
        ),
        throwsArgumentError,
      );
    });

    test('con menos jugadores que el minimo, start lanza ArgumentError', () {
      expect(() => _start(CifrasMecanica.aOjo, jugadores: 1), throwsArgumentError);
      expect(() => _start(CifrasMecanica.farol, jugadores: 2), throwsArgumentError);
    });

    test('los asientos desconectados no cuentan para el minimo', () {
      final seats = [..._seats(3)];
      seats[2] = seats[2].copyWith(connected: false);
      expect(
        () => _t.start(_cfg(CifrasMecanica.farol), seats, Random(1)),
        throwsArgumentError,
      );
    });

    test('mazo vacio: ArgumentError; mazo corto: menos rondas (mazo agotado)', () {
      expect(
        () => _start(CifrasMecanica.aOjo, n: 0),
        throwsArgumentError,
      );
      final s = _start(CifrasMecanica.aOjo, n: 3);
      expect(s.rondasTotal, 3);
    });

    test('la baraja no repite items dentro de la partida', () {
      for (final seed in [1, 2, 3, 99]) {
        final s = _start(CifrasMecanica.aOjo, seed: seed);
        final ids = s.items.map((i) => i.id).toList();
        expect(ids.toSet(), hasLength(8), reason: 'seed $seed');
      }
    });

    test('con el mismo Random sembrado, la misma partida; con otro, distinta', () {
      List<String> orden(int seed) =>
          _start(CifrasMecanica.masMenos, seed: seed).items.map((i) => i.id).toList();
      expect(orden(5), orden(5));
      expect(orden(5), isNot(orden(6)));
    });

    test('un mazo con ids repetidos no repite cartas', () {
      final cfg = CifrasConfig(
        mecanica: CifrasMecanica.aOjo,
        items: [..._deck(4), ..._deck(4)],
        anioMaximo: 2026,
      ).toTableConfig();
      final s = _t.start(cfg, _seats(2), Random(1));
      expect(s.rondasTotal, 4);
      expect(s.items.map((i) => i.id).toSet(), hasLength(4));
    });

    test('M2 y M3 generan sus referencias de ronda con el Random inyectado', () {
      final a = _start(CifrasMecanica.masMenos, seed: 11);
      final b = _start(CifrasMecanica.masMenos, seed: 11);
      expect(a.referencias, b.referencias);
      expect(a.referencias.every((r) => r != null), isTrue);
      for (var i = 0; i < a.rondasTotal; i++) {
        expect(a.referencias[i], isNot(a.items[i].valor));
      }
      final f = _start(CifrasMecanica.farol, seed: 11, jugadores: 3);
      expect(f.falsas.every((r) => r != null), isTrue);
      expect(f.referencias.every((r) => r == null), isTrue);
    });
  });

  group('M1 A ojo', () {
    test('partida completa: acumula los deltas de puntuarAOjo', () {
      var s = _start(CifrasMecanica.aOjo, seed: 7);
      final ids = ['a', 'b', 'c'];
      final esperado = {for (final i in ids) i: 0};
      var rondas = 0;
      while (s.fase != CifrasFase.fin) {
        expect(s.fase, CifrasFase.respuestas);
        expect(s.rondaNumero, rondas + 1);
        final item = s.item;
        final resp = _respuestasM1(item, ids);
        for (final e in resp.entries) {
          s = _t.apply(s, e.key, CifrasResponder(e.value));
        }
        s = _t.apply(s, 'a', const CifrasRevelar());
        expect(s.fase, CifrasFase.revelado);
        final d = puntuarAOjo(item, resp);
        expect(s.deltas, d);
        _suma(esperado, d);
        s = _t.apply(s, 'b', const CifrasContinuar());
        rondas++;
      }
      expect(rondas, 8);
      expect(s.fin, CifrasFin.completada);
      expect(s.totales, esperado);
    });

    test('no se puede revelar hasta que todos responden', () {
      var s = _start(CifrasMecanica.aOjo);
      s = _t.apply(s, 'a', const CifrasResponder(5));
      expect(_t.viewFor(s, 'a').puedeRevelar, isFalse);
      expect(
        () => _t.apply(s, 'a', const CifrasRevelar()),
        throwsA(isA<RejectedAction>()),
      );
      s = _t.apply(s, 'b', CifrasResponder(5));
      s = _t.apply(s, 'c', CifrasResponder(5));
      expect(_t.viewFor(s, 'a').puedeRevelar, isTrue);
    });

    test('pendientes baja segun se responde', () {
      var s = _start(CifrasMecanica.aOjo);
      expect(_t.viewFor(s, 'a').pendientes, ['a', 'b', 'c']);
      s = _t.apply(s, 'b', const CifrasResponder(5));
      expect(_t.viewFor(s, 'c').pendientes, ['a', 'c']);
    });

    test('secretos: ni el valor ni las respuestas ajenas salen antes de revelar', () {
      var s = _start(CifrasMecanica.aOjo, seed: 3);
      final item = s.item;
      final resp = _respuestasM1(item, ['a', 'b', 'c']);
      for (final seat in ['a', 'b', 'c']) {
        expect(_viewTiene(s, seat, item.valor), isFalse, reason: 'valor, $seat');
        expect(_t.viewFor(s, seat).revelacion, isNull);
      }
      s = _t.apply(s, 'a', CifrasResponder(resp['a']!));
      expect(_viewTiene(s, 'a', resp['a']!), isTrue, reason: 'la propia se ve');
      expect(_t.viewFor(s, 'a').miRespuesta, resp['a']);
      expect(_viewTiene(s, 'b', resp['a']!), isFalse);
      expect(_t.viewFor(s, 'b').miRespuesta, isNull);
      s = _t.apply(s, 'b', CifrasResponder(resp['b']!));
      s = _t.apply(s, 'c', CifrasResponder(resp['c']!));
      for (final seat in ['a', 'b', 'c']) {
        // Todos han respondido pero aun no se ha revelado.
        expect(_viewTiene(s, seat, item.valor), isFalse, reason: 'valor, $seat');
        expect(_viewTiene(s, seat, resp['c']!), seat == 'c');
      }
      s = _t.apply(s, 'a', const CifrasRevelar());
      for (final seat in ['a', 'b', 'c']) {
        final v = _t.viewFor(s, seat);
        expect(v.revelacion!.valorReal, item.valor);
        expect(v.revelacion!.respuestas, resp);
        expect(v.revelacion!.deltas, s.deltas);
      }
    });

    test('la carta no incluye el valor, solo lo que se muestra', () {
      final s = _start(CifrasMecanica.aOjo);
      final c = _t.viewFor(s, 'a').carta;
      expect(c.id, s.item.id);
      expect(c.pregunta, s.item.pregunta);
      expect(c.unidad, s.item.unidad);
      expect(c.escala, s.item.escala);
      expect(c.decimales, s.item.decimales);
      expect(c.fechaDato, s.item.fechaDato);
      expect(c.estable, isFalse);
    });

    test('la carta lleva estable y sobrevive a la ida y vuelta de la vista', () {
      final items = [for (final i in _deck(20)) _conEstable(i)];
      final s = _t.start(
        CifrasConfig(mecanica: CifrasMecanica.aOjo, items: items).toTableConfig(),
        _seats(3),
        Random(1),
      );
      final v = _t.viewFor(s, 'a');
      expect(v.carta.estable, isTrue);
      final r = _t.viewFromJson(jsonDecode(jsonEncode(_t.viewToJson(v))));
      expect(r.carta.estable, isTrue);
      // El estado completo (con los items) tambien conserva el campo.
      final copia = CifrasState.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(copia.item.estable, isTrue);
    });
  });

  group('M2 Mas o menos', () {
    test('partida completa: acumula los deltas de puntuarMasMenos', () {
      var s = _start(CifrasMecanica.masMenos, seed: 21);
      final ids = ['a', 'b', 'c'];
      final esperado = {for (final i in ids) i: 0};
      var rondas = 0;
      while (s.fase != CifrasFase.fin) {
        expect(s.fase, CifrasFase.respuestas);
        final item = s.item;
        final ref = s.referencias[s.rondaIdx]!;
        expect(_t.viewFor(s, 'a').referencia, ref);
        final votos = {
          for (var i = 0; i < ids.length; i++)
            ids[i]: i.isEven ? MasMenos.mas : MasMenos.menos,
        };
        for (final e in votos.entries) {
          s = _t.apply(s, e.key, CifrasVotarMasMenos(e.value));
        }
        s = _t.apply(s, 'c', const CifrasRevelar());
        final d = puntuarMasMenos(item, ref, votos);
        expect(s.deltas, d);
        _suma(esperado, d);
        s = _t.apply(s, 'a', const CifrasContinuar());
        rondas++;
      }
      expect(rondas, 8);
      expect(s.totales, esperado);
    });

    test('secretos: el valor y los votos ajenos no salen antes de revelar', () {
      var s = _start(CifrasMecanica.masMenos, seed: 4);
      final item = s.item;
      for (final seat in ['a', 'b', 'c']) {
        expect(_viewTiene(s, seat, item.valor), isFalse);
        expect(_viewTiene(s, seat, s.referencias[0]!), isTrue);
      }
      s = _t.apply(s, 'a', const CifrasVotarMasMenos(MasMenos.mas));
      expect(_t.viewFor(s, 'a').miVotoMasMenos, MasMenos.mas);
      expect(_t.viewFor(s, 'b').miVotoMasMenos, isNull);
      expect(_t.viewFor(s, 'b').revelacion, isNull);
      s = _t.apply(s, 'b', const CifrasVotarMasMenos(MasMenos.menos));
      s = _t.apply(s, 'c', const CifrasVotarMasMenos(MasMenos.menos));
      expect(_viewTiene(s, 'a', item.valor), isFalse);
      s = _t.apply(s, 'a', const CifrasRevelar());
      final rev = _t.viewFor(s, 'b').revelacion!;
      expect(rev.valorReal, item.valor);
      expect(rev.votosMasMenos, {
        'a': MasMenos.mas,
        'b': MasMenos.menos,
        'c': MasMenos.menos,
      });
    });
  });

  group('M3 El farol', () {
    test('partida completa: rota el Sabio y acumula puntuarFarol', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 8);
      final ids = ['a', 'b', 'c', 'd'];
      final esperado = {for (final i in ids) i: 0};
      final sabios = <String>[];
      var rondas = 0;
      while (s.fase != CifrasFase.fin) {
        expect(s.fase, CifrasFase.eleccion);
        final sabio = s.sabio!;
        sabios.add(sabio);
        final esFarol = rondas.isEven;
        s = _t.apply(s, sabio, CifrasElegirFarol(esFarol));
        expect(s.fase, CifrasFase.respuestas);
        final votos = <String, VotoFarol>{};
        var k = 0;
        for (final id in ids.where((i) => i != sabio)) {
          votos[id] = k.isEven ? VotoFarol.farol : VotoFarol.verdad;
          k++;
          s = _t.apply(s, id, CifrasVotarFarol(votos[id]!));
        }
        s = _t.apply(s, sabio, const CifrasRevelar());
        final d = puntuarFarol(sabioId: sabio, esFarol: esFarol, votos: votos);
        expect(s.deltas, d);
        _suma(esperado, d);
        s = _t.apply(s, 'a', const CifrasContinuar());
        rondas++;
      }
      expect(rondas, 8);
      expect(s.totales, esperado);
      // Rotacion: el siguiente asiento en el orden de la mesa, dos vueltas.
      for (var i = 1; i < sabios.length; i++) {
        final previo = ids.indexOf(sabios[i - 1]);
        expect(sabios[i], ids[(previo + 1) % ids.length], reason: 'ronda ${i + 1}');
      }
      for (final id in ids) {
        expect(sabios.where((x) => x == id), hasLength(2));
      }
    });

    test('secretos: el valor y la cifra falsa solo los ve el Sabio hasta elegir', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 2);
      final item = s.item;
      final falsa = s.falsas[0]!;
      final sabio = s.sabio!;
      final otros = ['a', 'b', 'c', 'd'].where((i) => i != sabio).toList();
      expect(_viewTiene(s, sabio, item.valor), isTrue);
      expect(_viewTiene(s, sabio, falsa), isTrue);
      expect(_t.viewFor(s, sabio).esSabio, isTrue);
      expect(_t.viewFor(s, sabio).cifraMostrada, isNull);
      for (final o in otros) {
        expect(_viewTiene(s, o, item.valor), isFalse, reason: 'valor, $o');
        expect(_viewTiene(s, o, falsa), isFalse, reason: 'falsa, $o');
        expect(_t.viewFor(s, o).esSabio, isFalse);
        expect(_t.viewFor(s, o).sabio, sabio);
      }

      // El Sabio elige Farol: todos ven la falsa; el valor sigue secreto.
      s = _t.apply(s, sabio, const CifrasElegirFarol(true));
      for (final seat in ['a', 'b', 'c', 'd']) {
        expect(_t.viewFor(s, seat).cifraMostrada, falsa, reason: seat);
        expect(_viewTiene(s, seat, falsa), isTrue);
      }
      for (final o in otros) {
        expect(_viewTiene(s, o, item.valor), isFalse, reason: 'valor, $o');
        expect(_t.viewFor(s, o).esFarol, isNull, reason: 'la eleccion es secreta');
      }
      expect(_viewTiene(s, sabio, item.valor), isTrue);

      // Los votos no se ven hasta revelar.
      s = _t.apply(s, otros[0], const CifrasVotarFarol(VotoFarol.farol));
      expect(_t.viewFor(s, otros[0]).miVotoFarol, VotoFarol.farol);
      expect(_t.viewFor(s, otros[1]).miVotoFarol, isNull);
      expect(_t.viewFor(s, sabio).miVotoFarol, isNull);
      s = _t.apply(s, otros[1], const CifrasVotarFarol(VotoFarol.verdad));
      s = _t.apply(s, otros[2], const CifrasVotarFarol(VotoFarol.verdad));
      for (final o in otros) {
        expect(_viewTiene(s, o, item.valor), isFalse);
        expect(_t.viewFor(s, o).revelacion, isNull);
      }
      s = _t.apply(s, sabio, const CifrasRevelar());
      for (final seat in ['a', 'b', 'c', 'd']) {
        final r = _t.viewFor(s, seat).revelacion!;
        expect(r.valorReal, item.valor);
        expect(r.esFarol, isTrue);
        expect(r.votosFarol, hasLength(3));
      }
    });

    test('si el Sabio elige Verdad se muestra el valor real a todos', () {
      var s = _start(CifrasMecanica.farol, jugadores: 3, seed: 9);
      final item = s.item;
      s = _t.apply(s, s.sabio!, const CifrasElegirFarol(false));
      for (final seat in ['a', 'b', 'c']) {
        expect(_t.viewFor(s, seat).cifraMostrada, item.valor);
      }
    });

    test('el Sabio no vota y solo el Sabio elige', () {
      var s = _start(CifrasMecanica.farol, jugadores: 3, seed: 9);
      final sabio = s.sabio!;
      final otro = ['a', 'b', 'c'].firstWhere((i) => i != sabio);
      expect(
        () => _t.apply(s, otro, const CifrasElegirFarol(true)),
        throwsA(isA<RejectedAction>()),
      );
      expect(
        () => _t.apply(s, sabio, const CifrasVotarFarol(VotoFarol.verdad)),
        throwsA(isA<RejectedAction>()),
      );
      s = _t.apply(s, sabio, const CifrasElegirFarol(true));
      expect(
        () => _t.apply(s, sabio, const CifrasVotarFarol(VotoFarol.verdad)),
        throwsA(isA<RejectedAction>()),
      );
      expect(
        () => _t.apply(s, sabio, const CifrasElegirFarol(false)),
        throwsA(isA<RejectedAction>()),
        reason: 'no se puede cambiar la eleccion',
      );
    });
  });

  group('Acciones invalidas: se rechazan sin cambiar el estado', () {
    void rechaza(CifrasState s, String by, CifrasAccion a, String why) {
      final antes = _json(s);
      expect(
        () => _t.apply(s, by, a),
        throwsA(isA<RejectedAction>()),
        reason: why,
      );
      expect(_json(s), antes, reason: 'el estado no cambia: $why');
    }

    test('M1', () {
      final s = _start(CifrasMecanica.aOjo);
      final item = s.item;
      rechaza(s, 'a', const CifrasResponder(double.nan), 'NaN');
      rechaza(s, 'a', const CifrasResponder(double.infinity), 'infinito');
      rechaza(s, 'a', const CifrasResponder(-5), 'negativo');
      if (item.escala == CifraEscala.log) {
        rechaza(s, 'a', const CifrasResponder(0), 'cero en log');
      }
      rechaza(s, 'zz', const CifrasResponder(5), 'asiento desconocido');
      rechaza(s, 'a', const CifrasVotarMasMenos(MasMenos.mas), 'accion de otra mecanica');
      rechaza(s, 'a', const CifrasElegirFarol(true), 'accion de otra mecanica');
      rechaza(s, 'a', const CifrasContinuar(), 'continuar sin revelar');
      rechaza(s, 'a', const CifrasRevelar(), 'revelar sin respuestas');
      final s2 = _t.apply(s, 'a', const CifrasResponder(5));
      rechaza(s2, 'a', const CifrasResponder(6), 'responder dos veces');
    });

    test('M1 en escala lineal: 0 es una respuesta valida', () {
      // Los items impares son lineales.
      var s = _start(CifrasMecanica.aOjo, n: 20, seed: 1);
      while (s.item.escala != CifraEscala.lineal) {
        for (final id in ['a', 'b', 'c']) {
          s = _t.apply(s, id, const CifrasResponder(5));
        }
        s = _t.apply(s, 'a', const CifrasRevelar());
        s = _t.apply(s, 'a', const CifrasContinuar());
      }
      s = _t.apply(s, 'a', const CifrasResponder(0));
      expect(_t.viewFor(s, 'a').miRespuesta, 0);
    });

    test('M2', () {
      final s = _start(CifrasMecanica.masMenos);
      rechaza(s, 'a', const CifrasResponder(5), 'accion de otra mecanica');
      rechaza(s, 'a', const CifrasVotarFarol(VotoFarol.farol), 'accion de otra mecanica');
      final s2 = _t.apply(s, 'a', const CifrasVotarMasMenos(MasMenos.mas));
      rechaza(s2, 'a', const CifrasVotarMasMenos(MasMenos.menos), 'votar dos veces');
      rechaza(s2, 'a', const CifrasRevelar(), 'faltan votos');
    });

    test('M3', () {
      final s = _start(CifrasMecanica.farol, seed: 3);
      final sabio = s.sabio!;
      final otro = ['a', 'b', 'c'].firstWhere((i) => i != sabio);
      rechaza(s, otro, const CifrasVotarFarol(VotoFarol.farol), 'votar antes de elegir');
      rechaza(s, sabio, const CifrasRevelar(), 'revelar antes de elegir');
      final s2 = _t.apply(s, sabio, const CifrasElegirFarol(true));
      rechaza(s2, otro, const CifrasElegirFarol(true), 'solo elige el Sabio');
      final s3 = _t.apply(s2, otro, const CifrasVotarFarol(VotoFarol.farol));
      rechaza(s3, otro, const CifrasVotarFarol(VotoFarol.verdad), 'votar dos veces');
      rechaza(s3, sabio, const CifrasRevelar(), 'faltan votos');
    });

    test('tras la partida no se admite ninguna accion', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 2, rondas: 1);
      for (final id in ['a', 'b']) {
        s = _t.apply(s, id, const CifrasResponder(5));
      }
      s = _t.apply(s, 'a', const CifrasRevelar());
      s = _t.apply(s, 'a', const CifrasContinuar());
      expect(s.fase, CifrasFase.fin);
      rechaza(s, 'a', const CifrasContinuar(), 'partida terminada');
      rechaza(s, 'a', const CifrasResponder(5), 'partida terminada');
    });

    test('un asiento que se ha ido no puede actuar', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 4);
      s = _t.onSeatGone(s, 'b');
      rechaza(s, 'b', const CifrasResponder(5), 'asiento ido');
    });
  });

  group('Seguir sin X (onSeatGone)', () {
    test('M1: quien se va sin responder no puntua ni bloquea la ronda', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 4);
      s = _t.apply(s, 'a', const CifrasResponder(5));
      s = _t.onSeatGone(s, 'b');
      expect(_t.viewFor(s, 'a').pendientes, ['c', 'd']);
      final item = s.item;
      final resp = {'a': 5.0, 'c': 8.0, 'd': 9.0};
      s = _t.apply(s, 'c', CifrasResponder(resp['c']!));
      s = _t.apply(s, 'd', CifrasResponder(resp['d']!));
      expect(_t.viewFor(s, 'a').puedeRevelar, isTrue);
      s = _t.apply(s, 'a', const CifrasRevelar());
      expect(s.deltas.keys.toSet(), {'a', 'c', 'd'});
      expect(s.deltas, puntuarAOjo(item, resp));
      expect(s.totales['b'], 0);
      s = _t.apply(s, 'a', const CifrasContinuar());
      expect(s.fase, CifrasFase.respuestas);
      expect(_t.viewFor(s, 'a').pendientes, ['a', 'c', 'd']);
    });

    test('M1: la respuesta de quien se va despues de responder se descarta', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 3);
      s = _t.apply(s, 'a', const CifrasResponder(5));
      s = _t.apply(s, 'b', const CifrasResponder(6));
      s = _t.onSeatGone(s, 'b');
      s = _t.apply(s, 'c', const CifrasResponder(7));
      s = _t.apply(s, 'a', const CifrasRevelar());
      expect(s.deltas.keys.toSet(), {'a', 'c'});
      expect(_t.viewFor(s, 'a').revelacion!.respuestas.keys.toSet(), {'a', 'c'});
    });

    test('las rondas continuan mientras queden jugadores suficientes', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 4);
      s = _t.onSeatGone(s, 'b');
      s = _t.onSeatGone(s, 'c');
      expect(s.fase, CifrasFase.respuestas);
      expect(s.fin, isNull);
      final v = _t.viewFor(s, 'a');
      expect(v.jugadores.where((j) => j.activo).map((j) => j.id), ['a', 'd']);
    });

    test('con menos jugadores que el minimo la partida termina', () {
      var s = _start(CifrasMecanica.aOjo, jugadores: 2);
      s = _t.apply(s, 'a', const CifrasResponder(5));
      s = _t.onSeatGone(s, 'b');
      expect(s.fase, CifrasFase.fin);
      expect(s.fin, CifrasFin.pocosJugadores);
      expect(_t.viewFor(s, 'a').fin, CifrasFin.pocosJugadores);

      var f = _start(CifrasMecanica.farol, jugadores: 3);
      f = _t.onSeatGone(f, 'c');
      expect(f.fase, CifrasFase.fin);
      expect(f.fin, CifrasFin.pocosJugadores);
    });

    test('conserva el acumulado de quien se va y es idempotente', () {
      var s = _start(CifrasMecanica.masMenos, jugadores: 4);
      for (final id in ['a', 'b', 'c', 'd']) {
        s = _t.apply(s, id, const CifrasVotarMasMenos(MasMenos.mas));
      }
      s = _t.apply(s, 'a', const CifrasRevelar());
      final totalB = s.totales['b']!;
      expect(totalB, isNot(0));
      s = _t.onSeatGone(s, 'b');
      final antes = _json(s);
      s = _t.onSeatGone(s, 'b');
      expect(_json(s), antes);
      expect(s.totales['b'], totalB);
      s = _t.apply(s, 'a', const CifrasContinuar());
      expect(s.totales['b'], totalB);
      expect(() => _t.onSeatGone(s, 'zz'), throwsArgumentError);
    });

    test('M3: si el Sabio se va antes de elegir, pasa al siguiente en la misma ronda', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 5);
      final item = s.item;
      final viejo = s.sabio!;
      s = _t.onSeatGone(s, viejo);
      expect(s.fase, CifrasFase.eleccion);
      expect(s.rondaIdx, 0);
      expect(s.item.id, item.id);
      expect(s.sabio, isNot(viejo));
      final ids = ['a', 'b', 'c', 'd'];
      expect(s.sabio, ids[(ids.indexOf(viejo) + 1) % 4]);
      expect(_viewTiene(s, s.sabio!, item.valor), isTrue);
      // El valor ya no esta en el movil del Sabio que se fue.
      expect(_viewTiene(s, viejo, item.valor), isFalse);
      expect(_t.viewFor(s, viejo).esSabio, isFalse);
    });

    test('M3: si el Sabio se va tras elegir, la ronda se puntua sin el y rota', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 5);
      final sabio = s.sabio!;
      final item = s.item;
      s = _t.apply(s, sabio, const CifrasElegirFarol(false));
      s = _t.onSeatGone(s, sabio);
      expect(s.fase, CifrasFase.respuestas);
      final votantes = ['a', 'b', 'c', 'd'].where((i) => i != sabio).toList();
      expect(_t.viewFor(s, votantes[0]).pendientes, votantes);
      final votos = {
        for (final v in votantes) v: VotoFarol.verdad,
      };
      for (final e in votos.entries) {
        s = _t.apply(s, e.key, CifrasVotarFarol(e.value));
      }
      s = _t.apply(s, votantes[0], const CifrasRevelar());
      expect(s.deltas.keys.toSet(), votantes.toSet());
      expect(s.deltas.values, everyElement(1));
      expect(_t.viewFor(s, votantes[0]).revelacion!.valorReal, item.valor);
      s = _t.apply(s, votantes[0], const CifrasContinuar());
      expect(s.fase, CifrasFase.eleccion);
      expect(s.sabio, isNot(sabio));
      final ids = ['a', 'b', 'c', 'd'];
      expect(s.sabio, ids[(ids.indexOf(sabio) + 1) % 4]);
    });

    test('M3: la rotacion del Sabio salta a quien se ha ido', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 5);
      final ids = ['a', 'b', 'c', 'd'];
      final sabio = s.sabio!;
      final siguiente = ids[(ids.indexOf(sabio) + 1) % 4];
      final despues = ids[(ids.indexOf(sabio) + 2) % 4];
      s = _t.onSeatGone(s, siguiente);
      s = _t.apply(s, sabio, const CifrasElegirFarol(true));
      for (final v in ids.where((i) => i != sabio && i != siguiente)) {
        s = _t.apply(s, v, const CifrasVotarFarol(VotoFarol.farol));
      }
      s = _t.apply(s, sabio, const CifrasRevelar());
      s = _t.apply(s, sabio, const CifrasContinuar());
      expect(s.sabio, despues);
    });

    test('M3: un votante que se va deja de contar y puede dejar listo el voto', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4, seed: 6);
      final sabio = s.sabio!;
      final votantes = ['a', 'b', 'c', 'd'].where((i) => i != sabio).toList();
      s = _t.apply(s, sabio, const CifrasElegirFarol(true));
      s = _t.apply(s, votantes[0], const CifrasVotarFarol(VotoFarol.farol));
      s = _t.apply(s, votantes[1], const CifrasVotarFarol(VotoFarol.farol));
      s = _t.onSeatGone(s, votantes[2]);
      expect(_t.viewFor(s, sabio).puedeRevelar, isTrue);
      s = _t.apply(s, sabio, const CifrasRevelar());
      expect(s.deltas.keys.toSet(), {sabio, votantes[0], votantes[1]});
      expect(s.deltas[sabio], -1, reason: 'nadie se ha dejado enganar');
    });

    test('M3 con cuatro y dos bajas: la partida termina (minimo 3)', () {
      var s = _start(CifrasMecanica.farol, jugadores: 4);
      s = _t.onSeatGone(s, 'a');
      expect(s.fin, isNull);
      s = _t.onSeatGone(s, 'b');
      expect(s.fin, CifrasFin.pocosJugadores);
    });
  });

  group('Vista', () {
    test('en revelado y fin muestra totales de todos, ordenados como la mesa', () {
      var s = _start(CifrasMecanica.masMenos, jugadores: 3, rondas: 1);
      for (final id in ['a', 'b', 'c']) {
        s = _t.apply(s, id, const CifrasVotarMasMenos(MasMenos.mas));
      }
      s = _t.apply(s, 'a', const CifrasRevelar());
      var v = _t.viewFor(s, 'b');
      expect(v.fase, CifrasFase.revelado);
      expect(v.jugadores.map((j) => j.id), ['a', 'b', 'c']);
      expect(v.jugadores.map((j) => j.total), s.deltas.values.toList());
      s = _t.apply(s, 'a', const CifrasContinuar());
      v = _t.viewFor(s, 'b');
      expect(v.fase, CifrasFase.fin);
      expect(v.fin, CifrasFin.completada);
      expect(v.revelacion, isNull);
      expect(v.puedeContinuar, isFalse);
    });

    test('puedeContinuar solo en revelado', () {
      var s = _start(CifrasMecanica.masMenos, jugadores: 2);
      expect(_t.viewFor(s, 'a').puedeContinuar, isFalse);
      s = _t.apply(s, 'a', const CifrasVotarMasMenos(MasMenos.mas));
      s = _t.apply(s, 'b', const CifrasVotarMasMenos(MasMenos.mas));
      s = _t.apply(s, 'a', const CifrasRevelar());
      expect(_t.viewFor(s, 'a').puedeContinuar, isTrue);
    });
  });

  group('JSON de ida y vuelta', () {
    final acciones = <CifrasAccion>[
      const CifrasResponder(12345.5),
      const CifrasVotarMasMenos(MasMenos.menos),
      const CifrasElegirFarol(true),
      const CifrasVotarFarol(VotoFarol.verdad),
      const CifrasRevelar(),
      const CifrasContinuar(),
    ];

    test('acciones', () {
      for (final a in acciones) {
        final j = jsonDecode(jsonEncode(_t.actionToJson(a)));
        final b = _t.actionFromJson(j);
        expect(b.runtimeType, a.runtimeType);
        expect(jsonEncode(_t.actionToJson(b)), jsonEncode(_t.actionToJson(a)));
      }
    });

    test('una accion mal formada se rechaza', () {
      for (final j in <Object?>[
        null,
        'x',
        {'t': 'inventada'},
        {'t': 'responder'},
        {'t': 'responder', 'valor': 'cinco'},
        {'t': 'votar_mas_menos', 'voto': 'quizas'},
        {'t': 'elegir_farol', 'es_farol': 3},
      ]) {
        expect(
          () => _t.actionFromJson(j),
          throwsA(isA<RejectedAction>()),
          reason: '$j',
        );
      }
    });

    /// Avanza una ronda entera de [m] devolviendo el estado en cada fase.
    List<CifrasState> recorrido(CifrasMecanica m) {
      final out = <CifrasState>[];
      var s = _start(m, jugadores: 4, seed: 13);
      out.add(s);
      if (m == CifrasMecanica.farol) {
        s = _t.apply(s, s.sabio!, const CifrasElegirFarol(true));
        out.add(s);
      }
      final ids = ['a', 'b', 'c', 'd'].where((i) => i != s.sabio).toList();
      for (final id in ids) {
        s = _t.apply(
          s,
          id,
          switch (m) {
            CifrasMecanica.aOjo => CifrasResponder(s.item.valor * 1.1),
            CifrasMecanica.masMenos => const CifrasVotarMasMenos(MasMenos.mas),
            CifrasMecanica.farol => const CifrasVotarFarol(VotoFarol.farol),
          },
        );
        out.add(s);
      }
      s = _t.apply(s, 'a', const CifrasRevelar());
      out.add(s);
      s = _t.apply(s, 'a', const CifrasContinuar());
      out.add(s);
      return out;
    }

    test('estado: ida y vuelta en cada fase, y la partida sigue igual', () {
      for (final m in CifrasMecanica.values) {
        for (final s in recorrido(m)) {
          final j = jsonDecode(jsonEncode(s.toJson()));
          final r = CifrasState.fromJson(j);
          expect(_json(r), _json(s), reason: '$m ${s.fase}');
          // Aplicar lo mismo da lo mismo.
          if (s.fase == CifrasFase.revelado) {
            expect(
              _json(_t.apply(r, 'b', const CifrasContinuar())),
              _json(_t.apply(s, 'b', const CifrasContinuar())),
            );
          }
        }
      }
    });

    test('vista: ida y vuelta de cada asiento en cada fase', () {
      for (final m in CifrasMecanica.values) {
        for (final s in recorrido(m)) {
          for (final seat in ['a', 'b', 'c', 'd']) {
            final v = _t.viewFor(s, seat);
            final j = jsonDecode(jsonEncode(_t.viewToJson(v)));
            final r = _t.viewFromJson(j);
            expect(
              jsonEncode(_t.viewToJson(r)),
              jsonEncode(_t.viewToJson(v)),
              reason: '$m ${s.fase} $seat',
            );
            expect(r.fase, v.fase);
            expect(r.pendientes, v.pendientes);
            expect(r.esSabio, v.esSabio);
            expect(r.cifraMostrada, v.cifraMostrada);
            expect(r.revelacion?.valorReal, v.revelacion?.valorReal);
          }
        }
      }
    });

    test('lo secreto tampoco viaja en el JSON de la vista de otro asiento', () {
      final s = recorrido(CifrasMecanica.aOjo)[1]; // 'a' ya ha respondido
      final jb = jsonEncode(_t.viewToJson(_t.viewFor(s, 'b')));
      final out = <double>{};
      _numeros(jsonDecode(jb), out);
      expect(out.contains(s.respuestas['a']), isFalse);
      expect(out.contains(s.item.valor), isFalse);
    });
  });
}
