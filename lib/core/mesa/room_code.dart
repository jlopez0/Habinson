import 'dart:math';

/// Letras del codigo de mesa: 23, sin I, O ni Q (se confunden con 1 y 0).
const String kRoomCodeAlphabet = 'ABCDEFGHJKLMNPRSTUVWXYZ';

/// Combinaciones de 3 letras que nunca se generan (malsonantes o siglas
/// ofensivas en espanol e ingles). Solo con letras del alfabeto.
const Set<String> kRoomCodeBlocklist = {
  'CUL', 'PUT', 'PTA', 'MRD', 'CAC', 'CAG', 'KKK', 'SEX', 'ASS', 'FUK',
  'FCK', 'WTF', 'NZS', 'TET', 'PEN', 'GAY', 'SUC', 'MAM', 'CHT', 'PDT',
};

/// Codigo de mesa `KTR-37` (D31): 3 letras + ultimo octeto de la IP del
/// anfitrion. Dart puro.
///
/// No es la clave: las 3 letras solo entran como sal del HKDF (§3.8) y el
/// octeto sirve para completar la IP en la subred del invitado.
class RoomCode {
  const RoomCode._(this.letters, this.lastOctet);

  /// Tres letras en mayuscula, todas del alfabeto.
  final String letters;

  /// Ultimo octeto de la IP del anfitrion, de 1 a 254.
  final int lastOctet;

  /// Genera letras al azar (sin combinaciones vetadas) con el octeto dado.
  /// [random] es inyectable para pruebas. Octetos 0 y 255 no son validos.
  factory RoomCode.generate({required int lastOctet, required Random random}) {
    if (!_octetOk(lastOctet)) {
      throw ArgumentError.value(lastOctet, 'lastOctet', 'debe estar entre 1 y 254');
    }
    while (true) {
      final letters = List.generate(
        3,
        (_) => kRoomCodeAlphabet[random.nextInt(kRoomCodeAlphabet.length)],
      ).join();
      if (!kRoomCodeBlocklist.contains(letters)) {
        return RoomCode._(letters, lastOctet);
      }
    }
  }

  /// Lee lo tecleado: minusculas, y guion, espacios o separadores opcionales.
  /// Devuelve null si no es un codigo valido.
  static RoomCode? parse(String input) {
    // Fuera espacios, guiones (incluidos los tipograficos) y guion bajo.
    final s = input.replaceAll(RegExp('[\\s\\-_‐-―−]'), '');
    final m = RegExp(r'^([A-Za-z]{3})(\d{1,3})$').firstMatch(s);
    if (m == null) return null;
    final letters = m[1]!.toUpperCase();
    for (final c in letters.split('')) {
      if (!kRoomCodeAlphabet.contains(c)) return null;
    }
    final octet = int.tryParse(m[2]!);
    if (octet == null || !_octetOk(octet)) return null;
    return RoomCode._(letters, octet);
  }

  /// Sal del HKDF: las 3 letras en mayusculas (ASCII). No incluye el octeto.
  List<int> get salt => letters.codeUnits;

  /// Forma canonica, p. ej. `KTR-37`.
  String format() => '$letters-$lastOctet';

  static bool _octetOk(int o) => o >= 1 && o <= 254;

  @override
  bool operator ==(Object other) =>
      other is RoomCode &&
      other.letters == letters &&
      other.lastOctet == lastOctet;

  @override
  int get hashCode => Object.hash(letters, lastOctet);

  @override
  String toString() => 'RoomCode(${format()})';
}
