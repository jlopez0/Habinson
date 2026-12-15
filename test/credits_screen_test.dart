import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/credits_screen.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    bool adult = false,
  }) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      if (adult) 'settings.adultConfirmed.v1': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: const CreditsScreen(),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'la sección Diseño atribuye Phosphor, tipografías y confetti con enlaces a licencias',
    (tester) async {
      await pump(tester);
      await tester.scrollUntilVisible(
        find.text('Diseño'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Diseño'), findsOneWidget);
      expect(
        find.textContaining('Phosphor Icons (MIT)', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Alfa Slab One', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Figtree', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('SIL Open Font License 1.1', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('confetti (MIT)', findRichText: true),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Ver licencia MIT'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ver licencia SIL OFL 1.1'), findsOneWidget);
      expect(find.text('Ver licencia MIT'), findsOneWidget);
    },
  );

  testWidgets('la baraja enlaza archivos originales y autoría en Commons', (
    tester,
  ) async {
    await pump(tester);
    for (final label in [
      'Ver archivo original en Wikimedia Commons',
      'Ver "Baraja española completa.png"',
      'Autoría: Basquetteur en Commons',
      'Autoría: Germarquezm en Commons',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('conserva atribuciones y aviso legal previos', (tester) async {
    await pump(tester);
    expect(find.text('Baraja española'), findsOneWidget);
    expect(find.text('Ver licencia CC BY-SA 3.0'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Juega con responsabilidad'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // Sin +18 confirmado: texto neutro, sin beber ni agua.
    expect(find.textContaining('Nadie está obligado a nada'), findsOneWidget);
    expect(find.textContaining('beber'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
  });

  testWidgets('con Tragos activo los créditos llevan la moderación de Tragos', (
    tester,
  ) async {
    await pump(tester, adult: true);
    await tester.scrollUntilVisible(
      find.text('Juega con responsabilidad'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Nadie está obligado a beber'), findsOneWidget);
  });

  testWidgets('con letra 2.0 en 320x568 los Créditos no desbordan', (
    tester,
  ) async {
    await pump(tester, scale: 2);
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
  });
}
