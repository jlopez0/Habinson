// B3.1: sala del anfitrion sobre un canal de tramas en memoria y un juego de
// juguete. Cifrado real (SecureChannel). Solo ASCII a proposito.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/frame_channel.dart';
import 'package:habinson/core/mesa/host_core.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/room_code.dart';
import 'package:habinson/core/mesa/secure_channel.dart';
import 'package:habinson/core/mesa/table_game.dart';

// --- Juego de juguete ----------------------------------------------------------

class ToyState {
  const ToyState(this.secrets, this.count, this.gone);
  final Map<String, String> secrets;
  final int count;
  final Set<String> gone;
}

class ToyGame extends TableGame<ToyState, String, Map<String, Object?>> {
  @override
  String get gameId => 'toy';

  @override
  int get version => 1;

  @override
  ToyState start(TableConfig c, List<Seat> seats, Random rng) => ToyState(
        {for (final s in seats) s.id: 'SECRETO-${s.id}'},
        0,
        const {},
      );

  @override
  ToyState apply(ToyState s, SeatId by, String action) {
    if (action == 'inc') return ToyState(s.secrets, s.count + 1, s.gone);
    if (action == 'bad') throw const RejectedAction('no_vale');
    throw const RejectedAction('desconocida');
  }

  @override
  ToyState onSeatGone(ToyState s, SeatId seat) =>
      ToyState(s.secrets, s.count, {...s.gone, seat});

  @override
  Map<String, Object?> viewFor(ToyState s, SeatId seat) => {
        'fase': 'jugando',
        'publico': {'count': s.count, 'gone': s.gone.toList()..sort()},
        'privado': {'secreto': s.secrets[seat]},
      };

  @override
  Object? actionToJson(String a) => {'t': a};

  @override
  String actionFromJson(Object? json) => (json as Map)['t'] as String;

  @override
  Object? viewToJson(Map<String, Object?> v) => v;

  @override
  Map<String, Object?> viewFromJson(Object? json) =>
      Map<String, Object?>.from(json as Map);
}

// --- Ayudas ---------------------------------------------------------------------

class FakeClock {
  DateTime now = DateTime.utc(2026, 12, 9, 12);
  void advance(Duration d) => now = now.add(d);
  DateTime call() => now;
}

HostCore newHost(
  FakeClock clock, {
  NombreVetado? vetado,
  Map<String, int> games = const {'toy': 1},
}) =>
    HostCore(
      code: RoomCode.parse('KTR-37')!,
      hostName: 'Host',
      hostGames: games,
      clock: clock.call,
      random: Random(7),
      nombreVetado: vetado,
    );

/// Invitado de pruebas: habla el protocolo real contra el anfitrion.
class Guest {
  Guest._(this.host, this.ch);

  final HostCore host;
  final MemoryFrameChannel ch;
  final List<Frame> _inbox = [];
  final List<MesaMessage> all = [];
  SecureChannel? sec;
  int _read = 0;

  static Guest connect(HostCore host, {String remote = 'ip-1'}) {
    final (h, g) = MemoryFrameChannel.pair(remoteIdOfGuest: remote);
    host.accept(h);
    final guest = Guest._(host, g);
    g.frames.listen(guest._inbox.add);
    return guest;
  }

  /// Conecta, saluda con [code] y se presenta. Devuelve lo recibido.
  static Future<Guest> unir(
    HostCore host, {
    String name = 'Ana',
    String remote = 'ip-ana',
    String code = 'KTR',
    String? token,
    Map<String, int> juegos = const {'toy': 1},
  }) async {
    final g = connect(host, remote: remote);
    await g.saludar(code: code);
    await g.presentar(name, token: token, juegos: juegos);
    return g;
  }

