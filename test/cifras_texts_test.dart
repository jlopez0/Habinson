// Textos del juego de cifras (A3.2): formato, fechas y criterio de las dos
// capas (D19): fuera de Fichas no se habla de fichas ni de "pagar".
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/cifras_texts.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';

void main() {
  group('fechaLegible', () {
    test('año, mes y día', () {
      expect(CifrasTexts.fechaLegible('2024'), '2024');
      expect(CifrasTexts.fechaLegible('2024-03'), 'marzo de 2024');
      expect(CifrasTexts.fechaLegible('2024-03-05'), '5 de marzo de 2024');
      expect(CifrasTexts.fechaLegible('2023-12-31'), '31 de diciembre de 2023');
    });

    test('lo que no es fecha se devuelve igual y el mes 13 cae al año', () {
      expect(CifrasTexts.fechaLegible('hace poco'), 'hace poco');
      expect(CifrasTexts.fechaLegible('2024-13'), '2024');
    });

    test('"Dato de ..." usa la fecha legible', () {
      expect(CifrasTexts.datoDe('2024-03'), 'Dato de marzo de 2024');
    });

    test('"Dato estable" para las cartas atemporales', () {
      expect(CifrasTexts.datoEstable, 'Dato estable');
    });
  });

  group('cifraConUnidad', () {
    String f(
      double v, {
      String unidad = 'habitantes',
      int decimales = 0,
      CifraEscala escala = CifraEscala.log,
    }) => CifrasTexts.cifraConUnidad(v, unidad: unidad, decimales: decimales, escala: escala);

    test('punto de miles y abreviatura si procede', () {
      expect(f(3500000), '3.500.000 habitantes (3,5 millones)');
      expect(f(112729484), '112.729.484 habitantes');
    });

    test('los años no llevan separador de miles ni abreviatura', () {
      expect(f(1969, unidad: 'años', escala: CifraEscala.lineal), '1969 años');
    });

    test('porcentajes y decimales con coma', () {
      expect(f(45.5, unidad: '%', decimales: 1, escala: CifraEscala.lineal), '45,5 %');
    });

    test('abreviar: false deja solo la cifra entera', () {
      expect(
        CifrasTexts.cifraConUnidad(
          3500000,
          unidad: 'habitantes',
          decimales: 0,
          escala: CifraEscala.log,
          abreviar: false,
        ),
        '3.500.000 habitantes',
      );
    });
  });

  group('criterio de las dos capas', () {
    final fuera = [ConsequenceMode.retos, ConsequenceMode.sorbos];

    test('fuera de Fichas no se habla de fichas ni de pagar', () {
      for (final modo in fuera) {
        final textos = [
          CifrasTexts.reglaGeneral(modo),
          CifrasTexts.ganan(modo),
          CifrasTexts.pagan(modo),
          CifrasTexts.nadiePaga(modo),
          CifrasTexts.gananLinea(modo, {'Ana': 2, 'Luis': -1}),
          for (final m in CifrasMecanica.values) CifrasTexts.mecanicaReglas(m, modo),
        ];
        for (final t in textos) {
          expect(t.toLowerCase(), isNot(contains('ficha')), reason: '$modo: $t');
          expect(t.toLowerCase(), isNot(contains('pagan')), reason: '$modo: $t');
          expect(t.toLowerCase(), isNot(contains(' paga')), reason: '$modo: $t');
        }
      }
    });

    test('en Fichas sí: suman, pagan y números', () {
      const m = ConsequenceMode.puntos;
      expect(CifrasTexts.ganan(m), 'Suman');
      expect(CifrasTexts.pagan(m), 'Pagan');
      expect(CifrasTexts.gananLinea(m, {'Ana': 2, 'Luis': -1, 'Eva': 1}), 'Suman: Ana (+2), Eva (+1)');
      expect(CifrasTexts.gananLinea(m, {'Luis': -1}), isEmpty);
    });

    test('fuera de Fichas quien suma sale sin números', () {
      expect(
        CifrasTexts.gananLinea(ConsequenceMode.retos, {'Ana': 2, 'Luis': -1, 'Eva': 1}),
        'Bien jugado: Ana, Eva',
      );
    });

    test('en Sorbos la regla recuerda "o agua o reto"', () {
      expect(CifrasTexts.reglaGeneral(ConsequenceMode.sorbos), contains('o agua o reto'));
    });

    test('la regla general no promete un tope ni un escalado que el motor no tiene', () {
      // M1, M2 y M3 restan 1 por ronda como mucho; en Retos siempre toca un
      // reto del nivel 1 (no hay "cuanto mas falla, mas picante").
      for (final modo in ConsequenceMode.values) {
        final t = CifrasTexts.reglaGeneral(modo).toLowerCase();
        expect(t, isNot(matches(RegExp(r'\d'))), reason: '$modo: $t');
        expect(t, isNot(contains('hasta')), reason: '$modo: $t');
        expect(t, isNot(contains('cuanto más')), reason: '$modo: $t');
        expect(t, isNot(contains('picante')), reason: '$modo: $t');
      }
    });

    test('la regla general dice lo que hace el motor en cada modo', () {
      expect(CifrasTexts.reglaGeneral(ConsequenceMode.puntos), contains('fichas'));
      expect(CifrasTexts.reglaGeneral(ConsequenceMode.retos), contains('un reto'));
      final sorbos = CifrasTexts.reglaGeneral(ConsequenceMode.sorbos);
      expect(sorbos, contains('sorbos'));
      expect(sorbos, contains('o agua o reto'));
    });

    test('totales en fichas', () {
      expect(CifrasTexts.totalFichas(1), '+1 ficha');
      expect(CifrasTexts.totalFichas(-3), '−3 fichas');
      expect(CifrasTexts.totalFichas(0), '0 fichas');
    });
  });

  group('aviso de pocos jugadores en A ojo', () {
    const aOjo = CifrasMecanica.aOjo;

    test('con 2 jugadores fuera de Fichas avisa de que solo suma el mejor', () {
      for (final modo in [ConsequenceMode.retos, ConsequenceMode.sorbos]) {
        final t = CifrasTexts.avisoPocosJugadores(modo, aOjo, 2);
        expect(t, isNotNull, reason: '$modo');
        expect(t, contains('2 jugadores'));
        expect(t, contains('3 o más'));
        expect(t!.toLowerCase(), isNot(contains('ficha')));
      }
    });

    test('no avisa en Fichas, con 3 o más, con 1 o en las otras mecánicas', () {
      expect(CifrasTexts.avisoPocosJugadores(ConsequenceMode.puntos, aOjo, 2), isNull);
      for (final modo in [ConsequenceMode.retos, ConsequenceMode.sorbos]) {
        expect(CifrasTexts.avisoPocosJugadores(modo, aOjo, 3), isNull);
        expect(CifrasTexts.avisoPocosJugadores(modo, aOjo, 0), isNull);
        expect(CifrasTexts.avisoPocosJugadores(modo, CifrasMecanica.masMenos, 2), isNull);
      }
    });
  });

  test('listaNombres y mejorOjo', () {
    expect(CifrasTexts.listaNombres(['Ana']), 'Ana');
    expect(CifrasTexts.listaNombres(['Ana', 'Luis']), 'Ana y Luis');
    expect(CifrasTexts.listaNombres(['Ana', 'Luis', 'Eva']), 'Ana, Luis y Eva');
    expect(CifrasTexts.mejorOjo(['Ana', 'Luis']), 'Mejor ojo: Ana y Luis');
  });

  test('en Retos nunca se ofrecen mecánicas de apuesta', () {
    final retos = CifrasMecanica.disponiblesEn(ConsequenceMode.retos);
    expect(retos.where((m) => m.apuesta), isEmpty);
    expect(retos, containsAll([CifrasMecanica.aOjo, CifrasMecanica.masMenos, CifrasMecanica.farol]));
    for (final m in CifrasMecanica.values) {
      expect(CifrasTexts.mecanicaNombre(m), isNotEmpty);
    }
  });
}
