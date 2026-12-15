import 'dart:math';

import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/infiltrado/domain/infiltrado_engine.dart';

// Reglas de mesa de El Infiltrado (docs/PLAN_MULTIDISPOSITIVO.md, B8.1).
//
// Dart puro (solo `dart:math`, `table_game.dart` y el motor del Infiltrado):
// sirve a un móvil con `LocalTransport` y al anfitrión de una mesa en red. Las
// pantallas de un móvil siguen usando el motor directamente.
//
// Una partida es una ronda. Flujo:
//   revelacion  cada asiento ve su tarjeta en su móvil y pulsa "Listo".
//   debate      se habla en voz alta; cualquier asiento abre la votación.
//   votacion    voto secreto simultáneo; si hay empate, una segunda votación solo
//               entre los empatados; si vuelve a empatar, nadie es acusado.
//   ultimaOportunidad  el infiltrado pillado teclea la palabra en su móvil.
//   resultado   puntos por asiento (o aborto si la mesa se queda sin jugadores
//               o sin infiltrado).
// Pasar de `revelacion` a `debate` y cerrar cada votación es automático cuando
// responden todos los asientos activos ("Seguir sin X" también lo dispara).
//
// Secretos: la palabra solo viaja a la vista de los civiles hasta el resultado;
// el voto de cada uno solo a su vista hasta el recuento; la palabra que teclea
// el infiltrado no se guarda ni sale en ninguna vista (solo `acerto`).

/// Fase de la ronda en curso.
enum InfiltradoFase {
  revelacion,
  debate,
  votacion,
  ultimaOportunidad,
  resultado,
}

/// Por qué se cortó la partida sin resultado.
enum InfiltradoAborto { pocosJugadores, sinInfiltrado }

/// Longitud máxima de la palabra que teclea el infiltrado.
const kInfiltradoMaxPalabra = 40;

/// Ajustes de una partida. Se pasan a [InfiltradoTable.start] con
/// [toTableConfig]. La palabra la elige quien monta la mesa (el anfitrión).
class InfiltradoConfig {
  const InfiltradoConfig({
    required this.palabra,
    required this.categoria,
    this.infiltrados = 1,
    this.debateSegundos = 0,
  });

  final String palabra;
  final String categoria;
  final int infiltrados;

  /// Duración del debate para la UI (0 = sin temporizador).
  final int debateSegundos;

  TableConfig toTableConfig() => TableConfig(
    options: {
      'palabra': palabra,
      'categoria': categoria,
      'infiltrados': infiltrados,
      'debateSegundos': debateSegundos,
    },
  );

  /// Lee y valida [c]. Lanza [ArgumentError] si falta algo o no es del tipo
  /// esperado.
  factory InfiltradoConfig.fromTableConfig(TableConfig c) {
    final o = c.options;
    final palabra = o['palabra'];
    final categoria = o['categoria'];
    if (palabra is! String || palabra.trim().isEmpty) {
      throw ArgumentError.value(
        palabra,
        'palabra',
        'debe ser un texto no vacío',
      );
    }
    if (categoria is! String || categoria.trim().isEmpty) {
      throw ArgumentError.value(
        categoria,
        'categoria',
        'debe ser un texto no vacío',
      );
    }
    final infiltrados = o['infiltrados'] ?? 1;
    if (infiltrados is! int || infiltrados < 1) {
      throw ArgumentError.value(
        infiltrados,
        'infiltrados',
        'debe ser un entero de 1 o más',
      );
    }
    final debate = o['debateSegundos'] ?? 0;
    if (debate is! int || debate < 0) {
      throw ArgumentError.value(
        debate,
        'debateSegundos',
        'debe ser un entero de 0 o más',
      );
    }
    return InfiltradoConfig(
      palabra: palabra,
      categoria: categoria,
      infiltrados: infiltrados,
      debateSegundos: debate,
    );
  }
}

