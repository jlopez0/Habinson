import 'dart:math';

import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';

// Reglas de mesa del juego de cifras para M1 A ojo, M2 Más o menos y M3 El
// farol (docs/PLAN_MULTIDISPOSITIVO.md, 2, 3.3 y A2.3).
//
// Dart puro (`cifras_data.dart` ya no arrastra Flutter: su provider de assets
// vive en `cifras_deck_provider.dart`). Sirve igual a un móvil ([LocalTransport],
// pasando el móvil) y, más adelante, al anfitrión de una mesa en red.
//
// Flujo de una ronda:
// - M1 y M2: `respuestas` (todos contestan en secreto) → `revelado` →
//   siguiente ronda o `fin`.
// - M3: `eleccion` (el Sabio ve el valor y elige Verdad o Farol) →
//   `respuestas` (los demás votan) → `revelado` → siguiente o `fin`.
// - Pasar de `respuestas` a `revelado` y de `revelado` a lo siguiente son
//   acciones ([CifrasRevelar], [CifrasContinuar]) de cualquier asiento activo.
//
// Todo el azar sale del `Random` de [CifrasTable.start]: la baraja, las
// referencias de M2, las cifras falsas de M3 y el primer Sabio. Se consume en
// ese orden, así que una semilla da siempre la misma partida.

/// Rondas por partida (regla del 2026-11-26).
const kCifrasRondas = 8;

/// Mecánicas del juego de cifras que implementa [CifrasTable].
enum CifrasMecanica {
  aOjo(2, apuesta: false),
  masMenos(2, apuesta: false),
  farol(3, apuesta: false);

  const CifrasMecanica(this.minJugadores, {required this.apuesta});

  /// Jugadores mínimos (activos) para jugarla.
  final int minJugadores;

  /// Las mecánicas de apuesta (M4 y M5) no se ofrecen en Retos (P4, D21).
  final bool apuesta;

  /// `true` si [jugadores] bastan para jugarla.
  bool admite(int jugadores) => jugadores >= minJugadores;

  /// Mecánicas que se ofrecen en [modo]: en Retos nunca las de apuesta.
  static List<CifrasMecanica> disponiblesEn(ConsequenceMode modo) => [
    for (final m in values)
      if (modo != ConsequenceMode.retos || !m.apuesta) m,
  ];
}

/// Fase de la ronda en curso.
enum CifrasFase { eleccion, respuestas, revelado, fin }

/// Por qué terminó la partida.
enum CifrasFin { completada, pocosJugadores }

/// Ajustes de una partida. Se pasan a [CifrasTable.start] con [toTableConfig].
class CifrasConfig {
  CifrasConfig({
    required this.mecanica,
    required this.items,
    this.rondas = kCifrasRondas,
    this.modo = ConsequenceMode.puntos,
    this.anioMaximo,
  });

  final CifrasMecanica mecanica;

  /// Mazo del que salen las cartas (sin repetir dentro de la partida).
  final List<CifraItem> items;

  /// Rondas deseadas; son menos si el mazo es más corto.
  final int rondas;
  final ConsequenceMode modo;

  /// Tope de los años que genera la referencia (por defecto, el año actual).
  final int? anioMaximo;

  TableConfig toTableConfig() => TableConfig(
    options: {
      'mecanica': mecanica.name,
      'items': items,
      'rondas': rondas,
      'modo': modo.name,
      'anioMaximo': anioMaximo,
    },
  );

  /// Lee y valida [c]. Lanza [ArgumentError] si falta algo, no es del tipo
  /// esperado o la mecánica no se ofrece en el modo.
  factory CifrasConfig.fromTableConfig(TableConfig c) {
    final o = c.options;
    final mecanica = _porNombre(CifrasMecanica.values, o['mecanica'], 'mecanica');
    final modo = o['modo'] == null
        ? ConsequenceMode.puntos
        : _porNombre(ConsequenceMode.values, o['modo'], 'modo');
    final items = o['items'];
    if (items is! List<CifraItem>) {
      throw ArgumentError.value(items, 'items', 'debe ser una lista de CifraItem');
    }
    final rondas = o['rondas'] ?? kCifrasRondas;
    if (rondas is! int || rondas < 1) {
      throw ArgumentError.value(rondas, 'rondas', 'debe ser un entero de 1 o más');
    }
    final anio = o['anioMaximo'];
    if (anio != null && anio is! int) {
      throw ArgumentError.value(anio, 'anioMaximo', 'debe ser un entero');
    }
    if (!CifrasMecanica.disponiblesEn(modo).contains(mecanica)) {
      throw ArgumentError('${mecanica.name} no se ofrece en ${modo.name}');
    }
    return CifrasConfig(
      mecanica: mecanica,
      items: items,
      rondas: rondas,
      modo: modo,
      anioMaximo: anio as int?,
    );
  }
}

