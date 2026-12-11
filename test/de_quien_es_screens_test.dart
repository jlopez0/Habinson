import 'dart:math';

import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/consequences/cup_flag.dart';
import 'package:habinson/core/session/session_controller.dart';
import 'package:habinson/core/players/players_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/de_quien_es/de_quien_es_module.dart';
import 'package:habinson/games/de_quien_es/de_quien_es_store.dart';
import 'package:habinson/games/de_quien_es/domain/de_quien_es_engine.dart';
import 'package:habinson/games/de_quien_es/ui/de_quien_es_widgets.dart';
import 'package:habinson/core/content/prompts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _module = DeQuienEsModule();
const _names = ['Ana', 'Luis', 'Eva', 'Pepe'];

/// Pantalla muy alta: con la fuente de test las reglas ocupan varias pantallas y el ListView
/// perezoso no construiría lo que queda debajo.
const _tall = Size(400, 4000);
final _now = DateTime(2026, 12, 10, 22);

const _topics = [
  DqeTopic(id: 't1', level: PromptLevel.suave, text: 'Una manía rara'),
  DqeTopic(id: 't2', level: PromptLevel.suave, text: 'Una canción vergonzosa'),
  DqeTopic(id: 't3', level: PromptLevel.suave, text: 'Un talento inútil'),
];

class _Env {
  _Env(this.c, this.router, this.ids);
  final ProviderContainer c;
  final GoRouter router;
  final Map<String, String> ids; // nombre -> id

  DeQuienEsGame get game => c.read(dqeGameProvider)!.game;
  String nameOf(String id) => ids.entries.firstWhere((e) => e.value == id).key;
}

