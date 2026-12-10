// B8.2: El Infiltrado en la Mesa. Partidas por widgets con cuatro móviles sobre la red
// en memoria (cifrado real, sin sockets): ajustes de la sala, tarjeta privada de
// cada asiento (el infiltrado no ve la palabra), debate, voto secreto con
// desempate, última oportunidad (lo que teclea el infiltrado no sale en ningún
// otro móvil), resultado en Fichas o Retos (nunca Sorbos), "Seguir sin X", salida con
// confirmación y letra 2.0 en 320x568. Importa Flutter: lo ejecuta el CI
// (`flutter test`); el arnés de Dart puro lo salta.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:habinson/app/mesa_game_screen.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/audio/app_sound.dart';
import 'package:habinson/core/content/prompts.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_flag.dart';
import 'package:habinson/core/mesa/mesa_red_memoria.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/mesa_texts.dart';
import 'package:habinson/core/mesa/ui/mesa_juegos.dart';
import 'package:habinson/core/mesa/ui/mesa_lobby_screen.dart';
import 'package:habinson/core/mesa/ui/seat_status.dart' show MesaComponentTexts;
import 'package:habinson/core/mesa/ui/secret_vote.dart';
import 'package:habinson/core/session/session_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/infiltrado/infiltrado_module.dart';
import 'package:habinson/games/infiltrado/infiltrado_store.dart';
import 'package:habinson/games/infiltrado/mesa/infiltrado_mesa_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PantallaFalsa implements PantallaEncendida {
  @override
  Future<void> encender() async {}

  @override
  Future<void> apagar() async {}
}

/// Cada móvil guarda lo suyo (su token, su nombre).
class _AlmacenMemoria implements MesaAlmacen {
  final _datos = <String, String>{};

  @override
  String? leer(String clave) => _datos[clave];

  @override
  Future<void> escribir(String clave, String valor) async =>
      _datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async => _datos.remove(clave);
}

/// Sin plugin de audio en el test (el sello del resultado suena).
class _SinSonido implements SoundBackend {
  @override
  Future<void> play(AppSound sound) async {}

  @override
  Future<void> preload(AppSound sound) async {}
}

final _now = DateTime(2026, 12, 9, 22);

const _palabra = 'Tortilla';
const _categoria = 'Comida';
const _intento = 'Pizza';

const _palabras = [
  InfiltradoWord(
    id: 'inf_t_01',
    level: PromptLevel.suave,
    category: _categoria,
    word: _palabra,
  ),
];

typedef _Pantalla = ({Size size, double scale, String nombre});
const _normal = (size: Size(400, 900), scale: 1.0, nombre: '400x900 letra 1.0');
const _grande = (size: Size(320, 568), scale: 2.0, nombre: '320x568 letra 2.0');

/// Un móvil de la mesa: su contenedor, su controlador y su nombre.
class _Movil {
  _Movil(this.container, this.nombre);

  final ProviderContainer container;
  final String nombre;
  MesaController get ctrl => container.read(mesaControllerProvider.notifier);
  MesaState get estado => container.read(mesaControllerProvider);
}

