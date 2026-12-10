import 'dart:math';

import 'cifras_data.dart';
import 'domain/cifras_scoring.dart';
import 'domain/cifras_table.dart';

/// Lógica pura (sin Flutter) del juego de cifras en un móvil que no pasa por
/// `CifrasTable`: el modo "a viva voz" de M1 y M2 (nadie teclea; se dice en voz
/// alta y, al revelar, se toca quién se acercó más o quién falló), el orden por
/// cercanía del revelado y el podio final.

// ---------------------------------------------------------------------------
// Pasar el móvil
// ---------------------------------------------------------------------------

/// Asiento que tiene que actuar ahora al pasar el móvil, o `null` si nadie
/// (todos han respondido y falta revelar, o la ronda ya está revelada). Sale de
/// datos públicos de la vista: la elección del Sabio es del Sabio y, al
/// responder, le toca al primero que falta.
String? cifrasActivoDe(CifrasView v) => switch (v.fase) {
  CifrasFase.eleccion => v.sabio,
  CifrasFase.respuestas => v.pendientes.isEmpty ? null : v.pendientes.first,
  CifrasFase.revelado || CifrasFase.fin => null,
};

// ---------------------------------------------------------------------------
// Puntuación a viva voz
// ---------------------------------------------------------------------------

/// Puntúa M1 a viva voz: la app no conoce las cifras, así que se le dice quién
/// se acercó más ([cercanos], varios si empatan), si lo clavaron, quién quedó
/// segundo ([segundos], con 5 o más jugadores) y quién se fue más lejos
/// ([lejanos], con 3 o más). Son las mismas reglas que `puntuarAOjo`:
/// cercanos +2 (+3 si [clavado]), segundos +1, lejanos −1, el resto 0.
///
/// Lanza [ArgumentError] si [cercanos] está vacío, los grupos se pisan, hay
/// ids ajenos o se piden segundos/lejanos con pocos jugadores.
Map<String, int> puntuarAOjoRapido({
  required List<String> jugadores,
  required Set<String> cercanos,
  bool clavado = false,
  Set<String> segundos = const {},
  Set<String> lejanos = const {},
}) {
  if (jugadores.length < 2) {
    throw ArgumentError('A ojo necesita al menos 2 jugadores (hay ${jugadores.length})');
  }
  if (cercanos.isEmpty) throw ArgumentError('Falta quién se acercó más');
  final todos = jugadores.toSet();
  for (final g in [cercanos, segundos, lejanos]) {
    if (!todos.containsAll(g)) throw ArgumentError('Hay ids que no juegan');
  }
  if (cercanos.intersection(segundos).isNotEmpty ||
      cercanos.intersection(lejanos).isNotEmpty ||
      segundos.intersection(lejanos).isNotEmpty) {
    throw ArgumentError('Un jugador no puede estar en dos grupos');
  }
  if (segundos.isNotEmpty && jugadores.length < 5) {
    throw ArgumentError('El segundo puesto puntúa con 5 jugadores o más');
  }
  if (lejanos.isNotEmpty && jugadores.length < 3) {
    throw ArgumentError('El más lejano puntúa con 3 jugadores o más');
  }
  return {
    for (final id in jugadores)
      id: cercanos.contains(id)
          ? (clavado ? 3 : 2)
          : segundos.contains(id)
          ? 1
          : lejanos.contains(id)
          ? -1
          : 0,
  };
}

/// Puntúa M2 a viva voz: quien falla ([fallan]) −1 y el resto +1.
Map<String, int> puntuarMasMenosRapido({
  required List<String> jugadores,
  required Set<String> fallan,
}) {
  if (jugadores.length < 2) {
    throw ArgumentError('Más o menos necesita al menos 2 jugadores (hay ${jugadores.length})');
  }
  if (!jugadores.toSet().containsAll(fallan)) {
    throw ArgumentError('Hay ids que no juegan');
  }
  return {for (final id in jugadores) id: fallan.contains(id) ? -1 : 1};
}

