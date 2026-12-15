import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/games/horse_race/domain/bets.dart';
import 'package:habinson/games/horse_race/domain/cards.dart';
import 'package:habinson/games/horse_race/race_texts.dart';

const t = ConsequenceMode.tragos;
const p = ConsequenceMode.puntos;

void main() {
  group('Carrera en Tragos: quien acierta reparte, quien falla bebe (D35)', () {
    final bets = [
      const Bet(playerId: 'ana', suit: Suit.oros, chips: 3),
      const Bet(playerId: 'luis', suit: Suit.copas, chips: 4),
    ];

    test('simétrico: reparte lo apostado y falla lo apostado', () {
      final o = settleBets(bets, Suit.oros);
      final s = settleChips(o, const {});
      expect(o.first.chips, 3);
      expect(s.losses, {'luis': 4});
      expect(s.deltas, {'ana': 3, 'luis': -4});
    });

    test('el doble solo multiplica lo que reparte quien acierta', () {
      final o = settleBets(bets, Suit.oros, winMultiplier: 2);
      expect(o.first.chips, 6);
      expect(settleChips(o, const {}).losses, {'luis': 4});
    });

    test('sin tope: 9 con el doble reparte 18', () {
      final o = settleBets(
        [const Bet(playerId: 'ana', suit: Suit.oros, chips: 9)],
        Suit.oros,
        winMultiplier: 2,
      );
      expect(o.single.chips, 18);
      expect(resolveLoss(18, t).amount, 18);
    });

    test('el título del boleto dice cuántos tragos reparte', () {
      expect(winnerTicketTitle(t, 'Ana', 3), 'Ana reparte 3 tragos');
      expect(winnerTicketTitle(t, 'Ana', 1), 'Ana reparte 1 trago');
      expect(winnerTicketTitle(p, 'Ana', 3), 'Ana suma 3 puntos');
      expect(winnersTitle(t), 'Reparten');
      expect(winnersTitle(p), 'Suman');
      expect(losersTitle(t), 'Les toca');
      expect(losersTitle(p), 'Restan');
    });

    test('quien falla: tragos con el agua en la misma frase', () {
      expect(
        losersLine(t, {'Luis': 3}),
        'Les toca: Luis (3 tragos o agua)',
      );
      expect(losersLine(p, {'Luis': 3}), 'Restan: Luis (−3)');
      expect(
        nobodyWonText(t),
        'Nadie acertó. A cada uno le toca lo suyo, o agua.',
      );
      expect(nobodyWonText(p), 'Nadie acertó. Todos restan lo apostado.');
    });

    test('el botón All-in no lleva cifra; el reparto sí, con el agua', () {
      expect(allInButtonText(t), 'All-in');
      expect(allInButtonText(p), 'All-in');
      expect(
        allInShareText(t, 2),
        'Reparte 2 All-in · 10 tragos a cada persona, o agua',
      );
      expect(allInA11yText(t), 'All-in, 10 tragos o agua');
    });

    test('motivo de la apuesta y doble por modo', () {
      const b = Bet(playerId: 'ana', suit: Suit.oros, chips: 3);
      expect(betReasonText(t, b), 'Apostó a Oros');
      expect(betReasonText(p, b), 'Apostó 3 puntos a Oros');
      expect(doubleTitle(t), 'Quien acierta reparte el doble');
      expect(doubleTitle(p), 'Quien acierta suma el doble');
      expect(doubleSubtitle(t, cupOn: true), 'Reparte el doble de tragos de los que apostó.');
      expect(doubleSubtitle(p, cupOn: true), 'Suma el doble en la Copa.');
      expect(doubleSubtitle(p, cupOn: false), 'Suma el doble de lo que apostó.');
    });

    test('Puntos no dice trago, beber ni agua', () {
      final all = [
        winnersTitle(p), losersTitle(p), losersLine(p, {'A': 2}),
        nobodyWonText(p), whoPaysLabel(p), stakeCaption(p),
        stakeA11yText(p, 2), allInA11yText(p), allInButtonText(p),
        allInShareText(p, 2), winnerTicketTitle(p, 'A', 2),
        betReasonText(p, const Bet(playerId: 'a', suit: Suit.oros, chips: 2)),
        doubleTitle(p), doubleSubtitle(p, cupOn: false),
        allInCupNote(p) ?? '', stakeCapNote(p) ?? '', stakeModerationNote(p) ?? '',
      ].join(' ').toLowerCase();
      expect(all, isNot(contains('trago')));
      expect(all, isNot(contains('beb')));
      expect(all, isNot(contains('agua')));
    });
  });
}