// ---------------------------------------------------------------------------
// Acciones
// ---------------------------------------------------------------------------

/// Intención de un asiento.
sealed class InfiltradoAccion {
  const InfiltradoAccion();
}

/// Ya ha visto su tarjeta.
class InfiltradoListo extends InfiltradoAccion {
  const InfiltradoListo();
}

/// Pasa del debate a la votación.
class InfiltradoEmpezarVotacion extends InfiltradoAccion {
  const InfiltradoEmpezarVotacion();
}

/// Vota a [objetivo] (en secreto hasta el recuento).
class InfiltradoVotar extends InfiltradoAccion {
  const InfiltradoVotar(this.objetivo);
  final SeatId objetivo;
}

/// Última oportunidad del infiltrado pillado. [palabra] `null` = no sabe.
class InfiltradoAdivinar extends InfiltradoAccion {
  const InfiltradoAdivinar(this.palabra);
  final String? palabra;
}

// ---------------------------------------------------------------------------
// Estado
// ---------------------------------------------------------------------------

const _keep = Object();

/// Estado completo de la partida (solo lo ve el anfitrión; cada asiento recibe
/// su [InfiltradoView]). Inmutable: cada transición devuelve uno nuevo.
class InfiltradoState {
  const InfiltradoState({
    required this.deal,
    required this.seatIds,
    required this.gone,
    required this.debateSegundos,
    required this.fase,
    required this.aborto,
    required this.listos,
    required this.votos,
    required this.candidatos,
    required this.recuentos,
    required this.acusado,
    required this.outcome,
  });

  /// Reparto del motor: roles, palabra y categoría. Secreto del anfitrión.
  final InfiltradoDeal deal;

  /// Todos los asientos, en el orden de la mesa.
  final List<SeatId> seatIds;

  /// Asientos que no juegan: desconectados al empezar o que se han ido.
  final Set<SeatId> gone;
  final int debateSegundos;
  final InfiltradoFase fase;
  final InfiltradoAborto? aborto;

  /// Asientos que ya han visto su tarjeta (solo en `revelacion`).
  final Set<SeatId> listos;

  /// Votos de la votación abierta (`votante -> objetivo`).
  final Map<SeatId, SeatId> votos;

  /// Candidatos del desempate; `null` en la primera votación.
  final Set<SeatId>? candidatos;

  /// Votaciones ya cerradas (públicas desde el recuento).
  final List<Map<SeatId, SeatId>> recuentos;

  /// Acusado: desde que se cierra la votación; `null` si hubo doble empate.
  final SeatId? acusado;

  /// Resultado de la ronda (`null` hasta resolverla o si se abortó).
  final InfiltradoOutcome? outcome;

  List<SeatId> get activos => [
    for (final id in seatIds)
      if (!gone.contains(id)) id,
  ];

  InfiltradoState copyWith({
    Set<SeatId>? gone,
    InfiltradoFase? fase,
    Object? aborto = _keep,
    Set<SeatId>? listos,
    Map<SeatId, SeatId>? votos,
    Object? candidatos = _keep,
    List<Map<SeatId, SeatId>>? recuentos,
    Object? acusado = _keep,
    Object? outcome = _keep,
  }) => InfiltradoState(
    deal: deal,
    seatIds: seatIds,
    gone: gone ?? this.gone,
    debateSegundos: debateSegundos,
    fase: fase ?? this.fase,
    aborto: identical(aborto, _keep)
        ? this.aborto
        : aborto as InfiltradoAborto?,
    listos: listos ?? this.listos,
    votos: votos ?? this.votos,
    candidatos: identical(candidatos, _keep)
        ? this.candidatos
        : candidatos as Set<SeatId>?,
    recuentos: recuentos ?? this.recuentos,
    acusado: identical(acusado, _keep) ? this.acusado : acusado as SeatId?,
    outcome: identical(outcome, _keep)
        ? this.outcome
        : outcome as InfiltradoOutcome?,
  );
}