T _porNombre<T extends Enum>(List<T> valores, Object? nombre, String campo) {
  for (final v in valores) {
    if (v.name == nombre) return v;
  }
  throw ArgumentError.value(nombre, campo, 'valor desconocido');
}

// ---------------------------------------------------------------------------
// Acciones
// ---------------------------------------------------------------------------

/// Intención de un asiento.
sealed class CifrasAccion {
  const CifrasAccion();
}

/// M1: da su cifra (en la unidad del dato, ya con la escala aplicada).
class CifrasResponder extends CifrasAccion {
  const CifrasResponder(this.valor);
  final double valor;
}

/// M2: el valor real es más o menos que la referencia.
class CifrasVotarMasMenos extends CifrasAccion {
  const CifrasVotarMasMenos(this.voto);
  final MasMenos voto;
}

/// M3: el Sabio elige si enseña un farol o la verdad.
class CifrasElegirFarol extends CifrasAccion {
  const CifrasElegirFarol(this.esFarol);
  final bool esFarol;
}

/// M3: un votante dice si cree que la cifra mostrada es verdad o farol.
class CifrasVotarFarol extends CifrasAccion {
  const CifrasVotarFarol(this.voto);
  final VotoFarol voto;
}

/// Pasa de `respuestas` a `revelado` (cuando todos han respondido).
class CifrasRevelar extends CifrasAccion {
  const CifrasRevelar();
}

/// Pasa de `revelado` a la siguiente ronda, o al final.
class CifrasContinuar extends CifrasAccion {
  const CifrasContinuar();
}

// ---------------------------------------------------------------------------
// Estado
// ---------------------------------------------------------------------------

const _keep = Object();

/// Estado completo de la partida (solo lo ve el anfitrión; cada asiento recibe
/// su [CifrasView]). Inmutable: cada transición devuelve uno nuevo.
class CifrasState {
  const CifrasState({
    required this.mecanica,
    required this.rondasTotal,
    required this.items,
    required this.referencias,
    required this.falsas,
    required this.seatIds,
    required this.gone,
    required this.rondaIdx,
    required this.fase,
    required this.fin,
    required this.sabio,
    required this.esFarol,
    required this.respuestas,
    required this.votosMasMenos,
    required this.votosFarol,
    required this.deltas,
    required this.totales,
  });

  final CifrasMecanica mecanica;
  final int rondasTotal;

  /// Las cartas de la partida, una por ronda, sin repetir.
  final List<CifraItem> items;

  /// Referencia de M2 por ronda (`null` en las otras mecánicas).
  final List<double?> referencias;

  /// Cifra falsa de M3 por ronda (`null` en las otras mecánicas).
  final List<double?> falsas;

  /// Todos los asientos, en el orden de la mesa.
  final List<SeatId> seatIds;

  /// Asientos que se han ido ("Seguir sin X").
  final Set<SeatId> gone;

  /// Ronda en curso, desde 0.
  final int rondaIdx;
  final CifrasFase fase;
  final CifrasFin? fin;

  /// Sabio de la ronda (solo M3).
  final SeatId? sabio;

  /// Lo que eligió el Sabio; `null` hasta que elige.
  final bool? esFarol;

  /// M1: respuestas de la ronda por asiento.
  final Map<SeatId, double> respuestas;
  final Map<SeatId, MasMenos> votosMasMenos;
  final Map<SeatId, VotoFarol> votosFarol;

  /// Deltas de la ronda revelada (vacío fuera de `revelado`).
  final Map<SeatId, int> deltas;

  /// Acumulado de la partida por asiento (los que se van conservan el suyo).
  final Map<SeatId, int> totales;

  CifraItem get item => items[rondaIdx];
  int get rondaNumero => rondaIdx + 1;
  List<SeatId> get activos => [
    for (final id in seatIds)
      if (!gone.contains(id)) id,
  ];

  /// Asientos que aún tienen que actuar para poder revelar.
  List<SeatId> get pendientes {
    switch (fase) {
      case CifrasFase.revelado || CifrasFase.fin:
        return const [];
      case CifrasFase.eleccion:
        return [if (sabio != null && !gone.contains(sabio)) sabio!];
      case CifrasFase.respuestas:
        return [
          for (final id in activos)
            if (!_haActuado(id) && !(mecanica == CifrasMecanica.farol && id == sabio)) id,
        ];
    }
  }

  bool _haActuado(SeatId id) => switch (mecanica) {
    CifrasMecanica.aOjo => respuestas.containsKey(id),
    CifrasMecanica.masMenos => votosMasMenos.containsKey(id),
    CifrasMecanica.farol => votosFarol.containsKey(id),
  };

