import '../../core/consequences/consequences.dart';
import 'domain/bets.dart';

/// Textos puros de la Carrera (sin Flutter) para poder probarlos.
///
/// Criterio de dos capas (D19): la consecuencia va en la unidad del modo (reto o sorbo);
/// la Copa sigue en fichas. Fuera de la Copa, "ficha" solo se dice en modo Fichas, y
/// "Paga/Pagan/Cobran" también: en Sorbos se dice "Les toca" y "Aciertan".
///
/// La Carrera no se ofrece en Retos (D21): aquí todo lo que no es Fichas se trata como
/// Sorbos. Con Retos activo el menú la oculta y la ruta redirige a `/`.

String chipsText(int n) => n == 1 ? '1 ficha' : '$n fichas';

/// Lo apostado: `3 fichas` o `All-in`.
String betText(Bet b) => b.isAllIn ? 'All-in' : chipsText(b.chips);

/// Cuántos All-in reparte un ganador: `All-in` o `2 All-in` (sin el críptico "×2").
String allInCountText(int n) => '$n All-in';

/// Qué reparte quien acierta con All-in, según el modo de consecuencias.
/// [targets] es a cuántas personas distintas puede repartir.
String allInShareText(ConsequenceMode mode, int targets) {
  final who = targets == 1 ? '1 persona' : '$targets personas distintas';
  return mode == ConsequenceMode.puntos
      ? 'Reparte $targets All-in a $who'
      : 'Reparte $targets All-in · $kAllInChips sorbos cada uno · o agua o reto';
}

/// En la Carrera todo lo que no es Fichas se trata como Sorbos (D21): la apuesta se
/// dibuja con vasos y no con fichas (D28).
bool raceUsesSips(ConsequenceMode mode) => mode != ConsequenceMode.puntos;

/// Aclaración fija de lo que vale un All-in en la Copa. Solo en Fichas: en Sorbos el
/// All-in ya dice sus sorbos en el botón y en el reparto.
/// Con la Copa oculta (D26, [inCup] falso) no se nombra: "Cada All-in vale 10 fichas".
String? allInCupNote(ConsequenceMode mode, {bool inCup = true}) =>
    mode == ConsequenceMode.puntos
    ? (inCup
          ? 'En la Copa, cada All-in vale $kAllInChips fichas'
          : 'Cada All-in vale $kAllInChips fichas')
    : null;

/// Línea "Ganan: Marta (+5)" o "Pagan: Ana (−2), Luis (−3)". Vacía si no hay nadie.
/// Son dos listas independientes: no hay transferencia de unos a otros.
String chipsLine(String label, Map<String, int> byName, {required bool gain}) {
  if (byName.isEmpty) return '';
  final sign = gain ? '+' : '−';
  return '$label: ${[for (final e in byName.entries) '${e.key} ($sign${e.value})'].join(', ')}';
}

/// Cabecera de quien acierta. "Cobran" es de Fichas; en Sorbos no se cobra nada.
String winnersTitle(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'Cobran' : 'Aciertan';

/// Título del boleto ganador sin All-in: "Ana cobra 3 fichas" (Fichas) o "Ana acierta".
String winnerTicketTitle(ConsequenceMode mode, String name, int chips) =>
    mode == ConsequenceMode.puntos
    ? '$name cobra ${chipsText(chips)}'
    : '$name acierta';

/// Motivo bajo el nombre: "Apostó 3 fichas a Oros" (Fichas) o "Apostó a Oros" (Sorbos,
/// donde la cantidad ya va junto al nombre). Con All-in: "Apostó All-in a Oros".
String betReasonText(ConsequenceMode mode, Bet b, {bool failed = false}) {
  final what = b.isAllIn
      ? 'All-in '
      : mode == ConsequenceMode.puntos
      ? '${chipsText(b.chips)} '
      : '';
  return 'Apostó ${what}a ${b.suit.label}${failed ? ' y falló' : ''}';
}

/// "Pagar" y "Cobrar" quedan solo en Fichas. En Sorbos se dice a quién le toca, siempre
/// con la alternativa.
String losersTitle(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'Pagan' : 'Les toca';

/// Línea de quiénes pierden: "Pagan: Ana (−2)" en Fichas y "Les toca: Ana (2 sorbos · o agua
/// o reto)" en Sorbos (una ficha, un sorbo, sin tope).
String losersLine(ConsequenceMode mode, Map<String, int> byName) {
  if (mode == ConsequenceMode.puntos) {
    return chipsLine('Pagan', byName, gain: false);
  }
  final parts = [
    for (final e in byName.entries)
      if (resolveLoss(e.value, mode).amount > 0)
        '${e.key} (${sorbosText(resolveLoss(e.value, mode).amount)})',
  ];
  return parts.isEmpty ? '' : 'Les toca: ${parts.join(', ')}';
}

/// "2 sorbos · o agua o reto".
String sorbosText(int n) =>
    '${n == 1 ? '1 sorbo' : '$n sorbos'} · o agua o reto';

/// Frase cuando nadie acierta.
String nobodyWonText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'Nadie acertó. Pagan todos.'
    : 'Nadie acertó. Les toca a todos · o agua o reto.';

/// Botón que lleva al resultado tras la carrera.
String whoPaysLabel(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? '¿Quién paga?' : '¿A quién le toca?';

/// Nota bajo la cabecera `Boletos` en Sorbos: cada vaso es un sorbo y siempre hay
/// alternativa. Sin tope (D28).
String? stakeCapNote(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? null
    : 'Cada vaso, un sorbo · o agua o reto';

/// Etiqueta accesible del selector de apuesta normal.
String stakeA11yText(ConsequenceMode mode, int value) =>
    mode == ConsequenceMode.puntos
    ? chipsText(value)
    : (value == 1 ? '1 sorbo' : '$value sorbos');

/// Rótulo bajo la ficha (o el vaso) del selector.
String stakeCaption(ConsequenceMode mode) =>
    mode == ConsequenceMode.puntos ? 'fichas' : 'sorbos';

/// Etiqueta accesible del All-in en el selector de apuesta.
String allInA11yText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'All-in, $kAllInChips fichas'
    : 'All-in, $kAllInChips sorbos, o agua o reto';

/// Texto visible del botón All-in.
String allInButtonText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'All-in  ·  $kAllInChips fichas'
    : 'All-in  ·  $kAllInChips sorbos';
