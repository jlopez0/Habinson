import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/games/de_quien_es/de_quien_es_texts.dart';

/// Todos los textos que dependen del modo, con un nombre de ejemplo.
List<String> _all(ConsequenceMode m) => [
  ...DqeTexts.rules(m),
  DqeTexts.laughReminder(m),
  DqeTexts.missNorm(m, 'Ana'),
  DqeTexts.noMajorityNorm(m),
];

void main() {
  test('Fichas habla de fichas y nunca de sorbos ni retos', () {
    final t = _all(ConsequenceMode.puntos).join(' ').toLowerCase();
    expect(t, contains('ficha'));
    expect(t, isNot(contains('sorbo')));
    // Por palabra: "secreto" contiene "reto" y no es un reto.
    expect(t, isNot(matches(RegExp(r'\bretos?\b'))));
  });

  test('Retos habla de retos y nunca de fichas ni sorbos', () {
    final t = _all(ConsequenceMode.retos).join(' ').toLowerCase();
    expect(t, contains('reto'));
    expect(t, isNot(contains('ficha')));
    expect(t, isNot(contains('sorbo')));
  });

  test('Sorbos siempre ofrece agua o reto y nunca habla de fichas', () {
    final t = _all(ConsequenceMode.sorbos).join(' ').toLowerCase();
    expect(t, contains('sorbo'));
    expect(t, contains('o agua o reto'));
    expect(t, isNot(contains('ficha')));
  });

  test('las reglas recogen la penalización por reírse y que se apunta cada uno', () {
    for (final m in ConsequenceMode.values) {
      final r = DqeTexts.rules(m).join(' ');
      expect(r, contains('se ríe'));
      expect(r, contains('por honor'));
      expect(r, contains('Se apunta cada uno'));
    }
  });

  test('sin mayoría paga todo el mundo, también el autor, en cada modo', () {
    for (final m in ConsequenceMode.values) {
      final n = DqeTexts.noMajorityNorm(m);
      expect(n, startsWith('Sin mayoría'));
      expect(n, contains('todo el mundo'));
      expect(n, contains('incluido el autor'));
      expect(n.toLowerCase(), isNot(contains('nadie')));
    }
    expect(DqeTexts.noMajorityNorm(ConsequenceMode.puntos), contains('paga 1 ficha'));
    expect(DqeTexts.noMajorityNorm(ConsequenceMode.retos), contains('reto suave'));
    expect(DqeTexts.noMajorityNorm(ConsequenceMode.sorbos), contains('1 sorbo · o agua o reto a todo el mundo'));
  });

  test('las reglas explican "Sin mayoría" y que el autor igualmente suma', () {
    for (final m in ConsequenceMode.values) {
      final r = DqeTexts.rules(m).join(' ');
      expect(r, contains('Sin mayoría'));
      expect(r, contains('incluido el autor'));
      expect(r, contains('El autor suma igualmente en secreto'));
    }
  });

  test('la leyenda del marcador solo existe en Retos y Sorbos y no habla de fichas', () {
    expect(DqeTexts.scoreLegend(ConsequenceMode.puntos), isNull);
    for (final m in [ConsequenceMode.retos, ConsequenceMode.sorbos]) {
      final l = DqeTexts.scoreLegend(m)!;
      expect(l, contains('+2'));
      expect(l, contains('−1'));
      expect(l.toLowerCase(), isNot(contains('ficha')));
      expect(l.toLowerCase(), isNot(contains('punto')));
    }
  });

  test('sin emojis ni la palabra beber', () {
    for (final m in ConsequenceMode.values) {
      for (final s in _all(m)) {
        expect(s.runes.every((r) => r < 0x2190 || r == 0x00B7), isTrue, reason: s);
        expect(s.toLowerCase(), isNot(contains('beb')));
        expect(s.toLowerCase(), isNot(contains('trago')));
      }
    }
  });
}