// ---------------------------------------------------------------------------
// Partida a viva voz
// ---------------------------------------------------------------------------

/// Fase de una ronda a viva voz.
enum CifrasRapidaFase {
  /// Se enseña la carta (y la referencia en M2); se responde en voz alta.
  pregunta,

  /// Valor revelado: se anota quién acertó.
  valor,

  /// Puntos de la ronda anotados.
  resultado,

  /// Se acabaron las cartas.
  fin,
}

/// Partida de M1 o M2 a viva voz. Inmutable: cada transición devuelve otra.
/// Con [jugadores] vacío (sin cuadra) no hay puntos ni consecuencias: solo se
/// enseñan cartas y valores.
class CifrasRapida {
  const CifrasRapida._({
    required this.mecanica,
    required this.jugadores,
    required this.items,
    required this.referencias,
    required this.rondaIdx,
    required this.fase,
    required this.deltas,
    required this.totales,
  });

  /// Baraja [items] (sin repetir ids) y deja `min(rondas, mazo)` cartas. En M2
  /// genera la referencia de cada carta con [rng].
  factory CifrasRapida.start({
    required CifrasMecanica mecanica,
    required List<String> jugadores,
    required List<CifraItem> items,
    required Random rng,
    int rondas = kCifrasRondas,
    int? anioMaximo,
  }) {
    if (mecanica == CifrasMecanica.farol) {
      throw ArgumentError('El farol no se juega a viva voz');
    }
    if (jugadores.isNotEmpty && !mecanica.admite(jugadores.length)) {
      throw ArgumentError(
        '${mecanica.name} necesita al menos ${mecanica.minJugadores} jugadores (hay ${jugadores.length})',
      );
    }
    final porId = <String, CifraItem>{};
    for (final i in items) {
      porId.putIfAbsent(i.id, () => i);
    }
    if (porId.isEmpty) throw ArgumentError('El mazo de cifras está vacío');
    if (rondas < 1) throw ArgumentError.value(rondas, 'rondas', 'debe ser 1 o más');
    final baraja = porId.values.toList()..shuffle(rng);
    final elegidas = baraja.take(min(rondas, baraja.length)).toList();
    return CifrasRapida._(
      mecanica: mecanica,
      jugadores: List.unmodifiable(jugadores),
      items: List.unmodifiable(elegidas),
      referencias: List.unmodifiable([
        for (final i in elegidas)
          mecanica == CifrasMecanica.masMenos
              ? generarReferencia(i, rng, anioMaximo: anioMaximo)
              : null,
      ]),
      rondaIdx: 0,
      fase: CifrasRapidaFase.pregunta,
      deltas: const {},
      totales: {for (final id in jugadores) id: 0},
    );
  }

  final CifrasMecanica mecanica;
  final List<String> jugadores;
  final List<CifraItem> items;
  final List<double?> referencias;
  final int rondaIdx;
  final CifrasRapidaFase fase;

  /// Puntos de la ronda en `resultado`.
  final Map<String, int> deltas;
  final Map<String, int> totales;

  bool get sinCuadra => jugadores.isEmpty;
  CifraItem get item => items[rondaIdx];
  double? get referencia => referencias[rondaIdx];
  int get rondaNumero => rondaIdx + 1;
  bool get esUltima => rondaIdx + 1 >= items.length;
  bool get terminada => fase == CifrasRapidaFase.fin;

  CifrasRapida _con({
    int? rondaIdx,
    CifrasRapidaFase? fase,
    Map<String, int>? deltas,
    Map<String, int>? totales,
  }) => CifrasRapida._(
    mecanica: mecanica,
    jugadores: jugadores,
    items: items,
    referencias: referencias,
    rondaIdx: rondaIdx ?? this.rondaIdx,
    fase: fase ?? this.fase,
    deltas: deltas ?? this.deltas,
    totales: totales ?? this.totales,
  );

