import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/router.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/settings/onboarding_controller.dart';
import 'package:habinson/core/settings/settings_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
}

Widget _app(ProviderContainer c) => UncontrolledProviderScope(
      container: c,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(routerConfig: ref.watch(routerProvider)),
      ),
    );

void main() {
  test('por defecto no está vista y al marcarla se guarda', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    expect(c.read(onboardingProvider), isFalse);
    c.read(onboardingProvider.notifier).markWelcomeSeen();
    expect(c.read(onboardingProvider), isTrue);
    expect(c.read(sharedPreferencesProvider).getBool('onboarding.welcome.v1'), isTrue);
  });

  test('se recupera el indicador guardado', () async {
    final c = await _container({'onboarding.welcome.v1': true});
    addTearDown(c.dispose);
    expect(c.read(onboardingProvider), isTrue);
  });

  testWidgets('la primera vez sale la bienvenida y tras continuar desaparece', (tester) async {
    final c = await _container({});
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(c));
    await tester.pumpAndSettle();
    expect(find.text('+18'), findsOneWidget);
    // Sin +18 confirmado el texto es neutro: nada de beber ni de agua.
    expect(find.text('Nadie está obligado a nada.'), findsOneWidget);
    expect(find.textContaining('beber'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
    expect(find.byKey(const Key('welcome-privacy')), findsOneWidget);

    await tester.tap(find.byKey(const Key('welcome-continue')));
    await tester.pumpAndSettle();
    expect(find.text('+18'), findsNothing);
    expect(c.read(onboardingProvider), isTrue);
    // "Tengo 18 o más" confirma la edad y deja Tragos activo (D38).
    expect(c.read(settingsProvider).adultConfirmed, isTrue);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
  });

  testWidgets('"Seguir sin +18" en la bienvenida deja Puntos sin confirmar la edad', (
    tester,
  ) async {
    final c = await _container({});
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(c));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-decline')));
    await tester.pumpAndSettle();
    expect(c.read(onboardingProvider), isTrue);
    expect(c.read(settingsProvider).adultConfirmed, isFalse);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
  });

  testWidgets('la bienvenida con Tragos activo lleva la moderación de Tragos', (tester) async {
    final c = await _container({'settings.adultConfirmed.v1': true});
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(c));
    await tester.pumpAndSettle();
    expect(find.text('Nadie está obligado a beber. Siempre vale agua.'), findsOneWidget);
    expect(find.text('Si bebes, no conduzcas.'), findsOneWidget);
  });

  testWidgets('si ya está vista no se muestra', (tester) async {
    final c = await _container({'onboarding.welcome.v1': true});
    addTearDown(c.dispose);
    await tester.pumpWidget(_app(c));
    await tester.pumpAndSettle();
    expect(find.text('+18'), findsNothing);
  });

  test('indicador guardado con tipo equivocado no crashea y vale false', () async {
    final c = await _container({'onboarding.welcome.v1': 'yes'});
    addTearDown(c.dispose);
    expect(c.read(onboardingProvider), isFalse);
  });

  testWidgets('la bienvenida no desborda con letra 2.0 en 320x568', (tester) async {
    final c = await _container({});
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(2.0)),
        child: _app(c),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('+18'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
