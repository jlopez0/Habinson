import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/room_code.dart';

void main() {
  group('alfabeto', () {
    test('23 letras, sin I, O ni Q', () {
      expect(kRoomCodeAlphabet.length, 23);
      for (final c in ['I', 'O', 'Q']) {
        expect(kRoomCodeAlphabet.contains(c), isFalse);
      }
      expect(kRoomCodeAlphabet, kRoomCodeAlphabet.toUpperCase());
      expect(kRoomCodeAlphabet.split('').toSet().length, 23);
    });
  });

  group('generar', () {
    test('formato LLL-n con ultimo octeto y letras del alfabeto', () {
      final code = RoomCode.generate(lastOctet: 37, random: Random(1));
      expect(code.format(), matches(RegExp(r'^[A-Z]{3}-37$')));
      expect(code.letters.length, 3);
      for (final c in code.letters.split('')) {
        expect(kRoomCodeAlphabet.contains(c), isTrue);
      }
      expect(code.lastOctet, 37);
    });

    test('es determinista con la misma semilla', () {
      final a = RoomCode.generate(lastOctet: 5, random: Random(42));
      final b = RoomCode.generate(lastOctet: 5, random: Random(42));
      expect(a, b);
    });

    test('nunca genera combinaciones malsonantes', () {
      for (var seed = 0; seed < 3000; seed++) {
        final code = RoomCode.generate(lastOctet: 1, random: Random(seed));
        expect(kRoomCodeBlocklist.contains(code.letters), isFalse,
            reason: code.letters);
      }
    });

    test('salta una combinacion vetada y toma la siguiente', () {
      final veto = kRoomCodeBlocklist.first;
      // Random que fuerza primero la combinacion vetada y luego otra.
      final random = _ScriptedRandom([
        ...veto.split('').map(kRoomCodeAlphabet.indexOf),
        0, 1, 2,
      ]);
      final code = RoomCode.generate(lastOctet: 9, random: random);
      expect(code.letters, 'ABC');
    });

    test('los octetos 0 y 255 se rechazan al generar', () {
      expect(() => RoomCode.generate(lastOctet: 0, random: Random(1)),
          throwsArgumentError);
      expect(() => RoomCode.generate(lastOctet: 255, random: Random(1)),
          throwsArgumentError);
      expect(() => RoomCode.generate(lastOctet: -3, random: Random(1)),
          throwsArgumentError);
    });

    test('la lista vetada solo usa letras del alfabeto', () {
      for (final w in kRoomCodeBlocklist) {
        expect(w.length, 3);
        for (final c in w.split('')) {
          expect(kRoomCodeAlphabet.contains(c), isTrue, reason: w);
        }
      }
    });
  });

  group('parse', () {
    test('acepta la forma canonica', () {
      final c = RoomCode.parse('KTR-37');
      expect(c, isNotNull);
      expect(c!.letters, 'KTR');
      expect(c.lastOctet, 37);
    });

    test('tolera minusculas, espacios y falta de guion', () {
      for (final s in ['ktr-37', 'KTR 37', 'ktr37', '  Ktr - 37 ', 'K T R 3 7',
          'KTR\u201337', 'KTR_37']) {
        final c = RoomCode.parse(s);
        expect(c, isNotNull, reason: s);
        expect(c!.format(), 'KTR-37', reason: s);
      }
    });

    test('rechaza letras ambiguas', () {
      expect(RoomCode.parse('KIR-37'), isNull);
      expect(RoomCode.parse('KOR-37'), isNull);
      expect(RoomCode.parse('KQR-37'), isNull);
    });

    test('rechaza longitudes y octetos invalidos', () {
      expect(RoomCode.parse(''), isNull);
      expect(RoomCode.parse('KT-37'), isNull);
      expect(RoomCode.parse('KTRX-37'), isNull);
      expect(RoomCode.parse('KTR-'), isNull);
      expect(RoomCode.parse('KTR-0'), isNull);
      expect(RoomCode.parse('KTR-255'), isNull);
      expect(RoomCode.parse('KTR-256'), isNull);
      expect(RoomCode.parse('KTR-3x'), isNull);
      expect(RoomCode.parse('37-KTR'), isNull);
    });

    test('acepta octetos 1 y 254', () {
      expect(RoomCode.parse('KTR-1')!.lastOctet, 1);
      expect(RoomCode.parse('KTR-254')!.lastOctet, 254);
    });

    test('ida y vuelta con format', () {
      final c = RoomCode.generate(lastOctet: 200, random: Random(7));
      expect(RoomCode.parse(c.format()), c);
    });
  });

  group('sal', () {
    test('son las 3 letras en mayusculas, en bytes', () {
      final c = RoomCode.parse('ktr-37')!;
      expect(c.salt, [0x4B, 0x54, 0x52]);
    });

    test('solo las 3 letras: el octeto no cambia la sal', () {
      expect(RoomCode.parse('KTR-37')!.salt, RoomCode.parse('KTR-90')!.salt);
    });
  });

  group('igualdad', () {
    test('mismo codigo es igual y comparte hashCode', () {
      final a = RoomCode.parse('KTR-37')!;
      final b = RoomCode.parse('ktr 37')!;
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == RoomCode.parse('KTR-38'), isFalse);
    });
  });
}

/// Random que devuelve valores guionizados y luego cae a ceros.
class _ScriptedRandom implements Random {
  _ScriptedRandom(this._values);
  final List<int> _values;
  int _i = 0;

  @override
  int nextInt(int max) => _i < _values.length ? _values[_i++] : 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}
