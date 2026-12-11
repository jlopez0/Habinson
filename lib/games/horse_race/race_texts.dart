import '../../core/consequences/consequence_texts.dart';
import '../../core/consequences/consequences.dart';
import 'domain/bets.dart';

/// Textos puros de la Carrera (sin Flutter) para poder probarlos.
///
/// Vocabulario de la fase 2 (D35, `docs/research/textos_tragos.md`): en Tragos quien
/// acierta REPARTE lo apostado (el doble con la regla) y a quien falla LE TOCA lo apostado,
/// siempre con "o agua". En Puntos quien acierta SUMA y quien falla RESTA, sin una palabra
/// de tragos. Las unidades y el agua salen de `core/consequences/consequence_texts.dart`.

/// Cuántos All-in reparte un ganador: `All-in` o `2 All-in` (sin el críptico "×2").
String allInCountText(int n) => '$n All-in';

/// Qué reparte quien acierta con All-in, según el modo.
/// [targets] es a cuántas personas distintas puede repartir.
String allInShareText(ConsequenceMode mode, int targets) {
  final who = targets == 1 ? '1 persona' : '$targets personas distintas';
  return mode == ConsequenceMode.puntos
      ? 'Reparte $targets All-in a $who'
      : 'Reparte $targets All-in · $kAllInChips tragos a cada persona, o agua';
}

/// Dibujo de la apuesta: en Tragos el vaso, en Puntos la punto.
bool raceUsesSips(ConsequenceMode mode) => mode != ConsequenceMode.puntos;

/// Aclaración fija de lo que vale un All-in. Solo en Puntos: en Tragos la cifra
/// aparece en el reparto, junto a "o agua".
/// Con la Copa oculta (D26, [inCup] falso) no se nombra la Copa.
String? allInCupNote(ConsequenceMode mode, {bool inCup = true}) =>
    mode == ConsequenceMode.puntos
    ? (inCup
          ? 'En la Copa, cada All-in vale $kAllInChips puntos'
          : 'Cada All-in vale $kAllInChips puntos')
    : null;

/// Línea "Suman: Marta (+5)" o "Restan: Ana (−2), Luis (−3)". Vacía si no hay nadie.
/// Son dos listas independientes: no hay transferencia de unos a otros.
String chipsLine(String label, Map<String, int> byName, {required bool gain}) {
  if (byName.isEmpty) return '';
  final sign = gain ? '+' : '−';
  return '$label: ${[for (final e in byName.entries) '${e.key} ($sign${e.value})'].join(', ')}';
}

/// Cabecera de quien acierta.
String winnersTitle(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'Suman' : 'Reparten';

/// Título del boleto ganador sin All-in: "Ana reparte 3 tragos" o "Ana suma 3 puntos".
String winnerTicketTitle(ConsequenceMode mode, String name, int amount) =>
    mode == ConsequenceMode.puntos
    ? '$name suma ${puntosText(amount)}'
    : '$name reparte ${tragosText(amount)}';

/// Motivo bajo el nombre: "Apostó 3 puntos a Oros" (Puntos) o "Apostó a Oros" (Tragos,
/// donde la cantidad ya va junto al nombre). Con All-in: "Apostó All-in a Oros".
String betReasonText(ConsequenceMode mode, Bet b, {bool failed = false}) {
  final what = b.isAllIn
      ? 'All-in '
      : mode == ConsequenceMode.puntos
      ? '${puntosText(b.chips)} '
      : '';
  return 'Apostó ${what}a ${b.suit.label}${failed ? ' y falló' : ''}';
}

/// Cabecera de quien falla.
String losersTitle(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'Restan' : 'Les toca';

/// Línea de quiénes pierden: "Restan: Ana (−2)" en Puntos y
/// "Les toca: Ana (2 tragos o agua)" en Tragos (un punto, un trago, sin tope).
String losersLine(ConsequenceMode mode, Map<String, int> byName) {
  if (mode == ConsequenceMode.puntos) {
    return chipsLine('Restan', byName, gain: false);
  }
  final parts = [
    for (final e in byName.entries)
      if (resolveLoss(e.value, mode).amount > 0)
        '${e.key} (${tragosOAgua(resolveLoss(e.value, mode).amount)})',
  ];
  return parts.isEmpty ? '' : 'Les toca: ${parts.join(', ')}';
}

/// Frase cuando nadie acierta.
String nobodyWonText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'Nadie acertó. Todos restan lo apostado.'
    : 'Nadie acertó. A cada uno le toca lo suyo, o agua.';

/// Botón que lleva al resultado tras la carrera.
String whoPaysLabel(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'Ver resultado' : '¿A quién le toca?';

/// Nota bajo la cabecera `Boletos` en Tragos. Sin tope (D28, D35).
String? stakeCapNote(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? null : stakeCapNoteTragos;

/// Línea de moderación bajo la nota de `Boletos` (solo Tragos).
String? stakeModerationNote(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? null : moderationStake;

/// Etiqueta accesible del selector de apuesta normal.
String stakeA11yText(ConsequenceMode mode, int value) => unitText(mode, value);

/// Rótulo bajo la punto (o el vaso) del selector.
String stakeCaption(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'puntos' : 'tragos';

/// Etiqueta accesible del All-in en el selector de apuesta.
String allInA11yText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'All-in, $kAllInChips puntos'
    : 'All-in, ${tragosOAgua(kAllInChips)}';

/// Texto visible del botón All-in: sin cifra (D35). La cifra va en el resultado.
String allInButtonText(ConsequenceMode mode) => 'All-in';

/// Interruptor "Acertar gana el doble": el título cambia por modo.
String doubleTitle(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'Quien acierta suma el doble'
    : 'Quien acierta reparte el doble';

String doubleSubtitle(ConsequenceMode mode, {required bool cupOn}) =>
    mode == ConsequenceMode.puntos
    ? (cupOn ? 'Suma el doble en la Copa.' : 'Suma el doble de lo que apostó.')
    : 'Reparte el doble de tragos de los que apostó.';