  CifrasState copyWith({
    Set<SeatId>? gone,
    int? rondaIdx,
    CifrasFase? fase,
    Object? fin = _keep,
    Object? sabio = _keep,
    Object? esFarol = _keep,
    Map<SeatId, double>? respuestas,
    Map<SeatId, MasMenos>? votosMasMenos,
    Map<SeatId, VotoFarol>? votosFarol,
    Map<SeatId, int>? deltas,
    Map<SeatId, int>? totales,
  }) => CifrasState(
    mecanica: mecanica,
    rondasTotal: rondasTotal,
    items: items,
    referencias: referencias,
    falsas: falsas,
    seatIds: seatIds,
    gone: gone ?? this.gone,
    rondaIdx: rondaIdx ?? this.rondaIdx,
    fase: fase ?? this.fase,
    fin: identical(fin, _keep) ? this.fin : fin as CifrasFin?,
    sabio: identical(sabio, _keep) ? this.sabio : sabio as SeatId?,
    esFarol: identical(esFarol, _keep) ? this.esFarol : esFarol as bool?,
    respuestas: respuestas ?? this.respuestas,
    votosMasMenos: votosMasMenos ?? this.votosMasMenos,
    votosFarol: votosFarol ?? this.votosFarol,
    deltas: deltas ?? this.deltas,
    totales: totales ?? this.totales,
  );

  Map<String, Object?> toJson() => {
    'mecanica': mecanica.name,
    'rondasTotal': rondasTotal,
    'items': [for (final i in items) _itemToJson(i)],
    'referencias': referencias,
    'falsas': falsas,
    'seatIds': seatIds,
    'gone': gone.toList(),
    'rondaIdx': rondaIdx,
    'fase': fase.name,
    'fin': fin?.name,
    'sabio': sabio,
    'esFarol': esFarol,
    'respuestas': respuestas,
    'votosMasMenos': {for (final e in votosMasMenos.entries) e.key: e.value.name},
    'votosFarol': {for (final e in votosFarol.entries) e.key: e.value.name},
    'deltas': deltas,
    'totales': totales,
  };

  factory CifrasState.fromJson(Object? json) {
    final j = json as Map<String, dynamic>;
    return CifrasState(
      mecanica: _enumJson(CifrasMecanica.values, j['mecanica']),
      rondasTotal: j['rondasTotal'] as int,
      items: [for (final i in j['items'] as List) _itemFromJson(i as Map<String, dynamic>)],
      referencias: _listaDoubleNull(j['referencias']),
      falsas: _listaDoubleNull(j['falsas']),
      seatIds: [for (final id in j['seatIds'] as List) id as String],
      gone: {for (final id in j['gone'] as List) id as String},
      rondaIdx: j['rondaIdx'] as int,
      fase: _enumJson(CifrasFase.values, j['fase']),
      fin: j['fin'] == null ? null : _enumJson(CifrasFin.values, j['fin']),
      sabio: j['sabio'] as String?,
      esFarol: j['esFarol'] as bool?,
      respuestas: _mapaDouble(j['respuestas']),
      votosMasMenos: _mapaEnum(MasMenos.values, j['votosMasMenos']),
      votosFarol: _mapaEnum(VotoFarol.values, j['votosFarol']),
      deltas: _mapaInt(j['deltas']),
      totales: _mapaInt(j['totales']),
    );
  }
}

// ---------------------------------------------------------------------------
// Vista de un asiento
// ---------------------------------------------------------------------------

/// Lo que se enseña de una carta: nunca el valor.
class CifraCartaView {
  const CifraCartaView({
    required this.id,
    required this.categoria,
    required this.pregunta,
    required this.unidad,
    required this.escala,
    required this.decimales,
    required this.fechaDato,
    required this.estable,
    required this.fuente,
  });

  factory CifraCartaView.deItem(CifraItem i) => CifraCartaView(
    id: i.id,
    categoria: i.categoria,
    pregunta: i.pregunta,
    unidad: i.unidad,
    escala: i.escala,
    decimales: i.decimales,
    fechaDato: i.fechaDato,
    estable: i.estable,
    fuente: i.fuente,
  );

  factory CifraCartaView.fromJson(Map<String, dynamic> j) => CifraCartaView(
    id: j['id'] as String,
    categoria: j['categoria'] as String,
    pregunta: j['pregunta'] as String,
    unidad: j['unidad'] as String,
    escala: _enumJson(CifraEscala.values, j['escala']),
    decimales: j['decimales'] as int,
    fechaDato: j['fechaDato'] as String,
    estable: j['estable'] as bool? ?? false,
    fuente: j['fuente'] as String,
  );

  final String id;
  final String categoria;
  final String pregunta;
  final String unidad;
  final CifraEscala escala;
  final int decimales;
  final String fechaDato;

  /// Dato atemporal: se enseña "Dato estable" en lugar de la fecha.
  final bool estable;
  final String fuente;

