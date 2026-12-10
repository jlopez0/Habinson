// B6.2: pantallas de la Mesa (previa, unirse, sala de espera). Humo de cada una
// y letra 2.0 en 320x568 sin desbordes, sobre la red en memoria (sin sockets).
// Importan Flutter: los ejecuta el CI (`flutter test`); el arnes de Dart puro
// los salta. Las operaciones con cifrado real van dentro de `runAsync`.
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_flag.dart';
import 'package:habinson/core/mesa/mesa_red_memoria.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/mesa_texts.dart';
import 'package:habinson/core/mesa/table_game.dart';
import 'package:habinson/core/mesa/ui/mesa_entry_screen.dart';
import 'package:habinson/core/mesa/ui/mesa_join_screen.dart';
import 'package:habinson/core/mesa/ui/mesa_juegos.dart';
import 'package:habinson/core/mesa/ui/mesa_lobby_screen.dart';
import 'package:habinson/core/storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// --- Juego de juguete ------------------------------------------------------------

class ToyGame extends TableGame<int, String, Map<String, Object?>> {
  @override
  String get gameId => 'toy';

  @override
  int get version => 1;

  @override
  int start(TableConfig c, List<Seat> seats, Random rng) => 0;

  @override
  int apply(int s, SeatId by, String action) => s + 1;

  @override
  int onSeatGone(int s, SeatId seat) => s;

  @override
  Map<String, Object?> viewFor(int s, SeatId seat) => {
        'fase': 'jugando',
        'publico': {'count': s},
        'privado': {'yo': seat},
      };

  @override
  Object? actionToJson(String a) => {'t': a};

  @override
  String actionFromJson(Object? json) => (json as Map)['t'] as String;

  @override
  Object? viewToJson(Map<String, Object?> v) => v;

  @override
  Map<String, Object?> viewFromJson(Object? json) =>
      Map<String, Object?>.from(json as Map);
}

class PantallaFalsa implements PantallaEncendida {
  @override
  Future<void> encender() async {}

  @override
  Future<void> apagar() async {}
}

final _juegoToy = MesaJuegoDisponible(
  id: 'toy',
  nombre: 'Juego de prueba',
  version: 1,
  empezar: (c) => c.empezar(ToyGame()),
);

typedef _Pantalla = ({Size size, double scale, String nombre});
const _pantallas = <_Pantalla>[
  (size: Size(400, 900), scale: 1.0, nombre: '400x900 letra 1.0'),
  (size: Size(320, 568), scale: 2.0, nombre: '320x568 letra 2.0'),
];

/// Un movil: su contenedor y su controlador.
class _Movil {
  _Movil(this.container);

  final ProviderContainer container;
  MesaController get ctrl => container.read(mesaControllerProvider.notifier);
  MesaState get estado => container.read(mesaControllerProvider);
}

