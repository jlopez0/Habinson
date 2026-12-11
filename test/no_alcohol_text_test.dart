import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequence_banner.dart';
import 'package:habinson/core/consequences/consequence_texts.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/games/cifras/cifras_texts.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';
import 'package:habinson/games/de_quien_es/de_quien_es_texts.dart';
import 'package:habinson/games/de_quien_es/ui/de_quien_es_result_screen.dart';
import 'package:habinson/games/horse_race/domain/bets.dart';
import 'package:habinson/games/horse_race/domain/cards.dart';
import 'package:habinson/games/horse_race/race_texts.dart';
import 'package:habinson/games/prompt_deck/prompt_deck_logic.dart';

// Guardias (D35): tras el cambio a Tragos, "trago(s)", "beber" y "alcohol" son vocabulario
// legítimo de lib/. Se vigilan tres cosas:
//  1. El contenido (assets/content/es: mazos, trivia, etc.) NO menciona alcohol.
//  2. lib/ no lleva emojis de bebida ni palabras de embriaguez.
//  3. En modo Puntos ninguna cadena de la app dice trago, beber ni agua.
// "bebé"/"bebés" (niño pequeño) no son alcohol: se excluyen con lookahead preciso.
final _jsonPatterns = <RegExp>[
  RegExp(r'\bbeb(?!és?(?![a-zA-ZáéíóúñÁÉÍÓÚÑ]))', caseSensitive: false),
  RegExp(r'\btrago', caseSensitive: false),
  RegExp('🍺'),
  RegExp(r'\bborrach', caseSensitive: false),
];

// lib/: ya no se prohíbe "trago" ni "beber", solo emoji de bebida y embriaguez.
// ("Hidalgo" es un estado de México en Geografía: en JSON es legítimo y aquí no se pide.)
final _libPatterns = <RegExp>[
  RegExp('🍺'),
  RegExp(r'\bborrach', caseSensitive: false),
  RegExp(r'\bhidalgo', caseSensitive: false),
];

// Patrones adicionales solo para assets/content/es/*.json.
final _jsonExtraPatterns = <RegExp>[
  RegExp(r'\balcohol', caseSensitive: false),
  RegExp(r'\balcohólic', caseSensitive: false),
  RegExp(r'\bcerveza', caseSensitive: false),
  RegExp(r'\bwhisky', caseSensitive: false),
  RegExp(r'\bvodka', caseSensitive: false),
  RegExp(r'\bginebra', caseSensitive: false),
  RegExp(r'\bborrach', caseSensitive: false),
  RegExp(r'\bresaca', caseSensitive: false),
];

List<String> _scan(
  Directory root,
  bool Function(String relative) accept,
  List<RegExp> patterns,
) {
  final hits = <String>[];
  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = entity.path.replaceAll('\\', '/');
    if (!accept(relative)) continue;

    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      for (final pattern in patterns) {
        if (pattern.hasMatch(lines[i])) {
          hits.add('$relative:${i + 1}: ${lines[i].trim()}');
          break;
        }
      }
    }
  }
  return hits;
}

/// Todo lo que la app dice en modo Puntos desde las funciones de texto de los juegos.
List<String> _puntosStrings() {
  const m = ConsequenceMode.puntos;
  const bet = Bet(playerId: 'a', suit: Suit.oros, chips: 3);
  return [
    consequenceModeLabel(m),
    consequenceModeDescription(m),
    cupNoteText(m),
    unitText(m, 1),
    unitText(m, 3),
    ConsequenceBanner.amountText(resolveLoss(2, m)),
    ConsequenceBanner.amountText(resolveLoss(2, m), inCup: false),
    stakeHeadline(2, m) ?? '',
    winnersTitle(m),
    losersTitle(m),
    losersLine(m, {'Ana': 2}),
    nobodyWonText(m),
    whoPaysLabel(m),
    stakeCaption(m),
    stakeA11yText(m, 2),
    allInA11yText(m),
    allInButtonText(m),
    allInShareText(m, 2),
    allInCupNote(m) ?? '',
    allInCupNote(m, inCup: false) ?? '',
    stakeCapNote(m) ?? '',
    stakeModerationNote(m) ?? '',
    winnerTicketTitle(m, 'Ana', 3),
    betReasonText(m, bet),
    betReasonText(m, bet, failed: true),
    doubleTitle(m),
    doubleSubtitle(m, cupOn: true),
    doubleSubtitle(m, cupOn: false),
    DqeTexts.pays(m),
    DqeTexts.paysEach(m),
    DqeTexts.everyone(m),
    ...DqeTexts.rules(m),
    DeQuienEsResultScreen.scoreText(2, m),
    DeQuienEsResultScreen.scoreText(-1, m),
    CifrasTexts.reglaGeneral(m),
    CifrasTexts.ganan(m),
    CifrasTexts.restan(m),
    CifrasTexts.nadieResta(m),
    CifrasTexts.gananLinea(m, {'Ana': 2}),
    CifrasTexts.totalPuntos(2),
    CifrasTexts.totalPuntos(-1),
    for (final mec in CifrasMecanica.values) CifrasTexts.mecanicaReglas(mec, m),
  ];
}

void main() {
  test('lib/ no contiene emojis de bebida ni palabras de embriaguez', () {
    final root = Directory('lib');
    expect(root.existsSync(), isTrue, reason: 'Ejecutar desde la raíz del paquete');

    final hits = _scan(root, (r) => r.endsWith('.dart'), _libPatterns);

    expect(hits, isEmpty,
        reason: 'Textos prohibidos en lib/:\n${hits.join('\n')}');
  });

  test('assets/content/es/*.json no contiene textos de alcohol', () {
    final root = Directory('assets/content/es');
    expect(root.existsSync(), isTrue, reason: 'Ejecutar desde la raíz del paquete');

    final hits = _scan(
      root,
      (relative) => relative.endsWith('.json'),
      [..._jsonPatterns, ..._jsonExtraPatterns],
    );

    expect(hits, isEmpty,
        reason: 'Textos de alcohol encontrados en assets/content/es:\n${hits.join('\n')}');
  });

  test('en modo Puntos no aparece "trago", "beber" ni "agua"', () {
    final banned = RegExp(r'trago|\bbeb|agua', caseSensitive: false);
    for (final t in _puntosStrings()) {
      expect(banned.hasMatch(t), isFalse, reason: 'Puntos dice: "$t"');
    }
  });
}