// ---------------------------------------------------------------------------
// Vista de un asiento
// ---------------------------------------------------------------------------

/// Un jugador en la lista de la vista.
class InfiltradoJugadorView {
  const InfiltradoJugadorView({required this.id, required this.activo});

  factory InfiltradoJugadorView.fromJson(Map<String, dynamic> j) =>
      InfiltradoJugadorView(id: j['id'] as String, activo: j['activo'] as bool);

  final SeatId id;

  /// `false` si se ha ido ("Seguir sin X").
  final bool activo;

  Map<String, Object?> toJson() => {'id': id, 'activo': activo};
}

/// Lo que se ve al terminar la ronda: público para todos los asientos.
class InfiltradoResultadoView {
  const InfiltradoResultadoView({
    required this.impostores,
    required this.palabra,
    required this.acusado,
    required this.capturado,
    required this.acerto,
    required this.ganaInfiltrado,
    required this.deltas,
  });

  factory InfiltradoResultadoView.fromJson(Map<String, dynamic> j) =>
      InfiltradoResultadoView(
        impostores: [for (final x in j['impostores'] as List) x as String],
        palabra: j['palabra'] as String,
        acusado: j['acusado'] as String?,
        capturado: j['capturado'] as bool,
        acerto: j['acerto'] as bool,
        ganaInfiltrado: j['ganaInfiltrado'] as bool,
        deltas: _mapaInt(j['deltas']),
      );

  final List<SeatId> impostores;

  /// La palabra real (nunca la que tecleó el infiltrado).
  final String palabra;
  final SeatId? acusado;

  /// El acusado era infiltrado.
  final bool capturado;

  /// El infiltrado pillado acertó la palabra en su última oportunidad.
  final bool acerto;
  final bool ganaInfiltrado;

  /// Puntos por asiento (negativo = lo que le toca; 0 si no cambia o se fue).
  final Map<SeatId, int> deltas;

  Map<String, Object?> toJson() => {
    'impostores': impostores,
    'palabra': palabra,
    'acusado': acusado,
    'capturado': capturado,
    'acerto': acerto,
    'ganaInfiltrado': ganaInfiltrado,
    'deltas': deltas,
  };
}

/// Proyección del estado para un asiento: parte pública más la privada de ese
/// asiento. Nunca contiene lo secreto de otros.
class InfiltradoView {
  const InfiltradoView({
    required this.yo,
    required this.fase,
    required this.aborto,
    required this.categoria,
    required this.debateSegundos,
    required this.jugadores,
    required this.pendientes,
    required this.miRol,
    required this.palabra,
    required this.miVoto,
    required this.candidatos,
    required this.recuentos,
    required this.acusado,
    required this.puedeEmpezarVotacion,
    required this.resultado,
  });

  factory InfiltradoView.fromJson(Map<String, dynamic> j) => InfiltradoView(
    yo: j['yo'] as String,
    fase: _enumJson(InfiltradoFase.values, j['fase']),
    aborto: j['aborto'] == null
        ? null
        : _enumJson(InfiltradoAborto.values, j['aborto']),
    categoria: j['categoria'] as String,
    debateSegundos: j['debateSegundos'] as int,
    jugadores: [
      for (final x in j['jugadores'] as List)
        InfiltradoJugadorView.fromJson(x as Map<String, dynamic>),
    ],
    pendientes: [for (final x in j['pendientes'] as List) x as String],
    miRol: j['miRol'] == null
        ? null
        : _enumJson(InfiltradoRole.values, j['miRol']),
    palabra: j['palabra'] as String?,
    miVoto: j['miVoto'] as String?,
    candidatos: j['candidatos'] == null
        ? null
        : [for (final x in j['candidatos'] as List) x as String],
    recuentos: [
      for (final r in j['recuentos'] as List)
        {
          for (final e in (r as Map).entries)
            e.key as String: e.value as String,
        },
    ],
    acusado: j['acusado'] as String?,
    puedeEmpezarVotacion: j['puedeEmpezarVotacion'] as bool,
    resultado: j['resultado'] == null
        ? null
        : InfiltradoResultadoView.fromJson(
            j['resultado'] as Map<String, dynamic>,
          ),
  );

