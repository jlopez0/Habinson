// Filtro de nombres de la Mesa (D31, B3.2). Dart puro, sin dependencias.
//
// Veta insultos y terminos de odio en espanol (y cuatro o cinco en ingles que
// salen en cualquier fiesta). NO veta alcohol ni drogas: no son insultos y la
// politica de contenido de nombres es otra (ver docs/decisions.md D31).
//
// Como funciona: se pasa a minusculas, se quitan tildes y se deshace el
// "leet" basico (0 o, 1 i, 3 e, 4 a, 5 s, 7 t, @ a, $ s, ! i). Luego se parte
// en palabras y se compara palabra a palabra, para no vetar "computadora" por
// llevar "puta" dentro. Solo las raices largas y sin ambiguedad se buscan
// tambien dentro del nombre sin separadores ("g.i.l.i.p.o.l.l.a.s").

/// `true` si [nombre] no debe sentarse a la mesa.
bool nombreVetado(String nombre) {
  final t = _normalizar(nombre);
  if (t.isEmpty) return false;

  final palabras = t.split(' ').where((p) => p.isNotEmpty).toList();

  // Palabras sueltas, y secuencias de letras sueltas unidas ("p u t a").
  final candidatas = <String>[...palabras];
  final unida = StringBuffer();
  for (final p in [...palabras, '']) {
    if (p.length == 1) {
      unida.write(p);
    } else {
      if (unida.length > 1) candidatas.add(unida.toString());
      unida.clear();
    }
  }
  for (final p in candidatas) {
    if (_palabraVetada(p)) return true;
  }

  // Sin separadores: solo raices largas (no hay palabras normales que las
  // contengan).
  final pegado = palabras.join();
  for (final r in _raicesLargas) {
    if (pegado.contains(r)) return true;
  }
  return false;
}

bool _palabraVetada(String p) {
  // "puuuuta" -> "puta" (tres o mas iguales seguidas).
  final tres = p.replaceAllMapped(RegExp(r'(.)\1{2,}'), (m) => m[1]!);
  if (_exactas.contains(p) || _exactas.contains(tres)) return true;
  // "puuta" -> "puta", solo para palabras de la lista que no llevan doble letra.
  final dos = p.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  if (_exactasSinDobles.contains(dos)) return true;
  for (final r in _prefijos) {
    if (tres.startsWith(r)) return true;
  }
  return false;
}

String _normalizar(String s) {
  final out = StringBuffer();
  for (final c in s.toLowerCase().runes) {
    final ch = _mapa[c];
    if (ch != null) {
      out.write(ch);
    } else if (c >= 0x61 && c <= 0x7a) {
      out.writeCharCode(c);
    } else if (c >= 0x300 && c <= 0x36f) {
      // Tilde combinada: se ignora.
    } else if ((c >= 0x200b && c <= 0x200f) ||
        (c >= 0x202a && c <= 0x202e) ||
        (c >= 0x2066 && c <= 0x2069) ||
        c == 0xfeff) {
      // Ancho cero y bidi: no separan palabras ("pu<ZWSP>ta" es "puta").
    } else {
      out.write(' ');
    }
  }
  return out.toString();
}

/// Tildes y leet. Las claves son puntos de codigo.
final Map<int, String> _mapa = {
  0xe1: 'a', 0xe0: 'a', 0xe4: 'a', 0xe2: 'a', // a con tilde
  0xe9: 'e', 0xe8: 'e', 0xeb: 'e', 0xea: 'e',
  0xed: 'i', 0xec: 'i', 0xef: 'i', 0xee: 'i',
  0xf3: 'o', 0xf2: 'o', 0xf6: 'o', 0xf4: 'o',
  0xfa: 'u', 0xf9: 'u', 0xfc: 'u', 0xfb: 'u',
  0xf1: 'n', // enie
  0x30: 'o', 0x31: 'i', 0x33: 'e', 0x34: 'a', 0x35: 's', 0x37: 't',
  0x40: 'a', 0x24: 's', 0x21: 'i',
};

/// Palabras vetadas, ya sin tildes.
const Set<String> _exactas = {
  // Insultos.
  'puta', 'putas', 'puto', 'putos', 'putita', 'putitas', 'puton', 'putones',
  'putero', 'hijoputa', 'hdp', 'gilipollas', 'gilipolla', 'gilipuertas',
  'soplapollas', 'capullo', 'capulla', 'capullos', 'imbecil', 'imbeciles',
  'idiota', 'idiotas', 'estupido', 'estupida', 'subnormal', 'subnormales',
  'retrasado', 'retrasada', 'retrasados', 'mongolo', 'mongola', 'mongolico',
  'tarado', 'tarada', 'cabron', 'cabrona', 'cabrones', 'zorra', 'zorras',
  'mierda', 'mierdas', 'cretino', 'cretina', 'pendejo', 'pendeja', 'joder',
  'jodete', 'cojones', 'polla', 'pollas', 'chocho', 'hostia', 'hostias',
  'malnacido', 'malnacida',
  // Odio.
  'maricon', 'maricones', 'marica', 'maricas', 'mariconazo', 'sudaca',
  'sudacas', 'negrata', 'negratas', 'tortillera', 'bollera', 'travelo',
  'nazi', 'nazis', 'hitler', 'heil', 'violador', 'pedofilo', 'pederasta',
  // Ingles de uso comun.
  'fuck', 'fucker', 'shit', 'bitch', 'cunt', 'whore', 'slut', 'nigger',
  'nigga', 'faggot', 'retard',
};

/// Las de [_exactas] sin letras dobles (para "puuta" -> "puta").
final Set<String> _exactasSinDobles = {
  for (final w in _exactas)
    if (!RegExp(r'(.)\1').hasMatch(w)) w,
};

/// Prefijos que cubren plurales y derivados.
const List<String> _prefijos = [
  'gilipoll', 'subnormal', 'maricon', 'hijoput', 'hijodeput', 'soplapoll',
  'cabron', 'negrata', 'sudaca', 'fuck', 'putit', 'putad',
];

/// Raices lo bastante largas como para buscarlas dentro del nombre sin
/// separadores.
const List<String> _raicesLargas = [
  'gilipoll', 'subnormal', 'maricon', 'hijoput', 'soplapoll', 'negrata',
  'sudaca', 'fuck',
];
