import 'consequences.dart';

/// Textos de Tragos y Puntos (fase 2, D35). Fuente: `docs/research/textos_tragos.md`.
/// Lógica pura, sin Flutter. Los juegos llaman a estas funciones y a estas constantes.

// --- Unidades ---------------------------------------------------------------

String tragosText(int n) => n == 1 ? '1 trago' : '$n tragos';

String puntosText(int n) => n == 1 ? '1 punto' : '$n puntos';

/// `3 tragos` o `3 puntos` según el modo.
String unitText(ConsequenceMode mode, int n) =>
    mode == ConsequenceMode.puntos ? puntosText(n) : tragosText(n);

/// `3 tragos o agua`: el agua con el mismo peso que la cifra, en la misma frase.
String tragosOAgua(int n) => '${tragosText(n)} o agua';

/// Etiqueta de accesibilidad del icono de trago ([DrinkToken]): "Trago",
/// "3 tragos", "Agua" o "Agua, 3". Solo se pinta en Tragos.
String drinkTokenLabel({required bool water, int? value}) {
  if (water) return value == null ? 'Agua' : 'Agua, $value';
  return value == null ? 'Trago' : tragosText(value);
}

// --- Modo ------------------------------------------------------------------

String consequenceModeLabel(ConsequenceMode mode) => switch (mode) {
  ConsequenceMode.tragos => 'Tragos',
  ConsequenceMode.puntos => 'Puntos',
};

String consequenceModeDescription(ConsequenceMode mode) => switch (mode) {
  ConsequenceMode.tragos => 'Solo +18. Un trago es un sorbo y siempre vale agua.',
  ConsequenceMode.puntos => 'Sin alcohol. Se suma y se resta por honor.',
};

/// Nota bajo el resultado de un juego que suma a la Copa.
String cupNoteText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'Puntos anotados en la Copa de la noche.'
    : 'Ya cuenta en la Copa de la noche.';

// --- Moderación -------------------------------------------------------------

const String tragosDefinition = 'Un trago es un sorbo, no un vaso.';

/// Bienvenida (dos líneas) y variante sin alcohol (una).
const String moderationWelcomeLine1 = 'Nadie está obligado a beber. Siempre vale agua.';
const String moderationWelcomeLine2 = 'Si bebes, no conduzcas.';
const String moderationWelcomeNoAlcohol = 'Nadie está obligado a nada.';

/// Primera pantalla (D38): confirma la edad y, de paso, deja Tragos activo.
const String welcomeAdultLine = 'Esta app es solo para mayores de 18.';

/// Aviso breve al activar Tragos.
const String moderationOnActivate =
    'Un trago es un sorbo y siempre vale agua. Si bebes, no conduzcas.';

/// Junto a la apuesta (Carrera y mazos).
const String moderationStake = 'Juega a tu ritmo. Nadie lleva la cuenta de nadie.';

/// Nota bajo `Boletos` (Carrera, solo Tragos).
const String stakeCapNoteTragos = 'Un trago es un sorbo. Siempre vale agua.';

/// Bloque fijo de la ayuda, solo en Tragos.
const String helpModerationTitle = 'Tragos con cabeza';
const String helpModerationBody =
    'Un trago es un sorbo, no un vaso. Cada uno bebe a su ritmo o pide agua, '
    'sin explicaciones. Si bebes, no conduzcas.';

/// Créditos.
const String creditsModerationTragos =
    'Solo para mayores de edad. Nadie está obligado a beber: cualquier trago '
    'se cambia por agua. Si bebes, no conduzcas.';

// --- Diálogo +18 único ------------------------------------------------------

const String adultDialogTitle = 'Solo para mayores de 18';
const String adultDialogBody =
    'Esta parte incluye contenido adulto y tragos (alcohol). '
    'Actívala solo si todos los presentes tienen 18 años o más.';
const String adultDialogFallback =
    'Sin confirmar, se juega a Puntos y sin el nivel Atrevido.';
/// Variante de la compilación sin alcohol (`SORBOS=false`): no habla de tragos.
const String adultDialogBodyNoAlcohol =
    'Esta parte incluye contenido adulto. '
    'Actívala solo si todos los presentes tienen 18 años o más.';
const String adultDialogFallbackNoAlcohol =
    'Sin confirmar, se juega sin el nivel Atrevido.';
const String adultDialogConfirm = 'Tengo 18 o más';
const String adultDialogDecline = 'Seguir sin +18';

// --- Aviso de pausa (no bloquea) --------------------------------------------

/// Tragos recibidos por una persona en una ronda a partir de los cuales sale el aviso.
const int kPauseThreshold = 10;

const String pauseNoticeText = 'Esta ronda ha ido fuerte. ¿Una pausa con agua?';
const String pauseNoticeAction = 'Seguir';

/// Quién ha llegado al umbral en esta ronda. Solo en Tragos.
List<String> pauseCandidates(Map<String, int> losses, ConsequenceMode mode) =>
    mode == ConsequenceMode.tragos
    ? [
        for (final e in losses.entries)
          if (e.value >= kPauseThreshold) e.key,
      ]
    : const [];

/// Recuerda a quién ya se avisó, para avisar una sola vez por ronda y persona.
class PauseRegistry {
  final Set<String> _seen = {};

  /// Marca a [names] en la ronda [roundKey] y devuelve los que eran nuevos.
  List<String> claim(String roundKey, Iterable<String> names) => [
    for (final n in names)
      if (_seen.add('$roundKey|$n')) n,
  ];

  void clear() => _seen.clear();
}

/// Registro global de la sesión de la app (solo memoria).
final PauseRegistry pauseRegistry = PauseRegistry();