  /// Asiento al que pertenece esta vista.
  final SeatId yo;
  final InfiltradoFase fase;
  final InfiltradoAborto? aborto;
  final String categoria;
  final int debateSegundos;

  /// En el orden de la mesa.
  final List<InfiltradoJugadorView> jugadores;

  /// Quién falta por actuar en la fase.
  final List<SeatId> pendientes;

  /// Rol de este asiento; `null` si no entró en el reparto.
  final InfiltradoRole? miRol;

  /// La palabra: solo civiles durante la partida; todos al terminar.
  final String? palabra;

  /// Mi voto en la votación abierta.
  final SeatId? miVoto;

  /// Candidatos del desempate (`null` en la primera votación).
  final List<SeatId>? candidatos;

  /// Votaciones cerradas (`votante -> objetivo`), públicas desde el recuento.
  final List<Map<SeatId, SeatId>> recuentos;
  final SeatId? acusado;
  final bool puedeEmpezarVotacion;

  /// Solo al terminar la ronda (no si se abortó).
  final InfiltradoResultadoView? resultado;

  Map<String, Object?> toJson() => {
    'yo': yo,
    'fase': fase.name,
    'aborto': aborto?.name,
    'categoria': categoria,
    'debateSegundos': debateSegundos,
    'jugadores': [for (final x in jugadores) x.toJson()],
    'pendientes': pendientes,
    'miRol': miRol?.name,
    'palabra': palabra,
    'miVoto': miVoto,
    'candidatos': candidatos,
    'recuentos': recuentos,
    'acusado': acusado,
    'puedeEmpezarVotacion': puedeEmpezarVotacion,
    'resultado': resultado?.toJson(),
  };
}

// ---------------------------------------------------------------------------
// Reglas
// ---------------------------------------------------------------------------