  Map<String, Object?> toJson() => {
    'id': id,
    'categoria': categoria,
    'pregunta': pregunta,
    'unidad': unidad,
    'escala': escala.name,
    'decimales': decimales,
    'fechaDato': fechaDato,
    'estable': estable,
    'fuente': fuente,
  };
}

/// Un jugador en la tabla de la vista.
class CifrasJugadorView {
  const CifrasJugadorView({required this.id, required this.activo, required this.total});

  factory CifrasJugadorView.fromJson(Map<String, dynamic> j) => CifrasJugadorView(
    id: j['id'] as String,
    activo: j['activo'] as bool,
    total: j['total'] as int,
  );

  final SeatId id;

  /// `false` si se ha ido ("Seguir sin X").
  final bool activo;
  final int total;

  Map<String, Object?> toJson() => {'id': id, 'activo': activo, 'total': total};
}

/// Lo que se ve al revelar la ronda: público para todos los asientos.
class CifrasRevelacionView {
  const CifrasRevelacionView({
    required this.valorReal,
    required this.respuestas,
    required this.votosMasMenos,
    required this.votosFarol,
    required this.esFarol,
    required this.deltas,
  });

  factory CifrasRevelacionView.fromJson(Map<String, dynamic> j) => CifrasRevelacionView(
    valorReal: (j['valorReal'] as num).toDouble(),
    respuestas: _mapaDouble(j['respuestas']),
    votosMasMenos: _mapaEnum(MasMenos.values, j['votosMasMenos']),
    votosFarol: _mapaEnum(VotoFarol.values, j['votosFarol']),
    esFarol: j['esFarol'] as bool?,
    deltas: _mapaInt(j['deltas']),
  );

  final double valorReal;

  /// M1.
  final Map<SeatId, double> respuestas;

  /// M2.
  final Map<SeatId, MasMenos> votosMasMenos;

  /// M3.
  final Map<SeatId, VotoFarol> votosFarol;

  /// M3: lo que eligió el Sabio.
  final bool? esFarol;
  final Map<SeatId, int> deltas;

  Map<String, Object?> toJson() => {
    'valorReal': valorReal,
    'respuestas': respuestas,
    'votosMasMenos': {for (final e in votosMasMenos.entries) e.key: e.value.name},
    'votosFarol': {for (final e in votosFarol.entries) e.key: e.value.name},
    'esFarol': esFarol,
    'deltas': deltas,
  };
}

/// Proyección del estado para un asiento: parte pública más la privada de ese
/// asiento. Nunca contiene lo secreto de otros.
class CifrasView {
  const CifrasView({
    required this.mecanica,
    required this.yo,
    required this.ronda,
    required this.rondasTotal,
    required this.fase,
    required this.fin,
    required this.carta,
    required this.jugadores,
    required this.pendientes,
    required this.puedeRevelar,
    required this.puedeContinuar,
    required this.referencia,
    required this.sabio,
    required this.esSabio,
    required this.cifraMostrada,
    required this.valorSabio,
    required this.falsaSabio,
    required this.esFarol,
    required this.miRespuesta,
    required this.miVotoMasMenos,
    required this.miVotoFarol,
    required this.revelacion,
  });

  factory CifrasView.fromJson(Map<String, dynamic> j) => CifrasView(
    mecanica: _enumJson(CifrasMecanica.values, j['mecanica']),
    yo: j['yo'] as String,
    ronda: j['ronda'] as int,
    rondasTotal: j['rondasTotal'] as int,
    fase: _enumJson(CifrasFase.values, j['fase']),
    fin: j['fin'] == null ? null : _enumJson(CifrasFin.values, j['fin']),
    carta: CifraCartaView.fromJson(j['carta'] as Map<String, dynamic>),
    jugadores: [
      for (final x in j['jugadores'] as List)
        CifrasJugadorView.fromJson(x as Map<String, dynamic>),
    ],
    pendientes: [for (final x in j['pendientes'] as List) x as String],
    puedeRevelar: j['puedeRevelar'] as bool,
    puedeContinuar: j['puedeContinuar'] as bool,
    referencia: (j['referencia'] as num?)?.toDouble(),
    sabio: j['sabio'] as String?,
    esSabio: j['esSabio'] as bool,
    cifraMostrada: (j['cifraMostrada'] as num?)?.toDouble(),
    valorSabio: (j['valorSabio'] as num?)?.toDouble(),
    falsaSabio: (j['falsaSabio'] as num?)?.toDouble(),
    esFarol: j['esFarol'] as bool?,
    miRespuesta: (j['miRespuesta'] as num?)?.toDouble(),
    miVotoMasMenos: j['miVotoMasMenos'] == null
        ? null
        : _enumJson(MasMenos.values, j['miVotoMasMenos']),
    miVotoFarol: j['miVotoFarol'] == null
        ? null
        : _enumJson(VotoFarol.values, j['miVotoFarol']),
    revelacion: j['revelacion'] == null
        ? null
        : CifrasRevelacionView.fromJson(j['revelacion'] as Map<String, dynamic>),
  );

