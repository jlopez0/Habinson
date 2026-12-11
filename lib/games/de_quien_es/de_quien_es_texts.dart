import '../../core/consequences/consequences.dart';

/// Textos de "¿De quién es?" que cambian según el modo de consecuencias (D19): "ficha" solo
/// en Fichas, "reto" en Retos y "sorbo · o agua o reto" en Sorbos (siempre con la alternativa).
abstract final class DqeTexts {
  /// Lo que le pasa a una persona que paga, en singular ("paga 1 ficha").
  static String pays(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'paga 1 ficha',
    ConsequenceMode.retos => 'le toca un reto suave',
    ConsequenceMode.sorbos => 'le toca 1 sorbo · o agua o reto',
  };

  /// Lo que le pasa a cada una de varias personas.
  static String paysEach(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'pagan 1 ficha cada uno',
    ConsequenceMode.retos => 'les toca un reto suave a cada uno',
    ConsequenceMode.sorbos => 'les toca 1 sorbo a cada uno · o agua o reto',
  };

  /// Lo que le pasa a todo el mundo con "Sin mayoría".
  static String everyone(ConsequenceMode mode) => switch (mode) {
    ConsequenceMode.puntos => 'paga 1 ficha todo el mundo, incluido el autor',
    ConsequenceMode.retos => 'le toca un reto suave a todo el mundo, incluido el autor',
    ConsequenceMode.sorbos => 'le toca 1 sorbo · o agua o reto a todo el mundo, incluido el autor',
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

  /// Leyenda del marcador final. En Fichas la unidad ("+2 fichas") ya lo dice; en Retos y
  /// Sorbos el marcador es solo un número, que sin esto se confundiría con lo que toca jugar.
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
