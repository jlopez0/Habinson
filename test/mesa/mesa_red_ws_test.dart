// B6.2: la red de sockets de la Mesa (`MesaRedWs`) en 127.0.0.1: abrir una mesa,
// unirse con el codigo completando la subred, con IP/puerto a mano, puertos de
// reserva, rechazos y reconexion automatica. Dart puro. Solo ASCII a proposito.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/client_core.dart';
import 'package:habinson/core/mesa/mesa_red_ws.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/net_info.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/room_code.dart';

final _loopback = InternetAddress.loopbackIPv4;

DireccionMesa _dir(String ip) =>
    DireccionMesa(ip: ip, interfaz: 'wlan0', tipo: TipoRed.wifi);

/// Cuatro puertos seguidos libres en el rango alto.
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
      // otra base
    } finally {
      for (final s in tomados) {
        await s.close();
      }
    }
  }
  fail('no hay 4 puertos seguidos libres');
}

Future<void> esperar(bool Function() cond, {String que = 'condicion'}) async {
  final fin = DateTime.now().add(const Duration(seconds: 8));
  while (!cond()) {
    if (DateTime.now().isAfter(fin)) fail('no se cumplio: $que');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late int base;
  final abiertas = <MesaAnfitrionAbierto>[];
  final cores = <ClientCore>[];
  final enlaces = <MesaEnlace>[];

  // Anfitrion en 127.0.0.1 (ultimo octeto 1) y puertos propios del test.
  MesaRedWs redAnfitrion({DireccionMesa? Function()? detectar}) => MesaRedWs(
        detectar: () async => detectar != null ? detectar() : _dir('127.0.0.1'),
        direccionDeEscucha: _loopback,
        puerto: base,
        random: Random(3),
      );

  // Invitado: su propia IP esta en la subred 127.0.0.x.
  MesaRedWs redInvitado({String propia = '127.0.0.77'}) => MesaRedWs(
        detectar: () async => _dir(propia),
        puerto: base,
        espera: const Duration(milliseconds: 40),
        ventana: const Duration(milliseconds: 600),
        connectTimeout: const Duration(milliseconds: 500),
      );

  Future<MesaAnfitrionAbierto> abrir({String nombre = 'Luis'}) async {
    final a = await redAnfitrion().abrir(
      nombre: nombre,
      juegos: const {'toy': 1},
      modo: MesaModo.puntos,
    );
    abiertas.add(a);
    return a;
  }

  ClientCore core(RoomCode code, {String nombre = 'Ana'}) {
    final c = ClientCore(code: code, nombre: nombre, juegos: const {'toy': 1});
    cores.add(c);
    return c;
  }

  setUp(() async => base = await _baseLibre());

  tearDown(() async {
    for (final e in enlaces) {
      await e.cerrar();
    }
    for (final c in cores) {
      await c.close();
    }
    for (final a in abiertas) {
      await a.cerrar();
    }
    enlaces.clear();
    cores.clear();
    abiertas.clear();
  });

  group('abrir', () {
    test('sin Wi-Fi: error sinWifi', () async {
      final red = MesaRedWs(detectar: () async => null, puerto: base);
      await expectLater(
        red.abrir(nombre: 'Luis', juegos: const {}, modo: MesaModo.puntos),
        throwsA(isA<MesaRedError>()
            .having((e) => e.motivo, 'motivo', MesaErrorMotivo.sinWifi)),
      );
    });

    test('el codigo lleva el ultimo octeto de la IP y se anuncia la direccion',
        () async {
      final a = await abrir();
      expect(a.session.core.code.lastOctet, 1);
      expect(a.direccion, '127.0.0.1');
    });

    test('puerto ocupado: usa el siguiente y la direccion lo dice', () async {
      final ocupante = await ServerSocket.bind(_loopback, base);
      addTearDown(ocupante.close);
      final a = await abrir();
      expect(a.direccion, '127.0.0.1:${base + 1}');
    });

    test('todos los puertos ocupados: no se pudo abrir', () async {
      final ocupantes = [
        for (var k = 0; k < 3; k++) await ServerSocket.bind(_loopback, base + k),
      ];
      addTearDown(() async {
        for (final s in ocupantes) {
          await s.close();
        }
      });
      await expectLater(
        redAnfitrion()
            .abrir(nombre: 'Luis', juegos: const {}, modo: MesaModo.puntos),
        throwsA(isA<MesaRedError>()
            .having((e) => e.motivo, 'motivo', MesaErrorMotivo.noSePudoAbrir)),
      );
    });
  });

  group('unir', () {
    test('con el codigo: completa la subred con la IP propia y se sienta',
        () async {
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = redInvitado().unir(c, code);
      enlaces.add(e);
      await e.conectar();
      expect(c.estado, ClientEstado.enMesa);
      expect(c.asiento, 's1');
      expect(a.session.mesaInfo.asientos.length, 2);
      expect(e.reconectaSolo, isTrue);
    });

    test('sin Wi-Fi en el invitado: error sinWifi', () async {
      final a = await abrir();
      final code = a.session.core.code;
      final red = MesaRedWs(detectar: () async => null, puerto: base);
      final e = red.unir(core(code), code);
      enlaces.add(e);
      await expectLater(
        e.conectar(),
        throwsA(isA<MesaRedError>()
            .having((x) => x.motivo, 'motivo', MesaErrorMotivo.sinWifi)),
      );
    });

    test('IP escrita a mano, sin mirar la propia', () async {
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = MesaRedWs(detectar: () async => null, puerto: base)
          .unir(c, code, ip: ' 127.0.0.1 ');
      enlaces.add(e);
      await e.conectar();
      expect(c.estado, ClientEstado.enMesa);
    });

    test('IP con puerto: va directa a ese puerto', () async {
      final ocupante = await ServerSocket.bind(_loopback, base);
      addTearDown(ocupante.close);
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = MesaRedWs(detectar: () async => null, puerto: base)
          .unir(c, code, ip: '127.0.0.1:${base + 1}');
      enlaces.add(e);
      await e.conectar();
      expect(c.estado, ClientEstado.enMesa);
    });

    test('anfitrion en el puerto de reserva: lo encuentra', () async {
      final ocupante = await ServerSocket.bind(_loopback, base);
      addTearDown(ocupante.close);
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = redInvitado().unir(c, code);
      enlaces.add(e);
      await e.conectar();
      expect(c.estado, ClientEstado.enMesa);
    });

    test('nadie escucha: no se encuentra la mesa', () async {
      final code = RoomCode.parse('KTR-1')!;
      final e = redInvitado().unir(core(code), code);
      enlaces.add(e);
      await expectLater(
        e.conectar(),
        throwsA(isA<MesaRedError>()
            .having((x) => x.motivo, 'motivo', MesaErrorMotivo.noSeEncuentra)),
      );
    });

    test('letras equivocadas: el anfitrion rechaza con codigo', () async {
      final a = await abrir();
      final real = a.session.core.code;
      final letras = real.letters == 'KTR' ? 'LMN' : 'KTR';
      final mal = RoomCode.parse('$letras-${real.lastOctet}')!;
      final e = redInvitado().unir(core(mal), mal);
      enlaces.add(e);
      await expectLater(
        e.conectar(),
        throwsA(isA<ConexionRechazada>()
            .having((x) => x.motivo, 'motivo', 'codigo')),
      );
    });
  });

  group('reconexion', () {
    test('un corte se recupera solo: reconectando y de nuevo conectado',
        () async {
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = redInvitado().unir(c, code);
      enlaces.add(e);
      await e.conectar();
      final asiento = c.asiento;
      final estados = <MesaEnlaceEstado>[];
      e.estado.listen(estados.add);

      await c.canal!.close();
      await esperar(
        () => estados.contains(MesaEnlaceEstado.reconectando),
        que: 'reconectando',
      );
      await esperar(
        () => estados.contains(MesaEnlaceEstado.conectado) &&
            c.estado == ClientEstado.enMesa,
        que: 'conectado otra vez',
      );
      expect(c.asiento, asiento);
      expect(a.session.mesaInfo.asientos.length, 2);
    });

    test('si el anfitrion no vuelve, pasa a perdido', () async {
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = redInvitado().unir(c, code);
      enlaces.add(e);
      await e.conectar();
      final estados = <MesaEnlaceEstado>[];
      e.estado.listen(estados.add);
      await (a as MesaAnfitrionWs).host.dejarDeEscuchar();
      await c.canal!.close();
      await esperar(
        () => estados.contains(MesaEnlaceEstado.perdido),
        que: 'perdido',
      );
      expect(estados.first, MesaEnlaceEstado.reconectando);
    });

    test('quitado de la mesa: cerrado, sin reintentos', () async {
      final a = await abrir();
      final code = a.session.core.code;
      final c = core(code);
      final e = redInvitado().unir(c, code);
      enlaces.add(e);
      await e.conectar();
      final estados = <MesaEnlaceEstado>[];
      e.estado.listen(estados.add);
      await a.session.quitar(c.asiento!);
      await esperar(
        () => estados.contains(MesaEnlaceEstado.cerrado),
        que: 'cerrado',
      );
      expect(estados, isNot(contains(MesaEnlaceEstado.reconectando)));
    });
  });

  group('IP tecleada (modo avanzado)', () {
    test('IP sola y IP con puerto', () {
      expect(leerDireccionTecleada('192.168.1.37')?.ip, '192.168.1.37');
      expect(leerDireccionTecleada('192.168.1.37')?.puerto, isNull);
      final p = leerDireccionTecleada(' 10.0.0.5:47322 ');
      expect(p?.ip, '10.0.0.5');
      expect(p?.puerto, 47322);
    });

    test('rechaza lo que no es una IP de mesa', () {
      for (final mala in [
        '',
        'abc',
        '192.168.1',
        '192.168.1.0',
        '192.168.1.255',
        '192.168.1.256',
        '192.168.1.1.1',
        '192.168.1.37:',
        '192.168.1.37:80',
        '192.168.1.37:99999',
        '192.168.1.-3',
        '192.168.1.3a',
        '0.0.0.5',
      ]) {
        expect(leerDireccionTecleada(mala), isNull, reason: mala);
      }
    });
  });
}