  final CifrasMecanica mecanica;

  /// Asiento al que pertenece esta vista.
  final SeatId yo;

  /// Ronda en curso, desde 1.
  final int ronda;
  final int rondasTotal;
  final CifrasFase fase;
  final CifrasFin? fin;
  final CifraCartaView carta;

  /// En el orden de la mesa, con el acumulado de cada uno.
  final List<CifrasJugadorView> jugadores;

  /// Quién falta por actuar (el primero es el "asiento activo" al pasar el móvil).
  final List<SeatId> pendientes;
  final bool puedeRevelar;
  final bool puedeContinuar;

  /// M2: la referencia (pública).
  final double? referencia;

  /// M3: el Sabio de la ronda (público) y si este asiento lo es.
  final SeatId? sabio;
  final bool esSabio;

  /// M3: la cifra que enseña el Sabio, visible para todos tras elegir.
  final double? cifraMostrada;

  /// M3, solo para el Sabio: el valor real y, al elegir, la cifra falsa propuesta.
  final double? valorSabio;
  final double? falsaSabio;

  /// M3, solo para el Sabio: lo que ha elegido.
  final bool? esFarol;

  /// Lo propio de este asiento.
  final double? miRespuesta;
  final MasMenos? miVotoMasMenos;
  final VotoFarol? miVotoFarol;

  /// Solo en `revelado`.
  final CifrasRevelacionView? revelacion;

  Map<String, Object?> toJson() => {
    'mecanica': mecanica.name,
    'yo': yo,
    'ronda': ronda,
    'rondasTotal': rondasTotal,
    'fase': fase.name,
    'fin': fin?.name,
    'carta': carta.toJson(),
    'jugadores': [for (final x in jugadores) x.toJson()],
    'pendientes': pendientes,
    'puedeRevelar': puedeRevelar,
    'puedeContinuar': puedeContinuar,
    'referencia': referencia,
    'sabio': sabio,
    'esSabio': esSabio,
    'cifraMostrada': cifraMostrada,
    'valorSabio': valorSabio,
    'falsaSabio': falsaSabio,
    'esFarol': esFarol,
    'miRespuesta': miRespuesta,
    'miVotoMasMenos': miVotoMasMenos?.name,
    'miVotoFarol': miVotoFarol?.name,
    'revelacion': revelacion?.toJson(),
  };
}

// ---------------------------------------------------------------------------
// Reglas
// ---------------------------------------------------------------------------

class CifrasTable extends TableGame<CifrasState, CifrasAccion, CifrasView> {
  @override
  String get gameId => 'cifras';

  @override
  int get version => 1;

  /// Arranca una partida. Lanza [ArgumentError] si la config no es válida, el
  /// mazo está vacío o los asientos conectados no llegan al mínimo.
  @override
  CifrasState start(TableConfig c, List<Seat> seats, Random rng) {
    final cfg = CifrasConfig.fromTableConfig(c);
    final seatIds = [for (final s in seats) s.id];
    if (seatIds.toSet().length != seatIds.length) {
      throw ArgumentError('Hay asientos con el mismo id');
    }
    final activos = [
      for (final s in seats)
        if (s.connected) s.id,
    ];
    if (!cfg.mecanica.admite(activos.length)) {
      throw ArgumentError(
        '${cfg.mecanica.name} necesita al menos ${cfg.mecanica.minJugadores} '
        'jugadores (hay ${activos.length})',
      );
    }

    final porId = <String, CifraItem>{};
    for (final i in cfg.items) {
      porId.putIfAbsent(i.id, () => i);
    }
    if (porId.isEmpty) throw ArgumentError('El mazo de cifras está vacío');
    final baraja = porId.values.toList()..shuffle(rng);
    final items = baraja.take(min(cfg.rondas, baraja.length)).toList();

    final referencias = [
      for (final i in items)
        cfg.mecanica == CifrasMecanica.masMenos
            ? generarReferencia(i, rng, anioMaximo: cfg.anioMaximo)
            : null,
    ];
    final falsas = [
      for (final i in items)
        cfg.mecanica == CifrasMecanica.farol
            ? generarCifraFalsa(i, rng, anioMaximo: cfg.anioMaximo)
            : null,
    ];
    final sabio = cfg.mecanica == CifrasMecanica.farol
        ? activos[rng.nextInt(activos.length)]
        : null;

    return CifrasState(
      mecanica: cfg.mecanica,
      rondasTotal: items.length,
      items: List.unmodifiable(items),
      referencias: List.unmodifiable(referencias),
      falsas: List.unmodifiable(falsas),
      seatIds: List.unmodifiable(seatIds),
      gone: {
        for (final s in seats)
          if (!s.connected) s.id,
      },
      rondaIdx: 0,
      fase: cfg.mecanica == CifrasMecanica.farol
          ? CifrasFase.eleccion
          : CifrasFase.respuestas,
      fin: null,
      sabio: sabio,
      esFarol: null,
      respuestas: const {},
      votosMasMenos: const {},
      votosFarol: const {},
      deltas: const {},
      totales: {for (final id in seatIds) id: 0},
    );
  }

