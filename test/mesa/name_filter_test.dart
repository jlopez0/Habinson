// B3.2: filtro de nombres de la Mesa. Dart puro. Solo ASCII a proposito: las
// tildes van como escapes.
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/name_filter.dart';

void main() {
  test('no se salta con caracteres de ancho cero ni bidi', () {
    for (final c in [0x200B, 0x200C, 0x200D, 0x200E, 0x202E, 0x2066, 0xFEFF]) {
      final z = String.fromCharCode(c);
      expect(nombreVetado('pu${z}ta'), isTrue, reason: c.toRadixString(16));
      expect(nombreVetado('gili${z}pollas'), isTrue,
          reason: c.toRadixString(16));
    }
    expect(nombreVetado('Ana'), isFalse);
  });

  test('vetea insultos y odio, con mayusculas y tildes', () {
    for (final n in [
      'puta',
      'PUTA',
      'Hijo de puta',
      'hijoputa',
      'Gilipollas',
      'GILIPOLLAS',
      'subnormal',
      'retrasado',
      'maricón',
      'MARICÓN',
      'cabrón',
      'Cabron',
      'zorra',
      'mierda',
      'capullo',
      'idiota',
      'imbécil',
      'nazi',
      'Sudaca',
      'negrata',
      'fuck',
      'Bitch',
    ]) {
      expect(nombreVetado(n), isTrue, reason: n);
    }
  });

  test('vetea variantes con leet basico, repeticiones y separadores', () {
    for (final n in [
      'c4pull0',
      'pu7a',
      'put@',
      'mi3rda',
      'g1l1p0ll4s',
      'puuuuuta',
      'p u t a',
      'p.u.t.a',
      'g.i.l.i.p.o.l.l.a.s',
      'Eres imbecil',
      'xX_gilipollas_Xx',
    ]) {
      expect(nombreVetado(n), isTrue, reason: n);
    }
  });

  test('no veta nombres normales ni palabras que contienen un insulto', () {
    for (final n in [
      'Ana',
      'Beto',
      'María',
      'José Luis',
      'Pepe 2',
      'Zora',
      'Computadora',
      'Disputa',
      'Reputado',
      'Escupitajo',
      'Mongolia',
      'Cabrales',
      'Nazario',
      'Hitchcock',
      'Javi',
      '',
    ]) {
      expect(nombreVetado(n), isFalse, reason: n);
    }
  });

  test('alcohol y drogas no son insultos: no se vetan', () {
    for (final n in ['Cerveza', 'Vodka', 'Cubata', 'Porro', 'Borracho']) {
      expect(nombreVetado(n), isFalse, reason: n);
    }
  });
}
