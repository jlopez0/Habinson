import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';

void main() {
  test('constantes', () {
    expect(kMaxChipsPerBet, 5);
    expect(kRoundCap, 3);
  });

  group('resolveLoss', () {
    const chips = [0, 1, 3, 5, 10];

    test('puntos: sin tope', () {
      for (final c in chips) {
        final l = resolveLoss(c, ConsequenceMode.puntos);
        expect(l.amount, c);
        expect(l.hasAlternative, isFalse);
      }
    });

    test('tragos: una ficha, un sorbo (sin tope, D28) y alternativa de agua', () {
      expect(chips.map((c) => resolveLoss(c, ConsequenceMode.tragos).amount), [0, 1, 3, 5, 10]);
      expect(resolveLoss(10, ConsequenceMode.tragos).hasAlternative, isTrue);
      expect(resolveLoss(0, ConsequenceMode.tragos).hasAlternative, isFalse);
    });

    test('negativos cuentan como 0', () {
      expect(resolveLoss(-4, ConsequenceMode.puntos).amount, 0);
    });
  });
}
