// Puntuacion pura del juego de cifras (docs/PLAN_MULTIDISPOSITIVO.md, 2 y A2.2):
// distancia, clavado y deltas de M1 A ojo, M2 Mas o menos y M3 El farol.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';

CifraItem _item({
  required double valor,
  CifraEscala escala = CifraEscala.log,
  String unidad = 'habitantes',
  int decimales = 0,
}) => CifraItem(
  id: 'cf_0001',
  nivel: CifraNivel.suave,
  categoria: 'Geografía',
  pregunta: '¿Cuántos?',
  valor: valor,
  unidad: unidad,
  escala: escala,
  decimales: decimales,
  fechaDato: '2024',
  volatil: CifraVolatil.fijo,
  fuente: 'Fuente',
  url: 'https://example.org',
  verificado: true,
  verificadoEl: DateTime(2026, 12, 2),
);

/// Magnitud (escala log): 1.000.000.
final _mag = _item(valor: 1000000);

/// Ano (escala lineal, unidad "años", valor >= 1000).
final _anio = _item(
  valor: 1969,
  escala: CifraEscala.lineal,
  unidad: 'años',
);

/// Porcentaje (escala lineal).
final _pct = _item(valor: 31, escala: CifraEscala.lineal, unidad: '%');

/// Edad media (escala lineal, "años" pero no es un ano de calendario).
final _edad = _item(
  valor: 83.93,
  escala: CifraEscala.lineal,
  unidad: 'años',
  decimales: 2,
);

/// cf_0024: récord de Bolt (lineal, "segundos", 2 decimales).
final _bolt = _item(
  valor: 9.58,
  escala: CifraEscala.lineal,
  unidad: 'segundos',
  decimales: 2,
);

/// cf_0025: Robert Wadlow (lineal, "metros", 2 decimales).
final _wadlow = _item(
  valor: 2.72,
  escala: CifraEscala.lineal,
  unidad: 'metros',
  decimales: 2,
);

/// cf_0028: hijos por mujer (lineal, 2 decimales).
final _hijos = _item(
  valor: 1.12,
  escala: CifraEscala.lineal,
  unidad: 'hijos por mujer',
  decimales: 2,
);

/// Lineales que no son año, edad ni porcentaje: se miden en relativo.
final _otrosLineales = {'cf_0024': _bolt, 'cf_0025': _wadlow, 'cf_0028': _hijos};