  Future<List<MesaMessage>> saludar({
    String code = 'KTR',
    List<int> protos = const [1],
    List<int> cs = const [1],
  }) async {
    final kp = await SecureChannel.newKeyPair();
    await ch.send(TextFrame(encodeClear(Hola(
      app: '1.0.0+1',
      protos: protos,
      cs: cs,
      pk: base64.encode(kp.publicKey),
    ))));
    final msgs = await take();
    final clave = msgs.whereType<Clave>();
    if (clave.isNotEmpty) {
      sec = await SecureChannel.establish(
        local: kp.keyPair,
        remotePublicKey: base64.decode(clave.first.pk),
        code: code,
        isHost: false,
      );
    }
    return msgs;
  }

  Future<List<MesaMessage>> presentar(
    String name, {
    String? token,
    Map<String, int> juegos = const {'toy': 1},
  }) async {
    await enviar(Presentar(nombre: name, token: token, juegos: juegos));
    return take();
  }

  Future<void> enviar(MesaMessage m) async {
    final sealed = await sec!.seal(encodeSecure(m));
    await ch.send(BinaryFrame(sealed));
  }

  Future<List<MesaMessage>> take() async {
    await host.settled();
    final out = <MesaMessage>[];
    while (_read < _inbox.length) {
      final f = _inbox[_read++];
      if (f is TextFrame) {
        out.add(decodeClear(f.text).msg);
      } else {
        final plain = await sec!.open((f as BinaryFrame).bytes);
        out.add(decodeSecure(plain).msg);
      }
    }
    all.addAll(out);
    return out;
  }

  Bienvenida get bienvenida => all.whereType<Bienvenida>().last;
  MesaInfo get ultimaMesa => all.whereType<MesaInfo>().last;
  Vista get ultimaVista => all.whereType<Vista>().last;
}

Asiento asiento(HostCore h, String id) =>
    h.mesaInfo.asientos.firstWhere((a) => a.id == id);

