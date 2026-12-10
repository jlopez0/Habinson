// Lógica pura del juego de cifras en un móvil (A3.2): puntuación y partida a
// viva voz, orden por cercanía, podio y paso del móvil sobre LocalTransport.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/local_transport.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/cifras_logic.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';

const _ids = ['a', 'b', 'c', 'd', 'e', 'f'];

CifraItem _item(int i, {bool lineal = false}) => CifraItem(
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

List<CifraItem> _deck(int n) => [for (var i = 0; i < n; i++) _item(i, lineal: i.isOdd)];

void main() {
  group('puntuarAOjoRapido', () {
    final j3 = _ids.sublist(0, 3);

    test('cercano +2, lejano -1, el resto 0', () {
      expect(
        puntuarAOjoRapido(jugadores: j3, cercanos: {'a'}, lejanos: {'c'}),
        {'a': 2, 'b': 0, 'c': -1},
      );
    });

    test('clavado: el cercano cobra 3', () {
      expect(
        puntuarAOjoRapido(jugadores: j3, cercanos: {'b'}, clavado: true),
        {'a': 0, 'b': 3, 'c': 0},
      );
    });

    test('los empatados comparten resultado', () {
      expect(
        puntuarAOjoRapido(jugadores: j3, cercanos: {'a', 'b'}, lejanos: {'c'}),
        {'a': 2, 'b': 2, 'c': -1},
      );
    });

    test('con 5 jugadores el segundo cobra 1', () {
      expect(
        puntuarAOjoRapido(
          jugadores: _ids.sublist(0, 5),
          cercanos: {'a'},
          segundos: {'b'},
          lejanos: {'e'},
        ),
        {'a': 2, 'b': 1, 'c': 0, 'd': 0, 'e': -1},
      );
    });

    test('entradas inválidas lanzan ArgumentError', () {
      expect(() => puntuarAOjoRapido(jugadores: j3, cercanos: {}), throwsArgumentError);
      expect(
        () => puntuarAOjoRapido(jugadores: j3, cercanos: {'a'}, lejanos: {'a'}),
        throwsArgumentError,
      );
      expect(() => puntuarAOjoRapido(jugadores: j3, cercanos: {'z'}), throwsArgumentError);
      expect(
        () => puntuarAOjoRapido(jugadores: ['a'], cercanos: {'a'}),
        throwsArgumentError,
      );
      expect(
        () => puntuarAOjoRapido(
          jugadores: _ids.sublist(0, 4),
          cercanos: {'a'},
          segundos: {'b'},
        ),
        throwsArgumentError,
        reason: 'el segundo puesto puntúa desde 5 jugadores',
      );
      expect(
        () => puntuarAOjoRapido(jugadores: ['a', 'b'], cercanos: {'a'}, lejanos: {'b'}),
        throwsArgumentError,
        reason: 'el más lejano puntúa desde 3 jugadores',
      );
    });

    test('da lo mismo que puntuarAOjo con las respuestas ordenadas', () {
      final rng = Random(3);
      for (var vuelta = 0; vuelta < 300; vuelta++) {
        final item = _item(rng.nextInt(10), lineal: rng.nextBool());
        final n = 2 + rng.nextInt(5);
        final respuestas = {
          for (var k = 0; k < n; k++)
            _ids[k]: item.escala == CifraEscala.log
                ? item.valor * (0.2 + rng.nextDouble() * 3)
                : item.valor + rng.nextInt(60) - 30 + 0.0,
        }..removeWhere((_, v) => v <= 0);
        if (respuestas.length < 2) continue;

        final filas = ordenarPorCercania(item, respuestas);
        final niveles = <double>[];
        for (final f in filas) {
          if (niveles.isEmpty || niveles.last != f.distancia) niveles.add(f.distancia);
        }
        final nivelDe = {for (final f in filas) f.id: niveles.indexOf(f.distancia)};
        final cercanos = {for (final f in filas) if (nivelDe[f.id] == 0) f.id};
        final n2 = respuestas.length;
        final haySegundo = n2 >= 5 && niveles.length > 2;
        final hayLejano = n2 >= 3 && niveles.length > 1;
        final segundos = {for (final f in filas) if (haySegundo && nivelDe[f.id] == 1) f.id};
        final lejanos = {
          for (final f in filas)
            if (hayLejano && nivelDe[f.id] == niveles.length - 1) f.id,
        };

        expect(
          puntuarAOjoRapido(
            jugadores: respuestas.keys.toList(),
            cercanos: cercanos,
            clavado: cifraClavado(item, filas.first.respuesta),
            segundos: segundos,
            lejanos: lejanos,
          ),
          puntuarAOjo(item, respuestas),
          reason: 'respuestas: $respuestas, valor ${item.valor}',
        );
      }
    });
  });

  group('puntuarMasMenosRapido', () {
    test('quien falla -1, el resto +1', () {
      expect(
        puntuarMasMenosRapido(jugadores: ['a', 'b', 'c'], fallan: {'b'}),
        {'a': 1, 'b': -1, 'c': 1},
      );
      expect(puntuarMasMenosRapido(jugadores: ['a', 'b'], fallan: {}), {'a': 1, 'b': 1});
    });

    test('ids ajenos o un solo jugador lanzan ArgumentError', () {
      expect(
        () => puntuarMasMenosRapido(jugadores: ['a', 'b'], fallan: {'z'}),
        throwsArgumentError,
      );
      expect(() => puntuarMasMenosRapido(jugadores: ['a'], fallan: {}), throwsArgumentError);
    });
  });

  group('CifrasRapida', () {
    CifrasRapida start(
      CifrasMecanica m, {
      List<String> jugadores = const ['a', 'b', 'c'],
      int rondas = 3,
      int cartas = 10,
      int seed = 1,
    }) => CifrasRapida.start(
      mecanica: m,
      jugadores: jugadores,
      items: _deck(cartas),
      rng: Random(seed),
      rondas: rondas,
      anioMaximo: 2026,
    );

    test('reparte min(rondas, mazo) cartas sin repetir', () {
      final r = start(CifrasMecanica.aOjo, rondas: 8, cartas: 5);
      expect(r.items.length, 5);
      expect(r.items.map((i) => i.id).toSet().length, 5);
      expect(start(CifrasMecanica.aOjo, rondas: 3).items.length, 3);
    });

    test('mismo azar, misma partida', () {
      final a = start(CifrasMecanica.masMenos, seed: 9);
      final b = start(CifrasMecanica.masMenos, seed: 9);
      expect(a.items.map((i) => i.id), b.items.map((i) => i.id));
      expect(a.referencias, b.referencias);
    });

    test('solo M2 lleva referencia', () {
      expect(start(CifrasMecanica.aOjo).referencias, everyElement(isNull));
      final m2 = start(CifrasMecanica.masMenos);
      expect(m2.referencias, everyElement(isNotNull));
      for (var i = 0; i < m2.items.length; i++) {
        expect(m2.referencias[i], isNot(m2.items[i].valor));
      }
    });

    test('arranque inválido lanza ArgumentError', () {
      expect(() => start(CifrasMecanica.farol), throwsArgumentError);
      expect(() => start(CifrasMecanica.aOjo, jugadores: ['a']), throwsArgumentError);
      expect(() => start(CifrasMecanica.aOjo, cartas: 0), throwsArgumentError);
      expect(() => start(CifrasMecanica.aOjo, rondas: 0), throwsArgumentError);
    });

    test('recorre pregunta, valor, resultado y termina tras la última carta', () {
      var r = start(CifrasMecanica.masMenos, rondas: 2);
      expect([r.fase, r.rondaNumero, r.esUltima], [CifrasRapidaFase.pregunta, 1, false]);
      r = r.revelar();
      expect(r.fase, CifrasRapidaFase.valor);
      r = r.anotar({'a': 1, 'b': -1, 'c': 1});
      expect(r.fase, CifrasRapidaFase.resultado);
      expect(r.deltas, {'a': 1, 'b': -1, 'c': 1});
      expect(r.totales, {'a': 1, 'b': -1, 'c': 1});
      r = r.siguiente();
      expect([r.fase, r.rondaNumero, r.esUltima, r.deltas], [
        CifrasRapidaFase.pregunta,
        2,
        true,
        isEmpty,
      ]);
      r = r.revelar().anotar({'a': 1, 'b': 1, 'zz': 9});
      expect(r.totales, {'a': 2, 'b': 0, 'c': 1}, reason: 'los ids ajenos se ignoran');
      r = r.siguiente();
      expect(r.terminada, isTrue);
      expect(r.totales, {'a': 2, 'b': 0, 'c': 1});
    });

    test('las fases fuera de orden lanzan StateError', () {
      final r = start(CifrasMecanica.aOjo);
      expect(() => r.anotar({}), throwsStateError);
      expect(() => r.siguiente(), throwsStateError);
      expect(() => r.revelar().revelar(), throwsStateError);
      expect(() => r.revelar().siguiente(), throwsStateError);
    });

    test('sin cuadra: sin puntos, de valor a la carta siguiente', () {
      var r = start(CifrasMecanica.aOjo, jugadores: const [], rondas: 2);
      expect(r.sinCuadra, isTrue);
      expect(r.totales, isEmpty);
      r = r.revelar();
      expect(() => r.anotar({}), throwsStateError);
      r = r.siguiente();
      expect([r.fase, r.rondaNumero], [CifrasRapidaFase.pregunta, 2]);
      r = r.revelar().siguiente();
      expect(r.terminada, isTrue);
    });
  });

  group('ordenarPorCercania y cifrasPodio', () {
    test('de la más cercana a la más lejana, con clavado', () {
      final item = _item(0); // 7.000.321, log
      final filas = ordenarPorCercania(item, {
        'a': 1000000,
        'b': 7000321,
        'c': 9000000,
        'd': 7010000,
      });
      expect(filas.map((f) => f.id), ['b', 'd', 'c', 'a']);
      expect(filas.map((f) => f.clavado), [true, true, false, false]);
    });

    test('a igual distancia manda el orden de entrada', () {
      final item = _item(0, lineal: true); // año 1900
      final filas = ordenarPorCercania(item, {'x': 1905, 'y': 1895, 'z': 1900});
      expect(filas.map((f) => f.id), ['z', 'x', 'y']);
    });

    test('el podio comparte puesto con los empates', () {
      final p = cifrasPodio({'a': 2, 'b': 5, 'c': 5, 'd': -1});
      expect(p.map((x) => (x.puesto, x.id, x.total)), [
        (1, 'b', 5),
        (1, 'c', 5),
        (3, 'a', 2),
        (4, 'd', -1),
      ]);
      expect(cifrasPodio({}), isEmpty);
    });
  });

  // El paso del móvil: cada asiento activo ve su vista, nada de lo secreto de
  // otros, y la partida termina sin atascarse.
  group('pasar el móvil sobre LocalTransport', () {
    Future<List<String>> jugar(CifrasMecanica m, {int jugadores = 3, int rondas = 3}) async {
      final items = _deck(10);
      final porId = {for (final i in items) i.id: i};
      final seats = [for (var i = 0; i < jugadores; i++) Seat(id: _ids[i], name: _ids[i])];
      final t = LocalTransport<CifrasState, CifrasAccion, CifrasView>(
        game: CifrasTable(),
        config: CifrasConfig(
          mecanica: m,
          items: items,
          rondas: rondas,
          anioMaximo: 2026,
        ).toTableConfig(),
        seats: seats,
        rng: Random(5),
        me: seats.first.id,
      );
      addTearDown(t.close);

      final registro = <String>[];
      var v = await t.views.first;
      var vueltas = 0;
      while (v.fase != CifrasFase.fin) {
        if (++vueltas > 300) fail('la partida no termina');
        final activo = cifrasActivoDe(v);
        if (activo == null) {
          await t.send(v.fase == CifrasFase.respuestas ? const CifrasRevelar() : const CifrasContinuar());
          v = await t.views.first;
          continue;
        }
        final valor = porId[v.carta.id]!.valor;
        if (m == CifrasMecanica.farol && v.fase == CifrasFase.eleccion) {
          // Nadie salvo el Sabio ve el valor antes de que elija.
          for (final otro in seats.where((s) => s.id != activo)) {
            t.switchTo(otro.id);
            final vo = await t.views.first;
            expect(vo.valorSabio, isNull);
            expect(vo.falsaSabio, isNull);
            expect(jsonEncode(vo.toJson()), isNot(contains('$valor')));
          }
        }
        if (t.me != activo) t.switchTo(activo);
        v = await t.views.first;
        expect(v.yo, activo);
        expect(v.revelacion, isNull, reason: 'nada del revelado antes de tiempo');
        registro.add(activo);
        // Lo que se ve al responder es lo propio: aún no hay respuesta suya.
        expect(v.miRespuesta, isNull);

        final CifrasAccion accion = switch (m) {
          CifrasMecanica.aOjo => CifrasResponder(valor * 1.1),
          CifrasMecanica.masMenos => const CifrasVotarMasMenos(MasMenos.mas),
          CifrasMecanica.farol =>
            v.fase == CifrasFase.eleccion
                ? CifrasElegirFarol(v.ronda.isEven)
                : const CifrasVotarFarol(VotoFarol.verdad),
        };
        await t.send(accion);
        v = await t.views.first;
      }
      expect(v.fin, CifrasFin.completada);
      expect(v.ronda, v.rondasTotal);
      expect(v.rondasTotal, rondas);
      return registro;
    }

    test('A ojo: los asientos responden en el orden de la mesa, ronda a ronda', () async {
      final r = await jugar(CifrasMecanica.aOjo);
      expect(r, ['a', 'b', 'c', 'a', 'b', 'c', 'a', 'b', 'c']);
    });

    test('Más o menos: igual', () async {
      final r = await jugar(CifrasMecanica.masMenos, jugadores: 4, rondas: 2);
      expect(r, ['a', 'b', 'c', 'd', 'a', 'b', 'c', 'd']);
    });

    test('El farol: el Sabio elige y vota el resto, y el Sabio rota', () async {
      final r = await jugar(CifrasMecanica.farol, rondas: 3);
      // Por ronda: el Sabio y los otros dos (en el orden de la mesa).
      expect(r.length, 9);
      final sabios = [r[0], r[3], r[6]];
      expect(sabios.toSet().length, 3, reason: 'el Sabio rota entre los tres');
      for (var k = 0; k < 3; k++) {
        final ronda = r.sublist(k * 3, k * 3 + 3);
        expect(ronda.toSet().length, 3, reason: 'actúan los tres una vez');
      }
    });
  });

  test('cifrasActivoDe: nadie actúa si ya se puede revelar', () async {
    final seats = [for (var i = 0; i < 2; i++) Seat(id: _ids[i], name: _ids[i])];
    final t = LocalTransport<CifrasState, CifrasAccion, CifrasView>(
      game: CifrasTable(),
      config: CifrasConfig(mecanica: CifrasMecanica.masMenos, items: _deck(4)).toTableConfig(),
      seats: seats,
      rng: Random(2),
      me: 'a',
    );
    addTearDown(t.close);
    expect(cifrasActivoDe(await t.views.first), 'a');
    await t.send(const CifrasVotarMasMenos(MasMenos.mas));
    expect(cifrasActivoDe(await t.views.first), 'b');
    t.switchTo('b');
    await t.send(const CifrasVotarMasMenos(MasMenos.menos));
    final v = await t.views.first;
    expect(v.puedeRevelar, isTrue);
    expect(cifrasActivoDe(v), isNull);
  });
}