void main() {
  late MesaRedMemoria red;
  late SharedPreferences prefs;

  Future<_Movil> nuevoMovil({
    ConsequenceMode modo = ConsequenceMode.puntos,
  }) async {
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      mesaEnabledProvider.overrideWithValue(true),
      mesaRedProvider.overrideWithValue(red),
      pantallaEncendidaProvider.overrideWithValue(PantallaFalsa()),
      mesaTickProvider.overrideWithValue(const Stream<void>.empty()),
      mesaJuegosProvider.overrideWithValue([_juegoToy]),
    ]);
    addTearDown(c.dispose);
    c.listen(mesaControllerProvider, (_, _) {});
    return _Movil(c);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    red = MesaRedMemoria();
    addTearDown(() async => red.session?.close());
  });

  /// Deja correr un rato las animaciones (sin `pumpAndSettle`: los indicadores
  /// de espera no terminan) y falla si algo desbordo o lanzo.
  Future<void> asentar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  }

  /// Monta las pantallas de la Mesa con rutas de mentira para `/` y la partida.
  Future<void> montar(
    WidgetTester tester,
    _Movil yo, {
    String inicial = '/mesa',
    _Pantalla pantalla = const (
      size: Size(400, 900),
      scale: 1.0,
      nombre: 'normal',
    ),
  }) async {
    tester.view.physicalSize = pantalla.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: inicial,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('MENU'))),
        GoRoute(path: '/mesa', builder: (_, _) => const MesaEntryScreen()),
        GoRoute(path: '/mesa/unirse', builder: (_, _) => const MesaJoinScreen()),
        GoRoute(path: '/mesa/sala', builder: (_, _) => const MesaLobbyScreen()),
        GoRoute(
          path: '/mesa/juego/:id',
          builder: (_, st) =>
              Scaffold(body: Text('JUEGO ${st.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: yo.container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildAppTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(pantalla.scale)),
            child: child!,
          ),
        ),
      ),
    );
    await asentar(tester);
  }

  /// Corre [f] con tiempo real (cifrado de la red en memoria) y repinta.
  Future<void> real(WidgetTester tester, Future<void> Function() f) async {
    await tester.runAsync(() async {
      await f();
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await red.session?.settled();
      }
    });
    await asentar(tester);
  }

  /// Baja la lista hasta que [f] exista (las listas construyen solo lo que
  /// esta cerca de la pantalla) y lo deja a la vista.
  Future<void> ver(WidgetTester tester, Finder f) async {
    final lista = find.byType(Scrollable).first;
    bool existe() {
      try {
        return f.evaluate().isNotEmpty;
      } on StateError {
        return false; // `.first` sin ningun elemento
      } on RangeError {
        return false; // `.at(n)` sin tantos elementos
      }
    }

    // Primero hacia abajo y, si no esta, hacia arriba.
    for (final dy in [-200.0, 200.0]) {
      for (var i = 0; i < 40 && !existe(); i++) {
        await tester.drag(lista, Offset(0, dy));
        await tester.pump();
      }
    }
    await tester.ensureVisible(f);
    await tester.pump();
  }

  Future<void> tocar(WidgetTester tester, Finder f) async {
    await ver(tester, f);
    await real(tester, () async {
      await tester.tap(f);
    });
  }

  Future<void> escribir(WidgetTester tester, Finder f, String texto) async {
    await ver(tester, f);
    await tester.enterText(f, texto);
    await tester.pump();
  }

  /// Un anfitrion (otro movil) con la mesa abierta.
  Future<_Movil> anfitrionAbierto(WidgetTester tester) async {
    final a = await nuevoMovil();
    await real(tester, () async {
      await a.ctrl.abrir(
        nombre: 'Luis',
        modo: ConsequenceMode.puntos,
        juegos: const {'toy': 1},
      );
    });
    return a;
  }

  Future<_Movil> invitadoSentado(WidgetTester tester, String nombre) async {
    final g = await nuevoMovil();
    await real(tester, () async {
      await g.ctrl.unirse(
        codigo: 'KTR-37',
        nombre: nombre,
        juegos: const {'toy': 1},
      );
    });
    return g;
  }

  group('pantalla previa', () {
    for (final p in _pantallas) {
      testWidgets('humo: que viaja, nombre y botones (${p.nombre})',
          (tester) async {
        final yo = await nuevoMovil();
        await montar(tester, yo, pantalla: p);
        expect(find.text(MesaTexts.previaTitulo), findsOneWidget);
        expect(find.text(MesaTexts.previaPuntos[2]), findsOneWidget);
        await ver(tester, find.text(MesaTexts.abrirMesa));
        expect(find.text(MesaTexts.abrirMesa), findsOneWidget);
        await ver(tester, find.text(MesaTexts.unirmeConCodigo));
        expect(find.text(MesaTexts.unirmeConCodigo), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('abrir sin nombre pide un nombre y no abre nada', (tester) async {
      final yo = await nuevoMovil();
      await montar(tester, yo);
      await tocar(tester, find.text(MesaTexts.abrirMesa));
      expect(find.text(MesaTexts.escribeUnNombre), findsOneWidget);
      expect(yo.estado, isA<MesaSinMesa>());
      expect(red.abiertas, 0);
    });

    for (final p in _pantallas) {
      testWidgets('abrir mesa lleva a la sala con el codigo (${p.nombre})',
          (tester) async {
        final yo = await nuevoMovil();
        await montar(tester, yo, pantalla: p);
        await escribir(tester, find.byType(TextField).first, 'Luis');
        await tocar(tester, find.text(MesaTexts.abrirMesa));
        expect(yo.estado, isA<MesaSala>());
        expect(find.text('KTR-37'), findsOneWidget);
        expect(find.text(MesaTexts.salaTitulo), findsWidgets);
        expect(red.abiertas, 1);
      });
    }

    testWidgets('un fallo de red se explica y se puede reintentar', (tester) async {
      red.falloAlAbrir = const MesaRedError(MesaErrorMotivo.sinWifi);
      final yo = await nuevoMovil();
      await montar(tester, yo);
      await escribir(tester, find.byType(TextField).first, 'Luis');
      await tocar(tester, find.text(MesaTexts.abrirMesa));
      expect(find.text(MesaTexts.sinWifiTitulo), findsOneWidget);
      expect(find.text(MesaTexts.sinWifiAnfitrion), findsOneWidget);
      red.falloAlAbrir = null;
      await tocar(tester, find.text(MesaTexts.reintentar));
      expect(find.text(MesaTexts.abrirMesa), findsOneWidget);
    });

    testWidgets('Sorbos abre en Fichas y la sala lo avisa', (tester) async {
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.sorbos,
          juegos: const {'toy': 1},
        );
      });
      await montar(tester, yo, inicial: '/mesa/sala');
      expect(find.text(MesaTexts.avisoMesaEnFichas), findsOneWidget);
      expect(find.text(MesaTexts.modoNombre(retos: false)), findsOneWidget);
    });
  });

  group('unirse', () {
    for (final p in _pantallas) {
      testWidgets('humo: codigo, nombre, IP avanzada y entrar (${p.nombre})',
          (tester) async {
        final yo = await nuevoMovil();
        await montar(tester, yo, inicial: '/mesa/unirse', pantalla: p);
        expect(find.text(MesaTexts.codigoAyuda), findsOneWidget);
        await ver(tester, find.text(MesaTexts.escribirIp));
        await tocar(tester, find.text(MesaTexts.escribirIp));
        expect(find.text(MesaTexts.ipAyuda), findsOneWidget);
        await ver(tester, find.text(MesaTexts.entrar));
        expect(find.text(MesaTexts.entrar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('un codigo mal escrito no llama a la red', (tester) async {
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'KT');
      await escribir(tester, find.byType(TextField).at(1), 'Ana');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(find.text(MesaTexts.codigoFormato), findsOneWidget);
      expect(red.conexiones, 0);
      expect(yo.estado, isA<MesaSinMesa>());
    });

    testWidgets('sin nombre pide un nombre', (tester) async {
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'ktr-37');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(find.text(MesaTexts.escribeUnNombre), findsOneWidget);
      expect(red.conexiones, 0);
    });

    testWidgets('una IP que no vale se avisa antes de entrar', (tester) async {
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'KTR-37');
      await escribir(tester, find.byType(TextField).at(1), 'Ana');
      await tocar(tester, find.text(MesaTexts.escribirIp));
      await escribir(tester, find.byType(TextField).at(2), '192.168.1');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(find.text(MesaTexts.ipNoValida), findsOneWidget);
      expect(red.conexiones, 0);
    });

    testWidgets('con la mesa abierta, entra y ve la sala de espera', (tester) async {
      await anfitrionAbierto(tester);
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'ktr-37');
      await escribir(tester, find.byType(TextField).at(1), 'Ana');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(yo.estado, isA<MesaSala>());
      expect(find.text('KTR-37'), findsOneWidget);
      expect(find.text(MesaTexts.esperandoQueEmpiece('Luis')), findsOneWidget);
      expect(find.text('Luis'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
    });

    testWidgets('letras equivocadas: explica el error', (tester) async {
      await anfitrionAbierto(tester);
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'ABC-37');
      await escribir(tester, find.byType(TextField).at(1), 'Ana');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(find.text(MesaTexts.codigoEquivocadoTitulo), findsOneWidget);
      expect(find.text(MesaTexts.codigoEquivocadoCuerpo), findsOneWidget);
    });

    testWidgets('sin ninguna mesa: no se encuentra', (tester) async {
      final yo = await nuevoMovil();
      await montar(tester, yo, inicial: '/mesa/unirse');
      await escribir(tester, find.byType(TextField).at(0), 'KTR-37');
      await escribir(tester, find.byType(TextField).at(1), 'Ana');
      await tocar(tester, find.text(MesaTexts.entrar));
      expect(find.text(MesaTexts.noSeEncuentraTitulo), findsOneWidget);
    });
  });

  group('sala de espera', () {
    for (final p in _pantallas) {
      testWidgets('anfitrion solo: codigo, asiento propio y empezar bloqueado (${p.nombre})',
          (tester) async {
        final yo = await nuevoMovil();
        await real(tester, () async {
          await yo.ctrl.abrir(
            nombre: 'Luis',
            modo: ConsequenceMode.puntos,
            juegos: const {'toy': 1},
          );
        });
        await montar(tester, yo, inicial: '/mesa/sala', pantalla: p);
        expect(find.text('KTR-37'), findsOneWidget);
        await ver(tester, find.text(MesaTexts.codigoInstruccion));
        expect(find.text(MesaTexts.codigoInstruccion), findsOneWidget);
        await ver(tester, find.text(MesaTexts.sentados(1).toUpperCase()));
        expect(find.text(MesaTexts.sentados(1).toUpperCase()), findsOneWidget);
        expect(find.textContaining(MesaTexts.tu), findsWidgets);
        await ver(tester, find.text(MesaTexts.empezar));
        final boton = tester.widget<FilledButton>(
          find.ancestor(
            of: find.text(MesaTexts.empezar),
            matching: find.byType(FilledButton),
          ),
        );
        expect(boton.onPressed, isNull);
        await ver(tester, find.text(MesaTexts.hacenFalta(2)));
        expect(find.text(MesaTexts.hacenFalta(2)), findsOneWidget);
        await ver(tester, find.text(MesaTexts.cerrarMesa));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('con un invitado se puede empezar y lleva a la partida', (tester) async {
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.puntos,
          juegos: const {'toy': 1},
        );
      });
      await invitadoSentado(tester, 'Ana');
      await montar(tester, yo, inicial: '/mesa/sala');
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Juego de prueba'), findsOneWidget);
      await tocar(tester, find.text(MesaTexts.empezar));
      expect(yo.estado, isA<MesaEnPartida>());
      expect(find.text('JUEGO toy'), findsOneWidget);
    });

    testWidgets('quitar de la mesa pide confirmacion y saca al asiento', (tester) async {
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.puntos,
          juegos: const {'toy': 1},
        );
      });
      final ana = await invitadoSentado(tester, 'Ana');
      await montar(tester, yo, inicial: '/mesa/sala');
      await tocar(
        tester,
        find.byTooltip('${MesaTexts.quitarDeLaMesa}: Ana'),
      );
      expect(find.text(MesaTexts.quitarTitulo('Ana')), findsOneWidget);
      await tocar(tester, find.text(MesaTexts.quitar));
      expect(find.text('Ana'), findsNothing);
      expect((ana.estado as MesaCerrada).cierre, MesaCierre.quitado);
    });

    testWidgets('un asiento que pierde la conexion sale como Sin conexion', (tester) async {
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.puntos,
          juegos: const {'toy': 1},
        );
      });
      final ana = await invitadoSentado(tester, 'Ana');
      await montar(tester, yo, inicial: '/mesa/sala');
      expect(find.textContaining(MesaTexts.sinConexion), findsNothing);
      await real(tester, () async {
        await ana.ctrl.cliente!.canal!.close();
      });
      expect(find.textContaining(MesaTexts.sinConexion), findsOneWidget);
    });

    testWidgets('el invitado ve la espera y, al empezar, pasa a la partida', (tester) async {
      final host = await anfitrionAbierto(tester);
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.unirse(
          codigo: 'KTR-37',
          nombre: 'Ana',
          juegos: const {'toy': 1},
        );
      });
      await montar(tester, yo, inicial: '/mesa/sala');
      expect(find.text(MesaTexts.esperandoQueEmpiece('Luis')), findsOneWidget);
      expect(find.text(MesaTexts.empezar), findsNothing);
      await real(tester, () async {
        host.ctrl.empezar(ToyGame());
      });
      expect(yo.estado, isA<MesaEnPartida>());
      expect(find.text('JUEGO toy'), findsOneWidget);
    });

    testWidgets('el anfitrion cierra la mesa: el invitado lo ve', (tester) async {
      final host = await anfitrionAbierto(tester);
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.unirse(
          codigo: 'KTR-37',
          nombre: 'Ana',
          juegos: const {'toy': 1},
        );
      });
      await montar(tester, yo, inicial: '/mesa/sala');
      await real(tester, () async {
        await host.ctrl.cerrarMesa();
      });
      expect(find.text(MesaTexts.mesaCerradaTitulo), findsOneWidget);
      await tocar(tester, find.text(MesaTexts.volver));
      expect(find.text('MENU'), findsOneWidget);
      expect(yo.estado, isA<MesaSinMesa>());
    });

    testWidgets('atras pide confirmar antes de cerrar la mesa', (tester) async {
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.puntos,
          juegos: const {'toy': 1},
        );
      });
      await montar(tester, yo, inicial: '/mesa/sala');
      await tester.binding.handlePopRoute();
      await asentar(tester);
      expect(find.text(MesaTexts.cerrarTitulo), findsOneWidget);
      await tocar(tester, find.text(MesaTexts.seguir));
      expect(yo.estado, isA<MesaSala>());
      await tester.binding.handlePopRoute();
      await asentar(tester);
      await tocar(tester, find.widgetWithText(FilledButton, MesaTexts.cerrarMesa));
      expect(yo.estado, isA<MesaSinMesa>());
      expect(find.text('MENU'), findsOneWidget);
    });

    testWidgets('el codigo se lee letra a letra para el lector de pantalla',
        (tester) async {
      final handle = tester.ensureSemantics();
      final yo = await nuevoMovil();
      await real(tester, () async {
        await yo.ctrl.abrir(
          nombre: 'Luis',
          modo: ConsequenceMode.puntos,
          juegos: const {'toy': 1},
        );
      });
      await montar(tester, yo, inicial: '/mesa/sala');
      expect(
        find.bySemanticsLabel(RegExp('K, T, R, 37')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