  @override
  CifrasState apply(CifrasState s, SeatId by, CifrasAccion action) {
    if (!s.seatIds.contains(by)) throw const RejectedAction('asiento_desconocido');
    if (s.gone.contains(by)) throw const RejectedAction('asiento_ausente');
    if (s.fase == CifrasFase.fin) throw const RejectedAction('partida_terminada');
    return switch (action) {
      CifrasResponder(:final valor) => _responder(s, by, valor),
      CifrasVotarMasMenos(:final voto) => _votarMasMenos(s, by, voto),
      CifrasElegirFarol(:final esFarol) => _elegirFarol(s, by, esFarol),
      CifrasVotarFarol(:final voto) => _votarFarol(s, by, voto),
      CifrasRevelar() => _revelar(s),
      CifrasContinuar() => _continuar(s),
    };
  }

  void _exige(CifrasState s, CifrasMecanica m, CifrasFase fase) {
    if (s.mecanica != m) throw const RejectedAction('accion_de_otra_mecanica');
    if (s.fase != fase) throw const RejectedAction('fase_incorrecta');
  }

  CifrasState _responder(CifrasState s, SeatId by, double valor) {
    _exige(s, CifrasMecanica.aOjo, CifrasFase.respuestas);
    if (s.respuestas.containsKey(by)) throw const RejectedAction('ya_respondido');
    try {
      cifraDistancia(s.item, valor);
    } on ArgumentError {
      throw const RejectedAction('cifra_invalida');
    }
    return s.copyWith(respuestas: {...s.respuestas, by: valor});
  }

  CifrasState _votarMasMenos(CifrasState s, SeatId by, MasMenos voto) {
    _exige(s, CifrasMecanica.masMenos, CifrasFase.respuestas);
    if (s.votosMasMenos.containsKey(by)) throw const RejectedAction('ya_votado');
    return s.copyWith(votosMasMenos: {...s.votosMasMenos, by: voto});
  }

  CifrasState _elegirFarol(CifrasState s, SeatId by, bool esFarol) {
    _exige(s, CifrasMecanica.farol, CifrasFase.eleccion);
    if (by != s.sabio) throw const RejectedAction('solo_elige_el_sabio');
    return s.copyWith(esFarol: esFarol, fase: CifrasFase.respuestas);
  }

  CifrasState _votarFarol(CifrasState s, SeatId by, VotoFarol voto) {
    _exige(s, CifrasMecanica.farol, CifrasFase.respuestas);
    if (by == s.sabio) throw const RejectedAction('el_sabio_no_vota');
    if (s.votosFarol.containsKey(by)) throw const RejectedAction('ya_votado');
    return s.copyWith(votosFarol: {...s.votosFarol, by: voto});
  }

  CifrasState _revelar(CifrasState s) {
    if (s.fase != CifrasFase.respuestas) throw const RejectedAction('fase_incorrecta');
    if (s.pendientes.isNotEmpty) throw const RejectedAction('faltan_respuestas');
    final puntos = switch (s.mecanica) {
      CifrasMecanica.aOjo => puntuarAOjo(s.item, s.respuestas),
      CifrasMecanica.masMenos => puntuarMasMenos(
        s.item,
        s.referencias[s.rondaIdx]!,
        s.votosMasMenos,
      ),
      CifrasMecanica.farol => puntuarFarol(
        sabioId: s.sabio!,
        esFarol: s.esFarol!,
        votos: s.votosFarol,
      ),
    };
    // Quien se ha ido (p. ej. el Sabio tras elegir) no cobra ni paga.
    final deltas = {
      for (final e in puntos.entries)
        if (!s.gone.contains(e.key)) e.key: e.value,
    };
    final totales = {...s.totales};
    deltas.forEach((id, d) => totales[id] = (totales[id] ?? 0) + d);
    return s.copyWith(fase: CifrasFase.revelado, deltas: deltas, totales: totales);
  }

