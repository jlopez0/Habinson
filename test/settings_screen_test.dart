import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/app/settings_screen.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/settings/settings_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester, Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(home: SettingsScreen()),
    ),
  );
  return c;
}

void main() {
  testWidgets('sin +18 el modo es Puntos y Tragos se ofrece en Ajustes', (tester) async {
    final c = await _pump(tester, {});
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
    expect(find.text('Puntos'), findsOneWidget);
    expect(find.text('Tragos'), findsOneWidget);
    expect(find.text('Retos'), findsNothing);
  });

  testWidgets('Tragos pide confirmación +18; cancelar mantiene Puntos', (tester) async {
    final c = await _pump(tester, {});
    await tester.tap(find.text('Tragos'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('contenido adulto y tragos (alcohol)'), findsOneWidget);
    await tester.tap(find.text('Seguir sin +18'));
    await tester.pumpAndSettle();
    final s = c.read(settingsProvider);
    expect(s.consequenceMode, ConsequenceMode.puntos);
    expect(s.adultConfirmed, isFalse);
  });

  testWidgets('confirmar activa Tragos, y la segunda vez no vuelve a preguntar', (tester) async {
    final c = await _pump(tester, {});
    await tester.tap(find.text('Tragos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tengo 18 o más'));
    await tester.pumpAndSettle();
    var s = c.read(settingsProvider);
    expect(s.consequenceMode, ConsequenceMode.tragos);
    expect(s.adultConfirmed, isTrue);

    await tester.tap(find.text('Puntos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tragos'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    s = c.read(settingsProvider);
    expect(s.consequenceMode, ConsequenceMode.tragos);
  });
}
