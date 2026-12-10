// Sesion del anfitrion (plan §3.3, B3.2). Dart puro.
//
// Envuelve a [HostCore] (sala, conexiones, partida) y le da al anfitrion su
// propio asiento `s0` como [HostTransport]: el movil del anfitrion juega con
// la misma interfaz (`TableTransport`) que un invitado y solo ve su vista.
import 'dart:math';

import 'frame_channel.dart';
import 'host_core.dart';
import 'memory_transport.dart';
import 'protocol.dart';
import 'room_code.dart';
import 'table_game.dart';

class HostSession {
  HostSession({
    required RoomCode code,
    required String hostName,
    required Map<String, int> hostGames,
    DateTime Function()? clock,
    Random? random,
    NombreVetado? nombreVetado,
    MesaModo modo = MesaModo.puntos,
  }) : core = HostCore(
          code: code,
          hostName: hostName,
          hostGames: hostGames,
          clock: clock,
          random: random,
          nombreVetado: nombreVetado,
          modo: modo,
        );

  /// La sala. Se expone para la UI y las pruebas (modo, `changes`, `tick`...).
  final HostCore core;

  MesaInfo get mesaInfo => core.mesaInfo;
  Roster get roster => core.roster;
  bool get enPartida => core.enPartida;

  /// Cambia cuando entra, sale, se conecta o se desconecta alguien.
  Stream<MesaInfo> get changes => core.changes;

  /// Atiende una conexion nueva (la pone el transporte: memoria o sockets).
  void aceptar(FrameChannel ch) => core.accept(ch);

  /// Arranca una partida con [game] y devuelve el asiento del anfitrion. El
  /// juego debe estar en `juegosComunes`.
  HostTransport<S, A, V> empezar<S, A, V>(
    TableGame<S, A, V> game, {
    TableConfig config = const TableConfig(),
    Random? rng,
  }) {
    core.startGame<S, A, V>(game, config: config, rng: rng);
    return HostTransport<S, A, V>(core, game);
  }

  /// Termina la partida y vuelve a la sala.
  void terminar() => core.endGame();

  /// "Quitar de la mesa".
  Future<void> quitar(SeatId seat) => core.quitar(seat);

  /// "Seguir sin X".
  void seguirSin(SeatId seat) => core.seguirSin(seat);

  /// Revisa los plazos (15 s sin respuesta). Llamar cada segundo.
  Future<void> tick() => core.tick();

  /// Espera a que se procesen las tramas ya entregadas (para pruebas).
  Future<void> settled() => core.settled();

  /// Cierra la mesa: avisa a todos y corta las conexiones.
  Future<void> close() => core.close();
}