  /// `pregunta` → `valor`.
  CifrasRapida revelar() {
    if (fase != CifrasRapidaFase.pregunta) throw StateError('Fase incorrecta: $fase');
    return _con(fase: CifrasRapidaFase.valor);
  }

  /// `valor` → `resultado`: suma [puntos] (los ids ajenos se ignoran) al total.
  CifrasRapida anotar(Map<String, int> puntos) {
    if (fase != CifrasRapidaFase.valor) throw StateError('Fase incorrecta: $fase');
    if (sinCuadra) throw StateError('Sin cuadra no hay puntos que anotar');
    final d = {
      for (final id in jugadores) id: puntos[id] ?? 0,
    };
    return _con(
      fase: CifrasRapidaFase.resultado,
      deltas: d,
      totales: {for (final id in jugadores) id: (totales[id] ?? 0) + d[id]!},
    );
  }

  /// Pasa a la carta siguiente, o a `fin` tras la última. Se llama desde
  /// `resultado`, o desde `valor` si no hay cuadra.
  CifrasRapida siguiente() {
    final vale = fase == CifrasRapidaFase.resultado ||
        (fase == CifrasRapidaFase.valor && sinCuadra);
    if (!vale) throw StateError('Fase incorrecta: $fase');
    if (esUltima) return _con(fase: CifrasRapidaFase.fin, deltas: const {});
    return _con(
      rondaIdx: rondaIdx + 1,
      fase: CifrasRapidaFase.pregunta,
      deltas: const {},
    );
  }
}

// ---------------------------------------------------------------------------
// Revelado y podio
// ---------------------------------------------------------------------------

/// Una respuesta de M1 con su distancia, para ordenar el revelado.
class CifrasFilaCercania {
  const CifrasFilaCercania({
    required this.id,
    required this.respuesta,
    required this.distancia,
    required this.clavado,
  });

  final String id;
  final double respuesta;
  final double distancia;

  /// `true` si la respuesta "clava" el valor (`cifraClavado`).
  final bool clavado;
}

/// Respuestas de M1 de la más cercana a la más lejana (a igual distancia,
/// en el orden de [respuestas]).
List<CifrasFilaCercania> ordenarPorCercania(
  CifraItem item,
  Map<String, double> respuestas,
) {
  final filas = [
    for (final e in respuestas.entries)
      CifrasFilaCercania(
        id: e.key,
        respuesta: e.value,
        distancia: cifraDistancia(item, e.value),
        clavado: cifraClavado(item, e.value),
      ),
  ];
  // `List.sort` no es estable: el índice original desempata.
  final orden = {for (var i = 0; i < filas.length; i++) filas[i].id: i};
  filas.sort((a, b) {
    final c = a.distancia.compareTo(b.distancia);
    return c != 0 ? c : orden[a.id]!.compareTo(orden[b.id]!);
  });
  return filas;
}

/// Un puesto del podio final.
class CifrasPuesto {
  const CifrasPuesto(this.puesto, this.id, this.total);

  /// 1 para el mejor; los empatados comparten puesto (1, 1, 3...).
  final int puesto;
  final String id;
  final int total;
}

/// Clasificación por total descendente. Empatados: mismo puesto y el orden de
/// [totales] entre ellos.
List<CifrasPuesto> cifrasPodio(Map<String, int> totales) {
  final ids = totales.keys.toList();
  final orden = {for (var i = 0; i < ids.length; i++) ids[i]: i};
  ids.sort((a, b) {
    final c = totales[b]!.compareTo(totales[a]!);
    return c != 0 ? c : orden[a]!.compareTo(orden[b]!);
  });
  final out = <CifrasPuesto>[];
  for (var i = 0; i < ids.length; i++) {
    final empata = i > 0 && totales[ids[i]] == totales[ids[i - 1]];
    out.add(CifrasPuesto(empata ? out[i - 1].puesto : i + 1, ids[i], totales[ids[i]]!));
  }
  return out;
}
