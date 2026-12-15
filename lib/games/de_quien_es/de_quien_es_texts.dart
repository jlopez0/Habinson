import '../../core/consequences/consequences.dart';

/// Textos de "¿De quién es?" que cambian según el modo de consecuencias (D19, D35): "punto"
/// solo en Puntos y "trago o agua" en Tragos (siempre con la alternativa).
abstract final class DqeTexts {
  /// Lo que le pasa a una persona que paga, en singular ("resta 1 punto").
  static String pays(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'resta 1 punto',
    ConsequenceMode.tragos => 'le toca 1 trago o agua',
  };

  /// Lo que le pasa a cada una de varias personas.
  static String paysEach(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'restan 1 punto cada uno',
    ConsequenceMode.tragos => 'les toca 1 trago a cada uno, o agua',
  };

  /// Lo que le pasa a todo el mundo con "Sin mayoría".
  static String everyone(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'resta 1 punto todo el mundo, incluido el autor',
    ConsequenceMode.tragos => 'le toca 1 trago o agua a todo el mundo, incluido el autor',
  };

  /// Reglas del juego, una por línea, para la pantalla de preparación.
  static List<String> rules(ConsequenceMode mode) => [
    'Cada uno escribe un secreto sobre el tema, a escondidas, pasando el móvil.',
    'La app lee los secretos de uno en uno. A la de tres, todos señalan a quien creen que lo escribió.',
    'Uno toca en la app al más señalado, o "Sin mayoría". El autor no confiesa: la app lo sabe.',
    'Si lo clavan, el autor ${pays(mode)}.',
    'Si fallan, quienes señalaron al equivocado ${paysEach(mode)}. Se apunta cada uno, por honor: la app no sabe quién votó a quién.',
    'Si tocáis "Sin mayoría", ${everyone(mode)}. El autor suma igualmente en secreto.',
    'Si el autor se ríe o se delata antes del veredicto, ${pays(mode)}. También por honor.',
    'Quien no es pillado suma en secreto. El marcador sale al final.',
  ];

  /// Leyenda del marcador final. En Puntos la unidad ("+2 puntos") ya lo dice; en
  /// Tragos el marcador es solo un número, que sin esto se confundiría con lo que toca jugar.
  static String? scoreLegend(ConsequenceMode mode) => mode == ConsequenceMode.puntos
      ? null
      : 'Los números solo cuentan engaños: +2 si no te pillaron, −1 si te pillaron.';

  /// Recordatorio corto bajo cada secreto leído.
  static String laughReminder(ConsequenceMode mode) =>
      'Si el autor se ríe o se delata, ${pays(mode)}.';

  /// Norma tras un fallo: pagan los que señalaron a [name], por honor.
  static String missNorm(ConsequenceMode mode, String name) =>
      'Quienes señalaron a $name: ${paysEach(mode)}. Apuntaos vosotros.';

  /// Sin mayoría no hay equivocado al que haber votado: paga todo el mundo, incluido el autor.
  /// Va por honor, como lo demás: la app no registra lo que pagan los votantes.
  static String noMajorityNorm(ConsequenceMode mode) =>
      'Sin mayoría: ${everyone(mode)}. Apuntaos vosotros.';
}
