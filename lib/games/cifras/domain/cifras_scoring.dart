import 'dart:math';

import 'package:habinson/games/cifras/cifras_data.dart';

/// Puntuacion pura del juego de cifras (docs/PLAN_MULTIDISPOSITIVO.md, 2).
///
/// Sin estado ni UI: cada funcion de puntuacion devuelve `Map<playerId, int>`
/// con los deltas de la ronda (como el Infiltrado). Lo negativo es "lo que te
/// toca" y lo traduce quien llama con `ConsequenceBanner`/`resolveLoss`.
///
/// Entradas invalidas (respuestas fuera de dominio, pocos jugadores, votos del
/// Sabio...) lanzan [ArgumentError]: son errores de quien llama (la interfaz
/// debe validar antes), nunca un resultado silencioso.

/// Clavado relativo: error de 2 % o menos del valor. Vale en escala log y en las
/// lineales que no son ano, edad ni porcentaje (metros, segundos, hijos...).
const kClavadoRelativoLog = 0.02;

/// Clavado en escala lineal de porcentajes y edades: 1 punto (o 1 ano) o menos.
const kClavadoPuntosLineal = 1.0;

/// Margen para comparar `double` sin que el redondeo rompa empates y limites.
const _eps = 1e-9;

/// Primer valor que se considera un ano de calendario (no una edad).
const _anioMinimo = 1000;

/// Tope de puntos que gana el Sabio de M3.
const kTopeFarolSabio = 3;

// ---------------------------------------------------------------------------
// Base comun: validacion, distancia y clavado
// ---------------------------------------------------------------------------

/// `true` si [item] es un ano de calendario ("¿En que ano...?"): escala lineal,
/// unidad `años` y valor de 1000 o mas.
///
/// Es la unica forma de distinguirlo de una edad o duracion (esperanza de vida
/// 83,93 `años`) con los campos del item. Un ano de calendario se clava con
/// diferencia 0 y su referencia no puede estar en el futuro.
bool cifraEsAnio(CifraItem item) =>
    item.escala == CifraEscala.lineal &&
    item.unidad == 'años' &&
    item.valor >= _anioMinimo;

/// `true` si [item] es una edad o duracion en anos (lineal, unidad `años`, valor
/// menor que 1000): no es un ano de calendario ([cifraEsAnio]).
bool cifraEsEdad(CifraItem item) =>
    item.escala == CifraEscala.lineal &&
    item.unidad == 'años' &&
    item.valor < _anioMinimo;

/// `true` si [item] es un porcentaje (lineal, unidad `%`).
bool cifraEsPorcentaje(CifraItem item) =>
    item.escala == CifraEscala.lineal && item.unidad == '%';

/// `true` si el item usa un margen absoluto (anos de calendario, edades y
/// porcentajes): en el clavado, y al generar la referencia ([generarReferencia]).
/// El resto de lineales (metros, segundos, hijos por mujer...) se miden en
/// relativo, como la escala log.
bool _usaMargenAbsoluto(CifraItem item) =>
    cifraEsAnio(item) || cifraEsEdad(item) || cifraEsPorcentaje(item);

/// Una respuesta (o referencia) valida: finita; mayor que 0 en escala log (el
/// logaritmo no existe); 0 o mas en lineal (un 0 % es una apuesta legitima).
void _validar(CifraItem item, double r, String nombre) {
  if (!r.isFinite) {
    throw ArgumentError.value(r, nombre, 'debe ser un numero finito');
  }
  if (item.escala == CifraEscala.log && r <= 0) {
    throw ArgumentError.value(r, nombre, 'debe ser mayor que 0 en escala log');
  }
  if (item.escala == CifraEscala.lineal && r < 0) {
    throw ArgumentError.value(r, nombre, 'no puede ser negativa');
  }
}

/// Distancia entre [respuesta] y el valor del item: `log` → `|ln(r / valor)|`;
/// `lineal` → `|r − valor|`. Lanza [ArgumentError] si la respuesta no es valida.
double cifraDistancia(CifraItem item, double respuesta) {
  _validar(item, respuesta, 'respuesta');
  return switch (item.escala) {
    CifraEscala.log => log(respuesta / item.valor).abs(),
    CifraEscala.lineal => (respuesta - item.valor).abs(),
  };
}

/// `true` si [respuesta] "clava" el valor:
/// - `log`: error relativo de 2 % o menos.
/// - `lineal`, ano de calendario ([cifraEsAnio]): diferencia 0.
/// - `lineal`, porcentaje (`%`) o edad ([cifraEsEdad]): 1 punto o 1 ano o menos.
/// - cualquier otro `lineal` (metros, segundos, hijos por mujer...): error
///   relativo de 2 % o menos del valor, como en `log`.
bool cifraClavado(CifraItem item, double respuesta) {
  _validar(item, respuesta, 'respuesta');
  switch (item.escala) {
    case CifraEscala.log:
      return (respuesta / item.valor - 1).abs() <= kClavadoRelativoLog + _eps;
    case CifraEscala.lineal:
      final diferencia = (respuesta - item.valor).abs();
      if (cifraEsAnio(item)) return diferencia <= _eps;
      if (_usaMargenAbsoluto(item)) return diferencia <= kClavadoPuntosLineal + _eps;
      return diferencia <= kClavadoRelativoLog * item.valor.abs() + _eps;
  }
}