class InfiltradoTable
    extends TableGame<InfiltradoState, InfiltradoAccion, InfiltradoView> {
  @override
  String get gameId => 'infiltrado';

  @override
  int get version => 1;

  /// Arranca una partida. Lanza [ArgumentError] si la config no es válida o los
  /// asientos conectados no llegan al mínimo del motor.
  @override
  InfiltradoState start(TableConfig c, List<Seat> seats, Random rng) {
    final cfg = InfiltradoConfig.fromTableConfig(c);
    final seatIds = [for (final s in seats) s.id];
    if (seatIds.toSet().length != seatIds.length) {
      throw ArgumentError('Hay asientos con el mismo id');
    }
    final activos = [
      for (final s in seats)
        if (s.connected) s.id,
    ];
    // El motor valida el mínimo de jugadores y el máximo de infiltrados.
    final deal = InfiltradoEngine.deal(
      players: activos,
      word: cfg.palabra,
      category: cfg.categoria,
      impostors: cfg.infiltrados,
      random: rng,
    );
    return InfiltradoState(
      deal: deal,
      seatIds: List.unmodifiable(seatIds),
      gone: {
        for (final s in seats)
          if (!s.connected) s.id,
      },
      debateSegundos: cfg.debateSegundos,
      fase: InfiltradoFase.revelacion,
      aborto: null,
      listos: const {},
      votos: const {},
      candidatos: null,
      recuentos: const [],
      acusado: null,
      outcome: null,
    );
  }

  @override
  InfiltradoState apply(InfiltradoState s, SeatId by, InfiltradoAccion action) {
    if (!s.seatIds.contains(by)) {
      throw const RejectedAction('asiento_desconocido');
    }
    if (s.gone.contains(by)) throw const RejectedAction('asiento_ausente');
    if (s.fase == InfiltradoFase.resultado) {
      throw const RejectedAction('partida_terminada');
    }
    return switch (action) {
      InfiltradoListo() => _listo(s, by),
      InfiltradoEmpezarVotacion() => _empezarVotacion(s),
      InfiltradoVotar(:final objetivo) => _votar(s, by, objetivo),
      InfiltradoAdivinar(:final palabra) => _adivinar(s, by, palabra),
    };
  }

  InfiltradoState _listo(InfiltradoState s, SeatId by) {
    if (s.fase != InfiltradoFase.revelacion) {
      throw const RejectedAction('fase_incorrecta');
    }
    if (s.listos.contains(by)) throw const RejectedAction('ya_listo');
    return _avanzarRevelacion(s.copyWith(listos: {...s.listos, by}));
  }

  InfiltradoState _avanzarRevelacion(InfiltradoState s) {
    if (s.fase != InfiltradoFase.revelacion) return s;
    if (!s.activos.every(s.listos.contains)) return s;
    return s.copyWith(fase: InfiltradoFase.debate, listos: const {});
  }

  InfiltradoState _empezarVotacion(InfiltradoState s) {
    if (s.fase != InfiltradoFase.debate) {
      throw const RejectedAction('fase_incorrecta');
    }
    return s.copyWith(
      fase: InfiltradoFase.votacion,
      votos: const {},
      candidatos: null,
    );
  }

  InfiltradoState _votar(InfiltradoState s, SeatId by, SeatId objetivo) {
    if (s.fase != InfiltradoFase.votacion) {
      throw const RejectedAction('fase_incorrecta');
    }
    if (s.votos.containsKey(by)) throw const RejectedAction('ya_votado');
    if (by == objetivo) throw const RejectedAction('voto_a_si_mismo');
    final valido =
        s.seatIds.contains(objetivo) &&
        !s.gone.contains(objetivo) &&
        (s.candidatos == null || s.candidatos!.contains(objetivo));
    if (!valido) throw const RejectedAction('candidato_no_valido');
    return _cerrarVotoSiCompleto(s.copyWith(votos: {...s.votos, by: objetivo}));
  }

  /// Si han votado todos los asientos activos, hace el recuento: acusado, o
  /// desempate la primera vez que hay empate, o nadie si vuelve a haberlo.
  InfiltradoState _cerrarVotoSiCompleto(InfiltradoState s) {
    if (s.fase != InfiltradoFase.votacion) return s;
    if (!s.activos.every(s.votos.containsKey)) return s;

    final tally = <SeatId, int>{};
    for (final t in s.votos.values) {
      tally[t] = (tally[t] ?? 0) + 1;
    }
    final top = tally.values.reduce(max);
    // Orden de la partida, para que sea determinista.
    final lideres = [
      for (final id in s.seatIds)
        if (tally[id] == top) id,
    ];
    final cerrada = s.copyWith(
      recuentos: [...s.recuentos, Map.unmodifiable(s.votos)],
    );

    if (lideres.length == 1) return _tras(cerrada, lideres.first);
    if (s.candidatos == null) {
      return cerrada.copyWith(votos: const {}, candidatos: lideres.toSet());
    }
    return _tras(cerrada, null);
  }

  /// Votación decidida: un infiltrado acusado tiene su última oportunidad; en
  /// cualquier otro caso la ronda se resuelve ya.
  InfiltradoState _tras(InfiltradoState s, SeatId? acusado) {
    final pillado = acusado != null && s.deal.impostors.contains(acusado);
    final n = s.copyWith(acusado: acusado, votos: const {}, candidatos: null);
    if (pillado) return n.copyWith(fase: InfiltradoFase.ultimaOportunidad);
    return _resolver(n, null);
  }

  InfiltradoState _adivinar(InfiltradoState s, SeatId by, String? palabra) {
    if (s.fase != InfiltradoFase.ultimaOportunidad) {
      throw const RejectedAction('fase_incorrecta');
    }
    if (by != s.acusado) throw const RejectedAction('solo_adivina_el_acusado');
    if (palabra != null &&
        (palabra.trim().isEmpty ||
            palabra.trim().length > kInfiltradoMaxPalabra)) {
      throw const RejectedAction('palabra_invalida');
    }
    return _resolver(s, palabra);
  }

  /// Cierra la ronda con las mismas reglas y puntos que el motor
  /// (`InfiltradoRound.resolve`), pero quien se ha ido no cobra ni paga. La
  /// palabra tecleada se descarta: solo queda si acertó.
  InfiltradoState _resolver(InfiltradoState s, String? intento) {
    final acusado = s.acusado;
    final pillado = acusado != null && s.deal.impostors.contains(acusado);
    final acerto =
        pillado &&
        intento != null &&
        InfiltradoEngine.wordMatches(intento, s.deal.word);
    final ganaInfiltrado = !pillado || acerto;

    final deltas = {for (final id in s.seatIds) id: 0};
    final quienPaga = ganaInfiltrado ? s.deal.civils : s.deal.impostors;
    final multa = ganaInfiltrado
        ? InfiltradoEngine.escapedPenalty
        : InfiltradoEngine.caughtPenalty;
    for (final id in quienPaga) {
      if (!s.gone.contains(id)) deltas[id] = -multa;
    }
    return s.copyWith(
      fase: InfiltradoFase.resultado,
      acusado: acusado,
      outcome: InfiltradoOutcome(
        accused: acusado,
        caught: pillado,
        guessedWord: acerto,
        impostorsWin: ganaInfiltrado,
        deltas: Map.unmodifiable(deltas),
      ),
    );
  }

  /// "Seguir sin X": [seat] deja de contar y no cobra ni paga. Sus votos y los
  /// dirigidos a él se descartan (quien le votó vuelve a estar pendiente). Si
  /// quedan menos de 3 jugadores o ningún infiltrado, la partida se aborta.
  @override
  InfiltradoState onSeatGone(InfiltradoState s, SeatId seat) {
    if (!s.seatIds.contains(seat)) {
      throw ArgumentError.value(seat, 'seat', 'Asiento desconocido');
    }
    if (s.gone.contains(seat)) return s;
    var n = s.copyWith(gone: {...s.gone, seat});
    if (n.fase == InfiltradoFase.resultado) return n;
    if (n.activos.length < InfiltradoEngine.minPlayers) {
      return n.copyWith(
        fase: InfiltradoFase.resultado,
        aborto: InfiltradoAborto.pocosJugadores,
        votos: const {},
        listos: const {},
        candidatos: null,
      );
    }
    if (n.deal.impostors.every(n.gone.contains)) {
      return n.copyWith(
        fase: InfiltradoFase.resultado,
        aborto: InfiltradoAborto.sinInfiltrado,
        votos: const {},
        listos: const {},
        candidatos: null,
      );
    }
    switch (n.fase) {
      case InfiltradoFase.revelacion:
        return _avanzarRevelacion(n);
      case InfiltradoFase.debate:
      case InfiltradoFase.resultado:
        return n;
      case InfiltradoFase.votacion:
        // Se va un candidato del desempate: se repite la primera votación.
        if (n.candidatos?.contains(seat) ?? false) {
          n = n.copyWith(votos: const {}, candidatos: null);
        } else {
          n = n.copyWith(
            votos: {
              for (final e in n.votos.entries)
                if (e.key != seat && e.value != seat) e.key: e.value,
            },
          );
        }
        return _cerrarVotoSiCompleto(n);
      case InfiltradoFase.ultimaOportunidad:
        // Quien se iba a jugar su última carta ya no responde: cuenta como fallo.
        return seat == n.acusado ? _resolver(n, null) : n;
    }
  }

  @override
  InfiltradoView viewFor(InfiltradoState s, SeatId seat) {
    if (!s.seatIds.contains(seat)) {
      throw ArgumentError.value(seat, 'seat', 'Asiento desconocido');
    }
    final activo = !s.gone.contains(seat);
    final dealt = s.deal.players.contains(seat);
    final rol = dealt ? s.deal.roleOf(seat) : null;
    final out = s.outcome;

    final pendientes = switch (s.fase) {
      InfiltradoFase.revelacion => [
        for (final id in s.activos)
          if (!s.listos.contains(id)) id,
      ],
      InfiltradoFase.votacion => [
        for (final id in s.activos)
          if (!s.votos.containsKey(id)) id,
      ],
      InfiltradoFase.ultimaOportunidad => [
        if (s.acusado != null && !s.gone.contains(s.acusado)) s.acusado!,
      ],
      InfiltradoFase.debate || InfiltradoFase.resultado => const <SeatId>[],
    };

    return InfiltradoView(
      yo: seat,
      fase: s.fase,
      aborto: s.aborto,
      categoria: s.deal.category,
      debateSegundos: s.debateSegundos,
      jugadores: [
        for (final id in s.seatIds)
          InfiltradoJugadorView(id: id, activo: !s.gone.contains(id)),
      ],
      pendientes: pendientes,
      miRol: rol,
      palabra: (rol == InfiltradoRole.civil || (dealt && out != null))
          ? s.deal.word
          : null,
      miVoto: s.fase == InfiltradoFase.votacion ? s.votos[seat] : null,
      candidatos: s.candidatos == null
          ? null
          : [
              for (final id in s.seatIds)
                if (s.candidatos!.contains(id)) id,
            ],
      recuentos: s.recuentos,
      acusado: s.acusado,
      puedeEmpezarVotacion: activo && s.fase == InfiltradoFase.debate,
      resultado: out == null
          ? null
          : InfiltradoResultadoView(
              impostores: [
                for (final id in s.deal.players)
                  if (s.deal.impostors.contains(id)) id,
              ],
              palabra: s.deal.word,
              acusado: out.accused,
              capturado: out.caught,
              acerto: out.guessedWord,
              ganaInfiltrado: out.impostorsWin,
              deltas: out.deltas,
            ),
    );
  }

  // --- Codecs ---------------------------------------------------------------

  @override
  Object? actionToJson(InfiltradoAccion a) => switch (a) {
    InfiltradoListo() => {'t': 'listo'},
    InfiltradoEmpezarVotacion() => {'t': 'empezar_votacion'},
    InfiltradoVotar(:final objetivo) => {'t': 'votar', 'objetivo': objetivo},
    InfiltradoAdivinar(:final palabra) => {'t': 'adivinar', 'palabra': palabra},
  };

  /// Lanza [RejectedAction] si [json] no es una acción conocida y bien formada.
  @override
  InfiltradoAccion actionFromJson(Object? json) {
    const mal = RejectedAction('accion_mal_formada');
    if (json is! Map) throw mal;
    switch (json['t']) {
      case 'listo':
        return const InfiltradoListo();
      case 'empezar_votacion':
        return const InfiltradoEmpezarVotacion();
      case 'votar':
        final o = json['objetivo'];
        if (o is! String) throw mal;
        return InfiltradoVotar(o);
      case 'adivinar':
        final p = json['palabra'];
        if (p != null && p is! String) throw mal;
        return InfiltradoAdivinar(p as String?);
    }
    throw mal;
  }

  @override
  Object? viewToJson(InfiltradoView view) => view.toJson();

  @override
  InfiltradoView viewFromJson(Object? json) =>
      InfiltradoView.fromJson(json as Map<String, dynamic>);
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

Map<SeatId, int> _mapaInt(Object? j) => {
  for (final e in (j as Map).entries) e.key as String: e.value as int,
};
