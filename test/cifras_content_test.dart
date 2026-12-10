// Parser y contenido del juego de cifras (docs/PLAN_MULTIDISPOSITIVO.md, 1.1 y 1.2).
//
// Primer grupo: el parser con JSON inline. Segundo grupo: el JSON real
// assets/content/es/cifras.json, leido en crudo (si aun no existe o esta vacio,
// el grupo se omite en lugar de fallar).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/games/cifras/cifras_data.dart';

import 'content_test.dart'
    show
        bebidasExactas,
        buscaProhibida,
        explicitasExactas,
        explicitasRaices,
        prohibidasExactas,
        prohibidasRaices;

/// Un item valido en crudo; cada test cambia solo lo que prueba.
Map<String, dynamic> item([Map<String, dynamic> cambios = const {}]) => {
      'id': 'cf_0001',
      'categoria': 'Geografía',
      'pregunta': '¿Cuántos habitantes tenía Filipinas en el censo de 2024?',
      'valor': 112729484,
      'unidad': 'habitantes',
      'escala': 'log',
      'decimales': 0,
      'fecha_dato': '2024-07',
      'volatil': 'anual',
      'fuente': 'Philippine Statistics Authority, censo 2024',
      'url': 'https://psa.gov.ph/',
      'verificado': true,
      'verificado_el': '2026-12-10',
      'grupo': null,
      'nota': 'interno',
      ...cambios,
    };

String raw(List<Map<String, dynamic>> items, {Object? revisado = '2026-12-15', Object? version = 1}) =>
    jsonEncode({
      'version': ?version,
      'revisado': ?revisado,
      'items': items,
    });

/// Quita una clave de un item valido.
Map<String, dynamic> sin(String clave) => item()..remove(clave);

Matcher rechazaCon(String trozo) =>
    throwsA(isA<CifrasFormatException>().having((e) => e.message, 'message', contains(trozo)));

