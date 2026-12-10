// B3.2: partida completa entre anfitrion e invitados en memoria (cifrado real),
// con cifras e Infiltrado. Dart puro. Solo ASCII a proposito.
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/client_core.dart';
import 'package:habinson/core/mesa/host_core.dart';
import 'package:habinson/core/mesa/host_session.dart';
import 'package:habinson/core/mesa/local_transport.dart';
import 'package:habinson/core/mesa/memory_transport.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/room_code.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';
import 'package:habinson/games/infiltrado/domain/infiltrado_engine.dart';
import 'package:habinson/games/infiltrado/mesa/infiltrado_table.dart';

// --- Ayudas ---------------------------------------------------------------------

final _code = RoomCode.parse('KTR-37')!;
const _juegos = {'cifras': 1, 'infiltrado': 1};

HostSession _session({NombreVetado? vetado}) => HostSession(
      code: _code,
      hostName: 'Host',
      hostGames: _juegos,
      random: Random(11),
      nombreVetado: vetado,
    );

/// Carta de cifras con valores distintivos: los pares son `log`, los impares
/// `lineal`.
CifraItem _item(int i) {
  final lineal = i.isOdd;
  return CifraItem(
    id: 'cf_${(i + 1).toString().padLeft(4, '0')}',
    categoria: 'Geografia',
    pregunta: 'Cuanto es el dato $i?',
    valor: lineal ? 1900.0 + i * 5 : 7000000.0 + i * 1000 + 321,
    unidad: lineal ? 'anos' : 'habitantes',
    escala: lineal ? CifraEscala.lineal : CifraEscala.log,
    decimales: 0,
    fechaDato: '2024',
    volatil: CifraVolatil.fijo,
    fuente: 'Fuente $i',
    url: 'https://example.org/$i',
    verificado: true,
    verificadoEl: DateTime(2026, 12, 2),
  );
}

List<CifraItem> _deck(int n) => [for (var i = 0; i < n; i++) _item(i)];

/// Falla si [j] no es JSON plano: solo null, bool, num, String, listas y mapas
/// con claves de texto.
void expectJsonPlano(Object? j, [String ruta = '\$']) {
  if (j == null || j is bool || j is num || j is String) return;
  if (j is List) {
    for (var i = 0; i < j.length; i++) {
      expectJsonPlano(j[i], '$ruta[$i]');
    }
    return;
  }
  if (j is Map) {
    for (final e in j.entries) {
      expect(e.key, isA<String>(), reason: 'clave no String en $ruta');
      expectJsonPlano(e.value, '$ruta.${e.key}');
    }
    return;
  }
  fail('no es JSON plano en $ruta: ${j.runtimeType}');
}

/// Anfitrion + invitados en memoria, con registro de lo que ve cada uno.
class Sala {
  Sala(this.session);

  final HostSession session;
  final clientes = <ClientCore>[];

  /// Todas las `Vista` recibidas por cada invitado (clave: asiento).
  final vistas = <String, List<Vista>>{};

  Future<ClientCore> unir(
    String nombre, {
    Map<String, int> juegos = _juegos,
    RoomCode? code,
  }) async {
    final c = await unirEnMemoria(
      session,
      nombre: nombre,
      juegos: juegos,
      code: code,
      remoteId: 'ip-$nombre',
    );
    clientes.add(c);
    c.vistas.listen((v) => vistas.putIfAbsent(c.asiento!, () => []).add(v));
    return c;
  }

  Future<void> reposo() async {
    for (var i = 0; i < 6; i++) {
      await session.settled();
      for (final c in clientes) {
        await c.settled();
      }
    }
  }

  Future<void> cerrar() async {
    for (final c in clientes) {
      await c.close();
    }
    await session.close();
  }
}

/// Todos los transportes de una partida y la ultima vista de cada asiento.
class Mesa<A, V> {
  final transportes = <String, TableTransport<A, V>>{};
  final ultima = <String, V>{};
  final todas = <String, List<V>>{};

  void anadir(TableTransport<A, V> t, String asiento) {
    transportes[asiento] = t;
    t.views.listen((v) {
      ultima[asiento] = v;
      todas.putIfAbsent(asiento, () => []).add(v);
    });
  }

