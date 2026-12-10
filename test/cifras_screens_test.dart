// Pantallas y partida del juego de cifras en un móvil (A3.2): humo de cada
// pantalla en los tres modos con jugadores falsos, sin desbordes a letra 2.0
// en 320x568, sin mecánicas de apuesta en Retos y sin secretos en "pasa el
// móvil".
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/audio/app_sound.dart';
import 'package:habinson/core/consequences/consequence_banner.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/players/players_controller.dart';
import 'package:habinson/core/session/session_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/cifras_deck_provider.dart';
import 'package:habinson/games/cifras/cifras_module.dart';
import 'package:habinson/games/cifras/cifras_store.dart';
import 'package:habinson/games/cifras/cifras_texts.dart';
import 'package:habinson/games/cifras/domain/cifras_scoring.dart';
import 'package:habinson/games/cifras/domain/cifras_table.dart';
import 'package:habinson/games/cifras/ui/cifras_number_input.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sin plugin de audio en el test (con turnos reales fallaría al abrir el canal).
class _SinSonido implements SoundBackend {
  @override
  Future<void> play(AppSound sound) async {}

  @override
  Future<void> preload(AppSound sound) async {}
}

final _now = DateTime(2026, 12, 2, 22);
const _module = CifrasModule();
const _names = ['Ana', 'Luis', 'Eva'];

/// Cartas de prueba: todas en escala log, con valores entre 7.000.321 y
/// 7.019.321 (así "7 millones" siempre clava y "1" siempre es lo más lejano).
CifraItem _item(int i, {bool estable = false}) => CifraItem(
  id: 'cf_${(i + 1).toString().padLeft(4, '0')}',
  categoria: 'Geografía',
  pregunta: '¿Cuánto es el dato $i?',
  valor: 7000000.0 + i * 1000 + 321,
  unidad: 'habitantes',
  escala: CifraEscala.log,
  decimales: 0,
  fechaDato: '2024',
  estable: estable,
  volatil: CifraVolatil.fijo,
  fuente: 'Fuente de prueba $i',
  url: 'https://example.org/$i',
  verificado: true,
  verificadoEl: DateTime(2026, 12, 2),
);

List<CifraItem> _deck(int n) => [for (var i = 0; i < n; i++) _item(i)];

/// Pantalla del dispositivo y escala de letra con las que se prueba cada flujo.
typedef _Pantalla = ({Size size, double scale, String nombre});
const _pantallas = <_Pantalla>[
  (size: Size(400, 900), scale: 1.0, nombre: '400x900 letra 1.0'),
  (size: Size(320, 568), scale: 2.0, nombre: '320x568 letra 2.0'),
];

const _Pantalla _normal = (size: Size(400, 900), scale: 1.0, nombre: 'normal');

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<String> players = _names,
  ConsequenceMode modo = ConsequenceMode.puntos,
  List<CifraItem>? items,
  String location = '/game/cifras',
  _Pantalla pantalla = _normal,
}) async {
  tester.view.physicalSize = pantalla.size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  AppSoundService.useBackend(_SinSonido());

  SharedPreferences.setMockInitialValues({
    'settings.consequenceMode.v1': modo.name,
    if (modo == ConsequenceMode.sorbos) 'settings.adultConfirmed.v1': true,
  });
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      sessionClockProvider.overrideWithValue(() => _now),
      cifrasRandomProvider.overrideWithValue(Random(7)),
      cifrasDeckProvider.overrideWith(
        (ref) async => CifrasDeck(
          version: 1,
          revisado: '2026-12-02',
          items: items ?? _deck(20),
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  for (final n in players) {
    c.read(playersProvider.notifier).add(n);
  }

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('MENU')),
        routes: [
          GoRoute(
            path: 'game/cifras',
            builder: (context, _) => _module.buildEntry(context),
            routes: _module.subRoutes,
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        routerConfig: router,
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(pantalla.scale)),
          child: child!,
        ),
      ),
    ),
  );
  await _settle(tester);
  return c;
}

/// Deja pasar las animaciones y los futuros del transporte, y falla si algo
/// desbordó o lanzó.
Future<void> _settle(WidgetTester tester) async {
  // El transporte local emite por streams que el reloj falso del test no
  // despierta solo (con el bucle real de la app sí): se les da un turno real.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  // Sin repintar, la posición del elemento recién desplazado aún es la vieja.
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  // Con letra grande la lista de la preparación no construye lo que queda fuera.
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  }
  await _tap(tester, f);
}

