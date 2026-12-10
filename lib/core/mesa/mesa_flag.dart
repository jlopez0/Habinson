import 'package:flutter_riverpod/flutter_riverpod.dart';

/// La Mesa (varios moviles, D29 y D31) esta apagada por defecto: con el
/// interruptor apagado no hay entrada en la home, `/mesa*` redirige a `/` y el
/// controlador no abre ni une nada. Para encenderla en una compilacion:
/// `flutter build ... --dart-define=MESA=true`.
const bool kMesaEnabled = bool.fromEnvironment('MESA', defaultValue: false);

/// Lo que lee la app para saber si la Mesa existe. Un `const` de entorno no se
/// puede cambiar en un test, asi que se inyecta aqui (valor por defecto:
/// [kMesaEnabled]), igual que `cupEnabledProvider`.
final mesaEnabledProvider = Provider<bool>((ref) => kMesaEnabled);