void _minimoJugadores(int n, int minimo, String juego) {
  if (n < minimo) {
    throw ArgumentError('$juego necesita al menos $minimo jugadores (hay $n)');
  }
}

// ---------------------------------------------------------------------------
// M1 · A ojo
// ---------------------------------------------------------------------------

bool _mismaDistancia(double a, double b) => a == b || (a - b).abs() <= _eps;

/// Puntua M1 "A ojo": [respuestas] es `playerId → cifra` de todos los jugadores
/// (minimo 2). Reglas:
/// - El mas cercano +2, o +3 si esta clavado ([cifraClavado]). Solo el grupo
///   mas cercano cobra; otro jugador tambien clavado pero mas lejos no suma.
/// - Con 5 o mas jugadores, el segundo +1. "Segundo" es el siguiente nivel
///   distinto de distancia (empates en el primero no lo desplazan). Si ese
///   nivel es tambien el mas lejano (solo hay dos niveles) manda el −1.
/// - El mas lejano −1, con 3 o mas jugadores y solo si no empatan todos.
/// - Los empatados (misma distancia) comparten el resultado de su nivel.
/// - Si empatan todos, todos ocupan el primer nivel (+2 o +3 cada uno).
///
/// Devuelve a todos los jugadores, en el orden de [respuestas].
Map<String, int> puntuarAOjo(CifraItem item, Map<String, double> respuestas) {
  _minimoJugadores(respuestas.length, 2, 'A ojo');
  final n = respuestas.length;
  final dist = {
    for (final e in respuestas.entries) e.key: cifraDistancia(item, e.value),
  };

  final niveles = <double>[];
  for (final d in (dist.values.toList()..sort())) {
    if (niveles.isEmpty || !_mismaDistancia(niveles.last, d)) niveles.add(d);
  }
  final hayLejano = n >= 3 && niveles.length > 1;
  final haySegundo = n >= 5 && niveles.length > 2;

  final deltas = <String, int>{};
  for (final e in respuestas.entries) {
    final nivel = niveles.indexWhere((l) => _mismaDistancia(l, dist[e.key]!));
    deltas[e.key] = switch (nivel) {
      0 => cifraClavado(item, e.value) ? 3 : 2,
      1 when haySegundo => 1,
      _ when hayLejano && nivel == niveles.length - 1 => -1,
      _ => 0,
    };
  }
  return deltas;
}

// ---------------------------------------------------------------------------
// Referencias falsas (M2 y M3)
// ---------------------------------------------------------------------------

/// Redondea a [cifras] cifras significativas (para que la referencia parezca
/// una estimacion y no delate el valor con 8 digitos).
double _cifrasSignificativas(double x, int cifras) =>
    double.parse(x.toStringAsExponential(cifras - 1));

double _decimales(double x, int decimales) =>
    double.parse(x.toStringAsFixed(decimales));

/// Referencia multiplicativa: `valor × f` con f al azar en [0,4–0,8] ∪
/// [1,25–2,5] (una rama u otra a partes iguales), redondeada a 2 cifras
/// significativas y luego a los `decimales` del item. Si el redondeo la dejara en
/// 0 o igual al valor (item de valor muy pequeno), se usa `valor + 1 unidad de
/// decimales`. Consume del generador: `nextBool` y `nextDouble`.
double _referenciaMultiplicativa(CifraItem item, Random rng) {
  final paso = pow(10, -item.decimales).toDouble();
  final baja = rng.nextBool();
  final f = baja ? 0.4 + rng.nextDouble() * 0.4 : 1.25 + rng.nextDouble() * 1.25;
  final ref = _decimales(_cifrasSignificativas(item.valor * f, 2), item.decimales);
  if (ref <= 0 || ref == item.valor) return _decimales(item.valor + paso, item.decimales);
  return ref;
}

