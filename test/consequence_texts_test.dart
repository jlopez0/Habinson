import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequence_texts.dart';
import 'package:habinson/core/consequences/consequences.dart';

void main() {
  group('unidades', () {
    test('singular y plural por modo', () {
      expect(unitText(ConsequenceMode.tragos, 1), '1 trago');
      expect(unitText(ConsequenceMode.tragos, 3), '3 tragos');
      expect(unitText(ConsequenceMode.puntos, 1), '1 punto');
      expect(unitText(ConsequenceMode.puntos, 10), '10 puntos');
    });

    test('el agua va en la misma frase', () {
      expect(tragosOAgua(1), '1 trago o agua');
      expect(tragosOAgua(10), '10 tragos o agua');
    });
  });

  group('aviso de pausa', () {
    test('avisa a partir de 10 tragos y solo en Tragos', () {
      final losses = {'Ana': 9, 'Luis': 10, 'Marta': 14};
      expect(
        pauseCandidates(losses, ConsequenceMode.tragos),
        unorderedEquals(['Luis', 'Marta']),
      );
      expect(pauseCandidates(losses, ConsequenceMode.puntos), isEmpty);
    });

    test('una sola vez por ronda y persona', () {
      final reg = PauseRegistry();
      expect(reg.claim('r1', ['Luis', 'Marta']), unorderedEquals(['Luis', 'Marta']));
      expect(reg.claim('r1', ['Luis', 'Marta']), isEmpty);
      expect(reg.claim('r1', ['Luis', 'Ana']), ['Ana']);
      expect(reg.claim('r2', ['Luis']), ['Luis']);
    });
  });

  group('moderación y +18', () {
    test('textos del documento de la fase 2', () {
      expect(pauseNoticeText, 'Esta ronda ha ido fuerte. ¿Una pausa con agua?');
      expect(adultDialogConfirm, 'Tengo 18 o más');
      expect(adultDialogDecline, 'Seguir sin +18');
      expect(tragosDefinition, 'Un trago es un sorbo, no un vaso.');
    });

    test('Puntos no muestra nada de tragos', () {
      final all = [
        cupNoteText(ConsequenceMode.puntos),
        consequenceModeDescription(ConsequenceMode.puntos),
        unitText(ConsequenceMode.puntos, 2),
      ].join(' ').toLowerCase();
      expect(all, isNot(contains('trago')));
      expect(all, isNot(contains('beber')));
      expect(all, isNot(contains('agua')));
    });
  });
}
