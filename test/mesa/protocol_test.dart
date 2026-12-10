import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/protocol.dart';

String fixture(String nombre) =>
    File('test/mesa/fixtures/$nombre.json').readAsStringSync().trim();

Uint8List utf8Bytes(String s) => Uint8List.fromList(utf8.encode(s));

Map<String, dynamic> obj(String s) => jsonDecode(s) as Map<String, dynamic>;

const pk = 'AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=';

String sobre(String t, Map<String, Object?> b, {Object? p = 1, Object? s = 0}) =>
    jsonEncode({'p': p, 't': t, 's': s, 'b': b});

void main() {
  group('fixtures congeladas (se siguen leyendo)', () {
    test('hola', () {
      final e = decodeClear(fixture('hola'));
      final m = e.msg as Hola;
      expect(m.app, '1.2.0+7');
      expect(m.protos, [1]);
      expect(m.cs, [1]);
      expect(m.pk, pk);
    });

    test('clave', () {
      final m = decodeClear(fixture('clave')).msg as Clave;
      expect(m.cs, 1);
      expect(m.pk, pk);
    });

    test('rechazo con cada motivo', () {
      expect((decodeClear(fixture('rechazo_llena')).msg as Rechazo).motivo,
          RechazoMotivo.llena);
      expect((decodeClear(fixture('rechazo_codigo')).msg as Rechazo).motivo,
          RechazoMotivo.codigo);
    });

    test('presentar con y sin token', () {
      final a = decodeSecure(utf8Bytes(fixture('presentar'))).msg as Presentar;
      expect(a.nombre, 'Ana');
      expect(a.token, 'tok-123');
      expect(a.juegos, {'cifras': 1, 'infiltrado': 1});
      final b = decodeSecure(utf8Bytes(fixture('presentar_sin_token'))).msg
          as Presentar;
      expect(b.token, isNull);
    });

    test('accion, adios, bienvenida', () {
      final a = decodeSecure(utf8Bytes(fixture('accion'))).msg as Accion;
      expect(a.id, '11111111-2222-3333-4444-555555555555');
      expect(a.juego, 'cifras');
      expect(a.gv, 1);
      expect(a.tipoAccion, 'responder');
      expect(a.datos, {'valor': 42});
      expect(decodeSecure(utf8Bytes(fixture('adios'))).msg, isA<Adios>());
      final b =
          decodeSecure(utf8Bytes(fixture('bienvenida'))).msg as Bienvenida;
      expect(b.asiento, 's2');
      expect(b.token, 'tok-123');
    });

    test('mesa, vista, error_accion, quitado, fin', () {
      final m = decodeSecure(utf8Bytes(fixture('mesa'))).msg as MesaInfo;
      expect(m.asientos, hasLength(2));
      expect(m.asientos[1].nombre, 'Luis');
      expect(m.asientos[1].conectado, isFalse);
      expect(m.juegosComunes, ['cifras']);
      expect(m.modo, MesaModo.retos);

      final v = decodeSecure(utf8Bytes(fixture('vista'))).msg as Vista;
      expect(v.juego, 'cifras');
      expect(v.gv, 1);
      expect(v.n, 7);
      expect(v.fase, 'jugando');
      expect(v.publico, {'ronda': 2});
      expect(v.privado, {
        'mia': [1, 2, 3]
      });

      final e =
          decodeSecure(utf8Bytes(fixture('error_accion'))).msg as ErrorAccion;
      expect(e.motivo, 'fuera_de_turno');
      expect(decodeSecure(utf8Bytes(fixture('quitado'))).msg, isA<Quitado>());
      expect((decodeSecure(utf8Bytes(fixture('fin'))).msg as Fin).motivo,
          'mesa_cerrada');
    });

    test('seq se lee del sobre', () {
      expect(decodeSecure(utf8Bytes(fixture('vista'))).seq, 2);
    });

    test('ida y vuelta: encode reproduce el JSON congelado', () {
      for (final n in ['hola', 'clave', 'rechazo_llena', 'rechazo_codigo']) {
        final e = decodeClear(fixture(n));
        expect(obj(encodeClear(e.msg, seq: e.seq)), obj(fixture(n)), reason: n);
      }
      for (final n in [
        'presentar',
        'presentar_sin_token',
        'accion',
        'adios',
        'bienvenida',
        'mesa',
        'mesa_en_partida',
        'vista',
        'error_accion',
        'quitado',
        'fin',
      ]) {
        final e = decodeSecure(utf8Bytes(fixture(n)));
        final bytes = encodeSecure(e.msg, seq: e.seq);
        expect(obj(utf8.decode(bytes)), obj(fixture(n)), reason: n);
      }
    });
  });

  group('ida y vuelta', () {
    test('mensajes en claro', () {
      final msgs = <MesaMessage>[
        const Hola(app: '1.0.0+1', protos: [1], cs: [1], pk: pk),
        const Clave(cs: 1, pk: pk),
        for (final m in RechazoMotivo.values) Rechazo(m),
      ];
      for (final m in msgs) {
        final e = decodeClear(encodeClear(m, seq: 4));
        expect(e.msg, m);
        expect(e.seq, 4);
      }
    });

    test('mensajes cifrados', () {
      final msgs = <MesaMessage>[
        const Presentar(nombre: 'Ana', juegos: {'cifras': 1}),
        const Presentar(nombre: 'Ana', token: 't', juegos: {}),
        const Accion(
            id: 'x', juego: 'cifras', gv: 1, tipoAccion: 'r', datos: {'a': 1}),
        const Adios(),
        const Bienvenida(asiento: 's1', token: 't'),
        const MesaInfo(
          asientos: [
            Asiento(id: 's1', nombre: 'Ana', color: 1, conectado: true)
          ],
          juegosComunes: ['cifras'],
          modo: MesaModo.puntos,
        ),
        const Vista(
            juego: 'cifras',
            gv: 1,
            n: 3,
            fase: 'f',
            publico: {'a': 1},
            privado: {}),
        const ErrorAccion(id: 'x', motivo: 'm'),
        const Quitado(),
        const Fin(motivo: 'm'),
      ];
      for (final m in msgs) {
        final e = decodeSecure(encodeSecure(m, seq: 9));
        expect(e.msg, m);
        expect(e.seq, 9);
      }
    });

    test('el sobre lleva p:1 y el tipo', () {
      final o = obj(encodeClear(const Rechazo(RechazoMotivo.version)));
      expect(o['p'], 1);
      expect(o['t'], 'rechazo');
      expect(o['b'], {'motivo': 'version'});
    });
  });

  group('versionado', () {
    test('p desconocido en claro -> versionNoSoportada con la version', () {
      final s = sobre('hola', {'app': 'a', 'protos': [2], 'cs': [2], 'pk': pk},
          p: 2);
      expect(
        () => decodeClear(s),
        throwsA(isA<ProtocolException>()
            .having((e) => e.error, 'error', ProtocolError.versionNoSoportada)
            .having((e) => e.version, 'version', 2)),
      );
    });

    test('p desconocido en cifrado tambien se rechaza', () {
      expect(
        () => decodeSecure(utf8Bytes(sobre('adios', {}, p: 2))),
        throwsA(isA<ProtocolException>().having(
            (e) => e.error, 'error', ProtocolError.versionNoSoportada)),
      );
    });

    test('p no entero o ausente es malformado', () {
      expect(() => decodeClear(sobre('hola', {}, p: '1')),
          throwsA(isA<ProtocolException>()));
      expect(() => decodeClear('{"t":"hola","s":0,"b":{}}'),
          throwsA(isA<ProtocolException>()));
    });

    test('cs:2 en clave se rechaza (suite no soportada)', () {
      expect(
        () => decodeClear(sobre('clave', {'cs': 2, 'pk': pk})),
        throwsA(isA<ProtocolException>().having(
            (e) => e.error, 'error', ProtocolError.suiteNoSoportada)),
      );
    });

    test('hola sin cs:1 entre las suites se lee igual (decide el anfitrion)',
        () {
      final m = decodeClear(
              sobre('hola', {'app': 'a', 'protos': [1, 2], 'cs': [2], 'pk': pk}))
          .msg as Hola;
      expect(m.cs, [2]);
      expect(m.soportaV1, isFalse);
    });

    test('soportaV1 exige protos y cs con 1', () {
      expect(
          const Hola(app: 'a', protos: [1], cs: [1], pk: pk).soportaV1, isTrue);
      expect(const Hola(app: 'a', protos: [2], cs: [1], pk: pk).soportaV1,
          isFalse);
    });
  });

  group('mesa: enPartida y juego (compatible hacia delante)', () {
    test('la fixture antigua sin los campos se lee como sala', () {
      final m = decodeSecure(utf8Bytes(fixture('mesa'))).msg as MesaInfo;
      expect(m.enPartida, isFalse);
      expect(m.juego, isNull);
    });

    test('la fixture nueva trae la partida en marcha y su juego', () {
      final m =
          decodeSecure(utf8Bytes(fixture('mesa_en_partida'))).msg as MesaInfo;
      expect(m.enPartida, isTrue);
      expect(m.juego, 'cifras');
    });

    test('en sala no se emiten los campos nuevos (mismo cuerpo que antes)', () {
      final o = obj(utf8.decode(encodeSecure(const MesaInfo(
          asientos: [], juegosComunes: [], modo: MesaModo.puntos))));
      expect((o['b'] as Map).containsKey('enPartida'), isFalse);
      expect((o['b'] as Map).containsKey('juego'), isFalse);
    });

    test('valores raros se leen como sala', () {
      for (final raro in [1, 'true', null]) {
        final m = decodeSecure(utf8Bytes(sobre('mesa', {
          'asientos': [],
          'juegosComunes': [],
          'modo': 'puntos',
          'enPartida': raro,
          'juego': 5,
        }))).msg as MesaInfo;
        expect(m.enPartida, isFalse, reason: '$raro');
        expect(m.juego, isNull, reason: '$raro');
      }
    });
  });

  group('modo', () {
    for (final raro in ['sorbos', '', 'PUNTOS', 'x']) {
      test('"$raro" se lee como puntos', () {
        final m = decodeSecure(utf8Bytes(sobre('mesa', {
          'asientos': [],
          'juegosComunes': [],
          'modo': raro,
        }))).msg as MesaInfo;
        expect(m.modo, MesaModo.puntos);
      });
    }

    test('modo ausente o no texto se lee como puntos', () {
      expect(
          (decodeSecure(utf8Bytes(
                      sobre('mesa', {'asientos': [], 'juegosComunes': []})))
                  .msg as MesaInfo)
              .modo,
          MesaModo.puntos);
      expect(
          (decodeSecure(utf8Bytes(sobre(
                      'mesa', {'asientos': [], 'juegosComunes': [], 'modo': 3})))
                  .msg as MesaInfo)
              .modo,
          MesaModo.puntos);
    });

    test('el anfitrion solo emite puntos o retos', () {
      expect(MesaModo.values.map((m) => m.name), ['puntos', 'retos']);
      final o = obj(utf8.decode(encodeSecure(
          const MesaInfo(asientos: [], juegosComunes: [], modo: MesaModo.retos))));
      expect(o['b']['modo'], 'retos');
    });
  });

  group('rechazos', () {
    test('los 5 motivos y su texto en el cable', () {
      expect(RechazoMotivo.values.map((m) => m.wire),
          ['version', 'llena', 'en_partida', 'codigo', 'espera']);
    });

    test('motivo desconocido o ausente es un error', () {
      expect(() => decodeClear(sobre('rechazo', {'motivo': 'otro'})),
          throwsA(isA<ProtocolException>()));
      expect(() => decodeClear(sobre('rechazo', {})),
          throwsA(isA<ProtocolException>()));
    });
  });

  group('decodificacion estricta', () {
    test('no es JSON o no es un objeto', () {
      for (final s in ['', 'no json', '[]', '3', 'null']) {
        expect(() => decodeClear(s), throwsA(isA<ProtocolException>()),
            reason: s);
      }
    });

    test('bytes que no son UTF-8', () {
      expect(() => decodeSecure(Uint8List.fromList([0xff, 0xfe, 0x00])),
          throwsA(isA<ProtocolException>()));
    });

    test('tipo desconocido', () {
      expect(
        () => decodeSecure(utf8Bytes(sobre('nuevo', {}))),
        throwsA(isA<ProtocolException>()
            .having((e) => e.error, 'error', ProtocolError.tipoDesconocido)),
      );
    });

    test('canal equivocado: cifrado por el canal en claro y viceversa', () {
      expect(
        () => decodeClear(sobre('presentar', {'nombre': 'a', 'juegos': {}})),
        throwsA(isA<ProtocolException>()
            .having((e) => e.error, 'error', ProtocolError.canalIncorrecto)),
      );
      expect(
        () => decodeSecure(
            utf8Bytes(sobre('rechazo', {'motivo': 'llena'}))),
        throwsA(isA<ProtocolException>()
            .having((e) => e.error, 'error', ProtocolError.canalIncorrecto)),
      );
    });

    test('seq ausente, negativo o no entero', () {
      for (final s in [null, -1, 1.5, '0']) {
        expect(
            () => decodeSecure(utf8Bytes(jsonEncode({
                  'p': 1,
                  't': 'adios',
                  // ignore: use_null_aware_elements
                  if (s != null) 's': s,
                  'b': {},
                }))),
            throwsA(isA<ProtocolException>()),
            reason: '$s');
      }
    });

    test('cuerpo ausente o no objeto', () {
      expect(
          () => decodeSecure(utf8Bytes('{"p":1,"t":"adios","s":0}')),
          throwsA(isA<ProtocolException>()));
      expect(
          () => decodeSecure(utf8Bytes('{"p":1,"t":"adios","s":0,"b":[]}')),
          throwsA(isA<ProtocolException>()));
    });

    test('campos con tipo equivocado o ausentes', () {
      final casos = <String, Map<String, Object?>>{
        'presentar': {'nombre': 3, 'juegos': {}},
        'accion': {'id': 'x', 'juego': 'c', 'gv': '1', 'tipo': 't', 'datos': {}},
        'bienvenida': {'asiento': 's1'},
        'mesa': {'asientos': 'no', 'juegosComunes': []},
        'vista': {'juego': 'c', 'gv': 1, 'n': 1, 'fase': 'f', 'publico': []},
        'error_accion': {'id': 1, 'motivo': 'm'},
        'fin': {},
      };
      casos.forEach((t, b) {
        expect(() => decodeSecure(utf8Bytes(sobre(t.trim(), b))),
            throwsA(isA<ProtocolException>()),
            reason: t);
      });
      expect(
          () => decodeClear(sobre('hola', {'app': 'a', 'protos': 1, 'cs': [1], 'pk': pk})),
          throwsA(isA<ProtocolException>()));
      expect(
          () => decodeClear(sobre('hola', {'app': 'a', 'protos': [1], 'cs': [1]})),
          throwsA(isA<ProtocolException>()));
      expect(() => decodeClear(sobre('clave', {'cs': 1})),
          throwsA(isA<ProtocolException>()));
    });

    test('juegos con version no entera', () {
      expect(
          () => decodeSecure(utf8Bytes(
              sobre('presentar', {'nombre': 'a', 'juegos': {'cifras': 'x'}}))),
          throwsA(isA<ProtocolException>()));
    });

    test('presentar acota juegos, token y nombre de juego', () {
      ProtocolException? mal(Map<String, Object?> b) {
        try {
          decodeSecure(utf8Bytes(sobre('presentar', b)));
        } on ProtocolException catch (e) {
          return e;
        }
        return null;
      }

      expect(mal({'nombre': 'a', 'juegos': {'cifras': 1}}), isNull);
      expect(
        mal({
          'nombre': 'a',
          'juegos': {for (var i = 0; i < kMaxJuegosPresentar + 1; i++) 'j$i': 1},
        })?.error,
        ProtocolError.malformado,
      );
      expect(
        mal({
          'nombre': 'a',
          'juegos': {'j' * (kMaxLongIdJuego + 1): 1},
        })?.error,
        ProtocolError.malformado,
      );
      expect(
        mal({'nombre': 'a', 'token': 't' * (kMaxLongToken + 1), 'juegos': {}})
            ?.error,
        ProtocolError.malformado,
      );
      expect(
        mal({'nombre': 'a', 'token': 't' * kMaxLongToken, 'juegos': {}}),
        isNull,
      );
    });

    test('accion acota la longitud del id', () {
      Object? dec(int n) => decodeSecure(utf8Bytes(sobre('accion', {
            'id': 'i' * n,
            'juego': 'cifras',
            'gv': 1,
            'tipo': 'x',
            'datos': {},
          }))).msg;
      expect(dec(kMaxLongIdAccion), isA<Accion>());
      expect(
        () => dec(kMaxLongIdAccion + 1),
        throwsA(isA<ProtocolException>()
            .having((e) => e.error, 'error', ProtocolError.malformado)),
      );
    });

    test('claves de mas en el cuerpo se ignoran (compatibilidad hacia delante)',
        () {
      final m = decodeSecure(
              utf8Bytes(sobre('quitado', {'extra': 1})))
          .msg;
      expect(m, isA<Quitado>());
    });
  });

  group('normalizarNombre', () {
    test('valido tal cual y recortado de espacios', () {
      expect(normalizarNombre('Ana', {}), 'Ana');
      expect(normalizarNombre('  Ana  ', {}), 'Ana');
    });

    test('vacio o solo espacios -> null', () {
      expect(normalizarNombre('', {}), isNull);
      expect(normalizarNombre('   ', {}), isNull);
    });

    test('16 caracteres vale, 17 se recorta a 16', () {
      expect(normalizarNombre('a' * 16, {}), 'a' * 16);
      expect(normalizarNombre('b' * 17, {}), 'b' * 16);
    });

    test('salto de linea o caracter de control -> null', () {
      expect(normalizarNombre('An\na', {}), isNull);
      expect(normalizarNombre('An\ra', {}), isNull);
      expect(normalizarNombre('An\u0000a', {}), isNull);
      expect(normalizarNombre('An\u0085a', {}), isNull);
      expect(normalizarNombre('An${String.fromCharCode(0x2028)}a', {}), isNull);
    });

    test('caracteres bidi y de ancho cero -> null', () {
      final prohibidos = <int>[
        for (var c = 0x200B; c <= 0x200F; c++) c,
        for (var c = 0x202A; c <= 0x202E; c++) c,
        for (var c = 0x2066; c <= 0x2069; c++) c,
        0xFEFF,
      ];
      for (final c in prohibidos) {
        expect(normalizarNombre('An${String.fromCharCode(c)}a', {}), isNull,
            reason: c.toRadixString(16));
      }
    });

    test('repetido: se anade " 2", luego " 3"', () {
      expect(normalizarNombre('Ana', {'Ana'}), 'Ana 2');
      expect(normalizarNombre('Ana', {'Ana', 'Ana 2'}), 'Ana 3');
    });

    test('repetido sin distinguir mayusculas', () {
      expect(normalizarNombre('ana', {'Ana'}), 'ana 2');
    });

    test('repetido con 16 caracteres sigue cabiendo en 16', () {
      final n = normalizarNombre('c' * 16, {'c' * 16})!;
      expect(n.runes.length, lessThanOrEqualTo(16));
      expect(n.endsWith(' 2'), isTrue);
    });

    test('cuenta caracteres, no unidades UTF-16', () {
      // 16 enes con tilde (el arnes copia los tests sin codificacion UTF-8).
      final enye = String.fromCharCode(0xF1);
      expect(normalizarNombre(enye * 16, {}), enye * 16);
      // Par sustituto (un solo caracter de 2 unidades UTF-16).
      final par = String.fromCharCode(0x1F600);
      expect(normalizarNombre(par * 17, {}), par * 16);
    });
  });
}