/// Genera la cifra de referencia de M2 "Más o menos" (y la cifra falsa creible
/// de M3, ver [generarCifraFalsa]). Nunca es igual al valor ni invalida.
///
/// - `log` y cualquier `lineal` que no sea ano, edad ni porcentaje (metros,
///   segundos, hijos por mujer...): `valor × f` con f al azar en [0,4–0,8] ∪
///   [1,25–2,5], redondeado a 2 cifras significativas y luego a los `decimales`
///   del item. Si el redondeo la dejara en 0 o igual al valor (item de valor muy
///   pequeno), se usa `valor + 1 unidad de decimales`. Un margen absoluto de 3 a
///   30 haria trivial 2,72 m o 9,58 s.
/// - `lineal` con margen absoluto (ano de calendario, edad o porcentaje):
///   `valor ± k`, k entero de 5 a 25 si la unidad es `%` (puntos) y de 3 a 30 en
///   anos y edades. Si el lado elegido sale de rango (porcentaje fuera de 0..100,
///   valor ≤ 0, ano mayor que [anioMaximo]) se usa el otro.
///
/// [anioMaximo] (por defecto, el ano actual) evita referencias en el futuro
/// para los anos de calendario ([cifraEsAnio]).
///
/// Es reproducible: con el mismo `Random` sembrado y el mismo item devuelve lo
/// mismo. Consume del generador: en la rama multiplicativa, `nextBool` (lado) y
/// `nextDouble` (factor); en la absoluta, `nextInt` (k) y `nextBool` (lado).
double generarReferencia(CifraItem item, Random rng, {int? anioMaximo}) {
  if (item.escala == CifraEscala.log || !_usaMargenAbsoluto(item)) {
    return _referenciaMultiplicativa(item, rng);
  }
  final puntos = cifraEsPorcentaje(item);
  final k = puntos ? 5 + rng.nextInt(21) : 3 + rng.nextInt(28);
  final tope = anioMaximo ?? DateTime.now().year;
  final esAnio = cifraEsAnio(item);
  bool valido(double x) =>
      puntos ? x >= 0 && x <= 100 : x > 0 && (!esAnio || x <= tope);
  var suma = rng.nextBool();
  if (!valido(item.valor + (suma ? k : -k))) suma = !suma;
  return _decimales(item.valor + (suma ? k : -k), item.decimales);
}

/// Cifra falsa creible para el "Farol" de M3: valor × f como en M2 (log y lineal
/// relativo), o valor ± k en anos, edades y porcentajes. Mismo generador que
/// [generarReferencia].
double generarCifraFalsa(CifraItem item, Random rng, {int? anioMaximo}) =>
    generarReferencia(item, rng, anioMaximo: anioMaximo);

// ---------------------------------------------------------------------------
// M2 · Más o menos
// ---------------------------------------------------------------------------

/// Voto de M2: el valor real es mas o menos que la referencia.
enum MasMenos { mas, menos }

/// Puntua M2 "Más o menos": acierto +1, fallo −1. [votos] es `playerId → voto`
/// (minimo 2 jugadores). "Mas" acierta si `valor > referencia`; "Menos" si
/// `valor < referencia`. Una referencia igual al valor no tiene respuesta
/// correcta y lanza [ArgumentError] (con [generarReferencia] no ocurre).
Map<String, int> puntuarMasMenos(
  CifraItem item,
  double referencia,
  Map<String, MasMenos> votos,
) {
  _minimoJugadores(votos.length, 2, 'Más o menos');
  _validar(item, referencia, 'referencia');
  if (referencia == item.valor) {
    throw ArgumentError.value(referencia, 'referencia', 'no puede ser igual al valor');
  }
  final correcto = item.valor > referencia ? MasMenos.mas : MasMenos.menos;
  return {
    for (final e in votos.entries) e.key: e.value == correcto ? 1 : -1,
  };
}

// ---------------------------------------------------------------------------
// M3 · El farol
// ---------------------------------------------------------------------------

/// Voto de M3: la cifra que ensena el Sabio es verdadera o un farol.
enum VotoFarol { verdad, farol }

/// Puntua M3 "El farol". [sabioId] es el Sabio de la ronda (rota fuera de aqui)
/// y [esFarol] lo que eligio; [votos] son solo los de los demas (minimo 2, o
/// sea 3 jugadores con el Sabio; el Sabio no vota).
/// - Votante: acierta +1, falla −1.
/// - Sabio: +1 por cada votante engañado (que falla), como mucho
///   [kTopeFarolSabio]; si no engaña a nadie, −1.
///
/// El Sabio va primero en el resultado, luego los votantes en su orden.
Map<String, int> puntuarFarol({
  required String sabioId,
  required bool esFarol,
  required Map<String, VotoFarol> votos,
}) {
  if (votos.containsKey(sabioId)) {
    throw ArgumentError.value(sabioId, 'votos', 'el Sabio no vota');
  }
  _minimoJugadores(votos.length + 1, 3, 'El farol');
  final correcto = esFarol ? VotoFarol.farol : VotoFarol.verdad;
  final deltas = <String, int>{sabioId: 0};
  var enganados = 0;
  for (final e in votos.entries) {
    final acierta = e.value == correcto;
    if (!acierta) enganados++;
    deltas[e.key] = acierta ? 1 : -1;
  }
  deltas[sabioId] = enganados == 0 ? -1 : min(enganados, kTopeFarolSabio);
  return deltas;
}