void main() {
  group('cifraDistancia', () {
    test('log: |ln(respuesta / valor)|, simetrica en proporcion', () {
      expect(cifraDistancia(_mag, 2000000), closeTo(ln2, 1e-12));
      expect(cifraDistancia(_mag, 500000), closeTo(ln2, 1e-12));
      expect(cifraDistancia(_mag, 1000000), 0);
    });

    test('lineal: |respuesta - valor|', () {
      expect(cifraDistancia(_anio, 1975), 6);
      expect(cifraDistancia(_anio, 1960), 9);
      expect(cifraDistancia(_pct, 20), 11);
    });

    test('valores extremos: miles de millones y diminutos', () {
      final grande = _item(valor: 8.2e9);
      expect(cifraDistancia(grande, 8.2e9), 0);
      expect(cifraDistancia(grande, 8.2e12), closeTo(ln10 * 3, 1e-9));
      final peque = _item(valor: 0.001, decimales: 2);
      expect(cifraDistancia(peque, 0.01), closeTo(ln10, 1e-12));
    });

    test('log rechaza 0, negativos y no finitos', () {
      for (final r in [0.0, -5.0, double.nan, double.infinity]) {
        expect(
          () => cifraDistancia(_mag, r),
          throwsA(isA<ArgumentError>()),
          reason: 'respuesta $r',
        );
      }
    });

    test('lineal acepta 0 (un 0 % es posible) pero no negativos ni no finitos', () {
      expect(cifraDistancia(_pct, 0), 31);
      for (final r in [-1.0, double.nan, double.infinity]) {
        expect(
          () => cifraDistancia(_pct, r),
          throwsA(isA<ArgumentError>()),
          reason: 'respuesta $r',
        );
      }
    });
  });

  group('cifraClavado', () {
    test('log: error relativo de 2 % o menos, por arriba y por abajo', () {
      expect(cifraClavado(_mag, 1000000), isTrue);
      expect(cifraClavado(_mag, 1020000), isTrue, reason: 'justo +2 %');
      expect(cifraClavado(_mag, 980000), isTrue, reason: 'justo -2 %');
      expect(cifraClavado(_mag, 1020001), isFalse);
      expect(cifraClavado(_mag, 979999), isFalse);
    });

    test('log: el 2 % se mide sobre el valor, tambien con cifras enormes', () {
      final grande = _item(valor: 1.450935791e9);
      expect(cifraClavado(grande, 1.45e9), isTrue);
      expect(cifraClavado(grande, 1.5e9), isFalse);
    });

    test('lineal con ano de calendario: solo la diferencia 0', () {
      expect(cifraClavado(_anio, 1969), isTrue);
      expect(cifraClavado(_anio, 1970), isFalse);
      expect(cifraClavado(_anio, 1968), isFalse);
    });

    test('lineal con porcentaje: diferencia de 1 punto o menos', () {
      expect(cifraClavado(_pct, 31), isTrue);
      expect(cifraClavado(_pct, 32), isTrue);
      expect(cifraClavado(_pct, 30), isTrue);
      expect(cifraClavado(_pct, 32.1), isFalse);
      expect(cifraClavado(_pct, 29), isFalse);
    });

    test('lineal con "años" que no es un ano (esperanza de vida): 1 o menos', () {
      expect(cifraClavado(_edad, 84.5), isTrue);
      expect(cifraClavado(_edad, 85), isFalse);
    });

    test('lineal que no es ano, edad ni porcentaje: error relativo de 2 % o menos', () {
      // Bolt 9,58 s: 2 % = 0,19 s.
      expect(cifraClavado(_bolt, 9.58), isTrue);
      expect(cifraClavado(_bolt, 9.7), isTrue);
      expect(cifraClavado(_bolt, 9.4), isTrue);
      expect(cifraClavado(_bolt, 9.8), isFalse, reason: 'ya no vale "1 de diferencia"');
      expect(cifraClavado(_bolt, 9.3), isFalse);
      // Wadlow 2,72 m: 2 % = 0,054 m. Con +-1 clavaba casi cualquier cifra.
      expect(cifraClavado(_wadlow, 2.75), isTrue);
      expect(cifraClavado(_wadlow, 2.7), isTrue);
      expect(cifraClavado(_wadlow, 2.8), isFalse);
      expect(cifraClavado(_wadlow, 2.0), isFalse);
      expect(cifraClavado(_wadlow, 3.5), isFalse);
      // 1,12 hijos por mujer: 2 % = 0,0224.
      expect(cifraClavado(_hijos, 1.14), isTrue);
      expect(cifraClavado(_hijos, 1.1), isTrue);
      expect(cifraClavado(_hijos, 1.15), isFalse);
      expect(cifraClavado(_hijos, 2.0), isFalse);
    });

    test('lineal relativo: la tolerancia crece con el valor, no es fija', () {
      final grande = _item(valor: 500, escala: CifraEscala.lineal, unidad: 'metros');
      expect(cifraClavado(grande, 509), isTrue, reason: '2 % de 500 = 10');
      expect(cifraClavado(grande, 511), isFalse);
    });

    test('las unidades "%" y "años" siguen sin relativo', () {
      expect(cifraClavado(_pct, 32), isTrue, reason: '1 punto aunque el 2 % de 31 sea 0,6');
      expect(cifraClavado(_edad, 84.9), isTrue, reason: '1 año, aunque el 2 % de 83,93 sea 1,7');
      expect(cifraClavado(_edad, 85.6), isFalse);
    });

    test('propaga el rechazo de respuestas invalidas', () {
      expect(() => cifraClavado(_mag, 0), throwsArgumentError);
    });
  });

  group('puntuarAOjo (M1)', () {
    test('2 jugadores: el mas cercano +2, nadie pierde (sin penalizacion)', () {
      final d = puntuarAOjo(_mag, {'ana': 1500000, 'bea': 3000000});
      expect(d, {'ana': 2, 'bea': 0});
    });

    test('3 jugadores: cercano +2, medio 0, lejano -1', () {
      final d = puntuarAOjo(_mag, {'ana': 1200000, 'bea': 3000000, 'cai': 9000000});
      expect(d, {'ana': 2, 'bea': 0, 'cai': -1});
    });

    test('clavado da +3 al mas cercano', () {
      final d = puntuarAOjo(_mag, {'ana': 1010000, 'bea': 1300000, 'cai': 4000000});
      expect(d, {'ana': 3, 'bea': 0, 'cai': -1});
    });

    test('solo el mas cercano cobra el +3, aunque otro tambien este clavado', () {
      final d = puntuarAOjo(_mag, {'ana': 1005000, 'bea': 1015000, 'cai': 4000000});
      expect(d['ana'], 3);
      expect(d['bea'], 0);
    });

    test('con 5 o mas jugadores el segundo +1', () {
      final d = puntuarAOjo(_mag, {
        'a': 1100000,
        'b': 1500000,
        'c': 2500000,
        'd': 4000000,
        'e': 9000000,
      });
      expect(d, {'a': 2, 'b': 1, 'c': 0, 'd': 0, 'e': -1});
    });

    test('con 4 jugadores no hay +1 para el segundo', () {
      final d = puntuarAOjo(_mag, {
        'a': 1100000,
        'b': 1500000,
        'c': 2500000,
        'd': 9000000,
      });
      expect(d, {'a': 2, 'b': 0, 'c': 0, 'd': -1});
    });

    test('empate en el mas cercano: los empatados comparten +2', () {
      // 2.000.000 y 500.000 estan a la misma distancia log (ln 2).
      final d = puntuarAOjo(_mag, {'ana': 2000000, 'bea': 500000, 'cai': 9000000});
      expect(d, {'ana': 2, 'bea': 2, 'cai': -1});
    });

    test('empate en el mas lejano: todos los empatados pierden 1', () {
      // 4.000.000 (x4) y 250.000 (/4) empatan a ln 4.
      final d = puntuarAOjo(_mag, {'ana': 1100000, 'bea': 4000000, 'cai': 250000});
      expect(d, {'ana': 2, 'bea': -1, 'cai': -1});
    });

    test('empate de todos: cada uno recibe lo mismo, sin penalizacion', () {
      final d = puntuarAOjo(_mag, {'ana': 2000000, 'bea': 500000, 'cai': 2000000});
      expect(d, {'ana': 2, 'bea': 2, 'cai': 2});
    });

    test('con 5 o mas jugadores, el segundo grupo empatado cobra +1 cada uno', () {
      final d = puntuarAOjo(_mag, {
        'a': 1100000,
        'b': 2000000,
        'c': 500000,
        'd': 4000000,
        'e': 9000000,
      });
      expect(d, {'a': 2, 'b': 1, 'c': 1, 'd': 0, 'e': -1});
    });

    test('si el segundo grupo es tambien el mas lejano, manda el -1', () {
      // Solo dos niveles de distancia: cercanos (a) y lejanos (b, c, d, e).
      final d = puntuarAOjo(_mag, {
        'a': 1100000,
        'b': 3000000,
        'c': 3000000,
        'd': 3000000,
        'e': 3000000,
      });
      expect(d, {'a': 2, 'b': -1, 'c': -1, 'd': -1, 'e': -1});
    });

    test('lineal con anos: clavado exacto +3 y desempate por diferencia', () {
      final d = puntuarAOjo(_anio, {'ana': 1969, 'bea': 1972, 'cai': 1950});
      expect(d, {'ana': 3, 'bea': 0, 'cai': -1});
    });

    test('lineal con anos: 1 de diferencia no es clavado, +2', () {
      final d = puntuarAOjo(_anio, {'ana': 1970, 'bea': 1950});
      expect(d, {'ana': 2, 'bea': 0});
    });

    test('lineal con porcentajes: empate por la misma diferencia', () {
      // 28 y 34 estan ambos a 3 puntos de 31.
      final d = puntuarAOjo(_pct, {'ana': 28, 'bea': 34, 'cai': 70});
      expect(d, {'ana': 2, 'bea': 2, 'cai': -1});
    });

    test('valores extremos: miles de millones', () {
      final grande = _item(valor: 8.2e9);
      final d = puntuarAOjo(grande, {'ana': 8.0e9, 'bea': 1e6, 'cai': 8.2e12});
      expect(d['ana'], 2);
      expect(d['bea'], -1);
      expect(d['cai'], 0, reason: 'x1000 arriba esta a ln(1000)=6,9; x1/8200 abajo a 9');
    });

    test('devuelve a todos los jugadores, en el orden de entrada', () {
      final d = puntuarAOjo(_mag, {'z': 1, 'm': 1000000, 'a': 7});
      expect(d.keys.toList(), ['z', 'm', 'a']);
    });

    test('menos de 2 jugadores: error', () {
      expect(() => puntuarAOjo(_mag, {'ana': 1000000}), throwsArgumentError);
      expect(() => puntuarAOjo(_mag, {}), throwsArgumentError);
    });

    test('una respuesta invalida (0 en log) rechaza toda la ronda', () {
      expect(
        () => puntuarAOjo(_mag, {'ana': 0, 'bea': 1000000}),
        throwsArgumentError,
      );
    });
  });

  group('generarReferencia (M2) y generarCifraFalsa (M3)', () {
    test('es reproducible con la misma semilla', () {
      for (final item in [_mag, _anio, _pct, _edad, _bolt, _wadlow, _hijos]) {
        final a = generarReferencia(item, Random(42));
        final b = generarReferencia(item, Random(42));
        expect(a, b, reason: item.unidad);
      }
    });

    test('semillas distintas dan referencias distintas (al menos algunas)', () {
      final vistas = {for (var s = 0; s < 30; s++) generarReferencia(_mag, Random(s))};
      expect(vistas.length, greaterThan(10));
    });

    test('la cifra falsa usa el mismo generador que la referencia', () {
      for (final item in [_mag, _anio, _pct, _wadlow]) {
        for (var s = 0; s < 20; s++) {
          expect(generarCifraFalsa(item, Random(s)), generarReferencia(item, Random(s)));
        }
      }
    });

    test('log: ratio en [0,4-0,8] o en [1,25-2,5] (con holgura por redondeo)', () {
      final rng = Random(7);
      var bajas = 0;
      var altas = 0;
      for (var i = 0; i < 2000; i++) {
        final ref = generarReferencia(_mag, rng);
        final f = ref / _mag.valor;
        final baja = f >= 0.4 / 1.05 && f <= 0.8 * 1.05;
        final alta = f >= 1.25 / 1.05 && f <= 2.5 * 1.05;
        expect(baja || alta, isTrue, reason: 'f=$f');
        if (baja) bajas++;
        if (alta) altas++;
      }
      expect(bajas, greaterThan(500), reason: 'las dos ramas se usan');
      expect(altas, greaterThan(500));
    });

    test('log: nunca coincide con el valor ni es 0, aunque el valor sea pequeno', () {
      final uno = _item(valor: 1, decimales: 0);
      final rng = Random(3);
      for (var i = 0; i < 2000; i++) {
        final ref = generarReferencia(uno, rng);
        expect(ref, greaterThan(0));
        expect(ref, isNot(uno.valor));
      }
    });

    test('log: se redondea a pocas cifras significativas para parecer creible', () {
      final rng = Random(11);
      for (var i = 0; i < 200; i++) {
        final ref = generarReferencia(_item(valor: 1450935791), rng);
        // 2 cifras significativas: 1450935791 x f -> p. ej. 2.300.000.000.
        final texto = ref.round().toString();
        expect(
          RegExp(r'^\d{2}0+$').hasMatch(texto) || texto.length <= 2,
          isTrue,
          reason: texto,
        );
      }
    });

    test('lineal con anos: valor +- k con k entero de 3 a 30', () {
      final rng = Random(5);
      final ks = <int>{};
      for (var i = 0; i < 2000; i++) {
        final ref = generarReferencia(_anio, rng);
        final k = (ref - _anio.valor).abs();
        expect(k, inInclusiveRange(3, 30));
        expect(k, k.roundToDouble());
        ks.add(k.toInt());
      }
      expect(ks.length, 28, reason: 'cubre todo el rango 3..30');
    });

    test('lineal con porcentajes: k de 5 a 25 y siempre dentro de 0..100', () {
      final rng = Random(9);
      for (var i = 0; i < 2000; i++) {
        final ref = generarReferencia(_pct, rng);
        expect((ref - _pct.valor).abs(), inInclusiveRange(5, 25));
        expect(ref, inInclusiveRange(0, 100));
      }
    });

    test('lineal: un porcentaje bajo nunca produce una referencia fuera de 0..100', () {
      final bajo = _item(valor: 8, escala: CifraEscala.lineal, unidad: '%');
      final rng = Random(2);
      for (var i = 0; i < 1000; i++) {
        final ref = generarReferencia(bajo, rng);
        expect(ref, inInclusiveRange(0, 100));
        expect((ref - 8).abs(), inInclusiveRange(5, 25));
      }
    });

    test('lineal: un porcentaje de 100 solo puede bajar', () {
      final tope = _item(valor: 100, escala: CifraEscala.lineal, unidad: '%');
      final rng = Random(6);
      for (var i = 0; i < 300; i++) {
        expect(generarReferencia(tope, rng), lessThan(100));
      }
    });

    test('lineal: un ano de calendario no pasa de anioMaximo', () {
      final reciente = _item(valor: 2020, escala: CifraEscala.lineal, unidad: 'años');
      final rng = Random(8);
      for (var i = 0; i < 500; i++) {
        final ref = generarReferencia(reciente, rng, anioMaximo: 2026);
        expect(ref, lessThanOrEqualTo(2026));
        expect((ref - 2020).abs(), inInclusiveRange(3, 30));
      }
    });

    test('lineal con edades: tambien k absoluto de 3 a 30', () {
      final rng = Random(12);
      for (var i = 0; i < 1000; i++) {
        final ref = generarReferencia(_edad, rng);
        // Holgura: 113,93 - 83,93 no es exactamente 30 en coma flotante.
        expect((ref - _edad.valor).abs(), inInclusiveRange(3 - 1e-9, 30 + 1e-9), reason: '$ref');
      }
    });

    for (final e in _otrosLineales.entries) {
      test('lineal relativo ${e.key} (${e.value.unidad}): valor x f, nunca valor +- k', () {
        final item = e.value;
        final rng = Random(31);
        var bajas = 0;
        var altas = 0;
        for (var i = 0; i < 2000; i++) {
          final ref = generarReferencia(item, rng);
          expect(ref, greaterThan(0));
          expect(ref, isNot(item.valor));
          final f = ref / item.valor;
          final baja = f >= 0.4 / 1.05 && f <= 0.8 * 1.05;
          final alta = f >= 1.25 / 1.05 && f <= 2.5 * 1.05;
          expect(baja || alta, isTrue, reason: '${e.key}: ref=$ref f=$f');
          if (baja) bajas++;
          if (alta) altas++;
          // Redondeada a los decimales del item.
          expect(ref, double.parse(ref.toStringAsFixed(item.decimales)));
        }
        expect(bajas, greaterThan(500), reason: 'las dos ramas se usan');
        expect(altas, greaterThan(500));
      });
    }

    test('lineal relativo: una referencia no cae nunca en el rango absoluto de 3..30', () {
      // Con k absoluto, 2,72 m daria 5,72..32,72 y 1,12 hijos 4,12..31,12.
      final rng = Random(2);
      for (var i = 0; i < 2000; i++) {
        expect(generarReferencia(_wadlow, rng), lessThan(7));
        expect(generarReferencia(_hijos, rng), lessThan(3));
        expect(generarReferencia(_bolt, rng), lessThan(25));
      }
    });

    test('lineal relativo: un valor diminuto no da 0 ni el propio valor', () {
      final minimo = _item(
        valor: 0.01,
        escala: CifraEscala.lineal,
        unidad: 'metros',
        decimales: 2,
      );
      final rng = Random(3);
      for (var i = 0; i < 1000; i++) {
        final ref = generarReferencia(minimo, rng);
        expect(ref, greaterThan(0));
        expect(ref, isNot(minimo.valor));
      }
    });

    test('lineal: una edad pequena (no es un ano) nunca sale en negativo ni 0', () {
      final antiguo = _item(valor: 10, escala: CifraEscala.lineal, unidad: 'años');
      final rng = Random(4);
      for (var i = 0; i < 500; i++) {
        expect(generarReferencia(antiguo, rng), greaterThan(0));
      }
    });
  });

  group('puntuarMasMenos (M2)', () {
    test('acierto +1, fallo -1 (valor mayor que la referencia)', () {
      final d = puntuarMasMenos(_mag, 600000, {
        'ana': MasMenos.mas,
        'bea': MasMenos.menos,
      });
      expect(d, {'ana': 1, 'bea': -1});
    });

    test('valor menor que la referencia: acierta quien dice Menos', () {
      final d = puntuarMasMenos(_mag, 2000000, {
        'ana': MasMenos.mas,
        'bea': MasMenos.menos,
        'cai': MasMenos.menos,
      });
      expect(d, {'ana': -1, 'bea': 1, 'cai': 1});
    });

    test('lineal con anos', () {
      final d = puntuarMasMenos(_anio, 1950, {
        'ana': MasMenos.mas,
        'bea': MasMenos.menos,
      });
      expect(d, {'ana': 1, 'bea': -1});
    });

    test('todos aciertan o todos fallan: sin tope ni compensacion', () {
      final todos = puntuarMasMenos(_mag, 600000, {
        'a': MasMenos.mas,
        'b': MasMenos.mas,
        'c': MasMenos.mas,
      });
      expect(todos, {'a': 1, 'b': 1, 'c': 1});
      final nadie = puntuarMasMenos(_mag, 600000, {
        'a': MasMenos.menos,
        'b': MasMenos.menos,
      });
      expect(nadie, {'a': -1, 'b': -1});
    });

    test('referencia igual al valor: error (no hay respuesta correcta)', () {
      expect(
        () => puntuarMasMenos(_mag, 1000000, {'a': MasMenos.mas, 'b': MasMenos.menos}),
        throwsArgumentError,
      );
    });

    test('referencia 0 o negativa en log: error', () {
      expect(
        () => puntuarMasMenos(_mag, 0, {'a': MasMenos.mas, 'b': MasMenos.menos}),
        throwsArgumentError,
      );
    });

    test('menos de 2 jugadores: error', () {
      expect(
        () => puntuarMasMenos(_mag, 600000, {'a': MasMenos.mas}),
        throwsArgumentError,
      );
    });

    test('con la referencia generada siempre hay respuesta correcta', () {
      final rng = Random(21);
      for (var i = 0; i < 300; i++) {
        final ref = generarReferencia(_edad, rng);
        final d = puntuarMasMenos(_edad, ref, {
          'a': MasMenos.mas,
          'b': MasMenos.menos,
        });
        expect(d['a']! + d['b']!, 0, reason: 'uno acierta y otro falla');
      }
    });
  });

  group('puntuarFarol (M3)', () {
    test('Verdad: los que votan Verdad aciertan; el Sabio no engana a nadie, -1', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: false,
        votos: {'a': VotoFarol.verdad, 'b': VotoFarol.verdad},
      );
      expect(d, {'sab': -1, 'a': 1, 'b': 1});
    });

    test('Farol: engana a los que votan Verdad (+1 por engañado)', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: true,
        votos: {'a': VotoFarol.verdad, 'b': VotoFarol.farol},
      );
      expect(d, {'sab': 1, 'a': -1, 'b': 1});
    });

    test('Verdad: el Sabio engana a quien vota Farol', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: false,
        votos: {'a': VotoFarol.farol, 'b': VotoFarol.verdad, 'c': VotoFarol.farol},
      );
      expect(d, {'sab': 2, 'a': -1, 'b': 1, 'c': -1});
    });

    test('el Sabio gana como mucho +3', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: true,
        votos: {for (final p in ['a', 'b', 'c', 'd', 'e']) p: VotoFarol.verdad},
      );
      expect(d['sab'], 3);
      expect(d.values.where((v) => v == -1).length, 5, reason: 'los engañados pierden 1');
    });

    test('el Sabio con todos acertando pierde 1', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: true,
        votos: {'a': VotoFarol.farol, 'b': VotoFarol.farol, 'c': VotoFarol.farol},
      );
      expect(d, {'sab': -1, 'a': 1, 'b': 1, 'c': 1});
    });

    test('minimo 3 jugadores: Sabio + 2 votantes; con 1 votante, error', () {
      expect(
        () => puntuarFarol(
          sabioId: 'sab',
          esFarol: true,
          votos: {'a': VotoFarol.verdad},
        ),
        throwsArgumentError,
      );
      expect(
        () => puntuarFarol(sabioId: 'sab', esFarol: true, votos: {}),
        throwsArgumentError,
      );
      expect(
        puntuarFarol(
          sabioId: 'sab',
          esFarol: true,
          votos: {'a': VotoFarol.verdad, 'b': VotoFarol.verdad},
        ),
        {'sab': 2, 'a': -1, 'b': -1},
      );
    });

    test('el Sabio no puede votar', () {
      expect(
        () => puntuarFarol(
          sabioId: 'sab',
          esFarol: true,
          votos: {'sab': VotoFarol.verdad, 'a': VotoFarol.verdad, 'b': VotoFarol.farol},
        ),
        throwsArgumentError,
      );
    });

    test('el Sabio va primero en el resultado', () {
      final d = puntuarFarol(
        sabioId: 'sab',
        esFarol: false,
        votos: {'a': VotoFarol.verdad, 'b': VotoFarol.verdad},
      );
      expect(d.keys.first, 'sab');
    });
  });
}
