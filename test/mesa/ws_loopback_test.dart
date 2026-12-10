// B4.1: la Mesa sobre sockets reales en 127.0.0.1 (WebSocket de dart:io), con
// cifrado real. Anfitrion + 2 invitados juegan un juego de juguete y una
// partida de cifras; puerto ocupado; reconexion con token; seleccion de la IP
// de la Wi-Fi. Dart puro. Solo ASCII a proposito.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/client_core.dart';
import 'package:habinson/core/mesa/host_session.dart';
import 'package:habinson/core/mesa/net_info.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/room_code.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/core/mesa/ws_client.dart';
import 'package:habinson/core/mesa/ws_host.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';
import 'package:habinson/core/mesa/memory_transport.dart';

// --- Juego de juguete ----------------------------------------------------------

class ToyState {
  const ToyState(this.secrets, this.count);
  final Map<String, String> secrets;
  final int count;
}

class ToyGame extends TableGame<ToyState, String, Map<String, Object?>> {
  @override
  String get gameId => 'toy';

  @override
  int get version => 1;

  @override
  ToyState start(TableConfig c, List<Seat> seats, Random rng) =>
      ToyState({for (final s in seats) s.id: 'SECRETO-${s.id}'}, 0);

  @override
  ToyState apply(ToyState s, SeatId by, String action) {
    if (action == 'inc') return ToyState(s.secrets, s.count + 1);
    throw const RejectedAction('no_vale');
  }

  @override
  ToyState onSeatGone(ToyState s, SeatId seat) => s;