  CifrasState _continuar(CifrasState s) {
    if (s.fase != CifrasFase.revelado) throw const RejectedAction('fase_incorrecta');
    if (s.rondaIdx + 1 >= s.rondasTotal) {
      return s.copyWith(
        fase: CifrasFase.fin,
        fin: CifrasFin.completada,
        deltas: const {},
        respuestas: const {},
        votosMasMenos: const {},
        votosFarol: const {},
      );
    }
    final farol = s.mecanica == CifrasMecanica.farol;
    return s.copyWith(
      rondaIdx: s.rondaIdx + 1,
      fase: farol ? CifrasFase.eleccion : CifrasFase.respuestas,
      sabio: farol ? _siguienteActivo(s, s.sabio) : null,
      esFarol: null,
      respuestas: const {},
      votosMasMenos: const {},
      votosFarol: const {},
      deltas: const {},
    );
  }

  /// Primer asiento activo después de [desde] en el orden de la mesa (da la
  /// vuelta). Es la rotación del Sabio: salta a quien se ha ido.
  SeatId _siguienteActivo(CifrasState s, SeatId? desde) {
    final n = s.seatIds.length;
    final inicio = desde == null ? 0 : s.seatIds.indexOf(desde) + 1;
    for (var k = 0; k < n; k++) {
      final id = s.seatIds[(inicio + k) % n];
      if (!s.gone.contains(id)) return id;
    }
    throw StateError('No queda ningún asiento activo');
  }

  /// "Seguir sin X": [seat] deja de contar. Sus respuestas de la ronda en curso
  /// se descartan y conserva su acumulado. Si quedan menos jugadores que el
  /// mínimo de la mecánica, la partida termina.
  @override
  CifrasState onSeatGone(CifrasState s, SeatId seat) {
    if (!s.seatIds.contains(seat)) {
      throw ArgumentError.value(seat, 'seat', 'Asiento desconocido');
    }
    if (s.gone.contains(seat)) return s;
    final enCurso = s.fase == CifrasFase.eleccion || s.fase == CifrasFase.respuestas;
    var n = s.copyWith(
      gone: {...s.gone, seat},
      respuestas: enCurso ? _sin(s.respuestas, seat) : null,
      votosMasMenos: enCurso ? _sin(s.votosMasMenos, seat) : null,
      votosFarol: enCurso ? _sin(s.votosFarol, seat) : null,
    );
    if (n.fase == CifrasFase.fin) return n;
    if (!n.mecanica.admite(n.activos.length)) {
      return n.copyWith(fase: CifrasFase.fin, fin: CifrasFin.pocosJugadores, deltas: const {});
    }
    if (n.fase == CifrasFase.eleccion && n.sabio == seat) {
      n = n.copyWith(sabio: _siguienteActivo(n, seat));
    }
    return n;
  }

  Map<SeatId, T> _sin<T>(Map<SeatId, T> m, SeatId seat) => {
    for (final e in m.entries)
      if (e.key != seat) e.key: e.value,
  };

  @override
  CifrasView viewFor(CifrasState s, SeatId seat) {
    if (!s.seatIds.contains(seat)) {
      throw ArgumentError.value(seat, 'seat', 'Asiento desconocido');
    }
    final activo = !s.gone.contains(seat);
    final item = s.item;
    final farol = s.mecanica == CifrasMecanica.farol;
    final esSabio = farol && activo && seat == s.sabio;
    final enCurso = s.fase == CifrasFase.eleccion || s.fase == CifrasFase.respuestas;
    final pendientes = s.pendientes;

    // M3: la cifra elegida es pública tras elegir; el valor, solo del Sabio.
    double? cifraMostrada;
    if (farol && s.esFarol != null && (s.fase == CifrasFase.respuestas || s.fase == CifrasFase.revelado)) {
      cifraMostrada = s.esFarol! ? s.falsas[s.rondaIdx] : item.valor;
    }

    return CifrasView(
      mecanica: s.mecanica,
      yo: seat,
      ronda: s.rondaNumero,
      rondasTotal: s.rondasTotal,
      fase: s.fase,
      fin: s.fin,
      carta: CifraCartaView.deItem(item),
      jugadores: [
        for (final id in s.seatIds)
          CifrasJugadorView(
            id: id,
            activo: !s.gone.contains(id),
            total: s.totales[id] ?? 0,
          ),
      ],
      pendientes: pendientes,
      puedeRevelar: activo && s.fase == CifrasFase.respuestas && pendientes.isEmpty,
      puedeContinuar: activo && s.fase == CifrasFase.revelado,
      referencia: s.mecanica == CifrasMecanica.masMenos ? s.referencias[s.rondaIdx] : null,
      sabio: s.sabio,
      esSabio: esSabio,
      cifraMostrada: cifraMostrada,
      valorSabio: esSabio && enCurso ? item.valor : null,
      falsaSabio: esSabio && s.fase == CifrasFase.eleccion ? s.falsas[s.rondaIdx] : null,
      esFarol: esSabio ? s.esFarol : null,
      miRespuesta: s.respuestas[seat],
      miVotoMasMenos: s.votosMasMenos[seat],
      miVotoFarol: s.votosFarol[seat],
      revelacion: s.fase == CifrasFase.revelado
          ? CifrasRevelacionView(
              valorReal: item.valor,
              respuestas: s.respuestas,
              votosMasMenos: s.votosMasMenos,
              votosFarol: s.votosFarol,
              esFarol: farol ? s.esFarol : null,
              deltas: s.deltas,
            )
          : null,
    );
  }