void main() {
  group('parseCifras', () {
    test('lee todos los campos de un item', () {
      final deck = parseCifras(raw([
        item({'grupo': 'poblacion', 'decimales': 2, 'escala': 'lineal', 'volatil': 'vivo'}),
      ]));
      expect(deck.items, hasLength(1));
      final c = deck.items.single;
      expect(c.id, 'cf_0001');
      expect(c.categoria, 'Geografía');
      expect(c.pregunta, startsWith('¿Cuántos habitantes'));
      expect(c.valor, 112729484.0);
      expect(c.unidad, 'habitantes');
      expect(c.escala, CifraEscala.lineal);
      expect(c.decimales, 2);
      expect(c.fechaDato, '2024-07');
      expect(c.volatil, CifraVolatil.vivo);
      expect(c.fuente, 'Philippine Statistics Authority, censo 2024');
      expect(c.url, 'https://psa.gov.ph/');
      expect(c.verificado, isTrue);
      expect(c.verificadoEl, DateTime(2026, 12, 10));
      expect(c.grupo, 'poblacion');
      expect(c.nota, 'interno');
    });

    test('estable es opcional, vale false por defecto y se lee si es true', () {
      expect(parseCifras(raw([item()])).items.single.estable, isFalse);
      expect(parseCifras(raw([item({'estable': null})])).items.single.estable, isFalse);
      expect(parseCifras(raw([item({'estable': false})])).items.single.estable, isFalse);
      expect(parseCifras(raw([item({'estable': true})])).items.single.estable, isTrue);
    });

    test('estable no quita la obligacion de fecha_dato', () {
      expect(() => parseCifras(raw([sin('fecha_dato')..['estable'] = true])), rechazaCon('fecha_dato'));
    });

    test('acepta valor decimal, grupo y nota ausentes o nulos', () {
      final c = parseCifras(raw([sin('grupo')..remove('nota')..['valor'] = 36.6])).items.single;
      expect(c.valor, 36.6);
      expect(c.grupo, isNull);
      expect(c.nota, isNull);
    });

    test('expone la cabecera revisado y la version', () {
      final deck = parseCifras(raw([item()], revisado: '2026-12-15'));
      expect(deck.revisado, '2026-12-15');
      expect(deck.fechaRevisado, DateTime(2026, 12, 15));
      expect(deck.version, 1);
    });

    test('solo devuelve los verificados: los demas se descartan', () {
      final deck = parseCifras(raw([
        item({'id': 'cf_0001'}),
        item({'id': 'cf_0002', 'verificado': false, 'verificado_el': null}),
        item({'id': 'cf_0003'}),
        item({'id': 'cf_0004', 'verificado': false, 'verificado_el': null}),
      ]));
      expect(deck.items.map((c) => c.id), ['cf_0001', 'cf_0003']);
      expect(deck.items.every((c) => c.verificado), isTrue);
    });

    test('un mazo sin ningun verificado queda vacio, sin error', () {
      final deck = parseCifras(raw([item({'verificado': false, 'verificado_el': null})]));
      expect(deck.items, isEmpty);
      expect(deck.revisado, '2026-12-15');
    });

    test('items vacio es valido', () {
      expect(parseCifras(raw([])).items, isEmpty);
    });

    test('la lista devuelta no se puede modificar', () {
      final deck = parseCifras(raw([item()]));
      expect(() => deck.items.add(deck.items.first), throwsUnsupportedError);
    });

    test('acepta las diez categorias', () {
      const categorias = [
        'Geografía', 'Deporte', 'Historia', 'Ciencia', 'Cuerpo humano', //
        'Animales', 'Comida', 'Dinero', 'Cultura pop', 'Récords',
      ];
      expect(kCifraCategorias, categorias);
      final deck = parseCifras(raw([
        for (var i = 0; i < categorias.length; i++)
          item({
            'id': 'cf_${(i + 1).toString().padLeft(4, '0')}',
            'categoria': categorias[i],
          }),
      ]));
      expect(deck.items.map((c) => c.categoria), categorias);
    });

    test('fecha_dato admite AAAA, AAAA-MM y AAAA-MM-DD', () {
      for (final f in ['1492', '2024-07', '2024-07-15']) {
        expect(parseCifras(raw([item({'fecha_dato': f})])).items.single.fechaDato, f);
      }
    });

    test('fechaDatoDate y fechaDatoFin parsean la fecha segun su precision', () {
      CifraItem de(String f) => parseCifras(raw([item({'fecha_dato': f})])).items.single;
      expect(de('2024').fechaDatoDate, DateTime(2024, 1, 1));
      expect(de('2024').fechaDatoFin, DateTime(2024, 12, 31));
      expect(de('2024-07').fechaDatoDate, DateTime(2024, 7, 1));
      expect(de('2024-07').fechaDatoFin, DateTime(2024, 7, 31));
      expect(de('2024-02').fechaDatoFin, DateTime(2024, 2, 29));
      expect(de('2024-07-15').fechaDatoDate, DateTime(2024, 7, 15));
      expect(de('2024-07-15').fechaDatoFin, DateTime(2024, 7, 15));
    });

    test('parseCifraFecha devuelve null si la fecha no es valida', () {
      for (final f in ['', 'julio 2024', '2024-13', '2024-02-30', '24-07', '2024-7', '2024-07-15T10:00']) {
        expect(parseCifraFecha(f), isNull, reason: f);
      }
    });

    test('rechaza un id duplicado y lo nombra', () {
      expect(
        () => parseCifras(raw([item({'id': 'cf_0007'}), item({'id': 'cf_0007'})])),
        rechazaCon('cf_0007'),
      );
    });

    test('el id duplicado se detecta aunque uno no este verificado', () {
      expect(
        () => parseCifras(raw([
          item({'id': 'cf_0007'}),
          item({'id': 'cf_0007', 'verificado': false, 'verificado_el': null}),
        ])),
        rechazaCon('duplicado'),
      );
    });

    final invalidos = <String, Map<String, dynamic>>{
      'valor cero': item({'valor': 0}),
      'valor negativo': item({'valor': -5}),
      'valor que no es numero': item({'valor': '112'}),
      'valor nulo': item({'valor': null}),
      'estable que no es bool': item({'estable': 'si'}),
      'categoria fuera de lista': item({'categoria': 'Otros'}),
      'categoria en minusculas': item({'categoria': 'geografía'}),
      'escala fuera de lista': item({'escala': 'cuadrada'}),
      'volatil fuera de lista': item({'volatil': 'raro'}),
      'pregunta sin signo de interrogacion': item({'pregunta': 'Cuantos habitantes tenia Filipinas'}),
      'pregunta que no termina en ?': item({'pregunta': '¿Cuantos habitantes? Filipinas'}),
      'pregunta vacia': item({'pregunta': '  '}),
      'url http': item({'url': 'http://psa.gov.ph/'}),
      'url sin esquema': item({'url': 'psa.gov.ph'}),
      'url vacia': item({'url': ''}),
      'decimales mayor que 2': item({'decimales': 3}),
      'decimales negativos': item({'decimales': -1}),
      'decimales que no son enteros': item({'decimales': 1.5}),
      'fecha_dato con mes 13': item({'fecha_dato': '2024-13'}),
      'fecha_dato en texto': item({'fecha_dato': 'julio de 2024'}),
      'unidad vacia': item({'unidad': ''}),
      'fuente vacia': item({'fuente': ' '}),
      'verificado que no es bool': item({'verificado': 'si'}),
      'verificado sin verificado_el': item({'verificado_el': null}),
      'verificado_el mal formado': item({'verificado_el': '10/12/2026'}),
      'grupo que no es texto': item({'grupo': 3}),
    };
    invalidos.forEach((nombre, malo) {
      test('rechaza: $nombre', () {
        expect(() => parseCifras(raw([malo])), rechazaCon('cf_0001'));
      });
    });

    test('rechaza un id sin formato cf_NNNN y lo nombra', () {
      for (final id in ['cifra1', 'cf_1', 'cf_00001', 'CF_0001', '']) {
        expect(() => parseCifras(raw([item({'id': id})])), rechazaCon('id'), reason: id);
      }
    });

    test('rechaza un campo obligatorio ausente y lo nombra', () {
      for (final campo in [
        'id', 'categoria', 'pregunta', 'valor', 'unidad', 'escala', //
        'decimales', 'fecha_dato', 'volatil', 'fuente', 'url', 'verificado',
      ]) {
        expect(() => parseCifras(raw([sin(campo)])), rechazaCon(campo), reason: campo);
      }
    });

    test('los errores tambien se detectan en items no verificados', () {
      expect(
        () => parseCifras(raw([item({'verificado': false, 'verificado_el': null, 'valor': -1})])),
        rechazaCon('valor'),
      );
    });

    test('rechaza cabecera mala', () {
      expect(() => parseCifras(raw([item()], revisado: null)), rechazaCon('revisado'));
      expect(() => parseCifras(raw([item()], revisado: '15/12/2026')), rechazaCon('revisado'));
      expect(() => parseCifras(raw([item()], revisado: '2026-12')), rechazaCon('revisado'));
      expect(() => parseCifras(raw([item()], version: 2)), rechazaCon('version'));
      expect(() => parseCifras(raw([item()], version: null)), rechazaCon('version'));
    });

    test('rechaza JSON que no es el esperado', () {
      expect(() => parseCifras('[]'), throwsA(isA<CifrasFormatException>()));
      expect(() => parseCifras('{"version": 1, "revisado": "2026-12-15"}'), rechazaCon('items'));
      expect(() => parseCifras('esto no es json'), throwsA(isA<CifrasFormatException>()));
    });
  });

  group('assets/content/es/cifras.json', () {
    const ruta = 'assets/content/es/cifras.json';
    final fichero = File(ruta);
    final hayContenido = fichero.existsSync() && fichero.readAsStringSync().trim().isNotEmpty;
    final motivo = hayContenido ? null : 'cifras.json aun no existe o esta vacio (lo escribe A1.1)';

    Map<String, dynamic> leer() => jsonDecode(fichero.readAsStringSync()) as Map<String, dynamic>;
    List<Map<String, dynamic>> todos() => (leer()['items'] as List).cast<Map<String, dynamic>>();
    List<Map<String, dynamic>> verificados() => todos().where((c) => c['verificado'] == true).toList();
    DateTime revisado() => parseCifraFecha(leer()['revisado'] as String)!;

    test('lo acepta el parser (esquema completo)', () {
      final deck = parseCifras(fichero.readAsStringSync());
      expect(deck.items.length, verificados().length);
    }, skip: motivo);

    test('ids unicos con formato cf_NNNN', () {
      final ids = todos().map((c) => c['id'] as String).toList();
      expect(ids.toSet().length, ids.length, reason: 'ids duplicados');
      for (final id in ids) {
        expect(RegExp(r'^cf_\d{4}$').hasMatch(id), isTrue, reason: 'id con formato raro: $id');
      }
    }, skip: motivo);

    test('fecha_dato <= revisado', () {
      final tope = revisado();
      for (final c in todos()) {
        final f = parseCifraFecha(c['fecha_dato'] as String);
        expect(f, isNotNull, reason: '${c['id']}: fecha_dato "${c['fecha_dato']}"');
        expect(f!.isAfter(tope), isFalse, reason: '${c['id']}: fecha_dato ${c['fecha_dato']} posterior a revisado');
      }
    }, skip: motivo);

    test('vivo es como mucho el 10 % de los verificados', () {
      final ok = verificados();
      final vivos = ok.where((c) => c['volatil'] == 'vivo').length;
      expect(vivos * 10, lessThanOrEqualTo(ok.length), reason: '$vivos vivo de ${ok.length} verificados');
    }, skip: motivo);

    test('vivo no tiene mas de 6 meses de antiguedad respecto a revisado', () {
      final r = revisado();
      final limite = DateTime(r.year, r.month - 6, r.day);
      for (final c in todos().where((c) => c['volatil'] == 'vivo')) {
        final fin = parseCifraFecha(c['fecha_dato'] as String, finDePeriodo: true)!;
        expect(fin.isBefore(limite), isFalse, reason: '${c['id']}: vivo con fecha_dato ${c['fecha_dato']} (limite $limite)');
      }
    }, skip: motivo);

    test('anual no tiene mas de 24 meses de antiguedad respecto a revisado', () {
      final r = revisado();
      final limite = DateTime(r.year, r.month - 24, r.day);
      for (final c in todos().where((c) => c['volatil'] == 'anual')) {
        final fin = parseCifraFecha(c['fecha_dato'] as String, finDePeriodo: true)!;
        expect(fin.isBefore(limite), isFalse, reason: '${c['id']}: anual con fecha_dato ${c['fecha_dato']} (limite $limite)');
      }
    }, skip: motivo);

    test('las cartas de datos atemporales llevan estable: true', () {
      const estables = {
        'cf_0009', 'cf_0010', 'cf_0011', 'cf_0012', //
        'cf_0013', 'cf_0041', 'cf_0042', 'cf_0043', //
        'cf_0044', 'cf_0047', //
        'cf_0048', 'cf_0049', 'cf_0050', 'cf_0051', //
        'cf_0052', 'cf_0057', 'cf_0061', 'cf_0062',
        'cf_0078', 'cf_0079', 'cf_0080', 'cf_0081', //
        'cf_0082', 'cf_0083', 'cf_0084', 'cf_0085',
        'cf_0086', 'cf_0087', 'cf_0088', 'cf_0089',
        'cf_0090', 'cf_0100', 'cf_0101', 'cf_0102',
      };
      final deck = parseCifras(fichero.readAsStringSync());
      final marcadas = {for (final c in deck.items) if (c.estable) c.id};
      expect(marcadas, estables);
    }, skip: motivo);

    test('D33: sin cartas de año historico retiradas ni campo nivel', () {
      const retiradas = {'cf_0007', 'cf_0008', 'cf_0054', 'cf_0055', 'cf_0056'};
      final ids = todos().map((c) => c['id'] as String).toSet();
      expect(ids.intersection(retiradas), isEmpty, reason: 'ids retirados: no se reutilizan');
      for (final c in todos()) {
        expect(c.containsKey('nivel'), isFalse, reason: '${c['id']} aun lleva nivel');
      }
    }, skip: motivo);

    test('lista negra de content_test.dart en pregunta y unidad', () {
      for (final c in todos()) {
        final texto = '${c['pregunta']} ${c['unidad']}';
        final mala = buscaProhibida(texto, prohibidasExactas, prohibidasRaices) ??
            buscaProhibida(texto, bebidasExactas, const []) ??
            buscaProhibida(texto, explicitasExactas, explicitasRaices);
        expect(mala, isNull, reason: '${c['id']}: "$mala" en "$texto"');
      }
    }, skip: motivo);
  });
}