void main() {
  late FakeClock clock;
  late HostCore host;

  setUp(() {
    clock = FakeClock();
    host = newHost(clock);
  });

  tearDown(() async => host.close());

  group('saludo', () {
    test('hola -> clave -> presentar -> bienvenida y mesa', () async {
      final g = Guest.connect(host);
      final r1 = await g.saludar();
      expect(r1.single, isA<Clave>());
      expect((r1.single as Clave).cs, 1);
      final r2 = await g.presentar('Ana');
      expect(r2[0], isA<Bienvenida>());
      expect(g.bienvenida.asiento, 's1');
      expect(g.bienvenida.token, isNotEmpty);
      expect(r2[1], isA<MesaInfo>());
      final mesa = g.ultimaMesa;
      expect(mesa.asientos.map((a) => a.nombre), ['Host', 'Ana']);
      expect(mesa.asientos.every((a) => a.conectado), isTrue);
      expect(mesa.juegosComunes, ['toy']);
      expect(mesa.modo, MesaModo.puntos);
    });

    test('el anfitrion es el asiento s0 y la mesa avisa a los demas', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final b = await Guest.unir(host, name: 'Beto', remote: 'ip-b');
      await a.take();
      expect(a.ultimaMesa.asientos.map((x) => x.id), ['s0', 's1', 's2']);
      expect(b.ultimaMesa.asientos.length, 3);
    });

    test('un invitado con sus juegos distintos reduce juegosComunes', () async {
      final a = await Guest.unir(host, juegos: const {'toy': 2});
      expect(a.ultimaMesa.juegosComunes, isEmpty);
    });
  });

  group('rechazos', () {
    test('version: protos sin 1', () async {
      final g = Guest.connect(host);
      final r = await g.saludar(protos: const [2]);
      expect((r.single as Rechazo).motivo, RechazoMotivo.version);
      expect(g.ch.isClosed, isTrue);
    });

    test('version: suite sin 1', () async {
      final g = Guest.connect(host);
      final r = await g.saludar(cs: const [2]);
      expect((r.single as Rechazo).motivo, RechazoMotivo.version);
    });

    test('version: sobre con p:2', () async {
      final g = Guest.connect(host);
      await g.ch.send(const TextFrame(
        '{"p":2,"t":"hola","s":0,"b":{"app":"9.0.0","protos":[2],"cs":[2],"pk":"x"}}',
      ));
      final r = await g.take();
      expect((r.single as Rechazo).motivo, RechazoMotivo.version);
    });

    test('llena: la mesa admite 10 asientos con el anfitrion', () async {
      for (var i = 1; i <= 9; i++) {
        await Guest.unir(host, name: 'J$i', remote: 'ip-$i');
      }
      expect(host.mesaInfo.asientos.length, 10);
      final g = Guest.connect(host, remote: 'ip-10');
      await g.saludar();
      final r = await g.presentar('Tarde');
      expect((r.single as Rechazo).motivo, RechazoMotivo.llena);
      expect(host.mesaInfo.asientos.length, 10);
    });

    test('en_partida: nuevo no entra, con token si', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final token = a.bienvenida.token;
      host.startGame(ToyGame());
      final nuevo = Guest.connect(host, remote: 'ip-n');
      await nuevo.saludar();
      final r = await nuevo.presentar('Nuevo');
      expect((r.single as Rechazo).motivo, RechazoMotivo.enPartida);

      final conToken =
          await Guest.unir(host, name: 'Otro', remote: 'ip-a2', token: token);
      expect(conToken.bienvenida.asiento, 's1');
    });

    test('codigo equivocado: rechazo codigo en claro', () async {
      final g = Guest.connect(host);
      await g.saludar(code: 'ZZZ');
      final r = await g.presentar('Ana');
      expect((r.single as Rechazo).motivo, RechazoMotivo.codigo);
      expect(g.ch.isClosed, isTrue);
      expect(host.mesaInfo.asientos.length, 1);
    });

    test('la letra del codigo no distingue mayusculas al derivar', () async {
      final a = await Guest.unir(host, code: 'KTR');
      expect(a.bienvenida.asiento, 's1');
    });

    test('espera: 5 codigos fallidos seguidos -> 30 s', () async {
      Future<MesaMessage> fallo(String remote) async {
        final g = Guest.connect(host, remote: remote);
        await g.saludar(code: 'ZZZ');
        return (await g.presentar('X')).single;
      }

      for (var i = 0; i < 5; i++) {
        expect((await fallo('ip-mala') as Rechazo).motivo, RechazoMotivo.codigo);
      }
      final g = Guest.connect(host, remote: 'ip-mala');
      final r = await g.saludar();
      expect((r.single as Rechazo).motivo, RechazoMotivo.espera);

      // Otra IP no se ve afectada.
      final otra = await Guest.unir(host, remote: 'ip-buena');
      expect(otra.bienvenida.asiento, 's1');

      clock.advance(const Duration(seconds: 29));
      final g2 = Guest.connect(host, remote: 'ip-mala');
      expect(
        ((await g2.saludar()).single as Rechazo).motivo,
        RechazoMotivo.espera,
      );

      clock.advance(const Duration(seconds: 1));
      final g3 = Guest.connect(host, remote: 'ip-mala');
      expect((await g3.saludar()).single, isA<Clave>());
    });

    test('un acierto reinicia la cuenta de fallos', () async {
      Future<void> fallo() async {
        final g = Guest.connect(host, remote: 'ip-x');
        await g.saludar(code: 'ZZZ');
        await g.presentar('X');
      }

      for (var i = 0; i < 4; i++) {
        await fallo();
      }
      await Guest.unir(host, remote: 'ip-x');
      for (var i = 0; i < 4; i++) {
        await fallo();
      }
      final g = Guest.connect(host, remote: 'ip-x');
      expect((await g.saludar()).single, isA<Clave>());
    });
  });

  group('nombres', () {
    test('repetidos con sufijo, tambien el del anfitrion', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'a');
      final b = await Guest.unir(host, name: 'Ana', remote: 'b');
      final c = await Guest.unir(host, name: 'Ana', remote: 'c');
      final d = await Guest.unir(host, name: 'Host', remote: 'd');
      await a.take();
      expect(
        d.ultimaMesa.asientos.map((x) => x.nombre),
        ['Host', 'Ana', 'Ana 2', 'Ana 3', 'Host 2'],
      );
      expect(b.bienvenida.asiento, 's2');
      expect(c.bienvenida.asiento, 's3');
    });

    test('se recorta a 16 caracteres y se limpian los espacios', () async {
      final a = await Guest.unir(host, name: '  ABCDEFGHIJKLMNOPQRS  ');
      expect(a.ultimaMesa.asientos.last.nombre, 'ABCDEFGHIJKLMNOP');
    });

    test('vacio o con salto de linea: fin sin asiento', () async {
      for (final malo in ['   ', 'Ana\nBeto']) {
        final g = await Guest.unir(host, name: malo, remote: 'ip-$malo');
        expect((g.all.last as Fin).motivo, 'nombre_invalido');
      }
      expect(host.mesaInfo.asientos.length, 1);
    });

    test('un nombre vetado por el filtro no se sienta', () async {
      final h = newHost(
        clock,
        vetado: (n) => n.toLowerCase().contains('idiota'),
      );
      addTearDown(h.close);
      final g = await Guest.unir(h, name: 'Eres IDIOTA');
      expect((g.all.last as Fin).motivo, 'nombre_no_permitido');
      expect(h.mesaInfo.asientos.length, 1);
      final ok = await Guest.unir(h, name: 'Ana', remote: 'otra');
      expect(ok.bienvenida.asiento, 's1');
    });
  });

  group('reconexion y salidas', () {
    test('el invitado pierde la conexion y vuelve con token: mismo asiento',
        () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final token = a.bienvenida.token;
      await a.ch.close();
      await host.settled();
      expect(asiento(host, 's1').conectado, isFalse);
      expect(host.mesaInfo.asientos.length, 2);

      final a2 =
          await Guest.unir(host, name: 'Ana', remote: 'ip-a', token: token);
      expect(a2.bienvenida.asiento, 's1');
      expect(a2.bienvenida.token, token);
      expect(host.mesaInfo.asientos.length, 2);
      expect(asiento(host, 's1').conectado, isTrue);
      expect(asiento(host, 's1').nombre, 'Ana');
    });

    test('reconectar con la conexion vieja aun abierta la sustituye', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final a2 = await Guest.unir(
        host,
        name: 'Ana',
        remote: 'ip-a',
        token: a.bienvenida.token,
      );
      await host.settled();
      expect(a.ch.isClosed, isTrue);
      expect(a2.bienvenida.asiento, 's1');
      expect(asiento(host, 's1').conectado, isTrue);
      expect(host.mesaInfo.asientos.length, 2);
    });

    test('token desconocido: se trata como entrada nueva', () async {
      final a = await Guest.unir(host, token: 'no-existe');
      expect(a.bienvenida.asiento, 's1');
    });

    test('al reconectar en partida recibe su vista', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      host.startGame(ToyGame());
      await a.take();
      await a.ch.close();
      await host.settled();
      final a2 = await Guest.unir(
        host,
        name: 'Ana',
        remote: 'ip-a',
        token: a.bienvenida.token,
      );
      expect(a2.ultimaVista.privado['secreto'], 'SECRETO-s1');
    });

    test('adios en sala libera el asiento', () async {
      final a = await Guest.unir(host, name: 'Ana');
      await a.enviar(const Adios());
      await host.settled();
      expect(host.mesaInfo.asientos.length, 1);
      expect(a.ch.isClosed, isTrue);
    });

    test('quitar de la mesa: quitado, canal cerrado y token invalido', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final b = await Guest.unir(host, name: 'Beto', remote: 'ip-b');
      final token = a.bienvenida.token;
      await host.quitar('s1');
      final recibidos = await a.take();
      expect(recibidos.last, isA<Quitado>());
      expect(a.ch.isClosed, isTrue);
      expect(host.mesaInfo.asientos.map((x) => x.id), ['s0', 's2']);
      await b.take();
      expect(b.ultimaMesa.asientos.map((x) => x.id), ['s0', 's2']);

      final a2 =
          await Guest.unir(host, name: 'Ana', remote: 'ip-a', token: token);
      expect(a2.bienvenida.asiento, isNot('s1'));
      expect(a2.bienvenida.token, isNot(token));
    });

    test('quitar en partida: no vuelve con su token y las reglas lo apartan',
        () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final b = await Guest.unir(host, name: 'Beto', remote: 'ip-b');
      host.startGame(ToyGame());
      await host.quitar('s1');
      await b.take();
      expect(b.ultimaVista.publico['gone'], ['s1']);
      expect(asiento(host, 's1').conectado, isFalse);
      final intento = Guest.connect(host, remote: 'ip-a');
      await intento.saludar();
      final r = await intento.presentar('Ana', token: a.bienvenida.token);
      expect((r.single as Rechazo).motivo, RechazoMotivo.enPartida);
    });
  });

  group('tiempo', () {
    test('15 s sin respuesta -> desconectado y conexion cerrada', () async {
      final a = await Guest.unir(host, name: 'Ana');
      clock.advance(const Duration(seconds: 14));
      await host.tick();
      expect(asiento(host, 's1').conectado, isTrue);
      clock.advance(const Duration(seconds: 1));
      await host.tick();
      expect(asiento(host, 's1').conectado, isFalse);
      expect(a.ch.isClosed, isTrue);
    });

    test('una trama o un pong del transporte reinician el plazo', () async {
      final a = await Guest.unir(host, name: 'Ana');
      clock.advance(const Duration(seconds: 14));
      a.ch.signalAliveToPeer();
      await host.settled();
      clock.advance(const Duration(seconds: 14));
      await host.tick();
      expect(asiento(host, 's1').conectado, isTrue);

      // Una accion (trama) tambien cuenta.
      await a.enviar(Accion(
          id: 'x', juego: 'toy', gv: 1, tipoAccion: 'inc', datos: const {}));
      await host.settled();
      clock.advance(const Duration(seconds: 14));
      await host.tick();
      expect(asiento(host, 's1').conectado, isTrue);
      clock.advance(const Duration(seconds: 1));
      await host.tick();
      expect(asiento(host, 's1').conectado, isFalse);
    });

    test('el desconectado por tiempo reconecta con su token', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      clock.advance(const Duration(seconds: 20));
      await host.tick();
      final a2 = await Guest.unir(
        host,
        name: 'Ana',
        remote: 'ip-a',
        token: a.bienvenida.token,
      );
      expect(a2.bienvenida.asiento, 's1');
    });

    test('una conexion que no termina el saludo se cierra a los 15 s', () async {
      final g = Guest.connect(host);
      clock.advance(const Duration(seconds: 15));
      await host.tick();
      await host.settled();
      expect(g.ch.isClosed, isTrue);
    });
  });

  group('conexiones sin presentar', () {
    test('el ping (alive) no libra de presentarse en 10 s', () async {
      final g = Guest.connect(host);
      for (var i = 0; i < 9; i++) {
        clock.advance(const Duration(seconds: 1));
        g.ch.signalAliveToPeer();
        await host.settled();
        await host.tick();
      }
      expect(g.ch.isClosed, isFalse);
      clock.advance(const Duration(seconds: 1));
      g.ch.signalAliveToPeer();
      await host.settled();
      await host.tick();
      await host.settled();
      expect(g.ch.isClosed, isTrue);
    });

    test('el plazo de presentarse no afecta a quien ya esta sentado', () async {
      final a = await Guest.unir(host, name: 'Ana');
      for (var i = 0; i < 12; i++) {
        clock.advance(const Duration(seconds: 1));
        a.ch.signalAliveToPeer();
        await host.settled();
        await host.tick();
      }
      expect(asiento(host, 's1').conectado, isTrue);
    });

    test('mas de $kMaxPendientes conexiones sin asiento: se cierra la que sobra',
        () async {
      final gs = [
        for (var i = 0; i < kMaxPendientes + 1; i++)
          Guest.connect(host, remote: 'ip-$i'),
      ];
      await host.settled();
      expect(gs.take(kMaxPendientes).every((g) => !g.ch.isClosed), isTrue);
      expect(gs.last.ch.isClosed, isTrue);
    });

    test('las conexiones con asiento no cuentan como pendientes', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final pend = [
        for (var i = 0; i < kMaxPendientes; i++)
          Guest.connect(host, remote: 'ip-$i'),
      ];
      await host.settled();
      expect(pend.every((g) => !g.ch.isClosed), isTrue);
      expect(a.ch.isClosed, isFalse);
    });
  });

  group('tamano de trama', () {
    test('un saludo de texto de mas de 4 KB cierra la conexion', () async {
      final g = Guest.connect(host);
      await g.ch.send(TextFrame('x' * (kMaxTextoSaludo + 1)));
      await host.settled();
      expect(g.ch.isClosed, isTrue);
    });

    test('una trama cifrada de mas de 64 KB cierra la conexion', () async {
      final g = Guest.connect(host);
      await g.saludar();
      await g.ch.send(BinaryFrame(Uint8List(kMaxTramaBinaria + 1)));
      await host.settled();
      expect(g.ch.isClosed, isTrue);
    });

    test('una trama cifrada de tamano normal sigue valiendo', () async {
      final g = await Guest.unir(host, name: 'Ana');
      expect(g.ch.isClosed, isFalse);
      expect(g.bienvenida.asiento, 's1');
    });
  });

  group('partida', () {
    test('ningun frame hacia B lleva la parte privada de A', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final b = await Guest.unir(host, name: 'Beto', remote: 'ip-b');
      host.startGame(ToyGame());
      await a.enviar(Accion(
          id: '1', juego: 'toy', gv: 1, tipoAccion: 'inc', datos: const {}));
      await b.enviar(Accion(
          id: '2', juego: 'toy', gv: 1, tipoAccion: 'inc', datos: const {}));
      // A se cae y vuelve: la vista de reconexion tampoco filtra nada a B.
      await a.ch.close();
      await host.settled();
      final a2 = await Guest.unir(host,
          name: 'Ana', remote: 'ip-a', token: a.bienvenida.token);
      host.seguirSin('s1');
      await a.take();
      await b.take();
      await a2.take();

      String todo(Guest g) => g.all.map((m) => '${m.tipo}${jsonEncode(m.toBody())}').join('|');

      final deB = todo(b);
      expect(b.all.whereType<Vista>(), isNotEmpty);
      expect(deB.contains('SECRETO-s1'), isFalse);
      expect(deB.contains('SECRETO-s2'), isTrue);
      expect(b.ultimaVista.privado['secreto'], 'SECRETO-s2');
      expect(b.ultimaVista.publico['count'], 2);

      final deA = todo(a2);
      expect(deA.contains('SECRETO-s2'), isFalse);
      expect(a2.ultimaVista.privado['secreto'], 'SECRETO-s1');
      // Y el anfitrion ve solo la suya.
      expect(host.vistaDe('s0')!.privado['secreto'], 'SECRETO-s0');
    });

    test('acciones: id repetido descartado, rechazo -> error_accion', () async {
      final a = await Guest.unir(host, name: 'Ana');
      host.startGame(ToyGame());
      await a.take();
      Accion acc(String id, String tipo, {int gv = 1, String juego = 'toy'}) =>
          Accion(id: id, juego: juego, gv: gv, tipoAccion: tipo, datos: const {});

      await a.enviar(acc('1', 'inc'));
      await a.enviar(acc('1', 'inc'));
      await a.take();
      expect(a.ultimaVista.publico['count'], 1);
      expect(a.all.whereType<Vista>().length, 2);

      await a.enviar(acc('2', 'bad'));
      expect((await a.take()).single, isA<ErrorAccion>());
      expect(a.all.whereType<ErrorAccion>().last.motivo, 'no_vale');
      expect(a.all.whereType<ErrorAccion>().last.id, '2');

      await a.enviar(acc('3', 'inc', gv: 9));
      expect((await a.take()).whereType<ErrorAccion>().single.motivo, 'juego');
      await a.enviar(acc('4', 'inc', juego: 'otro'));
      expect((await a.take()).whereType<ErrorAccion>().single.motivo, 'juego');
      expect(a.ultimaVista.publico['count'], 1);
    });

    test('Seguir sin X llama a onSeatGone y difunde la vista', () async {
      final a = await Guest.unir(host, name: 'Ana', remote: 'ip-a');
      final b = await Guest.unir(host, name: 'Beto', remote: 'ip-b');
      host.startGame(ToyGame());
      await a.ch.close();
      await host.settled();
      host.seguirSin('s1');
      await b.take();
      expect(b.ultimaVista.publico['gone'], ['s1']);
      expect(host.vistaDe('s0')!.publico['gone'], ['s1']);
    });

    test('la mesa avisa a los invitados de que empieza y acaba la partida', () async {
      final a = await Guest.unir(host, name: 'Ana');
      expect(a.ultimaMesa.enPartida, isFalse);
      expect(a.ultimaMesa.juego, isNull);
      host.startGame(ToyGame());
      await a.take();
      expect(a.ultimaMesa.enPartida, isTrue);
      expect(a.ultimaMesa.juego, 'toy');
      expect(host.mesaInfo.enPartida, isTrue);
      host.endGame();
      await a.take();
      expect(a.ultimaMesa.enPartida, isFalse);
      expect(a.ultimaMesa.juego, isNull);
    });

    test('no se puede arrancar un juego que no es comun', () async {
      await Guest.unir(host, juegos: const {'otro': 1});
      expect(() => host.startGame(ToyGame()), throwsStateError);
    });

    test('acciones del asiento del anfitrion por aplicarAccion', () async {
      final a = await Guest.unir(host, name: 'Ana');
      host.startGame(ToyGame());
      final r = host.aplicarAccion(
        kHostSeatId,
        Accion(id: 'h1', juego: 'toy', gv: 1, tipoAccion: 'inc', datos: const {}),
      );
      expect(r, isNull);
      await a.take();
      expect(a.ultimaVista.publico['count'], 1);
    });
  });

  test('cerrar la mesa avisa con fin y corta', () async {
    final a = await Guest.unir(host, name: 'Ana');
    await host.close();
    final r = await a.take();
    expect(r.last, isA<Fin>());
    expect(a.ch.isClosed, isTrue);
  });

  test('tramas basura no tumban al anfitrion', () async {
    final g = Guest.connect(host, remote: 'ip-g');
    await g.ch.send(const TextFrame('no es json'));
    await host.settled();
    expect(g.ch.isClosed, isTrue);
    final g2 = Guest.connect(host, remote: 'ip-g2');
    await g2.ch.send(BinaryFrame(Uint8List.fromList([1, 2, 3])));
    await host.settled();
    expect(g2.ch.isClosed, isTrue);
    final ok = await Guest.unir(host, remote: 'ip-ok');
    expect(ok.bienvenida.asiento, 's1');
  });
}