/// Teclea [digitos] en el teclado propio de la entrada numérica.
Future<void> _teclear(WidgetTester tester, String digitos) async {
  for (final d in digitos.split('')) {
    await _tap(tester, find.widgetWithText(InkWell, d));
  }
}

/// Un turno de M1: destapa, teclea y confirma.
Future<void> _responder(
  WidgetTester tester,
  String nombre, {
  required String digitos,
  bool millon = false,
}) async {
  await _tapText(tester, CifrasTexts.soyResponder(nombre));
  expect(find.text(CifrasTexts.datoDe('2024')), findsOneWidget);
  await _teclear(tester, digitos);
  if (millon) await _tapText(tester, '× millón');
  await _tapText(tester, CifrasNumberInputTexts.confirmar);
}

String _valorTexto(CifraItem i) => CifrasTexts.cifraConUnidad(
  i.valor,
  unidad: i.unidad,
  decimales: i.decimales,
  escala: i.escala,
  abreviar: false,
);

void main() {
  group('módulo', () {
    test('se registra como "cifras", sin Copa y en los tres modos', () {
      expect(_module.id, 'cifras');
      expect(_module.path, '/game/cifras');
      expect(_module.scoresCup, isFalse);
      for (final m in ConsequenceMode.values) {
        expect(_module.availableIn(m), isTrue);
      }
      expect(_module.subRoutes.whereType<GoRoute>().map((r) => r.path), ['play', 'result']);
    });

    test('en Retos no se ofrecen las mecánicas de apuesta', () {
      expect(CifrasMecanica.disponiblesEn(ConsequenceMode.retos).where((m) => m.apuesta), isEmpty);
    });
  });

  group('preparación', () {
    for (final modo in ConsequenceMode.values) {
      testWidgets('humo en ${modo.name}: regla del modo y mecánicas', (tester) async {
        await _pump(tester, modo: modo);
        expect(find.text(CifrasTexts.reglaGeneral(modo)), findsOneWidget);
        // _SectionTitle pinta los títulos en mayúsculas.
        expect(find.text(CifrasTexts.quienJuega.toUpperCase()), findsOneWidget);
        for (final m in CifrasMecanica.disponiblesEn(modo)) {
          expect(
            find.widgetWithText(ChoiceChip, CifrasTexts.mecanicaNombre(m)),
            findsOneWidget,
            reason: '${m.name} en ${modo.name}',
          );
        }
        // Las apuestas (M4 y M5) no existen todavía y en Retos no se ofrecerán nunca.
        expect(find.textContaining('Horquilla'), findsNothing);
        expect(find.textContaining('Carrera de cifras'), findsNothing);
        expect(find.text(CifrasTexts.empezar), findsOneWidget);
      });
    }

    testWidgets('con 2 jugadores el farol no se puede elegir y se dice por qué', (tester) async {
      await _pump(tester, players: ['Ana', 'Luis']);
      final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'El farol'));
      expect(chip.onSelected, isNull);
      expect(find.textContaining(CifrasTexts.necesita(3)), findsOneWidget);
    });

    testWidgets('con 2 jugadores fuera de Fichas avisa de que A ojo solo suma al mejor', (tester) async {
      for (final modo in [ConsequenceMode.retos, ConsequenceMode.sorbos]) {
        await _pump(tester, players: ['Ana', 'Luis'], modo: modo);
        expect(
          find.text(CifrasTexts.avisoPocosJugadores(modo, CifrasMecanica.aOjo, 2)!),
          findsOneWidget,
          reason: modo.name,
        );
      }
    });

    testWidgets('el aviso de 2 jugadores no sale en Fichas ni con 3 jugadores', (tester) async {
      final aviso = CifrasTexts.avisoPocosJugadores(ConsequenceMode.retos, CifrasMecanica.aOjo, 2)!;
      await _pump(tester, players: ['Ana', 'Luis']);
      expect(find.text(aviso), findsNothing);
      await _pump(tester, modo: ConsequenceMode.retos);
      expect(find.text(aviso), findsNothing);
    });

    testWidgets('el aviso de 2 jugadores desaparece al elegir Más o menos', (tester) async {
      await _pump(tester, players: ['Ana', 'Luis'], modo: ConsequenceMode.retos);
      final aviso = CifrasTexts.avisoPocosJugadores(ConsequenceMode.retos, CifrasMecanica.aOjo, 2)!;
      expect(find.text(aviso), findsOneWidget);
      await _tap(tester, find.widgetWithText(ChoiceChip, CifrasTexts.mecanicaNombre(CifrasMecanica.masMenos)));
      expect(find.text(aviso), findsNothing);
    });

    testWidgets('con un solo jugador no se puede empezar', (tester) async {
      await _pump(tester, players: ['Ana']);
      final boton = find.widgetWithText(FilledButton, CifrasTexts.eligeAlMenos(2));
      expect(boton, findsOneWidget);
      expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    });

    testWidgets('mazo agotado: avisa y no deja empezar', (tester) async {
      await _pump(tester, items: const []);
      final boton = find.widgetWithText(FilledButton, CifrasTexts.sinCartas);
      expect(boton, findsOneWidget);
      expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    });

    testWidgets('sin cuadra solo se juega a viva voz y sin puntos', (tester) async {
      await _pump(tester, players: const []);
      expect(find.text(CifrasTexts.formaCuadra), findsOneWidget);
      // El aviso queda bajo "Cómo se responde": la lista no lo construye hasta verlo.
      await tester.scrollUntilVisible(
        find.text(CifrasTexts.sinCuadra),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(CifrasTexts.sinCuadra), findsOneWidget);
      final secreto = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, CifrasTexts.enSecreto));
      expect(secreto.onSelected, isNull);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, CifrasTexts.empezar)).onPressed, isNotNull);
    });

    for (final pt in _pantallas) {
      testWidgets('sin desbordes: ${pt.nombre}', (tester) async {
        for (final modo in ConsequenceMode.values) {
          await _pump(tester, modo: modo, pantalla: pt);
        }
      });
    }
  });

  group('A ojo en secreto (pasar el móvil)', () {
    for (final modo in ConsequenceMode.values) {
      for (final pt in _pantallas) {
        testWidgets('${modo.name}, ${pt.nombre}: de la carta al revelado', (tester) async {
          await _pump(tester, modo: modo, pantalla: pt);
          await _tapText(tester, CifrasTexts.empezar);

          // Tapado: solo el nombre; la carta no se ve.
          expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);
          expect(find.textContaining('Dato de'), findsNothing);

          await _responder(tester, 'Ana', digitos: '1');
          // El móvil pasa a Luis y la cifra de Ana no se ve.
          expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);
          expect(find.textContaining('Dato de'), findsNothing);

          await _responder(tester, 'Luis', digitos: '7', millon: true);
          expect(find.text(CifrasTexts.soyResponder('Eva')), findsOneWidget);
          // Ni la de Ana ni la de Luis aparecen en la pantalla de Eva.
          expect(find.textContaining('7.000.000'), findsNothing);
          expect(find.textContaining('Fuente'), findsNothing);

          await _responder(tester, 'Eva', digitos: '8', millon: true);
          expect(find.text(CifrasTexts.todosHanRespondido), findsOneWidget);
          expect(find.textContaining('Fuente'), findsNothing);
          expect(find.textContaining('7.000.000'), findsNothing);

          await _tapText(tester, CifrasTexts.revelar);
          expect(find.text(CifrasTexts.valorReal.toUpperCase()), findsOneWidget);
          expect(find.textContaining('Fuente: Fuente de prueba'), findsOneWidget);
          expect(find.text(CifrasTexts.clavado), findsOneWidget);
          expect(find.textContaining('7.000.000 habitantes'), findsOneWidget);

          // Ana quedó la más lejos (-1) y Luis clavó (+3).
          final loss = ConsequenceBanner.amountText(resolveLoss(1, modo), inCup: false);
          expect(find.text(loss), findsOneWidget);
          expect(find.text(CifrasTexts.pagan(modo)), findsOneWidget);
          if (modo == ConsequenceMode.puntos) {
            expect(find.text('Suman: Luis (+3)'), findsOneWidget);
          } else {
            expect(find.text('Bien jugado: Luis'), findsOneWidget);
          }

          await _tapText(tester, CifrasTexts.siguienteRonda);
          expect(find.text(CifrasTexts.soyResponder('Ana')), findsOneWidget);
          expect(find.text(CifrasTexts.tituloRonda(2)), findsWidgets);
        });
      }
    }
  });

  group('Más o menos en secreto', () {
    for (final modo in ConsequenceMode.values) {
      for (final pt in _pantallas) {
        testWidgets('${modo.name}, ${pt.nombre}', (tester) async {
          await _pump(tester, modo: modo, pantalla: pt);
          await _tapText(tester, CifrasTexts.mecanicaNombre(CifrasMecanica.masMenos));
          await _tapText(tester, CifrasTexts.empezar);
          for (final n in _names) {
            expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);
            expect(find.text(CifrasTexts.referenciaTitulo.toUpperCase()), findsNothing);
            await _tapText(tester, CifrasTexts.soyResponder(n));
            expect(find.text(CifrasTexts.referenciaTitulo.toUpperCase()), findsOneWidget);
            await _tapText(tester, CifrasTexts.mas);
          }
          expect(find.text(CifrasTexts.todosHanRespondido), findsOneWidget);
          await _tapText(tester, CifrasTexts.revelar);
          expect(find.text(CifrasTexts.valorReal.toUpperCase()), findsOneWidget);
          expect(find.textContaining('Referencia: '), findsOneWidget);
          expect(find.text(CifrasTexts.siguienteRonda), findsOneWidget);
        });
      }
    }
  });

  group('El farol', () {
    for (final modo in ConsequenceMode.values) {
      for (final pt in _pantallas) {
        testWidgets('${modo.name}, ${pt.nombre}: el valor solo lo ve el Sabio', (tester) async {
          final c = await _pump(tester, modo: modo, pantalla: pt);
          await _tapText(tester, CifrasTexts.mecanicaNombre(CifrasMecanica.farol));
          await _tapText(tester, CifrasTexts.empezar);

          var p = c.read(cifrasPartidaProvider)!;
          final item = p.item!;
          final sabio = p.nombre(p.activo!);
          // Tapado: ni la carta ni el valor.
          expect(find.text(CifrasTexts.soySabio(sabio)), findsOneWidget);
          expect(find.textContaining('Dato de'), findsNothing);
          expect(find.textContaining(_valorTexto(item)), findsNothing);

          await _tapText(tester, CifrasTexts.soySabio(sabio));
          expect(find.text(CifrasTexts.eresSabio), findsOneWidget);
          expect(find.textContaining(_valorTexto(item)), findsWidgets);
          await _tap(tester, find.textContaining('Enseñar la verdad'));

          // Los votantes, tapados: sin rastro del Sabio ni del valor.
          for (var i = 0; i < 2; i++) {
            p = c.read(cifrasPartidaProvider)!;
            final votante = p.nombre(p.activo!);
            expect(votante, isNot(sabio));
            expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);
            expect(find.text(CifrasTexts.eresSabio), findsNothing);
            expect(find.textContaining('Enseñar'), findsNothing);
            expect(find.textContaining(_valorTexto(item)), findsNothing);
            await _tapText(tester, CifrasTexts.soyVotar(votante));
            expect(find.text(CifrasTexts.preguntaFarol), findsOneWidget);
            await _tapText(tester, i == 0 ? CifrasTexts.verdad : CifrasTexts.farol);
          }

          expect(find.text(CifrasTexts.todosHanRespondido), findsOneWidget);
          await _tapText(tester, CifrasTexts.revelar);
          expect(find.text(CifrasTexts.sabioEnsenoFarol(sabio, false)), findsOneWidget);
          expect(find.text(CifrasTexts.pagan(modo)), findsOneWidget);
          expect(find.text(CifrasTexts.siguienteRonda), findsOneWidget);
        });
      }
    }
  });

  group('A viva voz', () {
    testWidgets('carta estable: dice "Dato estable" y no la fecha', (tester) async {
      await _pump(tester, items: [for (var i = 0; i < 20; i++) _item(i, estable: true)]);
      await _tapText(tester, CifrasTexts.aVivaVoz);
      await _tapText(tester, CifrasTexts.empezar);
      expect(find.text(CifrasTexts.datoEstable), findsOneWidget);
      expect(find.textContaining('Dato de'), findsNothing);
      await _tapText(tester, CifrasTexts.revelarValor);
      expect(find.textContaining('Dato de'), findsNothing);
    });

    for (final modo in ConsequenceMode.values) {
      for (final pt in _pantallas) {
        testWidgets('${modo.name}, ${pt.nombre}: A ojo sin teclear', (tester) async {
          await _pump(tester, modo: modo, pantalla: pt);
          await _tapText(tester, CifrasTexts.aVivaVoz);
          await _tapText(tester, CifrasTexts.empezar);

          expect(find.text(CifrasTexts.decididAVivaVoz), findsOneWidget);
          expect(find.textContaining('Dato de'), findsOneWidget);
          expect(find.textContaining('Fuente'), findsNothing);
          await _tapText(tester, CifrasTexts.revelarValor);

          expect(find.text(CifrasTexts.valorReal.toUpperCase()), findsOneWidget);
          // Hasta elegir quién se acercó más no se puede anotar.
          final bloqueado = find.widgetWithText(FilledButton, CifrasTexts.eligeAlMenosUno);
          expect(tester.widget<FilledButton>(bloqueado).onPressed, isNull);

          await _tap(tester, find.widgetWithText(FilterChip, 'Ana').first); // más cerca
          await _tap(tester, find.widgetWithText(FilterChip, 'Eva').at(1)); // más lejos
          await _tapText(tester, CifrasTexts.anotar);

          final loss = ConsequenceBanner.amountText(resolveLoss(1, modo), inCup: false);
          expect(find.text(loss), findsOneWidget);
          if (modo == ConsequenceMode.puntos) {
            expect(find.text('Suman: Ana (+2)'), findsOneWidget);
          } else {
            expect(find.text('Bien jugado: Ana'), findsOneWidget);
          }
          await _tapText(tester, CifrasTexts.siguienteRonda);
          expect(find.text(CifrasTexts.revelarValor), findsOneWidget);
        });
      }
    }

    for (final modo in ConsequenceMode.values) {
      testWidgets('${modo.name}: Más o menos hasta el resultado final', (tester) async {
        await _pump(tester, modo: modo, items: _deck(2));
        await _tapText(tester, CifrasTexts.mecanicaNombre(CifrasMecanica.masMenos));
        await _tapText(tester, CifrasTexts.aVivaVoz);
        await _tapText(tester, CifrasTexts.empezar);

        for (var ronda = 1; ronda <= 2; ronda++) {
          await _tapText(tester, CifrasTexts.revelarValor);
          // Nadie falló: se anota sin marcar a nadie.
          await _tapText(tester, CifrasTexts.anotar);
          expect(find.text(CifrasTexts.nadiePaga(modo)), findsOneWidget);
          await _tapText(tester, ronda == 2 ? CifrasTexts.verResultado : CifrasTexts.siguienteRonda);
        }

        expect(find.text(CifrasTexts.finDePartida), findsOneWidget);
        expect(find.text(CifrasTexts.mejorOjo(_names)), findsOneWidget);
        if (modo == ConsequenceMode.puntos) {
          expect(find.text(CifrasTexts.totalFichas(2)), findsNWidgets(3));
        } else {
          // Fuera de Fichas no se habla de fichas (D19).
          expect(find.textContaining('ficha'), findsNothing);
        }
        for (final n in _names) {
          expect(find.text(n), findsOneWidget);
        }
        await _tapText(tester, CifrasTexts.menu);
        expect(find.text('MENU'), findsOneWidget);
      });
    }

    testWidgets('sin cuadra: cartas y valores, sin puntos', (tester) async {
      final c = await _pump(tester, players: const [], items: _deck(2));
      await _tapText(tester, CifrasTexts.empezar);
      expect(find.text(CifrasTexts.instruccionSinCuadra), findsOneWidget);
      await _tapText(tester, CifrasTexts.revelarValor);
      expect(find.text(CifrasTexts.valorReal.toUpperCase()), findsOneWidget);
      expect(find.text(CifrasTexts.anotar), findsNothing);
      await _tapText(tester, CifrasTexts.siguienteCarta);
      await _tapText(tester, CifrasTexts.revelarValor);
      await _tapText(tester, CifrasTexts.verResultado);
      expect(find.text(CifrasTexts.finSinCuadra), findsOneWidget);
      expect(find.text(CifrasTexts.clasificacion.toUpperCase()), findsNothing);
      expect(c.read(cifrasPartidaProvider)!.terminada, isTrue);
    });
  });

  group('salir y estados vacíos', () {
    testWidgets('atrás pide confirmación; "Seguir" mantiene la partida y "Salir" la olvida', (tester) async {
      final c = await _pump(tester);
      await _tapText(tester, CifrasTexts.empezar);
      expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);

      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text(CifrasTexts.salirTitulo), findsOneWidget);
      await _tapText(tester, CifrasTexts.seguir);
      expect(find.text(CifrasTexts.pasaElMovil), findsOneWidget);
      expect(c.read(cifrasPartidaProvider), isNotNull);

      await tester.binding.handlePopRoute();
      await _settle(tester);
      await _tapText(tester, CifrasTexts.salir);
      expect(find.text('MENU'), findsOneWidget);
      expect(c.read(cifrasPartidaProvider), isNull);
    });

    testWidgets('sin partida (p. ej. tras reabrir) se ofrece preparar una', (tester) async {
      await _pump(tester, location: '/game/cifras/play');
      expect(find.text(CifrasTexts.sinPartida), findsOneWidget);
      await _tapText(tester, CifrasTexts.prepararPartida);
      expect(find.text(CifrasTexts.empezar), findsOneWidget);
    });

    testWidgets('el resultado sin partida también ofrece preparar una', (tester) async {
      await _pump(tester, location: '/game/cifras/result');
      expect(find.text(CifrasTexts.sinPartida), findsOneWidget);
    });
  });

  group('almacén de la partida', () {
    Future<ProviderContainer> contenedor({
      List<String> players = _names,
      ConsequenceMode modo = ConsequenceMode.puntos,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionClockProvider.overrideWithValue(() => _now),
          cifrasRandomProvider.overrideWithValue(Random(3)),
        ],
      );
      addTearDown(c.dispose);
      for (final n in players) {
        c.read(playersProvider.notifier).add(n);
      }
      return c;
    }

    Future<CifrasInicio> empezar(
      ProviderContainer c, {
      CifrasMecanica mecanica = CifrasMecanica.aOjo,
      bool rapido = false,
      List<CifraItem>? items,
      ConsequenceMode modo = ConsequenceMode.puntos,
      int? jugadores,
    }) {
      final todos = c.read(playersProvider);
      return c.read(cifrasPartidaProvider.notifier).empezar(
        jugadores: jugadores == null ? todos : todos.take(jugadores).toList(),
        setup: CifrasSetup(mecanica: mecanica, rapido: rapido),
        modo: modo,
        items: items ?? _deck(10),
      );
    }

    test('no arranca con pocos jugadores, sin cartas o con el farol sin cuadra', () async {
      final c = await contenedor();
      expect(await empezar(c, jugadores: 1), CifrasInicio.pocosJugadores);
      expect(await empezar(c, items: const []), CifrasInicio.sinCartas);
      expect(await empezar(c, mecanica: CifrasMecanica.farol, jugadores: 2), CifrasInicio.pocosJugadores);
      expect(c.read(cifrasPartidaProvider), isNull);

      final vacio = await contenedor(players: const []);
      expect(await empezar(vacio, mecanica: CifrasMecanica.farol), CifrasInicio.pocosJugadores);
      expect(await empezar(vacio, rapido: true), CifrasInicio.ok);
      expect(vacio.read(cifrasPartidaProvider)!.rapida!.sinCuadra, isTrue);
    });

    test('el móvil pasa de asiento en asiento y se tapa en cada paso', () async {
      final c = await contenedor();
      expect(await empezar(c), CifrasInicio.ok);
      final store = c.read(cifrasPartidaProvider.notifier);
      final ids = [for (final p in c.read(playersProvider)) p.id];

      var p = c.read(cifrasPartidaProvider)!;
      expect([p.activo, p.tapado, p.view!.ronda], [ids[0], true, 1]);
      store.destapar();
      expect(c.read(cifrasPartidaProvider)!.tapado, isFalse);

      await store.responder(5000000);
      p = c.read(cifrasPartidaProvider)!;
      expect([p.activo, p.tapado], [ids[1], true]);
      expect(p.view!.yo, ids[1]);
      expect(p.view!.miRespuesta, isNull, reason: 'la cifra de Ana no llega a la vista de Luis');

      await store.responder(6000000);
      await store.responder(8000000);
      p = c.read(cifrasPartidaProvider)!;
      expect(p.tapado, isFalse, reason: 'ya solo falta revelar');
      expect(p.view!.puedeRevelar, isTrue);

      await store.revelar();
      p = c.read(cifrasPartidaProvider)!;
      expect(p.view!.fase, CifrasFase.revelado);
      expect(p.view!.revelacion!.respuestas.length, 3);
      expect(p.item, isNotNull);

      await store.continuar();
      p = c.read(cifrasPartidaProvider)!;
      expect([p.view!.ronda, p.activo, p.tapado], [2, ids[0], true]);
    });

    test('una acción repetida o fuera de fase no rompe nada', () async {
      final c = await contenedor();
      await empezar(c);
      final store = c.read(cifrasPartidaProvider.notifier);
      await store.revelar(); // faltan respuestas
      await store.continuar(); // fase incorrecta
      await store.votarFarol(VotoFarol.verdad); // otra mecánica
      expect(c.read(cifrasPartidaProvider)!.view!.fase, CifrasFase.respuestas);
    });

    test('partida completa de El farol: rota el Sabio y llega al final', () async {
      final c = await contenedor();
      await empezar(c, mecanica: CifrasMecanica.farol, items: _deck(10));
      final store = c.read(cifrasPartidaProvider.notifier);
      final sabios = <String>[];
      var vueltas = 0;
      while (!c.read(cifrasPartidaProvider)!.terminada) {
        if (++vueltas > 200) fail('la partida no termina');
        final p = c.read(cifrasPartidaProvider)!;
        final v = p.view!;
        if (v.fase == CifrasFase.eleccion) {
          sabios.add(p.activo!);
          await store.elegirFarol(false);
        } else if (v.fase == CifrasFase.respuestas && v.pendientes.isNotEmpty) {
          await store.votarFarol(VotoFarol.verdad);
        } else if (v.fase == CifrasFase.respuestas) {
          await store.revelar();
        } else {
          await store.continuar();
        }
      }
      expect(sabios.length, 8);
      expect(sabios.take(3).toSet().length, 3);
      expect(c.read(cifrasPartidaProvider)!.view!.fin, CifrasFin.completada);
    });

    test('salir olvida la partida', () async {
      final c = await contenedor();
      await empezar(c);
      c.read(cifrasPartidaProvider.notifier).salir();
      expect(c.read(cifrasPartidaProvider), isNull);
    });

    test('a viva voz: pregunta, valor, resultado', () async {
      final c = await contenedor();
      await empezar(c, rapido: true);
      final store = c.read(cifrasPartidaProvider.notifier);
      final ids = [for (final p in c.read(playersProvider)) p.id];
      expect(c.read(cifrasPartidaProvider)!.rapido, isTrue);
      store.anotar({ids[0]: 2}); // fuera de fase: se ignora
      expect(c.read(cifrasPartidaProvider)!.rapida!.fase.name, 'pregunta');
      store.revelarValor();
      store.anotar({ids[0]: 2, ids[2]: -1});
      final r = c.read(cifrasPartidaProvider)!.rapida!;
      expect(r.fase.name, 'resultado');
      expect(r.totales, {ids[0]: 2, ids[1]: 0, ids[2]: -1});
    });

    test('Sorbos sin edad confirmada se juega en Fichas', () async {
      SharedPreferences.setMockInitialValues({'settings.consequenceMode.v1': 'sorbos'});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      expect(c.read(cifrasModoProvider), ConsequenceMode.puntos);
    });

    test('la configuración se guarda y se lee igual; datos raros no la rompen', () async {
      final s = const CifrasSetup(
        playerIds: {'a', 'b'},
        mecanica: CifrasMecanica.farol,
        rondas: 12,
        rapido: true,
      );
      final copia = CifrasSetup.fromJson(s.toJson());
      expect(copia.playerIds, {'a', 'b'});
      expect([copia.mecanica, copia.rondas, copia.rapido], [CifrasMecanica.farol, 12, true]);
      final rara = CifrasSetup.fromJson({'mecanica': 'x', 'rondas': 99, 'players': [1, 'a']});
      expect([rara.mecanica, rara.rondas, rara.playerIds], [CifrasMecanica.aOjo, 8, {'a'}]);
    });
  });
}
