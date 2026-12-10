/// Formato y entrada numérica del juego de cifras (Dart puro, sin `intl`).
///
/// Convención es-ES de la app: punto de miles y coma decimal ("112.729.484",
/// "3,5"). Los años no llevan separador de miles ("1969"). Ver
/// docs/PLAN_MULTIDISPOSITIVO.md, sección 2 (base común) y fase A3.1.
library;

/// Mayor respuesta que acepta [parseCifra] (10^15): más allá no hay ningún dato
/// del mazo y se perdería precisión.
const double kCifraMaximo = 1e15;

/// Escala de los botones de la entrada: ×1, ×mil, ×millón, ×mil millones.
enum CifraMultiplicador {
  unidad(1, ''),
  mil(1e3, 'mil'),
  millon(1e6, 'millón'),
  milMillones(1e9, 'mil millones');

  const CifraMultiplicador(this.factor, this.etiqueta);

  final double factor;

  /// Nombre de la escala tal como se rotula su botón (en singular).
  final String etiqueta;
}

String _agrupar(String digitos) {
  final b = StringBuffer();
  for (var i = 0; i < digitos.length; i++) {
    if (i > 0 && (digitos.length - i) % 3 == 0) b.write('.');
    b.write(digitos[i]);
  }
  return b.toString();
}

/// Formatea [value] en es-ES con [decimales] decimales (redondeado).
///
/// Con [anio] no agrupa miles (1969, no 1.969).
String formatCifra(num value, {int decimales = 0, bool anio = false}) {
  if (!value.isFinite) return '—';
  final fijo = value.abs().toStringAsFixed(decimales);
  final partes = fijo.split('.');
  final entera = anio ? partes[0] : _agrupar(partes[0]);
  final texto = partes.length > 1 ? '$entera,${partes[1]}' : entera;
  final esCero = !fijo.contains(RegExp(r'[1-9]'));
  return value < 0 && !esCero ? '-$texto' : texto;
}

/// Abrevia [value] con "mil", "millones", "mil millones" o "billones" si
/// procede: desde 10.000 y solo si la mantisa cabe en 2 decimales sin perder
/// información. Si no, devuelve `null` (usa [formatCifra]).
String? abreviarCifra(num value) {
  if (!value.isFinite || value <= 0) return null;
  final (double divisor, String singular, String plural) = switch (value) {
    >= 1e12 => (1e12, 'billón', 'billones'),
    >= 1e9 => (1e9, 'mil millones', 'mil millones'),
    >= 1e6 => (1e6, 'millón', 'millones'),
    >= 1e4 => (1e3, 'mil', 'mil'),
    _ => (0, '', ''),
  };
  if (divisor == 0) return null;
  final m = value / divisor;
  final centesimas = (m * 100).round();
  if ((m - centesimas / 100).abs() > 1e-9 * (m < 1 ? 1 : m)) return null;
  final decs = centesimas % 100 == 0 ? 0 : (centesimas % 10 == 0 ? 1 : 2);
  final texto = formatCifra(centesimas / 100, decimales: decs);
  return '$texto ${centesimas == 100 ? singular : plural}';
}

/// Interpreta el texto tecleado y aplica [multiplicador]; `null` si no es una
/// cifra válida, el multiplicador no es positivo o el resultado pasa de
/// [kCifraMaximo].
///
/// La coma es el decimal y el punto, de miles (`1.500` es 1500). Un punto suelto
/// que no encaja como miles (`2.5`) se toma como decimal. Una coma final
/// (`12,`) vale lo ya tecleado. Sin signos ni notación científica.
double? parseCifra(String texto, {double multiplicador = 1}) {
  if (!multiplicador.isFinite || multiplicador <= 0) return null;
  final t = texto.trim();
  if (t.isEmpty || !RegExp(r'^[\d.,]+$').hasMatch(t)) return null;

  String entera;
  String decimal;
  if (t.contains(',')) {
    final p = t.split(',');
    if (p.length != 2 || p[1].contains('.')) return null;
    entera = p[0].replaceAll('.', '');
    decimal = p[1];
  } else if (t.contains('.')) {
    if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t)) {
      entera = t.replaceAll('.', '');
      decimal = '';
    } else {
      final p = t.split('.');
      if (p.length != 2) return null;
      entera = p[0];
      decimal = p[1];
    }
  } else {
    entera = t;
    decimal = '';
  }
  if (entera.isEmpty && decimal.isEmpty) return null;
  if (entera.isEmpty) entera = '0';

  final base = double.tryParse(decimal.isEmpty ? entera : '$entera.$decimal');
  if (base == null || !base.isFinite) return null;
  final r = base * multiplicador;
  if (r > kCifraMaximo) return null;
  // Quita el ruido de coma flotante (1,1 × 1e6 = 1100000.0000000002).
  return double.parse(r.toStringAsFixed(6));
}

/// Depura el texto de la entrada: solo dígitos y una coma, sin ceros a la
/// izquierda, con [maxEnteros] dígitos enteros como mucho y [maxDecimales]
/// decimales (con 0 no admite coma). El punto se toma como coma.
String limitarEntrada(
  String raw, {
  required int maxDecimales,
  int maxEnteros = 9,
}) {
  final limpio = raw.replaceAll('.', ',').replaceAll(RegExp(r'[^\d,]'), '');
  final i = limpio.indexOf(',');
  var entera = i < 0 ? limpio : limpio.substring(0, i);
  var decimal = i < 0 ? '' : limpio.substring(i + 1).replaceAll(',', '');
  final hayComa = i >= 0 && maxDecimales > 0;

  entera = entera.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (entera.isEmpty && hayComa) entera = '0';
  if (entera.length > maxEnteros) entera = entera.substring(0, maxEnteros);
  if (decimal.length > maxDecimales) {
    decimal = decimal.substring(0, maxDecimales);
  }
  return hayComa ? '$entera,$decimal' : entera;
}

/// Presenta el texto ya depurado con punto de miles (sin agrupar si [anio]),
/// conservando la coma y los ceros finales que se están tecleando.
String formatearEntrada(String raw, {bool anio = false}) {
  final i = raw.indexOf(',');
  final entera = i < 0 ? raw : raw.substring(0, i);
  final cola = i < 0 ? '' : raw.substring(i);
  return '${anio ? entera : _agrupar(entera)}$cola';
}
