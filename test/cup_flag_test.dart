import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/app/cup_screen.dart';
import 'package:habinson/app/home_screen.dart';
import 'package:habinson/app/router.dart';
import 'package:habinson/core/consequences/consequence_banner.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/consequences/cup_flag.dart';
import 'package:habinson/core/settings/onboarding_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/horse_race/race_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// D26: la Copa de la noche está oculta tras `kCupEnabled` (false por defecto). El código, la
/// pantalla y sus tests se conservan; con el flag a true todo vuelve.
Future<ProviderContainer> _boot(
  WidgetTester tester, {
  required bool cup,
  String path = '/',
}) async {
  SharedPreferences.setMockInitialValues({OnboardingController.welcomeKey: true});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      cupEnabledProvider.overrideWithValue(cup),
    ],
  );
  addTearDown(c.dispose);
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  c.read(routerProvider).go(path);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: Consumer(
        builder: (context, ref, _) =>
            MaterialApp.router(routerConfig: ref.watch(routerProvider)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

String _location(ProviderContainer c) =>
    c.read(routerProvider).routeInformationProvider.value.uri.path;

void main() {
  test('la Copa está apagada por defecto', () {
    expect(kCupEnabled, isFalse);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(cupEnabledProvider), isFalse);
  });

  testWidgets('apagada: /copa vuelve a la home y no hay icono de la Copa', (tester) async {
    final c = await _boot(tester, cup: false, path: '/copa');
    expect(tester.takeException(), isNull);
    expect(_location(c), '/');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CupScreen), findsNothing);
    expect(find.byTooltip('Copa de la noche'), findsNothing);
  });

  testWidgets('encendida: /copa abre la Copa y la home tiene su icono', (tester) async {
    final c = await _boot(tester, cup: true, path: '/copa');
    expect(_location(c), '/copa');
    expect(find.byType(CupScreen), findsOneWidget);
    c.read(routerProvider).go('/');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Copa de la noche'), findsOneWidget);
  });

  test('los textos de Carrera sin Copa no la nombran', () {
    expect(allInCupNote(ConsequenceMode.puntos, inCup: false), 'Cada All-in vale 10 fichas');
    expect(allInCupNote(ConsequenceMode.puntos), 'En la Copa, cada All-in vale 10 fichas');
    expect(allInCupNote(ConsequenceMode.sorbos, inCup: false), isNull);
    final loss = resolveLoss(2, ConsequenceMode.puntos);
    expect(ConsequenceBanner.amountText(loss, inCup: false), '−2 fichas');
    expect(ConsequenceBanner.amountText(loss), '−2 en la Copa');
  });
}
