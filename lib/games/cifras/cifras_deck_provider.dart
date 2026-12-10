import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cifras_data.dart';

/// Carga (y cachea) el mazo de cifras: solo items verificados. Vive aparte de
/// `cifras_data.dart` para que el parser y las reglas sigan siendo Dart puro.
final cifrasDeckProvider = FutureProvider<CifrasDeck>(
  (ref) async => parseCifras(await rootBundle.loadString(cifrasAsset)),
);
