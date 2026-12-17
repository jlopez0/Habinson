import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/home_screen.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/consequences/cup_flag.dart';
import 'package:habinson/core/settings/settings_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
  Size size = const Size(800, 3000),
  double textScale = 1.0,
  bool cup = false,
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      cupEnabledProvider.overrideWithValue(cup),
    ],
  );
  addTearDown(c.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: const MaterialApp(home: HomeScreen()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('home: sin adultConfirmed solo sale Puntos, sin nada de beber', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Puntos'), findsOneWidget);
    expect(find.text('Tragos'), findsNothing);
    expect(find.text('Retos'), findsNothing);
    // Nada de beber en la primera pantalla.
    expect(find.textContaining('sorbo'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
    expect(
      find.text('Sin alcohol. Se suma y se resta por honor.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'home: con adultConfirmed Tragos es el modo por defecto y no pide el +18',
    (tester) async {
      final c = await _pump(
        tester,
        prefsValues: {'settings.adultConfirmed.v1': true},
      );
      expect(find.text('Tragos'), findsOneWidget);
      expect(find.text('Puntos'), findsOneWidget);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
      expect(
        find.text('Solo +18. Un trago es un sorbo y siempre vale agua.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Puntos'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
      expect(
        find.text('Sin alcohol. Se suma y se resta por honor.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Tragos'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
    },
  );

  testWidgets('home: Tragos guardado sin adultConfirmed se queda en Puntos', (
    tester,
  ) async {
    await _pump(tester, prefsValues: {'settings.consequenceMode.v1': 'tragos'});
    expect(find.text('Tragos'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
  });

  testWidgets('home: Sorbos o Retos guardados con +18 migran a Tragos', (
    tester,
  ) async {
    for (final viejo in ['sorbos', 'retos']) {
      final c = await _pump(
        tester,
        prefsValues: {
          'settings.adultConfirmed.v1': true,
          'settings.consequenceMode.v1': viejo,
        },
      );
      expect(
        c.read(settingsProvider).consequenceMode,
        ConsequenceMode.tragos,
        reason: viejo,
      );
    }
  });

  testWidgets('home: orden de los carteles y sin Copa ni insignias', (
    tester,
  ) async {
    await _pump(tester);
    final titles = [
      'Carrera de caballos',
      '¿Quién es más probable?',
      'Yo nunca',
      'El Infiltrado',
      '¿De quién es?',
      '¿Qué preferirías?',
      'Abecedario',
      'Trivia',
      'Geografía',
      'Cifras Locas',
    ];
    expect([for (final g in gameModules) g.title], titles);
    // En pantalla van agrupados por familias (D37).
    final enPantalla = [
      'Carrera de caballos',
      'El Infiltrado',
      '¿Quién es más probable?',
      'Yo nunca',
      '¿De quién es?',
      '¿Qué preferirías?',
      'Abecedario',
      'Trivia',
      'Geografía',
      'Cifras Locas',
    ];
    final ys = [for (final t in enPantalla) tester.getTopLeft(find.text(t)).dy];
    expect(ys, [...ys]..sort());
    expect(find.text('Copa de la noche'), findsNothing);
    expect(find.text('Ver Copa'), findsNothing);
    expect(find.textContaining('Cuentan'), findsNothing);
    // La Copa está oculta por defecto (D26): ni icono ni entrada en la home.
    expect(find.byTooltip('Copa de la noche'), findsNothing);
  });

  testWidgets('home: con la Copa activada (flag) vuelve el icono de la Copa', (
    tester,
  ) async {
    await _pump(tester, cup: true);
    expect(find.byTooltip('Copa de la noche'), findsOneWidget);
  });

  for (final adult in [false, true]) {
    testWidgets('home: sin desbordes con letra 2.0 en 320x568 (+18: $adult)', (
      tester,
    ) async {
      await _pump(
        tester,
        prefsValues: {if (adult) 'settings.adultConfirmed.v1': true},
        size: const Size(320, 568),
        textScale: 2.0,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Puntos'), findsOneWidget);
    });
  }

  carreraEnTodosLosModosTests();
}

void carreraEnTodosLosModosTests() {
  testWidgets('home: la Carrera es la primera en Puntos y en Tragos', (
    tester,
  ) async {
    await _pump(tester);
    expect(gamesFor(ConsequenceMode.puntos).first.id, 'carrera');
    expect(find.text('Carrera de caballos'), findsOneWidget);
    await _pump(tester, prefsValues: {'settings.adultConfirmed.v1': true});
    expect(gamesFor(ConsequenceMode.tragos).first.id, 'carrera');
    expect(find.text('Carrera de caballos'), findsOneWidget);
  });
}
