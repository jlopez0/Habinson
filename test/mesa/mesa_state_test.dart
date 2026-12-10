// B6.1: logica pura del controlador de la Mesa (modo, token de 2 h, motivos).
// Dart puro: lo ejecuta tools/dart_test_puro.ps1. Solo ASCII a proposito.
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/protocol.dart';

void main() {
  group('modoDeMesa (D31: solo Fichas y Retos)', () {
    test('puntos y retos se respetan', () {
      expect(modoDeMesa(ConsequenceMode.puntos), MesaModo.puntos);
      expect(modoDeMesa(ConsequenceMode.retos), MesaModo.retos);
    });

    test('sorbos se trata como Fichas', () {
      expect(modoDeMesa(ConsequenceMode.sorbos), MesaModo.puntos);
    });

    test('solo sorbos pide el aviso de que la mesa abre en Fichas', () {
      expect(mesaAvisaFichas(ConsequenceMode.sorbos), isTrue);
      expect(mesaAvisaFichas(ConsequenceMode.puntos), isFalse);
      expect(mesaAvisaFichas(ConsequenceMode.retos), isFalse);
    });
  });

  group('MesaTokenGuardado', () {
    final ahora = DateTime.utc(2026, 12, 9, 12);

    test('vale 2 horas justas y ni un segundo mas', () {
      final t = MesaTokenGuardado.nuevo(token: 'abc', codigo: 'KTR-37', ahora: ahora);
      expect(kMesaTokenTtl, const Duration(hours: 2));
      expect(t.vigente(ahora), isTrue);
      expect(t.vigente(ahora.add(const Duration(hours: 1, minutes: 59))), isTrue);
      expect(t.vigente(ahora.add(const Duration(hours: 2))), isFalse);
      expect(t.vigente(ahora.add(const Duration(hours: 3))), isFalse);
    });

    test('se guarda y se lee igual', () {
      final t = MesaTokenGuardado.nuevo(token: 'abc', codigo: 'KTR-37', ahora: ahora);
      final leido = MesaTokenGuardado.decode(t.encode());
      expect(leido, isNotNull);
      expect(leido!.token, 'abc');
      expect(leido.codigo, 'KTR-37');
      expect(leido.expiraEn, t.expiraEn);
    });

    test('lo ilegible o incompleto no rompe: devuelve null', () {
      expect(MesaTokenGuardado.decode(null), isNull);
      expect(MesaTokenGuardado.decode(''), isNull);
      expect(MesaTokenGuardado.decode('no es json'), isNull);
      expect(MesaTokenGuardado.decode('[1,2]'), isNull);
      expect(MesaTokenGuardado.decode('{"token":"a"}'), isNull);
      expect(
        MesaTokenGuardado.decode('{"token":1,"codigo":"KTR-37","expira":5}'),
        isNull,
      );
    });

    test('no guarda nada que no sea el token, el codigo y la caducidad', () {
      final t = MesaTokenGuardado.nuevo(token: 'abc', codigo: 'KTR-37', ahora: ahora);
      expect(t.encode(), isNot(contains('nombre')));
      expect(t.encode().contains('Ana'), isFalse);
    });
  });

  group('motivoDeRechazo', () {
    test('traduce el wire del anfitrion', () {
      expect(motivoDeRechazo('version'), MesaErrorMotivo.version);
      expect(motivoDeRechazo('llena'), MesaErrorMotivo.mesaLlena);
      expect(motivoDeRechazo('en_partida'), MesaErrorMotivo.enPartida);
      expect(motivoDeRechazo('codigo'), MesaErrorMotivo.codigoEquivocado);
      expect(motivoDeRechazo('espera'), MesaErrorMotivo.demasiadosIntentos);
      expect(motivoDeRechazo('sin_conexion'), MesaErrorMotivo.noSeEncuentra);
    });

    test('lo desconocido es otro', () {
      expect(motivoDeRechazo('nombre_invalido'), MesaErrorMotivo.otro);
    });
  });

  group('MesaCierre.deMotivo', () {
    test('quitado, mesa cerrada y conexion perdida', () {
      expect(MesaCierre.deMotivo('quitado'), MesaCierre.quitado);
      expect(MesaCierre.deMotivo('mesa_cerrada'), MesaCierre.mesaCerrada);
      expect(MesaCierre.deMotivo('conexion_perdida'), MesaCierre.conexionPerdida);
    });

    test('un fallo de protocolo se trata como conexion perdida', () {
      expect(MesaCierre.deMotivo('protocolo'), MesaCierre.conexionPerdida);
    });

    test('cualquier otro motivo de fin cuenta como mesa cerrada', () {
      expect(MesaCierre.deMotivo('lo_que_sea'), MesaCierre.mesaCerrada);
    });
  });
}