Future<_Env> _pump(
  WidgetTester tester, {
  List<String> players = _names,
  List<DqeTopic> topics = _topics,
  String location = '/game/de-quien-es',
  Size size = const Size(400, 900),
  double textScale = 1,
  Map<String, Object> prefsInit = const {},
  bool cup = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefsInit);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      sessionClockProvider.overrideWithValue(() => _now),
      cupEnabledProvider.overrideWithValue(cup),
      dqeRandomProvider.overrideWithValue(Random(7)),
      dqeTopicsProvider.overrideWith((ref) async => topics),
    ],
  );
  addTearDown(c.dispose);
  final ids = {for (final n in players) n: c.read(playersProvider.notifier).add(n).id};

  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('MENU')),
        routes: [
          GoRoute(path: 'copa', builder: (_, _) => const Scaffold(body: Text('COPA'))),
          GoRoute(
            path: 'game/de-quien-es',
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Env(c, router, ids);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Cada jugador escribe "secreto de NOMBRE" comprobando que se oculta al guardar.
Future<void> _writeAll(WidgetTester tester, _Env env) async {
  final game = env.game;
  for (final id in game.players) {
    final name = env.nameOf(id);
    expect(find.text('Pasa el móvil a'), findsOneWidget);
    expect(find.text('Soy $name, escribir mi secreto'), findsOneWidget);
    await _tapText(tester, 'Soy $name, escribir mi secreto');
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'secreto de $name');
    await tester.pumpAndSettle();
    final last = id == game.players.last;
    await _tapText(tester, last ? 'Guardar y empezar a leer' : 'Guardar y ocultar');
    // Nada del texto escrito queda en pantalla.
    expect(find.text('secreto de $name'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  }
}

String _currentAuthor(_Env env) =>
    env.game.currentSecret.substring('secreto de '.length);

/// Todo el texto del árbol de semántica (etiquetas, valores, ayudas y tooltips).
String _semanticsText(WidgetTester tester) {
  final buf = StringBuffer();
  void walk(SemanticsNode n) {
    final d = n.getSemanticsData();
    buf.writeln('${d.label} ${d.value} ${d.hint} ${d.tooltip}');
    n.visitChildren((c) {
      walk(c);
      return true;
    });
  }

  walk(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return buf.toString();
}

Future<void> _point(WidgetTester tester, String name) async {
  await tester.tap(find.descendant(of: find.byType(DqeTargetTile), matching: find.text(name)));
  await tester.pumpAndSettle();
  await _tapText(tester, 'Señalar a $name');
}

void main() {
  group('preparación', () {
    testWidgets('las reglas están a la vista, con la norma de reírse y el "por honor"', (tester) async {
      await _pump(tester);
      expect(find.text('Reglas'), findsOneWidget);
      expect(find.textContaining('se ríe o se delata'), findsOneWidget);
      expect(find.textContaining('Se apunta cada uno, por honor'), findsOneWidget);
      expect(find.byTooltip('¿Cómo se juega?'), findsOneWidget);
    });

    testWidgets('con menos de 3 jugadores no se puede empezar', (tester) async {
      await _pump(tester, players: ['Ana', 'Luis']);
      expect(find.text('Elige al menos 3 jugadores'), findsOneWidget);
      final b = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(b.onPressed, isNull);
      await tester.scrollUntilVisible(
        find.textContaining('Hacen falta al menos 3'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Hacen falta al menos 3'), findsOneWidget);
    });

    testWidgets('con más de 10 jugadores tampoco', (tester) async {
      await _pump(tester, players: [for (var i = 1; i <= 11; i++) 'J$i']);
      expect(find.text('Como mucho 10 jugadores'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    });

    testWidgets('sortea un tema y "Otro tema" saca uno distinto', (tester) async {
      await _pump(tester, size: _tall);
      String shown() => [
        for (final t in _topics)
          if (find.text(t.text).evaluate().isNotEmpty) t.text,
      ].single;
      var current = shown();
      for (var i = 0; i < 8; i++) {
        await _tapText(tester, 'Otro tema');
        final next = shown();
        expect(next, isNot(current));
        current = next;
      }
    });

    testWidgets('con un solo tema posible no hay "otro"', (tester) async {
      await _pump(tester, topics: [_topics.first], size: _tall);
      final b = tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Otro tema'));
      expect(b.onPressed, isNull);
    });

    testWidgets('tema libre: la partida empieza sin tema', (tester) async {
      final env = await _pump(tester, size: _tall);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Tema libre'), findsWidgets);
      await _tapText(tester, 'Empezar a escribir');
      expect(env.game.topic, isNull);
      expect(find.text('Pasa el móvil a'), findsOneWidget);
    });

    testWidgets('con tema: la partida empieza con el tema sorteado', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      expect(env.game.topic, isNotNull);
      expect(_topics.map((t) => t.text), contains(env.game.topic));
      await _tapText(tester, 'Soy Ana, escribir mi secreto');
      expect(find.text(env.game.topic!), findsOneWidget);
    });

    testWidgets('el mazo no se enseña hasta que haya más de un nivel', (tester) async {
      await _pump(tester, size: _tall);
      expect(find.text('NIVEL DE LOS TEMAS'), findsNothing);
    });

    testWidgets('con temas de más de un nivel salen los chips de nivel', (tester) async {
      await _pump(
        tester,
        size: _tall,
        topics: [..._topics, const DqeTopic(id: 'p1', level: PromptLevel.picante, text: 'Un tema picante')],
      );
      expect(find.text('NIVEL DE LOS TEMAS'), findsOneWidget);
    });
  });

  group('escribir', () {
    testWidgets('un secreto vacío no se puede guardar', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _tapText(tester, 'Soy Ana, escribir mi secreto');
      var b = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar y ocultar'));
      expect(b.onPressed, isNull);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      b = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar y ocultar'));
      expect(b.onPressed, isNull);
      expect(env.game.writtenCount, 0);
    });

    testWidgets('el campo admite como mucho 140 caracteres', (tester) async {
      await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _tapText(tester, 'Soy Ana, escribir mi secreto');
      await tester.enterText(find.byType(TextField), 'a' * 200);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text.length, 140);
    });

    testWidgets('el campo del secreto no corrige, no sugiere ni aprende', (tester) async {
      await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _tapText(tester, 'Soy Ana, escribir mi secreto');
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.enableIMEPersonalizedLearning, isFalse);
    });

    testWidgets('al guardar se oculta y el siguiente jugador ve su portada, no el texto', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _tapText(tester, 'Soy Ana, escribir mi secreto');
      await tester.enterText(find.byType(TextField), 'secreto de Ana');
      await tester.pumpAndSettle();
      await _tapText(tester, 'Guardar y ocultar');
      expect(find.text('Soy Luis, escribir mi secreto'), findsOneWidget);
      expect(find.text('secreto de Ana'), findsNothing);
      expect(env.game.writtenCount, 1);
      // Luis abre su campo: vacío, sin rastro del anterior.
      await _tapText(tester, 'Soy Luis, escribir mi secreto');
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('tras el último secreto se pasa a leer', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _writeAll(tester, env);
      expect(env.game.phase, DqePhase.reading);
      expect(env.router.state.matchedLocation, '/game/de-quien-es/read');
    });
  });

  group('leer y arbitrar', () {
    Future<_Env> toReading(WidgetTester tester, {bool cup = true}) async {
      final env = await _pump(tester, cup: cup);
      await _tapText(tester, 'Empezar a escribir');
      await _writeAll(tester, env);
      return env;
    }

    testWidgets('el secreto sale sin autor y todos aparecen en la lista', (tester) async {
      final env = await toReading(tester);
      expect(find.text(env.game.currentSecret), findsOneWidget);
      expect(find.text('Secreto 1'), findsOneWidget);
      for (final n in _names) {
        expect(find.text(n), findsOneWidget, reason: n);
      }
      expect(find.textContaining('Sí, era'), findsNothing);
      expect(find.textContaining('No era'), findsNothing);
      // Hasta que se elige a alguien no se puede confirmar.
      expect(find.text('Elige a quién señaláis'), findsOneWidget);
    });

    testWidgets('acierto: dice "Sí, era X" y el autor paga 1', (tester) async {
      final env = await toReading(tester);
      final author = _currentAuthor(env);
      await _point(tester, author);
      expect(find.text('Sí, era $author'), findsOneWidget);
      expect(find.text('ACIERTO'), findsOneWidget);
      expect(find.text('−1 ficha'), findsOneWidget);
    });

    testWidgets('fallo: dice solo "No era X", sin revelar el autor, y la norma por honor', (tester) async {
      final env = await toReading(tester);
      final author = _currentAuthor(env);
      final other = _names.firstWhere((n) => n != author);
      await _point(tester, other);
      expect(find.text('No era $other'), findsOneWidget);
      expect(find.textContaining('Sí, era'), findsNothing);
      expect(find.textContaining('Quienes señalaron a $other: pagan 1 ficha cada uno'), findsOneWidget);
      // El autor no aparece en ningún texto de la pantalla de veredicto.
      expect(find.textContaining('era $author'), findsNothing);
      // Las fichas secretas del autor no se enseñan hasta el final.
      expect(find.textContaining('+2'), findsNothing);
    });

    testWidgets('sin mayoría: "Nadie tenía mayoría" y paga todo el mundo, incluido el autor', (tester) async {
      final env = await toReading(tester);
      await _tapText(tester, 'Sin mayoría');
      expect(find.text('Nadie tenía mayoría'), findsOneWidget);
      expect(
        find.text('Sin mayoría: paga 1 ficha todo el mundo, incluido el autor. Apuntaos vosotros.'),
        findsOneWidget,
      );
      expect(env.game.verdict.kind, DqeVerdictKind.noMajority);
    });

    testWidgets('tras un fallo o sin mayoría el autor no está ni en el texto visible ni en la semántica', (tester) async {
      final handle = tester.ensureSemantics();
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      // Secretos que no llevan el nombre dentro: así el nombre solo podría salir por un fallo.
      final authorOf = <String, String>{};
      for (final (i, id) in env.game.players.indexed) {
        final name = env.nameOf(id);
        await _tapText(tester, 'Soy $name, escribir mi secreto');
        final text = 'frase número ${i + 1}';
        authorOf[text] = name;
        await tester.enterText(find.byType(TextField), text);
        await tester.pumpAndSettle();
        await _tapText(tester, id == env.game.players.last ? 'Guardar y empezar a leer' : 'Guardar y ocultar');
      }
      for (var i = 0; i < _names.length; i++) {
        final author = authorOf[env.game.currentSecret]!;
        final other = _names.firstWhere((n) => n != author);
        if (i.isEven) {
          await _point(tester, other);
          expect(find.text('No era $other'), findsOneWidget);
          // Control: el recorrido de semántica sí ve el veredicto, así que la ausencia del autor vale.
          expect(_semanticsText(tester), contains('No era $other'));
        } else {
          await _tapText(tester, 'Sin mayoría');
          expect(find.text('Nadie tenía mayoría'), findsOneWidget);
          expect(_semanticsText(tester), contains('Nadie tenía mayoría'));
        }
        expect(find.textContaining(author), findsNothing, reason: 'texto visible, secreto $i');
        expect(_semanticsText(tester), isNot(contains(author)), reason: 'semántica, secreto $i');
        await _tapText(tester, i == _names.length - 1 ? 'Ver marcador' : 'Siguiente secreto');
      }
      handle.dispose();
    });

    testWidgets('el secreto sigue visible en el veredicto y el siguiente es otro', (tester) async {
      final env = await toReading(tester);
      final first = env.game.currentSecret;
      await _tapText(tester, 'Sin mayoría');
      expect(find.text(first), findsOneWidget);
      await _tapText(tester, 'Siguiente secreto');
      expect(find.text(first), findsNothing);
      expect(find.text('Secreto 2'), findsOneWidget);
    });

    testWidgets('partida completa: marcador, Copa y secretos borrados', (tester) async {
      final env = await toReading(tester);
      final hits = <String>{};
      for (var i = 0; i < _names.length; i++) {
        final author = _currentAuthor(env);
        if (i == 0) {
          await _point(tester, author);
          hits.add(author);
        } else if (i == 1) {
          await _point(tester, _names.firstWhere((n) => n != author));
        } else {
          await _tapText(tester, 'Sin mayoría');
        }
        await _tapText(tester, i == _names.length - 1 ? 'Ver marcador' : 'Siguiente secreto');
      }
      expect(env.router.state.matchedLocation, '/game/de-quien-es/result');
      expect(find.text('Se acabaron los secretos'), findsOneWidget);
      expect(find.text('−1 ficha'), findsOneWidget);
      expect(find.text('+2 fichas'), findsNWidgets(_names.length - 1));
      // Los secretos ya no están en memoria ni en pantalla.
      expect(env.c.read(dqeGameProvider)!.game.holdsSecrets, isFalse);
      expect(find.textContaining('secreto de'), findsNothing);
      // La Copa recibe las fichas finales una sola vez.
      final events = env.c.read(sessionProvider).events;
      expect(events, hasLength(_names.length));
      expect(events.every((e) => e.gameId == 'de-quien-es'), isTrue);
      expect(events.where((e) => e.delta == -1).map((e) => env.nameOf(e.playerId)), hits);
      expect(find.text('Fichas anotadas en la Copa de la noche.'), findsOneWidget);
      expect(find.text('Ver Copa'), findsOneWidget);
    });

    for (final (mode, legend) in [('retos', true), ('sorbos', true), ('puntos', false)]) {
      testWidgets('el marcador en $mode ${legend ? 'lleva' : 'no lleva'} leyenda de +2 y −1', (tester) async {
        // Sorbos solo existe con el +18 confirmado (si no, vuelve a Fichas).
        final env = await _pump(
          tester,
          prefsInit: {
            'settings.consequenceMode.v1': mode,
            if (mode == 'sorbos') 'settings.adultConfirmed.v1': true,
          },
        );
        await _tapText(tester, 'Empezar a escribir');
        await _writeAll(tester, env);
        for (var i = 0; i < _names.length; i++) {
          await _tapText(tester, 'Sin mayoría');
          await _tapText(tester, i == _names.length - 1 ? 'Ver marcador' : 'Siguiente secreto');
        }
        expect(find.text('Se acabaron los secretos'), findsOneWidget);
        expect(find.textContaining('+2 si no te pillaron'), legend ? findsOneWidget : findsNothing);
        // En Fichas la unidad ya lo dice; en los otros modos, solo el número.
        expect(find.text('+2'), legend ? findsNWidgets(_names.length) : findsNothing);
      });
    }

    testWidgets('con la Copa oculta no se anota ni se habla de ella', (tester) async {
      final env = await toReading(tester, cup: false);
      for (var i = 0; i < _names.length; i++) {
        await _tapText(tester, 'Sin mayoría');
        await _tapText(tester, i == _names.length - 1 ? 'Ver marcador' : 'Siguiente secreto');
      }
      expect(env.c.read(sessionProvider).events, isEmpty);
      expect(find.text('Ver Copa'), findsNothing);
      expect(find.textContaining('Copa'), findsNothing);
      expect(find.text('+2 fichas'), findsNWidgets(_names.length));
    });

    testWidgets('en Retos todo va en retos, sin fichas', (tester) async {
      final env = await _pump(tester, prefsInit: {'settings.consequenceMode.v1': 'retos'});
      expect(find.textContaining('ficha'), findsNothing);
      await _tapText(tester, 'Empezar a escribir');
      await _writeAll(tester, env);
      final author = _currentAuthor(env);
      await _point(tester, _names.firstWhere((n) => n != author));
      expect(find.textContaining('les toca un reto suave a cada uno'), findsOneWidget);
      expect(find.textContaining('ficha'), findsNothing);
    });
  });

  group('salir y estados vacíos', () {
    testWidgets('salir pide confirmación, "Seguir" se queda y "Salir" borra la partida', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      expect(find.text('Pasa el móvil a'), findsOneWidget);

      // Botón solo con icono: tiene etiqueta accesible.
      final handle = tester.ensureSemantics();
      final node = tester.getSemantics(find.byTooltip('Salir de la partida'));
      expect(node.tooltip, 'Salir de la partida');
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();

      await tester.tap(find.byTooltip('Salir de la partida'));
      await tester.pumpAndSettle();
      expect(find.text('¿Salir de la partida?'), findsOneWidget);
      await _tapText(tester, 'Seguir');
      expect(find.text('Pasa el móvil a'), findsOneWidget);

      // Atrás del sistema (también el predictivo): mismo diálogo.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('¿Salir de la partida?'), findsOneWidget);
      await _tapText(tester, 'Salir');
      expect(env.router.state.matchedLocation, '/');
      expect(env.c.read(dqeGameProvider), isNull);
    });

    testWidgets('salir a mitad de lectura también borra los secretos', (tester) async {
      final env = await _pump(tester);
      await _tapText(tester, 'Empezar a escribir');
      await _writeAll(tester, env);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tapText(tester, 'Salir');
      expect(env.c.read(dqeGameProvider), isNull);
    });

    for (final path in ['write', 'read', 'result']) {
      testWidgets('sin partida, /$path no enseña nada y ofrece preparar una', (tester) async {
        await _pump(tester, location: '/game/de-quien-es/$path');
        expect(find.text('Aquí no hay ningún secreto guardado.'), findsOneWidget);
        await _tapText(tester, 'Preparar partida');
        expect(find.text('Reglas'), findsOneWidget);
      });
    }
  });

  group('letra grande', () {
    testWidgets('sin desbordes con letra 2.0 en 320x568 durante toda la partida (10 jugadores)', (tester) async {
      final names = [for (var i = 1; i <= 10; i++) 'Jugadora $i'];
      final env = await _pump(
        tester,
        players: names,
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'Empezar a escribir');
      for (final id in env.game.players) {
        final name = env.nameOf(id);
        await _tapText(tester, 'Soy $name, escribir mi secreto');
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byType(TextField), 'secreto de $name y algo largo para que ocupe varias lineas con letra grande');
        await tester.pump();
        await _tapText(tester, id == env.game.players.last ? 'Guardar y empezar a leer' : 'Guardar y ocultar');
        expect(tester.takeException(), isNull);
      }
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'Sin mayoría');
      expect(tester.takeException(), isNull);
      for (var i = 0; i < names.length; i++) {
        await _tapText(tester, i == names.length - 1 ? 'Ver marcador' : 'Siguiente secreto');
        expect(tester.takeException(), isNull);
        if (i < names.length - 1) await _tapText(tester, 'Sin mayoría');
      }
      expect(find.text('Se acabaron los secretos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
