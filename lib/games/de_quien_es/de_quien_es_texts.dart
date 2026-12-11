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

  /// Reglas del juego, una por línea, para la pantalla de preparación.
  static List<String> rules(ConsequenceMode mode) => [
    'Cada uno escribe un secreto sobre el tema, a escondidas, pasando el móvil.',
    'La app lee los secretos de uno en uno. A la de tres, todos señalan a quien creen que lo escribió.',
    'Uno toca en la app al más señalado, o "Sin mayoría". El autor no confiesa: la app lo sabe.',
    'Si lo clavan, el autor ${pays(mode)}.',
    'Si fallan, quienes señalaron al equivocado ${paysEach(mode)}. Se apunta cada uno, por honor: la app no sabe quién votó a quién.',
    'Si el autor se ríe o se delata antes del veredicto, ${pays(mode)}. También por honor.',
    'Quien no es pillado suma en secreto. El marcador sale al final.',
  ];

  /// Recordatorio corto bajo cada secreto leído.
  static String laughReminder(ConsequenceMode mode) =>
      'Si el autor se ríe o se delata, ${pays(mode)}.';

  /// Norma tras un fallo: pagan los que señalaron a [name], por honor.
  static String missNorm(ConsequenceMode mode, String name) =>
      'Quienes señalaron a $name: ${paysEach(mode)}. Apuntaos vosotros.';

  /// Sin mayoría no hay equivocado al que haber votado: no paga nadie.
  static const String noMajorityNorm = 'Sin mayoría, no paga nadie.';
}
