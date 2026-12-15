import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:habinson/app/router.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/game_module.dart';
import 'package:habinson/games/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Juego falso que solo se ofrece en Puntos.
class _SoloPuntos extends GameModule {
  const _SoloPuntos();
  @override
  String get id => 'solo-puntos';
  @override
  String get title => 'Solo puntos';
  @override
  String get subtitle => 'x';
  @override
  Color get color => const Color(0xFF000000);
  @override
  bool availableIn(ConsequenceMode mode) => mode == ConsequenceMode.puntos;
  @override
  Widget buildEntry(BuildContext context) => const Text('ENTRADA-FALSA');
}

void main() {
  const fake = _SoloPuntos();

  test('gamesFor filtra con availableIn', () {
    expect(gamesFor(ConsequenceMode.puntos, modules: const [fake]), [fake]);
    expect(gamesFor(ConsequenceMode.tragos, modules: const [fake]), isEmpty);
    // El registro real se ofrece entero en los dos modos.
    expect(gamesFor(ConsequenceMode.tragos), gameModules);
    expect(gamesFor(ConsequenceMode.puntos), gameModules);
  });

  Future<GoRouter> pumpRouter(WidgetTester tester, ConsequenceMode mode) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = buildRouter(
      isWelcomeSeen: () => true,
      consequenceMode: () => mode,
      modules: const [fake],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    return router;
  }

  String location(GoRouter r) =>
      r.routerDelegate.currentConfiguration.uri.toString();

  testWidgets('la ruta de un juego no disponible redirige a /', (tester) async {
    final router = await pumpRouter(tester, ConsequenceMode.tragos);
    router.go('/game/solo-puntos');
    await tester.pump();
    await tester.pump();
    expect(location(router), '/');
    expect(find.text('ENTRADA-FALSA'), findsNothing);
  });

  testWidgets('la ruta de un juego disponible se abre', (tester) async {
    final router = await pumpRouter(tester, ConsequenceMode.puntos);
    router.go('/game/solo-puntos');
    await tester.pump();
    await tester.pump();
    expect(location(router), '/game/solo-puntos');
    expect(find.text('ENTRADA-FALSA'), findsOneWidget);
  });
}
