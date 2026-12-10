// B7.2: regresion. Dos `HostTransport` sobre la misma sala (la pantalla se vuelve
// a montar, o se juega una segunda partida) no deben repetir el id de sus
// acciones: el anfitrion descarta en silencio las acciones con un id ya visto, asi
// que la primera accion del segundo transporte se perdia. Dart puro, solo ASCII.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/host_session.dart';
import 'package:habinson/core/mesa/memory_transport.dart';
import 'package:habinson/core/mesa/room_code.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';

CifraItem _item(int i) => CifraItem(
      id: 'cf_${(i + 1).toString().padLeft(4, '0')}',
      categoria: 'Geografia',
      pregunta: 'Cuanto es el dato $i?',
      valor: 7000000.0 + i * 1000 + 321,
      unidad: 'habitantes',
      escala: CifraEscala.log,
      decimales: 0,
      fechaDato: '2024',
      volatil: CifraVolatil.fijo,
      fuente: 'Fuente $i',
      url: 'https://example.org/$i',
      verificado: true,
      verificadoEl: DateTime(2026, 12, 2),
    );

void main() {
  test('un HostTransport nuevo no repite los ids de uno anterior', () async {
    final session = HostSession(
      code: RoomCode.parse('KTR-37')!,
      hostName: 'Luis',
      hostGames: const {'cifras': 1},
      random: Random(11),
    );
    addTearDown(session.close);
    final ana = await unirEnMemoria(
      session,
      nombre: 'Ana',
      juegos: const {'cifras': 1},
    );
    addTearDown(ana.close);

    final game = CifrasTable();
    final config = CifrasConfig(
      mecanica: CifrasMecanica.aOjo,
      items: [_item(0), _item(1)],
      rondas: 2,
    ).toTableConfig();
    final primero = session.empezar(game, config: config);
    await session.settled();

    // Luis responde con el primer transporte (id "host-0")...
    await primero.send(const CifrasResponder(7000000));
    // ...Ana responde, y Luis, con otro transporte (la pantalla se remonto),
    // revela: su primera accion no puede chocar con la anterior.
    await ana.enviarAccion(
      juego: 'cifras',
      gv: game.version,
      tipo: 'responder',
      datos: {'valor': 5000000.0},
    );
    await session.settled();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await session.settled();

    final segundo = HostTransport(session.core, game);
    await segundo.send(const CifrasRevelar());

    final vista = await segundo.views.first;
    expect(vista.fase, CifrasFase.revelado);
  });

  test('ClientTransport no da la ultima vista si la partida ya termino',
      () async {
    final session = HostSession(
      code: RoomCode.parse('KTR-37')!,
      hostName: 'Luis',
      hostGames: const {'cifras': 1},
      random: Random(11),
    );
    addTearDown(session.close);
    final ana = await unirEnMemoria(
      session,
      nombre: 'Ana',
      juegos: const {'cifras': 1},
    );
    addTearDown(ana.close);
    final game = CifrasTable();
    session.empezar(
      game,
      config: CifrasConfig(
        mecanica: CifrasMecanica.aOjo,
        items: [_item(0), _item(1)],
        rondas: 2,
      ).toTableConfig(),
    );
    await session.settled();
    expect(ana.vista, isNotNull);
    final transporte = ClientTransport(ana, game);
    expect(await transporte.views.first, isNotNull);

    session.terminar();
    await session.settled();
    expect(ana.mesa!.enPartida, isFalse);

    final recibidas = <Object?>[];
    final sub = transporte.views.listen(recibidas.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await sub.cancel();
    expect(recibidas, isEmpty);
  });
}