void main() {
  late MesaRedMemoria red;
  late SharedPreferences prefs;

  Future<_Movil> nuevoMovil(String nombre) async {
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        mesaEnabledProvider.overrideWithValue(true),
        mesaRedProvider.overrideWithValue(red),
        mesaAlmacenProvider.overrideWithValue(_AlmacenMemoria()),
        pantallaEncendidaProvider.overrideWithValue(_PantallaFalsa()),
        mesaTickProvider.overrideWithValue(const Stream<void>.empty()),
        mesaJuegosProvider.overrideWithValue(
          mesaJuegosDe(const [InfiltradoModule()]),
        ),
        sessionClockProvider.overrideWithValue(() => _now),
        infiltradoWordsProvider.overrideWith((ref) async => _palabras),
      ],
    );
    addTearDown(c.dispose);
    c.listen(mesaControllerProvider, (_, _) {});
    return _Movil(c, nombre);
  }

  setUp(() async {
    AppSoundService.useBackend(_SinSonido());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    red = MesaRedMemoria();
    addTearDown(() async => red.session?.close());
  });

  Future<void> asentar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  }

  /// Corre [f] con tiempo real (el cifrado de la red en memoria) y repinta.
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

  Future<void> montar(
    WidgetTester tester,
    _Movil yo, {
    String inicial = '/mesa/juego/infiltrado',
    _Pantalla pantalla = _normal,
  }) async {
    await tester.pumpWidget(const SizedBox());
    tester.view.physicalSize = pantalla.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: inicial,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('MENU')),
        ),
        GoRoute(path: '/mesa/sala', builder: (_, _) => const MesaLobbyScreen()),
        GoRoute(
          path: '/mesa/juego/:id',
          builder: (_, st) => MesaGameScreen(gameId: st.pathParameters['id']!),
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
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(pantalla.scale)),
            child: child!,
          ),
        ),
      ),
    );
    await asentar(tester);
  }

  /// Baja o sube la pantalla hasta que [f] exista y lo deja a la vista.
  Future<void> ver(WidgetTester tester, Finder f) async {
    bool existe() {
      try {
        return f.evaluate().isNotEmpty;
      } on StateError {
        return false;
      } on RangeError {
        return false;
      }
    }

    final lista = find.byType(Scrollable).first;
    for (final dy in [-200.0, 200.0]) {
      for (var i = 0; i < 40 && !existe(); i++) {
        await tester.drag(lista, Offset(0, dy));
        await tester.pump();
      }
    }
    await tester.ensureVisible(f);
    await tester.pump();
  }

  /// Toca [f] y espera a que lo que provoque viaje por la red.
  Future<void> tocar(WidgetTester tester, Finder f) async {
    await ver(tester, f);
    await real(tester, () async {
      await tester.tap(f);
    });
  }

  /// Toca un ajuste o una opción que no va a la red.
  Future<void> tocarLocal(WidgetTester tester, Finder f) async {
    await ver(tester, f);
    await tester.tap(f);
    await tester.pump();
  }

  Future<void> sinSorbos(WidgetTester tester) async {
    expect(find.textContaining('orbo'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
  }

  /// Abre una mesa con [invitados] además de quien la abre (Luis) en [modo].
  Future<List<_Movil>> mesa(
    WidgetTester tester, {
    List<String> invitados = const ['Ana', 'Eva', 'Bea'],
    ConsequenceMode modo = ConsequenceMode.puntos,
  }) async {
    final luis = await nuevoMovil('Luis');
    await real(tester, () async {
      await luis.ctrl.abrir(
        nombre: 'Luis',
        modo: modo,
        juegos: const {'infiltrado': 1},
      );
    });
    final todos = [luis];
    for (final nombre in invitados) {
      final g = await nuevoMovil(nombre);
      await real(tester, () async {
        await g.ctrl.unirse(
          codigo: 'KTR-37',
          nombre: nombre,
          juegos: const {'infiltrado': 1},
        );
      });
      todos.add(g);
    }
    return todos;
  }

  /// Quien abre pasa por la sala (con [antes] para tocar ajustes) y empieza.
  Future<void> empezar(
    WidgetTester tester,
    _Movil luis, {
    _Pantalla pantalla = _normal,
    Future<void> Function()? antes,
  }) async {
    await montar(tester, luis, inicial: '/mesa/sala', pantalla: pantalla);
    await antes?.call();
    await tocar(tester, find.text(MesaTexts.empezar));
    expect(luis.estado, isA<MesaEnPartida>());
  }

  /// Cada móvil ve su tarjeta (y comprueba qué ve) y pulsa "Listo". Devuelve quién
  /// es el infiltrado.
  Future<Set<String>> repartir(
    WidgetTester tester,
    List<_Movil> moviles, {
    _Pantalla pantalla = _normal,
  }) async {
    final infiltrados = <String>{};
    for (final m in moviles) {
      await montar(tester, m, pantalla: pantalla);
      // Tapada: ni la palabra ni el rol.
      expect(find.textContaining(_palabra), findsNothing);
      expect(find.text(InfiltradoMesaTexts.eresInfiltrado), findsNothing);
      expect(find.text(InfiltradoMesaTexts.tarjetaOculta), findsOneWidget);
      await tocarLocal(tester, find.text(InfiltradoMesaTexts.verTarjeta));
      expect(find.text(_categoria), findsOneWidget);
      if (find.text(InfiltradoMesaTexts.eresInfiltrado).evaluate().isNotEmpty) {
        infiltrados.add(m.nombre);
        // El infiltrado nunca ve la palabra.
        expect(find.textContaining(_palabra), findsNothing);
      } else {
        expect(find.text(_palabra), findsOneWidget);
      }
      await tocarLocal(tester, find.text(InfiltradoMesaTexts.ocultarTarjeta));
      expect(find.textContaining(_palabra), findsNothing);
      await tocar(tester, find.text(InfiltradoMesaTexts.listo));
    }
    expect(infiltrados.length, 1);
    return infiltrados;
  }

  /// Quien abre pasa del debate a la votación.
  Future<void> aVotar(
    WidgetTester tester,
    _Movil luis, {
    _Pantalla pantalla = _normal,
  }) async {
    await montar(tester, luis, pantalla: pantalla);
    await tocar(tester, find.text(InfiltradoMesaTexts.aVotar));
  }

  /// [movil] vota a [objetivo] con confirmación.
  Future<void> votar(
    WidgetTester tester,
    _Movil movil,
    String objetivo, {
    _Pantalla pantalla = _normal,
  }) async {
    await montar(tester, movil, pantalla: pantalla);
    await tocarLocal(
      tester,
      find.descendant(
        of: find.byType(MesaSecretVote),
        matching: find.text(objetivo),
      ),
    );
    await tocar(tester, find.text(MesaComponentTexts.confirmarVoto));
  }

  // ---------------------------------------------------------------------------
  // Sala
  // ---------------------------------------------------------------------------

  group('ajustes en la sala', () {
    testWidgets('infiltrados, nivel y debate; la palabra no se enseña', (
      tester,
    ) async {
      final m = await mesa(tester);
      await montar(tester, m[0], inicial: '/mesa/sala');
      expect(
        find.text(InfiltradoMesaTexts.infiltradosTitulo.toUpperCase()),
        findsOneWidget,
      );
      expect(find.text(InfiltradoMesaTexts.nivelSuave), findsOneWidget);
      // Sin Atrevido (+18) en la Mesa.
      expect(find.text(InfiltradoMesaTexts.nivelPicante), findsOneWidget);
      expect(find.text('Atrevido'), findsNothing);
      expect(find.text(InfiltradoMesaTexts.sinReloj), findsOneWidget);
      expect(find.textContaining(_palabra), findsNothing);
      // Con 4 asientos solo cabe 1 infiltrado y se dice por qué.
      expect(find.text(InfiltradoMesaTexts.dosInfiltrados), findsOneWidget);
      final dos = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '2'),
      );
      expect(dos.onSelected, isNull);
      final boton = find.widgetWithText(FilledButton, MesaTexts.empezar);
      await ver(tester, boton);
      expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);
      await sinSorbos(tester);
    });

    testWidgets('con 5 asientos se pueden elegir 2 infiltrados', (
      tester,
    ) async {
      final m = await mesa(
        tester,
        invitados: const ['Ana', 'Eva', 'Bea', 'Ula'],
      );
      await montar(tester, m[0], inicial: '/mesa/sala');
      await ver(tester, find.widgetWithText(ChoiceChip, '2'));
      final dos = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '2'),
      );
      expect(dos.onSelected, isNotNull);
      expect(find.text(InfiltradoMesaTexts.dosInfiltrados), findsNothing);
    });

    testWidgets(
      'con 2 asientos no se puede empezar y se dice cuántos hacen falta',
      (tester) async {
        final m = await mesa(tester, invitados: const ['Ana']);
        await montar(tester, m[0], inicial: '/mesa/sala');
        await ver(tester, find.text(InfiltradoMesaTexts.necesita(3)));
        expect(find.text(InfiltradoMesaTexts.necesita(3)), findsOneWidget);
        final boton = find.widgetWithText(FilledButton, MesaTexts.empezar);
        await ver(tester, boton);
        expect(tester.widget<FilledButton>(boton).onPressed, isNull);
      },
    );

    testWidgets(
      'palabras agotadas: se dice, no se empieza y se puede barajar de nuevo',
      (tester) async {
        final m = await mesa(tester);
        m[0].container
            .read(infiltradoUsedProvider.notifier)
            .add(_palabras.first.id);
        await montar(tester, m[0], inicial: '/mesa/sala');
        await ver(tester, find.text(InfiltradoMesaTexts.sinPalabras));
        expect(find.text(InfiltradoMesaTexts.sinPalabras), findsOneWidget);
        final boton = find.widgetWithText(FilledButton, MesaTexts.empezar);
        await ver(tester, boton);
        expect(tester.widget<FilledButton>(boton).onPressed, isNull);
        await tocarLocal(tester, find.text(InfiltradoMesaTexts.barajarDeNuevo));
        await tester.pump();
        expect(find.text(InfiltradoMesaTexts.sinPalabras), findsNothing);
        expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);
      },
    );
  });

  // ---------------------------------------------------------------------------
  // Partida completa
  // ---------------------------------------------------------------------------

  /// Una ronda entera con cuatro móviles: todos votan al infiltrado salvo él, que
  /// vota a otro. Lo pillan, teclea [intento] y se resuelve. Comprueba en cada paso
  /// qué ve cada móvil y que lo tecleado no sale en ningún otro.
  Future<void> partidaCompleta(
    WidgetTester tester,
    _Pantalla pantalla, {
    String intento = _intento,
    ConsequenceMode modo = ConsequenceMode.puntos,
  }) async {
    final m = await mesa(tester, modo: modo);
    final luis = m[0];
    await empezar(tester, luis, pantalla: pantalla);

    final infiltrado = (await repartir(tester, m, pantalla: pantalla)).single;
    final impostor = m.firstWhere((x) => x.nombre == infiltrado);

    // Debate: ya han visto todos su tarjeta. Cualquiera puede abrir la votación.
    await montar(tester, luis, pantalla: pantalla);
    expect(find.text(InfiltradoMesaTexts.aVotar), findsOneWidget);
    expect(find.textContaining(_intento), findsNothing);
    await tocar(tester, find.text(InfiltradoMesaTexts.aVotar));

    // Votación secreta: nadie ve el voto de otro y el estado dice quién falta.
    final civiles = [
      for (final x in m)
        if (x != impostor) x,
    ];
    final otroCivil = (civiles.first == luis ? civiles[1] : civiles.first);
    await votar(tester, impostor, otroCivil.nombre, pantalla: pantalla);
    expect(find.text(MesaTexts.hechoEsperando), findsOneWidget);
    for (final c in civiles) {
      await montar(tester, c, pantalla: pantalla);
      // Un civil no se puede votar a sí mismo.
      expect(
        find.descendant(
          of: find.byType(MesaSecretVote),
          matching: find.text(c.nombre),
        ),
        findsNothing,
      );
      expect(find.text(MesaTexts.hechoEsperando), findsNothing);
      await votar(tester, c, impostor.nombre, pantalla: pantalla);
    }

    // Última oportunidad: el infiltrado teclea; los demás solo esperan.
    for (final c in civiles) {
      await montar(tester, c, pantalla: pantalla);
      expect(
        find.text(InfiltradoMesaTexts.eraElInfiltrado(infiltrado)),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining(_palabra), findsNothing);
    }
    await montar(tester, impostor, pantalla: pantalla);
    expect(find.byType(TextField), findsOneWidget);
    await ver(tester, find.byType(TextField));
    await tester.enterText(find.byType(TextField), intento);
    await tester.pump();
    await tocar(tester, find.text(InfiltradoMesaTexts.comprobar));

    final gana = intento.toLowerCase() == _palabra.toLowerCase();
    // Resultado en todos los móviles; el intento solo se ve (si acaso) en el suyo.
    for (final x in m) {
      await montar(tester, x, pantalla: pantalla);
      expect(
        find.text(
          gana
              ? InfiltradoMesaTexts.selloInfiltrado
              : InfiltradoMesaTexts.selloSalvados,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          gana
              ? InfiltradoMesaTexts.aciertoLaPalabra
              : InfiltradoMesaTexts.loHabeisPillado,
        ),
        findsOneWidget,
      );
      await ver(tester, find.text(_palabra));
      expect(find.text(_palabra), findsOneWidget);
      expect(find.text(infiltrado), findsWidgets);
      expect(find.textContaining(_intento), findsNothing);
      expect(find.text(InfiltradoMesaTexts.votos), findsOneWidget);
      if (modo == ConsequenceMode.puntos) {
        // Pillado: el infiltrado paga 2; si acierta, cada civil paga 1.
        expect(find.text('−2 fichas'), gana ? findsNothing : findsOneWidget);
        expect(find.text('−1 ficha'), gana ? findsNWidgets(3) : findsNothing);
      } else {
        expect(find.textContaining('ficha'), findsNothing);
        expect(find.text(kUnReto), gana ? findsNWidgets(3) : findsOneWidget);
      }
      await sinSorbos(tester);
    }

    // Quien abre vuelve a la sala y los demás con él.
    await montar(tester, m[1], pantalla: pantalla);
    expect(find.text(InfiltradoMesaTexts.volverALaSala), findsNothing);
    expect(find.text(MesaTexts.esperandoAQuienAbre('Luis')), findsOneWidget);
    await montar(tester, luis, pantalla: pantalla);
    await tocar(tester, find.text(InfiltradoMesaTexts.volverALaSala));
    for (final x in m) {
      expect(x.estado, isA<MesaSala>());
    }
    expect(find.text(MesaTexts.salaTitulo), findsWidgets);
  }

  for (final p in [_normal, _grande]) {
    testWidgets('partida completa de 4 móviles en Fichas (${p.nombre})', (
      tester,
    ) async {
      await partidaCompleta(tester, p);
    });
  }

  testWidgets('el infiltrado acierta la palabra: gana y pagan los civiles', (
    tester,
  ) async {
    await partidaCompleta(tester, _normal, intento: 'tortilla');
  });

  testWidgets('en Retos sale un reto y no hay fichas ni Sorbos', (
    tester,
  ) async {
    await partidaCompleta(tester, _normal, modo: ConsequenceMode.retos);
  });

  // ---------------------------------------------------------------------------
  // Desempate y "Ni idea"
  // ---------------------------------------------------------------------------

  testWidgets('empate 2-2: segunda votación solo entre los empatados', (
    tester,
  ) async {
    final m = await mesa(tester);
    final (luis, ana, eva, bea) = (m[0], m[1], m[2], m[3]);
    await empezar(tester, luis);
    await repartir(tester, m);
    await aVotar(tester, luis);

    await votar(tester, luis, 'Ana');
    await votar(tester, ana, 'Luis');
    await votar(tester, bea, 'Ana');
    await votar(tester, eva, 'Luis');

    // Empate: todos ven el aviso y solo pueden votar a Luis o a Ana.
    final aviso = InfiltradoMesaTexts.desempate(['Luis', 'Ana']);
    for (final x in m) {
      await montar(tester, x);
      expect(find.text(aviso), findsOneWidget);
      expect(find.text(MesaTexts.hechoEsperando), findsNothing);
      // Solo se puede votar a Luis o a Ana, y nunca a uno mismo.
      for (final nombre in ['Luis', 'Ana', 'Eva', 'Bea']) {
        final esOpcion =
            (nombre == 'Luis' || nombre == 'Ana') && nombre != x.nombre;
        expect(
          find.descendant(
            of: find.byType(MesaSecretVote),
            matching: find.text(nombre),
          ),
          esOpcion ? findsOneWidget : findsNothing,
        );
      }
    }
    for (final x in [bea, eva, ana]) {
      await votar(tester, x, 'Luis');
    }
    await votar(tester, luis, 'Ana');

    // Luis, con 3 votos, es el acusado. Si era el infiltrado se juega su última
    // carta y dice "Ni idea".
    await montar(tester, luis);
    if (find.byType(TextField).evaluate().isNotEmpty) {
      await tocar(tester, find.text(InfiltradoMesaTexts.niIdea));
    }
    for (final x in m) {
      await montar(tester, x);
      expect(find.text(InfiltradoMesaTexts.votos), findsOneWidget);
      expect(find.text('3 votos'), findsOneWidget);
    }
  });

  // ---------------------------------------------------------------------------
  // "Seguir sin X"
  // ---------------------------------------------------------------------------

  testWidgets(
    '"Seguir sin X": solo quien abre, tras 20 s, y cierra la votación',
    (tester) async {
      final m = await mesa(tester);
      final luis = m[0];
      await empezar(tester, luis);
      final infiltrado = (await repartir(tester, m)).single;
      await aVotar(tester, luis);

      // Falta alguien que no sea el infiltrado ni Luis; el chivo es otro civil.
      final ausente = m.skip(1).firstWhere((x) => x.nombre != infiltrado);
      final votantes = [
        for (final x in m)
          if (x != ausente) x,
      ];
      final chivo = votantes.firstWhere((x) => x.nombre != infiltrado);
      for (final x in votantes) {
        await votar(tester, x, x == chivo ? infiltrado : chivo.nombre);
      }

      // Quien no ha votado sale como pendiente; un invitado no tiene el botón.
      final invitado = votantes.firstWhere((x) => x != luis);
      await montar(tester, invitado);
      expect(find.text(MesaTexts.esperandoA([ausente.nombre])), findsOneWidget);
      expect(find.textContaining('Seguir sin'), findsNothing);

      await montar(tester, luis);
      expect(
        find.text(MesaTexts.seguirSinCuenta(ausente.nombre, 20)),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 21));
      final boton = find.text(MesaTexts.seguirSin(ausente.nombre));
      expect(boton, findsOneWidget);
      await tocar(tester, boton);

      // Se cierra con los votos que hay: el chivo se lleva 2 y, sin ser el
      // infiltrado, este se escapa (si era Luis, ya no se ve el botón de votar).
      expect(find.text(InfiltradoMesaTexts.votos), findsOneWidget);
      expect(find.text('2 votos'), findsOneWidget);
      expect(
        find.text(InfiltradoMesaTexts.pasabaPorAlli(chivo.nombre)),
        findsOneWidget,
      );
      expect(find.text(InfiltradoMesaTexts.seEscapa), findsOneWidget);
      // Pagan los civiles que siguen en la mesa: 2 (no el ausente).
      expect(find.text('−1 ficha'), findsNWidgets(2));
      await sinSorbos(tester);
    },
  );

  // ---------------------------------------------------------------------------
  // Debate con reloj y salida
  // ---------------------------------------------------------------------------

  testWidgets('debate con reloj de 2 minutos', (tester) async {
    final m = await mesa(tester);
    final luis = m[0];
    await empezar(
      tester,
      luis,
      antes: () =>
          tocarLocal(tester, find.text(InfiltradoMesaTexts.debateMinutos(120))),
    );
    // La palabra jugada se apunta para no repetirla esta noche.
    expect(
      luis.container.read(infiltradoUsedProvider),
      contains(_palabras.first.id),
    );
    await repartir(tester, m);
    await montar(tester, luis);
    expect(find.text('2:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('1:57'), findsOneWidget);
    expect(find.text(InfiltradoMesaTexts.debateAyuda), findsOneWidget);
  });

  testWidgets(
    'salir pide confirmación: invitado se va, quien abre cierra la mesa',
    (tester) async {
      final m = await mesa(tester);
      final (luis, ana) = (m[0], m[1]);
      await empezar(tester, luis);

      await montar(tester, ana);
      await tocarLocal(tester, find.byTooltip(MesaTexts.salirDeLaMesa));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(MesaTexts.salirTitulo), findsOneWidget);
      await tocarLocal(tester, find.text(MesaTexts.seguir));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(MesaTexts.salirTitulo), findsNothing);
      expect(ana.estado, isA<MesaEnPartida>());

      await montar(tester, luis);
      await tocarLocal(tester, find.byTooltip(MesaTexts.salirDeLaMesa));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(MesaTexts.cerrarTitulo), findsOneWidget);
    },
  );
}
