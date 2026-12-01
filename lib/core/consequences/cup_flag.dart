import 'package:flutter_riverpod/flutter_riverpod.dart';

/// La Copa de la noche está oculta (D26): pocos juegos puntúan en ella y confunde al cambiar
/// de modo. El código, la pantalla y sus tests siguen en el repo; este interruptor la muestra
/// u oculta. Para reactivarla: `flutter build ... --dart-define=COPA=true` (o cambiar el
/// `defaultValue`) y recuperar los pasos de ayuda de Carrera e Infiltrado (ver D26).
const bool kCupEnabled = bool.fromEnvironment('COPA', defaultValue: false);

/// Lo que lee la app para saber si la Copa existe. Un `const` de entorno no se puede cambiar
/// en un test, así que se inyecta aquí (valor por defecto: [kCupEnabled]).
///
/// Con la Copa apagada no se llama a `SessionScoreController.award`: no se anota nada en
/// `session.v1`, y lo que ya hubiera guardado se queda intacto (solo deja de verse).
final cupEnabledProvider = Provider<bool>((ref) => kCupEnabled);