  Future<void> enviar(String asiento, A accion) =>
      transportes[asiento]!.send(accion);
}

void main() {
  late HostSession session;
  late Sala sala;

  setUp(() {
    session = _session();
    sala = Sala(session);
  });

  tearDown(() async => sala.cerrar());

  group('sala', () {
    test('invitados se sientan, tienen asiento y token y ven los juegos comunes',
        () async {
      final a = await sala.unir('Ana');
      final b = await sala.unir('Beto');
      expect(a.asiento, 's1');
      expect(b.asiento, 's2');
      expect(a.token, isNotEmpty);
      expect(a.token, isNot(b.token));
      await sala.reposo();
      expect(a.mesa!.asientos.map((s) => s.nombre), ['Host', 'Ana', 'Beto']);
      expect(a.mesa!.juegosComunes, ['cifras', 'infiltrado']);
      expect(session.mesaInfo.asientos.length, 3);
    });

    test('el filtro de nombres va por defecto en la sala', () async {
      await expectLater(
        sala.unir('Gilipollas'),
        throwsA(
          isA<ConexionRechazada>()
              .having((e) => e.motivo, 'motivo', 'nombre_no_permitido'),
        ),
      );
      await expectLater(
        sala.unir('   '),
        throwsA(
          isA<ConexionRechazada>()
              .having((e) => e.motivo, 'motivo', 'nombre_invalido'),
        ),
      );
      expect(session.mesaInfo.asientos.length, 1);
    });

    test('codigo equivocado: rechazo codigo', () async {
      await expectLater(
        sala.unir('Ana', code: RoomCode.parse('ZZZ-37')),
        throwsA(
          isA<ConexionRechazada>()
              .having((e) => e.motivo, 'motivo', 'codigo'),
        ),
      );
    });

    test('el modo de la mesa llega a los invitados', () async {
      final a = await sala.unir('Ana');
      session.core.modo = MesaModo.retos;
      await sala.reposo();
      expect(a.mesa!.modo, MesaModo.retos);
    });

    test('cerrar la mesa avisa con mesa_cerrada', () async {
      final a = await sala.unir('Ana');
      final cierres = <String>[];
      a.cierres.listen(cierres.add);
      await session.close();
      await sala.reposo();
      expect(cierres, ['mesa_cerrada']);
      expect(a.estado, ClientEstado.cerrado);
    });

    test('con la partida en marcha no entra nadie nuevo', () async {
      await sala.unir('Ana');
      await sala.unir('Beto');
      session.empezar(
        CifrasTable(),
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(6),
          rondas: 2,
          anioMaximo: 2026,
        ).toTableConfig(),
      );
      await expectLater(
        sala.unir('Tarde'),
        throwsA(
          isA<ConexionRechazada>()
              .having((e) => e.motivo, 'motivo', 'en_partida'),
        ),
      );
    });
  });

  group('vistaAJson', () {
    test('sin parte privada la vista viaja entera en publico', () {
      const v = Vista(
        juego: 'x',
        gv: 1,
        n: 0,
        fase: 'f',
        publico: {'a': 1},
        privado: {},
      );
      expect(vistaAJson(v), {'a': 1});
    });

    test('con parte privada se reconstruye fase, publico y privado', () {
      const v = Vista(
        juego: 'x',
        gv: 1,
        n: 0,
        fase: 'f',
        publico: {'a': 1},
        privado: {'b': 2},
      );
      expect(vistaAJson(v), {
        'fase': 'f',
        'publico': {'a': 1},
        'privado': {'b': 2},
      });
    });
  });

  group('cifras M1 completa (anfitrion + 2 invitados)', () {
    test('3 rondas, cifrado real, sin filtrar respuestas ni valor real',
        () async {
      final deck = _deck(10);
      final a = await sala.unir('Ana');
      final b = await sala.unir('Beto');
      final game = CifrasTable();
      final ht = session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: deck,
          rondas: 3,
          anioMaximo: 2026,
        ).toTableConfig(),
        rng: Random(3),
      );
      final mesa = Mesa<CifrasAccion, CifrasView>()
        ..anadir(ht, 's0')
        ..anadir(ClientTransport<CifrasAccion, CifrasView>(a, game), 's1')
        ..anadir(ClientTransport<CifrasAccion, CifrasView>(b, game), 's2');
      await sala.reposo();

      expect(ht.me, 's0');
      expect(mesa.transportes['s1']!.me, 's1');
      expect(mesa.ultima.length, 3);

      const respuestas = {
        's0': 123456.789,
        's1': 234567.891,
        's2': 345678.912,
      };
      var rondas = 0;
      while (mesa.ultima['s0']!.fase != CifrasFase.fin) {
        expect(
          mesa.ultima.values.every((v) => v.fase == CifrasFase.respuestas),
          isTrue,
        );
        expect(mesa.ultima.values.every((v) => v.ronda == rondas + 1), isTrue);
        for (final id in respuestas.keys) {
          await mesa.enviar(id, CifrasResponder(respuestas[id]!));
        }
        await sala.reposo();
        expect(mesa.ultima['s0']!.puedeRevelar, isTrue);
        expect(mesa.ultima['s1']!.miRespuesta, respuestas['s1']);

        await mesa.enviar('s0', const CifrasRevelar());
        await sala.reposo();
        for (final v in mesa.ultima.values) {
          expect(v.fase, CifrasFase.revelado);
          expect(v.revelacion!.respuestas.keys, unorderedEquals(respuestas.keys));
        }

        await mesa.enviar('s2', const CifrasContinuar());
        await sala.reposo();
        rondas++;
      }
      expect(rondas, 3);

      // Los tres ven lo mismo al final.
      for (final v in mesa.ultima.values) {
        expect(v.fin, CifrasFin.completada);
        expect(
          [for (final j in v.jugadores) j.total],
          [for (final j in mesa.ultima['s0']!.jugadores) j.total],
        );
      }
      final totales = [for (final j in mesa.ultima['s0']!.jugadores) j.total];
      expect(totales.any((t) => t != 0), isTrue);

      // Privacidad: ninguna vista de un invitado en `respuestas` lleva las
      // respuestas de los demas ni el valor real de la carta en juego.
      String cuerpo(Vista v) => jsonEncode(v.toBody());
      var revisadas = 0;
      for (final e in sala.vistas.entries) {
        final yo = e.key;
        for (final v in e.value.where((v) => v.fase == 'respuestas')) {
          revisadas++;
          final txt = cuerpo(v);
          for (final otro in respuestas.entries.where((o) => o.key != yo)) {
            expect(txt.contains('${otro.value}'), isFalse,
                reason: '$yo ve la respuesta de ${otro.key}');
          }
          final id = (v.publico['carta'] as Map)['id'] as String;
          final real = deck.firstWhere((c) => c.id == id).valor;
          expect(txt.contains(jsonEncode(real)), isFalse,
              reason: '$yo ve el valor real de $id');
        }
      }
      expect(revisadas, greaterThanOrEqualTo(6));
      // Lo mismo para el anfitrion (su vista, como JSON).
      for (final v in mesa.todas['s0']!.where((v) => v.fase == CifrasFase.respuestas)) {
        final txt = jsonEncode(game.viewToJson(v));
        expect(txt.contains('234567.891'), isFalse);
        expect(txt.contains('345678.912'), isFalse);
        final real = deck.firstWhere((c) => c.id == v.carta.id).valor;
        expect(txt.contains(jsonEncode(real)), isFalse);
      }

      // Tras el revelado las respuestas son publicas.
      final reveladas =
          sala.vistas['s1']!.where((v) => v.fase == 'revelado').toList();
      expect(reveladas, isNotEmpty);
      expect(cuerpo(reveladas.first), contains('345678.912'));

      // JSON plano en todo lo que viaja y en los codecs.
      for (final v in [for (final l in sala.vistas.values) ...l]) {
        final j = v.toBody();
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
      for (final v in mesa.todas.values.expand((l) => l)) {
        final j = game.viewToJson(v);
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
      for (final acc in [
        const CifrasResponder(1.5),
        const CifrasRevelar(),
        const CifrasContinuar(),
        const CifrasElegirFarol(true),
        const CifrasVotarMasMenos(MasMenos.mas),
        const CifrasVotarFarol(VotoFarol.verdad),
      ]) {
        final j = game.actionToJson(acc);
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
    });

    test('rechazos: error_accion al invitado y RejectedAction al anfitrion',
        () async {
      final a = await sala.unir('Ana');
      await sala.unir('Beto');
      final game = CifrasTable();
      final ht = session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(6),
          rondas: 2,
          anioMaximo: 2026,
        ).toTableConfig(),
      );
      final ta = ClientTransport<CifrasAccion, CifrasView>(a, game);
      final errores = <ErrorAccion>[];
      ta.errores.listen(errores.add);
      await sala.reposo();

      await ta.send(const CifrasContinuar());
      await sala.reposo();
      expect(errores.map((e) => e.motivo), ['fase_incorrecta']);

      await expectLater(
        ht.send(const CifrasContinuar()),
        throwsA(
          isA<RejectedAction>().having((e) => e.reason, 'reason', 'fase_incorrecta'),
        ),
      );
    });

    test('un id de accion repetido se descarta sin error', () async {
      final a = await sala.unir('Ana');
      await sala.unir('Beto');
      final game = CifrasTable();
      session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(6),
          rondas: 2,
          anioMaximo: 2026,
        ).toTableConfig(),
      );
      final errores = <ErrorAccion>[];
      a.errores.listen(errores.add);
      await sala.reposo();
      final accion = game.actionToJson(const CifrasResponder(5000.0)) as Map;
      for (var i = 0; i < 2; i++) {
        await a.enviarAccion(
          juego: 'cifras',
          gv: 1,
          tipo: accion['t'] as String,
          datos: {...accion}..remove('t'),
          id: 'mismo-id',
        );
      }
      await sala.reposo();
      expect(errores, isEmpty);
    });

    test('Quitar de la mesa en partida: el quitado se entera y los demas lo ven fuera',
        () async {
      final a = await sala.unir('Ana');
      final b = await sala.unir('Beto');
      final game = CifrasTable();
      final ht = session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(6),
          rondas: 2,
          anioMaximo: 2026,
        ).toTableConfig(),
      );
      final mesa = Mesa<CifrasAccion, CifrasView>()
        ..anadir(ht, 's0')
        ..anadir(ClientTransport<CifrasAccion, CifrasView>(a, game), 's1');
      final cierres = <String>[];
      b.cierres.listen(cierres.add);
      await sala.reposo();

      await session.quitar('s2');
      await sala.reposo();
      expect(cierres, ['quitado']);
      expect(b.token, isNull);
      for (final v in mesa.ultima.values) {
        expect(v.jugadores.firstWhere((j) => j.id == 's2').activo, isFalse);
      }
    });

    test('reconectar con el token devuelve la vista actual', () async {
      final a = await sala.unir('Ana');
      await sala.unir('Beto');
      final game = CifrasTable();
      final ht = session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: _deck(6),
          rondas: 2,
          anioMaximo: 2026,
        ).toTableConfig(),
      );
      final ta = ClientTransport<CifrasAccion, CifrasView>(a, game);
      CifrasView? ultimaA;
      ta.views.listen((v) => ultimaA = v);
      await sala.reposo();
      await ta.send(const CifrasResponder(4242.0));
      await sala.reposo();
      expect(ultimaA!.miRespuesta, 4242.0);
      final tokenAntes = a.token;

      // Se corta la conexion de Ana.
      final cierres = <String>[];
      a.cierres.listen(cierres.add);
      await a.canal!.close();
      await sala.reposo();
      expect(cierres, ['conexion_perdida']);
      expect(
        session.mesaInfo.asientos.firstWhere((s) => s.id == 's1').conectado,
        isFalse,
      );

      // La partida sigue sin ella y, al volver, recupera su asiento y su vista.
      await ht.send(const CifrasResponder(777.0));
      await conectarEnMemoria(session, a, remoteId: 'ip-Ana');
      await sala.reposo();
      expect(a.asiento, 's1');
      expect(a.token, tokenAntes);
      expect(
        session.mesaInfo.asientos.firstWhere((s) => s.id == 's1').conectado,
        isTrue,
      );
      expect(ultimaA!.miRespuesta, 4242.0);
      expect(ultimaA!.yo, 's1');
    });
  });

  group('infiltrado (anfitrion + 3 invitados)', () {
    test('ronda completa: la palabra solo llega a los civiles hasta el resultado',
        () async {
      const palabra = 'Paraguas';
      const intento = 'ZZZADIVINA';
      final guests = [
        await sala.unir('Ana'),
        await sala.unir('Beto'),
        await sala.unir('Carla'),
      ];
      final game = InfiltradoTable();
      final ht = session.empezar(
        game,
        config: const InfiltradoConfig(
          palabra: palabra,
          categoria: 'Objetos',
        ).toTableConfig(),
        rng: Random(5),
      );
      final mesa = Mesa<InfiltradoAccion, InfiltradoView>()..anadir(ht, 's0');
      for (final g in guests) {
        mesa.anadir(
          ClientTransport<InfiltradoAccion, InfiltradoView>(g, game),
          g.asiento!,
        );
      }
      await sala.reposo();
      expect(mesa.ultima.length, 4);

      final impostores = [
        for (final e in mesa.ultima.entries)
          if (e.value.miRol == InfiltradoRole.impostor) e.key,
      ];
      expect(impostores.length, 1);
      final imp = impostores.single;
      for (final e in mesa.ultima.entries) {
        expect(e.value.palabra, e.key == imp ? isNull : palabra);
        expect(e.value.categoria, 'Objetos');
      }

      for (final id in mesa.transportes.keys) {
        await mesa.enviar(id, const InfiltradoListo());
      }
      await sala.reposo();
      for (final v in mesa.ultima.values) {
        expect(v.fase, InfiltradoFase.debate);
      }

      await mesa.enviar('s0', const InfiltradoEmpezarVotacion());
      await sala.reposo();
      final otroQueImp = mesa.transportes.keys.firstWhere((s) => s != imp);
      for (final id in mesa.transportes.keys) {
        await mesa.enviar(id, InfiltradoVotar(id == imp ? otroQueImp : imp));
      }
      await sala.reposo();
      for (final v in mesa.ultima.values) {
        expect(v.fase, InfiltradoFase.ultimaOportunidad);
        expect(v.acusado, imp);
      }

      await mesa.enviar(imp, const InfiltradoAdivinar(intento));
      await sala.reposo();
      for (final e in mesa.ultima.entries) {
        final v = e.value;
        expect(v.fase, InfiltradoFase.resultado, reason: e.key);
        expect(v.resultado!.ganaInfiltrado, isFalse);
        expect(v.resultado!.acerto, isFalse);
        expect(v.palabra, palabra);
      }

      // Privacidad: antes del resultado el infiltrado nunca recibe la palabra.
      var revisadas = 0;
      final vistasImp = imp == 's0'
          ? [for (final v in mesa.todas['s0']!) jsonEncode(game.viewToJson(v))]
          : [for (final v in sala.vistas[imp]!) jsonEncode(v.toBody())];
      final fases = imp == 's0'
          ? [for (final v in mesa.todas['s0']!) v.fase.name]
          : [for (final v in sala.vistas[imp]!) v.fase];
      for (var i = 0; i < vistasImp.length; i++) {
        if (fases[i] == 'resultado') continue;
        revisadas++;
        expect(vistasImp[i].contains(palabra), isFalse, reason: 'vista $i');
      }
      expect(revisadas, greaterThanOrEqualTo(4));

      // El intento tecleado no se reenvia a nadie.
      for (final v in [for (final l in sala.vistas.values) ...l]) {
        expect(jsonEncode(v.toBody()).contains(intento), isFalse);
      }
      for (final v in mesa.todas.values.expand((l) => l)) {
        expect(jsonEncode(game.viewToJson(v)).contains(intento), isFalse);
      }

      // JSON plano.
      for (final v in [for (final l in sala.vistas.values) ...l]) {
        final j = v.toBody();
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
      for (final v in mesa.todas.values.expand((l) => l)) {
        final j = game.viewToJson(v);
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
      for (final acc in [
        const InfiltradoListo(),
        const InfiltradoEmpezarVotacion(),
        const InfiltradoVotar('s1'),
        const InfiltradoAdivinar(null),
        const InfiltradoAdivinar('x'),
      ]) {
        final j = game.actionToJson(acc);
        expectJsonPlano(j);
        expect(jsonDecode(jsonEncode(j)), equals(j));
      }
    });
  });
}
