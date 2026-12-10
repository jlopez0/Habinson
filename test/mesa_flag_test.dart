import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/app/home_screen.dart';
import 'package:habinson/app/mesa_game_screen.dart';
import 'package:habinson/app/router.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_flag.dart';
import 'package:habinson/core/mesa/mesa_red_memoria.dart';
import 'package:habinson/core/mesa/mesa_state.dart' show PantallaEncendida;
import 'package:habinson/core/mesa/mesa_texts.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/core/mesa/ui/mesa_entry_screen.dart';
import 'package:habinson/core/mesa/ui/mesa_join_screen.dart';
import 'package:habinson/core/mesa/ui/mesa_juegos.dart';
import 'package:habinson/core/mesa/ui/mesa_lobby_screen.dart';
import 'package:habinson/core/settings/onboarding_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/game_module.dart';
import 'package:habinson/games/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// B6.3: la Mesa está tras `kMesaEnabled` (false por defecto). Apagada no hay entrada en la
/// home y `/mesa*` redirige a `/`; encendida, la entrada y las rutas existen.
class _PantallaFalsa implements PantallaEncendida {
  @override
  Future<void> encender() async {}
  @override
  Future<void> apagar() async {}
}

Future<ProviderContainer> _boot(
  WidgetTester tester, {
  required bool mesa,
  String path = '/',
}) async {
  SharedPreferences.setMockInitialValues({OnboardingController.welcomeKey: true});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      mesaEnabledProvider.overrideWithValue(mesa),
      mesaRedProvider.overrideWithValue(MesaRedMemoria()),
      pantallaEncendidaProvider.overrideWithValue(_PantallaFalsa()),
      mesaTickProvider.overrideWithValue(const Stream<void>.empty()),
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
  // Sin `pumpAndSettle`: las pantallas de la Mesa pueden tener indicadores de espera.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  return c;
}

String _location(ProviderContainer c) =>
    c.read(routerProvider).routeInformationProvider.value.uri.path;

class _JuegoDePrueba extends GameModule {
  const _JuegoDePrueba(this.id, this._game);

  @override
  final String id;
  final TableGame<dynamic, dynamic, dynamic>? _game;

  @override
  String get title => 'Prueba $id';
  @override
  String get subtitle => '';
  @override
  Color get color => const Color(0xFF000000);
  @override
  Widget buildEntry(BuildContext context) => const SizedBox();
  @override
  TableGame<dynamic, dynamic, dynamic>? get tableGame => _game;
}

class _ReglasVacias extends TableGame<int, int, int> {
  @override
  String get gameId => 'con-mesa';
  @override
  int get version => 3;
  @override
  int start(TableConfig c, List<Seat> seats, _) => 0;
  @override
  int apply(int s, SeatId by, int action) => s;
  @override
  int onSeatGone(int s, SeatId seat) => s;
  @override
  int viewFor(int s, SeatId seat) => s;
  @override
  Object? actionToJson(int a) => {'t': 'x'};
  @override
  int actionFromJson(Object? json) => 0;
  @override
  Object? viewToJson(int v) => v;
  @override
  int viewFromJson(Object? json) => 0;
}

void main() {
  test('la Mesa está apagada por defecto', () {
    expect(kMesaEnabled, isFalse);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(mesaEnabledProvider), isFalse);
  });

  group('apagada', () {
    testWidgets('la home no tiene la entrada de la Mesa', (tester) async {
      await _boot(tester, mesa: false);
      expect(tester.takeException(), isNull);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text(MesaTexts.entradaTitulo), findsNothing);
    });

    for (final ruta in const [
      '/mesa',
      '/mesa/unirse',
      '/mesa/sala',
      '/mesa/juego/cifras',
    ]) {
      testWidgets('$ruta vuelve a la home', (tester) async {
        final c = await _boot(tester, mesa: false, path: ruta);
        expect(tester.takeException(), isNull);
        expect(_location(c), '/');
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(MesaEntryScreen), findsNothing);
        expect(find.byType(MesaJoinScreen), findsNothing);
        expect(find.byType(MesaLobbyScreen), findsNothing);
        expect(find.byType(MesaGameScreen), findsNothing);
      });
    }
  });

  group('encendida', () {
    testWidgets('la home tiene la entrada y lleva a la previa', (tester) async {
      final c = await _boot(tester, mesa: true);
      expect(find.text(MesaTexts.entradaTitulo), findsOneWidget);
      await tester.tap(find.text(MesaTexts.entradaTitulo));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(MesaEntryScreen), findsOneWidget);
      // `push` no cambia la URL del router: la ruta empujada es la última de la pila.
      expect(
        c.read(routerProvider).routerDelegate.currentConfiguration.last
            .matchedLocation,
        '/mesa',
      );
    });

    testWidgets('/mesa abre la previa', (tester) async {
      final c = await _boot(tester, mesa: true, path: '/mesa');
      expect(tester.takeException(), isNull);
      expect(_location(c), '/mesa');
      expect(find.byType(MesaEntryScreen), findsOneWidget);
    });

    testWidgets('/mesa/unirse abre unirse', (tester) async {
      final c = await _boot(tester, mesa: true, path: '/mesa/unirse');
      expect(tester.takeException(), isNull);
      expect(_location(c), '/mesa/unirse');
      expect(find.byType(MesaJoinScreen), findsOneWidget);
    });

    testWidgets('/mesa/sala no redirige a la home (sin mesa vuelve a la previa)', (
      tester,
    ) async {
      final c = await _boot(tester, mesa: true, path: '/mesa/sala');
      expect(tester.takeException(), isNull);
      expect(_location(c), '/mesa');
      expect(find.byType(MesaEntryScreen), findsOneWidget);
    });

    testWidgets('/mesa/juego/:id abre la partida (marcador si el juego no existe)', (
      tester,
    ) async {
      final c = await _boot(tester, mesa: true, path: '/mesa/juego/nada');
      expect(tester.takeException(), isNull);
      expect(_location(c), '/mesa/juego/nada');
      expect(find.byType(MesaGameScreen), findsOneWidget);
      expect(find.text(MesaTexts.salirDeLaMesa), findsOneWidget);
    });
  });

  group('GameModule.tableGame', () {
    test('el registro solo declara tableGame con el mismo id que su módulo', () {
      for (final g in gameModules) {
        final t = g.tableGame;
        if (t != null) expect(t.gameId, g.id);
      }
    });

    test('mesaJuegosDe solo incluye los juegos con reglas de mesa', () {
      final juegos = mesaJuegosDe([
        _JuegoDePrueba('sin-mesa', null),
        _JuegoDePrueba('con-mesa', _ReglasVacias()),
      ]);
      expect([for (final j in juegos) j.id], ['con-mesa']);
      expect(juegos.single.nombre, 'Prueba con-mesa');
      expect(juegos.single.version, 3);
      expect(mesaJuegosInstalados(juegos), {'con-mesa': 3});
    });

    test('mesaJuegosProvider sale del registro', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(mesaJuegosProvider).length, mesaJuegosDe(gameModules).length);
    });
  });
}