  @override
  Map<String, Object?> viewFor(ToyState s, SeatId seat) => {
        'fase': 'jugando',
        'publico': {'count': s.count},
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

final _code = RoomCode.parse('KTR-37')!;
final _loopback = InternetAddress.loopbackIPv4;

HostSession _session(Map<String, int> juegos) => HostSession(
      code: _code,
      hostName: 'Host',
      hostGames: juegos,
      random: Random(5),
    );

ClientCore _core(String nombre, Map<String, int> juegos, {String? token}) =>
    ClientCore(code: _code, nombre: nombre, juegos: juegos, token: token);

WsClient _ws(ClientCore c, WsHost h, {Duration? ventana}) => WsClient(
      c,
      host: '127.0.0.1',
      port: h.port,
      espera: const Duration(milliseconds: 40),
      ventana: ventana ?? const Duration(seconds: 5),
    );

/// Espera (sondeando) a que [cond] sea cierta.
Future<void> esperar(
  bool Function() cond, {
  String que = 'condicion',
  Duration limite = const Duration(seconds: 8),
}) async {
  final fin = DateTime.now().add(limite);
  while (!cond()) {
    if (DateTime.now().isAfter(fin)) fail('no se cumplio: $que');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Tres puertos seguidos libres en el rango alto (para no chocar con 47321).
Future<int> _baseLibre() async {
  final rnd = Random();
  for (var i = 0; i < 50; i++) {
    final base = 50000 + rnd.nextInt(10000);
    final tomados = <ServerSocket>[];
    try {
      for (var k = 0; k < 4; k++) {
        tomados.add(await ServerSocket.bind(_loopback, base + k));
      }
      return base;
    } on SocketException {
      // probar otra base
    } finally {
      for (final s in tomados) {
        await s.close();
      }
    }
  }
  fail('no hay 4 puertos seguidos libres');
}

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

void main() {
  group('juego de juguete por sockets', () {
    late HostSession session;
    late WsHost host;
    final cores = <ClientCore>[];
    final clientes = <WsClient>[];

    Future<ClientCore> unir(String nombre, {String? token}) async {
      final c = _core(nombre, const {'toy': 1}, token: token);
      final w = _ws(c, host);
      await w.conectar();
      cores.add(c);
      clientes.add(w);
      return c;
    }

    setUp(() async {
      session = _session(const {'toy': 1});
      host = await WsHost.bind(session, address: _loopback, port: 0);
    });

    tearDown(() async {
      for (final w in clientes) {
        await w.cerrar();
      }
      for (final c in cores) {
        await c.close();
      }
      cores.clear();
      clientes.clear();
      await host.close();
    });

    test('anfitrion y 2 invitados juegan; lo secreto solo va a su dueno',
        () async {
      final a = await unir('Ana');
      final b = await unir('Beto');
      expect(a.asiento, 's1');
      expect(b.asiento, 's2');
      expect(a.token, isNotEmpty);

      final game = ToyGame();
      final ht = session.empezar(game);
      final ta = ClientTransport<String, Map<String, Object?>>(a, game);
      final tb = ClientTransport<String, Map<String, Object?>>(b, game);
      final ultimas = <String, Map<String, Object?>>{};
      final vistasDeAna = <Vista>[];
      ht.views.listen((v) => ultimas['s0'] = v);
      ta.views.listen((v) => ultimas['s1'] = v);
      tb.views.listen((v) => ultimas['s2'] = v);
      a.vistas.listen(vistasDeAna.add);
      await esperar(() => ultimas.length == 3, que: 'vistas iniciales');

      expect(ultimas['s1']!['privado'], {'secreto': 'SECRETO-s1'});
      expect(ultimas['s2']!['privado'], {'secreto': 'SECRETO-s2'});

      await ta.send('inc');
      await tb.send('inc');
      await ht.send('inc');
      await esperar(
        () => ultimas.values.every(
          (v) => (v['publico'] as Map)['count'] == 3,
        ),
        que: 'los tres ven count 3',
      );
      for (final v in vistasDeAna) {
        expect(v.toBody().toString().contains('SECRETO-s2'), isFalse);
        expect(v.toBody().toString().contains('SECRETO-s0'), isFalse);
      }

      // Una accion rechazada llega como error_accion.
      final errores = <ErrorAccion>[];
      ta.errores.listen(errores.add);
      await ta.send('mala');
      await esperar(() => errores.isNotEmpty, que: 'error_accion');
      expect(errores.single.motivo, 'no_vale');
    });

    test('el anfitrion manda ping cada 5 s a cada socket', () async {
      await unir('Ana');
      await esperar(() => host.canales.isNotEmpty, que: 'canal del host');
      expect(kPingInterval, const Duration(seconds: 5));
      for (final ch in host.canales) {
        expect(ch.pingInterval, kPingInterval);
      }
      expect(host.canales.single.remoteId, '127.0.0.1');
    });

    test('un cliente que no habla el protocolo no ocupa asiento', () async {
      final ws = await WebSocket.connect('ws://127.0.0.1:${host.port}');
      ws.add('esto no es hola');
      await ws.close();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(session.mesaInfo.asientos.length, 1);
      // Una peticion HTTP normal recibe 404 y no rompe el servidor.
      final cli = HttpClient();
      final req = await cli.get('127.0.0.1', host.port, '/');
      final resp = await req.close();
      expect(resp.statusCode, HttpStatus.notFound);
      await resp.drain<void>();
      cli.close(force: true);
      await unir('Ana');
      expect(session.mesaInfo.asientos.length, 2);
    });

    test('un cierre abrupto marca desconectado y reconecta con el token',
        () async {
      final a = await unir('Ana');
      final w = clientes.single;
      final game = ToyGame();
      final ht = session.empezar(game);
      final ta = ClientTransport<String, Map<String, Object?>>(a, game);
      Map<String, Object?>? ultima;
      ta.views.listen((v) => ultima = v);
      await esperar(() => ultima != null, que: 'vista inicial');
      await ht.send('inc');
      await esperar(() => (ultima!['publico'] as Map)['count'] == 1);

      final asiento = a.asiento;
      final token = a.token;
      final estados = <WsEstado>[];
      w.estado.listen(estados.add);

      // El socket se cae (Wi-Fi, pantalla bloqueada...).
      await a.canal!.close();
      await esperar(
        () => session.mesaInfo.asientos.any((s) => s.id == asiento && !s.conectado),
        que: 'asiento desconectado',
      );
      await esperar(
        () => a.estado == ClientEstado.enMesa &&
            session.mesaInfo.asientos.every((s) => s.conectado),
        que: 'reconectado',
      );
      expect(a.asiento, asiento);
      expect(a.token, token);
      expect(estados, contains(WsEstado.reconectando));
      expect(w.actual, WsEstado.conectado);

      // Tras reconectar recibe la vista actual y puede seguir jugando.
      await ht.send('inc');
      await esperar(() => (ultima!['publico'] as Map)['count'] == 2);
      await ta.send('inc');
      await esperar(() => (ultima!['publico'] as Map)['count'] == 3);
      expect(session.mesaInfo.asientos.length, 2);
    });

    test('si el anfitrion no vuelve, se rinde al acabar la ventana', () async {
      final c = _core('Ana', const {'toy': 1});
      final w = _ws(c, host, ventana: const Duration(milliseconds: 300));
      await w.conectar();
      cores.add(c);
      clientes.add(w);
      final estados = <WsEstado>[];
      w.estado.listen(estados.add);
      await host.dejarDeEscuchar();
      await c.canal!.close();
      await esperar(() => w.actual == WsEstado.perdido, que: 'perdido');
      expect(estados, [WsEstado.reconectando, WsEstado.perdido]);
    });

    test('mesa cerrada y quitado no reconectan', () async {
      final a = await unir('Ana');
      final w = clientes.single;
      await session.quitar(a.asiento!);
      await esperar(() => w.actual == WsEstado.cerrado, que: 'cerrado');
      expect(a.motivoCierre, 'quitado');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(a.estado, ClientEstado.cerrado);
      expect(session.mesaInfo.asientos.length, 1);
    });

    test('cerrar la mesa avisa a los invitados', () async {
      final a = await unir('Ana');
      final w = clientes.single;
      await host.close();
      await esperar(() => w.actual == WsEstado.cerrado, que: 'cerrado');
      expect(a.motivoCierre, 'mesa_cerrada');
    });
  });

  group('cifras por sockets', () {
    test('anfitrion + 2 invitados: una partida de una ronda', () async {
      final juegos = const {'cifras': 1};
      final session = _session(juegos);
      final host = await WsHost.bind(session, address: _loopback, port: 0);
      final cores = [_core('Ana', juegos), _core('Beto', juegos)];
      final clientes = [for (final c in cores) _ws(c, host)];
      for (final w in clientes) {
        await w.conectar();
      }
      final game = CifrasTable();
      final ht = session.empezar(
        game,
        config: CifrasConfig(
          mecanica: CifrasMecanica.aOjo,
          items: [for (var i = 0; i < 6; i++) _item(i)],
          rondas: 1,
          anioMaximo: 2026,
        ).toTableConfig(),
        rng: Random(3),
      );
      final ta = ClientTransport<CifrasAccion, CifrasView>(cores[0], game);
      final tb = ClientTransport<CifrasAccion, CifrasView>(cores[1], game);
      final ultima = <String, CifrasView>{};
      ht.views.listen((v) => ultima['s0'] = v);
      ta.views.listen((v) => ultima['s1'] = v);
      tb.views.listen((v) => ultima['s2'] = v);
      bool todos(bool Function(CifrasView) f) =>
          ultima.length == 3 && ultima.values.every(f);

      await esperar(
        () => todos((v) => v.fase == CifrasFase.respuestas),
        que: 'fase respuestas',
      );
      await ht.send(const CifrasResponder(123456.789));
      await ta.send(const CifrasResponder(234567.891));
      await tb.send(const CifrasResponder(345678.912));
      await esperar(
        () =>
            ultima['s0']!.puedeRevelar && ultima['s1']!.miRespuesta != null,
        que: 'puede revelar y el invitado ve su respuesta',
      );
      expect(ultima['s1']!.miRespuesta, 234567.891);

      await ht.send(const CifrasRevelar());
      await esperar(
        () => todos((v) => v.fase == CifrasFase.revelado),
        que: 'revelado',
      );
      await tb.send(const CifrasContinuar());
      await esperar(
        () => todos((v) => v.fase == CifrasFase.fin),
        que: 'fin',
      );
      final totales = [for (final j in ultima['s0']!.jugadores) j.total];
      expect(totales.any((t) => t != 0), isTrue);
      for (final v in ultima.values) {
        expect([for (final j in v.jugadores) j.total], totales);
      }

      for (final w in clientes) {
        await w.cerrar();
      }
      for (final c in cores) {
        await c.close();
      }
      await host.close();
    });
  });

  group('limites de trama', () {
    Future<void> cierraAlPasarse(Object trama, {Duration? tick}) async {
      final session = _session(const {'toy': 1});
      final host = await WsHost.bind(session,
          address: _loopback, port: 0, tickEvery: tick);
      final ws = await WebSocket.connect('ws://127.0.0.1:${host.port}');
      final cerrado = ws.drain<void>();
      ws.add(trama as dynamic);
      await cerrado.timeout(const Duration(seconds: 5));
      expect(ws.closeCode, isNotNull);
      await host.close();
    }

    test('texto de mas de 4 KB: el anfitrion corta el socket', () async {
      await cierraAlPasarse('x' * 5000);
    });

    test('binaria de mas de 64 KB: el anfitrion corta el socket', () async {
      await cierraAlPasarse(List<int>.filled(70000, 1));
    });

    test('sin temporizador propio (tickEvery null) tambien se enlaza',
        () async {
      await cierraAlPasarse('x' * 5000, tick: null);
    });
  });

  group('puertos', () {
    test('por defecto 47321 con reserva 47322 y 47323', () {
      expect(kMesaPort, 47321);
      expect(kMesaPortReserva, 2);
    });

    test('puerto ocupado: usa el siguiente', () async {
      final base = await _baseLibre();
      final ocupante = await ServerSocket.bind(_loopback, base);
      final session = _session(const {'toy': 1});
      final host = await WsHost.bind(session, address: _loopback, port: base);
      expect(host.port, base + 1);

      // Y un invitado puede unirse por el puerto de reserva.
      final c = _core('Ana', const {'toy': 1});
      final w = WsClient(c, host: '127.0.0.1', port: host.port);
      await w.conectar();
      expect(c.asiento, 's1');
      await w.cerrar();
      await c.close();
      await host.close();
      await ocupante.close();
    });

    test('ocupados todos los de reserva: falla con WsBindException', () async {
      final base = await _baseLibre();
      final ocupantes = [
        for (var k = 0; k <= kMesaPortReserva; k++)
          await ServerSocket.bind(_loopback, base + k),
      ];
      final session = _session(const {'toy': 1});
      await expectLater(
        WsHost.bind(session, address: _loopback, port: base),
        throwsA(isA<WsBindException>()),
      );
      for (final s in ocupantes) {
        await s.close();
      }
      await session.close();
    });

    test('conectar a un puerto sin anfitrion falla sin reintentar', () async {
      final base = await _baseLibre();
      final c = _core('Ana', const {'toy': 1});
      final w = WsClient(c, host: '127.0.0.1', port: base);
      await expectLater(w.conectar(), throwsA(isA<SocketException>()));
      expect(w.actual, WsEstado.cerrado);
      await c.close();
    });
  });

  group('IP de la mesa (seleccion pura)', () {
    InterfazRed i(String n, List<String> ips) => InterfazRed(n, ips);

    test('Wi-Fi de Android', () {
      final d = elegirDireccionMesa([
        i('lo', ['127.0.0.1']),
        i('rmnet_data0', ['10.20.30.40']),
        i('wlan0', ['fe80::1', '192.168.1.37']),
      ]);
      expect(d!.ip, '192.168.1.37');
      expect(d.tipo, TipoRed.wifi);
      expect(d.ultimoOcteto, 37);
    });

    test('punto de acceso del anfitrion', () {
      final d = elegirDireccionMesa([
        i('rmnet_data0', ['100.64.1.2']),
        i('ap0', ['192.168.43.1']),
      ]);
      expect(d!.ip, '192.168.43.1');
      expect(d.tipo, TipoRed.puntoAcceso);
      expect(d.ultimoOcteto, 1);
    });

    test('iOS: en0 es la Wi-Fi, pdp_ip0 es movil, utun es VPN', () {
      final d = elegirDireccionMesa([
        i('pdp_ip0', ['10.1.2.3']),
        i('utun2', ['10.8.0.5']),
        i('en0', ['172.16.5.9']),
      ]);
      expect(d!.ip, '172.16.5.9');
      expect(d.tipo, TipoRed.wifi);
    });

    test('con punto de acceso y Wi-Fi a la vez, gana el punto de acceso', () {
      final d = elegirDireccionMesa([
        i('wlan0', ['192.168.1.20']),
        i('swlan0', ['192.168.205.1']),
      ]);
      expect(d!.tipo, TipoRed.puntoAcceso);
    });

    test('Wi-Fi gana a Ethernet y a nombres desconocidos', () {
      final d = elegirDireccionMesa([
        i('eth0', ['192.168.1.5']),
        i('extrano0', ['192.168.1.6']),
        i('Wi-Fi', ['192.168.1.7']),
      ]);
      expect(d!.ip, '192.168.1.7');
      expect(
        elegirDireccionMesa([
          i('extrano0', ['192.168.1.6']),
          i('eth0', ['192.168.1.5']),
        ])!.tipo,
        TipoRed.ethernet,
      );
    });

    test('descarta loopback, enlace local, IP publica, virtuales y VPN', () {
      expect(
        elegirDireccionMesa([
          i('lo', ['127.0.0.1']),
          i('wlan0', ['169.254.10.1']),
          i('wlan1', ['8.8.8.8']),
          i('docker0', ['172.17.0.1']),
          i('vEthernet (WSL)', ['172.20.0.1']),
          i('tun0', ['10.8.0.2']),
          i('rmnet0', ['10.0.0.9']),
        ]),
        isNull,
      );
    });

    test('solo IPv4 privadas con ultimo octeto utilizable', () {
      expect(esPrivadaIPv4('10.0.0.1'), isTrue);
      expect(esPrivadaIPv4('172.16.0.1'), isTrue);
      expect(esPrivadaIPv4('172.31.255.1'), isTrue);
      expect(esPrivadaIPv4('172.32.0.1'), isFalse);
      expect(esPrivadaIPv4('192.168.0.1'), isTrue);
      expect(esPrivadaIPv4('192.169.0.1'), isFalse);
      expect(esPrivadaIPv4('fe80::1'), isFalse);
      expect(esPrivadaIPv4('basura'), isFalse);
      // .0 y .255 no pueden ir en un codigo de mesa (octeto 1..254).
      expect(
        elegirDireccionMesa([
          i('wlan0', ['192.168.1.255']),
        ]),
        isNull,
      );
    });

    test('lista vacia: null', () {
      expect(elegirDireccionMesa(const []), isNull);
    });

    test('detectarDireccionMesa no lanza en este equipo', () async {
      final d = await detectarDireccionMesa();
      if (d != null) expect(esPrivadaIPv4(d.ip), isTrue);
    });
  });
}