  // --- Codecs ---------------------------------------------------------------

  @override
  Object? actionToJson(CifrasAccion a) => switch (a) {
    CifrasResponder(:final valor) => {'t': 'responder', 'valor': valor},
    CifrasVotarMasMenos(:final voto) => {'t': 'votar_mas_menos', 'voto': voto.name},
    CifrasElegirFarol(:final esFarol) => {'t': 'elegir_farol', 'es_farol': esFarol},
    CifrasVotarFarol(:final voto) => {'t': 'votar_farol', 'voto': voto.name},
    CifrasRevelar() => {'t': 'revelar'},
    CifrasContinuar() => {'t': 'continuar'},
  };

  /// Lanza [RejectedAction] si [json] no es una acción conocida y bien formada.
  @override
  CifrasAccion actionFromJson(Object? json) {
    const mal = RejectedAction('accion_mal_formada');
    if (json is! Map) throw mal;
    T? enumDe<T extends Enum>(List<T> valores, Object? nombre) {
      for (final v in valores) {
        if (v.name == nombre) return v;
      }
      return null;
    }

    switch (json['t']) {
      case 'responder':
        final v = json['valor'];
        if (v is! num) throw mal;
        return CifrasResponder(v.toDouble());
      case 'votar_mas_menos':
        final v = enumDe(MasMenos.values, json['voto']);
        if (v == null) throw mal;
        return CifrasVotarMasMenos(v);
      case 'elegir_farol':
        final v = json['es_farol'];
        if (v is! bool) throw mal;
        return CifrasElegirFarol(v);
      case 'votar_farol':
        final v = enumDe(VotoFarol.values, json['voto']);
        if (v == null) throw mal;
        return CifrasVotarFarol(v);
      case 'revelar':
        return const CifrasRevelar();
      case 'continuar':
        return const CifrasContinuar();
    }
    throw mal;
  }

  @override
  Object? viewToJson(CifrasView view) => view.toJson();

  @override
  CifrasView viewFromJson(Object? json) =>
      CifrasView.fromJson(json as Map<String, dynamic>);
}

// ---------------------------------------------------------------------------
// Ayudas de JSON
// ---------------------------------------------------------------------------

T _enumJson<T extends Enum>(List<T> valores, Object? nombre) {
  for (final v in valores) {
    if (v.name == nombre) return v;
  }
  throw FormatException('Valor desconocido: $nombre');
}

List<double?> _listaDoubleNull(Object? j) => [
  for (final x in j as List) (x as num?)?.toDouble(),
];

Map<SeatId, double> _mapaDouble(Object? j) => {
  for (final e in (j as Map).entries) e.key as String: (e.value as num).toDouble(),
};

Map<SeatId, int> _mapaInt(Object? j) => {
  for (final e in (j as Map).entries) e.key as String: e.value as int,
};

Map<SeatId, T> _mapaEnum<T extends Enum>(List<T> valores, Object? j) => {
  for (final e in (j as Map).entries) e.key as String: _enumJson(valores, e.value),
};

Map<String, Object?> _itemToJson(CifraItem i) => {
  'id': i.id,
  'categoria': i.categoria,
  'pregunta': i.pregunta,
  'valor': i.valor,
  'unidad': i.unidad,
  'escala': i.escala.name,
  'decimales': i.decimales,
  'fechaDato': i.fechaDato,
  'estable': i.estable,
  'volatil': i.volatil.name,
  'fuente': i.fuente,
  'url': i.url,
  'verificado': i.verificado,
  'verificadoEl': i.verificadoEl?.toIso8601String(),
  'grupo': i.grupo,
  'nota': i.nota,
};

CifraItem _itemFromJson(Map<String, dynamic> j) => CifraItem(
  id: j['id'] as String,
  categoria: j['categoria'] as String,
  pregunta: j['pregunta'] as String,
  valor: (j['valor'] as num).toDouble(),
  unidad: j['unidad'] as String,
  escala: _enumJson(CifraEscala.values, j['escala']),
  decimales: j['decimales'] as int,
  fechaDato: j['fechaDato'] as String,
  estable: j['estable'] as bool? ?? false,
  volatil: _enumJson(CifraVolatil.values, j['volatil']),
  fuente: j['fuente'] as String,
  url: j['url'] as String,
  verificado: j['verificado'] as bool,
  verificadoEl: j['verificadoEl'] == null
      ? null
      : DateTime.parse(j['verificadoEl'] as String),
  grupo: j['grupo'] as String?,
  nota: j['nota'] as String?,
);
