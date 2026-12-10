// B7.2: el juego de cifras en la Mesa (M1 A ojo, M2 Más o menos y M3 El farol).
// Partidas completas por widgets con tres móviles sobre la red en memoria (cifrado
// real, sin sockets): ajustes de la sala, respuesta propia y secreta, estado de los
// demás, "Seguir sin X", revelado, consecuencias en Fichas o Retos (nunca Sorbos),
// salida con confirmación y letra 2.0 en 320x568. Importa Flutter: lo ejecuta el
// CI (`flutter test`); el arnés de Dart puro lo salta.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:habinson/app/mesa_game_screen.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_flag.dart';
import 'package:habinson/core/mesa/mesa_red_memoria.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/mesa_texts.dart';
import 'package:habinson/core/mesa/ui/mesa_juegos.dart';
import 'package:habinson/core/mesa/ui/mesa_lobby_screen.dart';
import 'package:habinson/core/session/session_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:habinson/games/cifras/cifras_data.dart';
import 'package:habinson/games/cifras/cifras_deck_provider.dart';
import 'package:habinson/games/cifras/cifras_module.dart';
import 'package:habinson/games/cifras/cifras_texts.dart';
import 'package:habinson/games/cifras/mesa/cifras_mesa_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PantallaFalsa implements PantallaEncendida {
  @override
  Future<void> encender() async {}

  @override
  Future<void> apagar() async {}
}

/// Cada móvil guarda lo suyo (su token, su nombre): con uno compartido, el
/// segundo invitado recuperaría el asiento del primero con su token.
class _AlmacenMemoria implements MesaAlmacen {
  final _datos = <String, String>{};

  @override
  String? leer(String clave) => _datos[clave];

  @override
  Future<void> escribir(String clave, String valor) async => _datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async => _datos.remove(clave);
}

final _now = DateTime(2026, 12, 9, 22);

/// Cartas de prueba en escala log con valores entre 7.000.321 y 7.019.321: "7
/// millones" siempre clava, "5 millones" queda en medio y "1 millón" es lo más lejano.
CifraItem _item(int i, {bool estable = false}) => CifraItem(
  id: 'cf_${(i + 1).toString().padLeft(4, '0')}',
  categoria: 'Geografía',
  pregunta: '¿Cuánto es el dato $i?',
  valor: 7000000.0 + i * 1000 + 321,
  unidad: 'habitantes',
  escala: CifraEscala.log,
  decimales: 0,
  fechaDato: '2024',
  estable: estable,
  volatil: CifraVolatil.fijo,
  fuente: 'Fuente de prueba $i',
  url: 'https://example.org/$i',
  verificado: true,
  verificadoEl: DateTime(2026, 12, 2),
);

/// Los valores reales de las dos cartas, tal como se escriben al revelar.
const _valoresReales = ['7.000.321', '7.001.321'];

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
  List<CifraItem> mazo = [_item(0), _item(1)];

  Future<_Movil> nuevoMovil(String nombre) async {
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        mesaEnabledProvider.overrideWithValue(true),
        mesaRedProvider.overrideWithValue(red),
        mesaAlmacenProvider.overrideWithValue(_AlmacenMemoria()),
        pantallaEncendidaProvider.overrideWithValue(_PantallaFalsa()),
        mesaTickProvider.overrideWithValue(const Stream<void>.empty()),
        mesaJuegosProvider.overrideWithValue(mesaJuegosDe(const [CifrasModule()])),
        sessionClockProvider.overrideWithValue(() => _now),
        cifrasDeckProvider.overrideWith(
          (ref) async => CifrasDeck(version: 1, revisado: '2026-12-09', items: mazo),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(mesaControllerProvider, (_, _) {});
    return _Movil(c, nombre);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    red = MesaRedMemoria();
    mazo = [_item(0), _item(1)];
    addTearDown(() async => red.session?.close());
  });

  /// Deja correr un rato las animaciones (sin `pumpAndSettle`: los indicadores de
  /// espera no terminan) y falla si algo desbordó o lanzó.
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

  /// Muestra la pantalla de [yo] en [inicial] (la sala o la partida), sustituyendo a
  /// la del móvil anterior: el estado vive en los contenedores, no en el árbol.
  Future<void> montar(
    WidgetTester tester,
    _Movil yo, {
    String inicial = '/mesa/juego/cifras',
    _Pantalla pantalla = _normal,
  }) async {
    await tester.pumpWidget(const SizedBox());
    tester.view.physicalSize = pantalla.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: inicial,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('MENU'))),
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
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(pantalla.scale)),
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

  /// Toca una tecla o un ajuste que no va a la red.
  Future<void> tocarLocal(WidgetTester tester, Finder f) async {
    await ver(tester, f);
    await tester.tap(f);
    await tester.pump();
  }

  /// Abre una mesa con [invitados] además de quien la abre (Luis) en [modo].
  Future<List<_Movil>> mesa(
    WidgetTester tester, {
    List<String> invitados = const ['Ana', 'Eva'],
    ConsequenceMode modo = ConsequenceMode.puntos,
  }) async {
    final luis = await nuevoMovil('Luis');
    await real(tester, () async {
      await luis.ctrl.abrir(nombre: 'Luis', modo: modo, juegos: const {'cifras': 1});
    });
    final todos = [luis];
    for (final nombre in invitados) {
      final g = await nuevoMovil(nombre);
      await real(tester, () async {
        await g.ctrl.unirse(codigo: 'KTR-37', nombre: nombre, juegos: const {'cifras': 1});
      });
      todos.add(g);
    }
    return todos;
  }

  /// Quien abre elige mecánica y rondas en la sala y empieza.
  Future<void> empezar(
    WidgetTester tester,
    _Movil luis, {
    String mecanica = 'A ojo',
    _Pantalla pantalla = _normal,
  }) async {
    await montar(tester, luis, inicial: '/mesa/sala', pantalla: pantalla);
    // "A ojo" es la mecánica; el juego se llama Cifras Locas.
    await tocarLocal(tester, find.text(mecanica).last);
    await tocarLocal(tester, find.text(CifrasTexts.rondasLabel(4)));
    await tocar(tester, find.text(MesaTexts.empezar));
    expect(luis.estado, isA<MesaEnPartida>());
  }

  /// Teclea [digito] en la escala "millón" y confirma.
  Future<void> responder(WidgetTester tester, String digito) async {
    await tocarLocal(tester, find.text(digito));
    await tocarLocal(tester, find.text('× millón'));
    await tocar(tester, find.text('Confirmar'));
  }

  Future<void> sinSorbos(WidgetTester tester) async {
    expect(find.textContaining('orbo'), findsNothing);
    expect(find.textContaining('agua'), findsNothing);
  }

  // ---------------------------------------------------------------------------
  // Sala
  // ---------------------------------------------------------------------------

  group('ajustes en la sala', () {
    testWidgets('mecánica y rondas; el farol pide 3 y Empezar espera al mazo', (tester) async {
      final m = await mesa(tester, invitados: const ['Ana']);
      await montar(tester, m[0], inicial: '/mesa/sala');
      expect(find.text('A ojo'), findsWidgets);
      expect(find.text('Más o menos'), findsOneWidget);
      expect(find.text('El farol'), findsOneWidget);
      expect(find.text(CifrasTexts.rondasLabel(8)), findsOneWidget);
      // Con 2 asientos el farol no se puede elegir y se dice por qué.
      expect(find.text('El farol: ${CifrasTexts.necesita(3)}'), findsOneWidget);
      final farol = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'El farol'));
      expect(farol.onSelected, isNull);
      final boton = find.widgetWithText(FilledButton, MesaTexts.empezar);
      await ver(tester, boton);
      expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);
      await sinSorbos(tester);
    });

    testWidgets('mazo vacío: se dice y no se puede empezar', (tester) async {
      mazo = [];
      final m = await mesa(tester, invitados: const ['Ana']);
      await montar(tester, m[0], inicial: '/mesa/sala');
      await ver(tester, find.text(CifrasTexts.sinCartas));
      expect(find.text(CifrasTexts.sinCartas), findsOneWidget);
      final boton = find.widgetWithText(FilledButton, MesaTexts.empezar);
      await ver(tester, boton);
      expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    });

    testWidgets('con 3 asientos el farol se puede elegir', (tester) async {
      final m = await mesa(tester);
      await montar(tester, m[0], inicial: '/mesa/sala');
      final farol = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'El farol'));
      expect(farol.onSelected, isNotNull);
    });
  });

  // ---------------------------------------------------------------------------
  // M1 · partida completa
  // ---------------------------------------------------------------------------

  /// Una partida entera de A ojo con tres móviles, dos rondas (el mazo tiene dos
  /// cartas): Luis clava (7 millones), Ana queda en medio (5) y Eva se va lejos (1).
  Future<void> partidaM1(WidgetTester tester, _Pantalla pantalla) async {
    final m = await mesa(tester);
    final (luis, ana, eva) = (m[0], m[1], m[2]);
    await empezar(tester, luis, pantalla: pantalla);
    expect(find.text('Ronda 1'), findsWidgets);

    for (var ronda = 1; ronda <= 2; ronda++) {
      // Luis responde y espera; no ve nada de los demás.
      await montar(tester, luis, pantalla: pantalla);
      await responder(tester, '7');
      expect(find.text(MesaTexts.esperandoA(['Ana', 'Eva'])), findsOneWidget);
      expect(find.text('Tu respuesta'.toUpperCase()), findsOneWidget);
      await sinSorbos(tester);

      // Ana teclea sin ver la respuesta de Luis.
      await montar(tester, ana, pantalla: pantalla);
      expect(find.textContaining('7.000.000'), findsNothing);
      expect(find.text('Confirmar'), findsOneWidget);
      await responder(tester, '5');
      expect(find.text(MesaTexts.esperandoA(['Eva'])), findsOneWidget);

      // Eva responde la última: ya se puede revelar.
      await montar(tester, eva, pantalla: pantalla);
      expect(find.textContaining('7.000.000'), findsNothing);
      expect(find.textContaining('5.000.000'), findsNothing);
      await responder(tester, '1');
      expect(find.text(CifrasTexts.todosHanRespondido), findsOneWidget);
      expect(find.text(CifrasTexts.revelar), findsOneWidget);
      // Antes de revelar no aparece el valor real en ningún móvil.
      for (final v in _valoresReales) {
        expect(find.textContaining(v), findsNothing);
      }
      await tocar(tester, find.text(CifrasTexts.revelar));

      // Revelado en Eva: todo a la vez, y a Eva le toca una ficha.
      expect(find.text('VALOR REAL'), findsOneWidget);
      expect(find.text('7.000.000 habitantes'), findsOneWidget);
      expect(find.text('5.000.000 habitantes'), findsOneWidget);
      expect(find.text('1.000.000 habitantes'), findsOneWidget);
      expect(find.text(CifrasTexts.clavado), findsOneWidget);
      expect(find.text('Suman: Luis (+3)'), findsOneWidget);
      expect(find.text(CifrasTexts.pagan(ConsequenceMode.puntos)), findsOneWidget);
      expect(find.textContaining('−1 ficha'), findsOneWidget);
      await sinSorbos(tester);

      // Luis ve lo mismo y pasa a lo siguiente.
      await montar(tester, luis, pantalla: pantalla);
      expect(find.text('VALOR REAL'), findsOneWidget);
      expect(find.text('Suman: Luis (+3)'), findsOneWidget);
      await tocar(
        tester,
        find.text(ronda == 2 ? CifrasTexts.verResultado : CifrasTexts.siguienteRonda),
      );
    }

    // Final: clasificación en Fichas; Luis vuelve a la sala y los demás con él.
    expect(find.text(CifrasTexts.finDePartida), findsOneWidget);
    expect(find.text(CifrasTexts.mejorOjo(['Luis'])), findsOneWidget);
    expect(find.text('+6 fichas'), findsOneWidget);
    expect(find.text('−2 fichas'), findsOneWidget);
    expect(find.text(CifrasMesaTexts.volverALaSala), findsOneWidget);
    await montar(tester, ana, pantalla: pantalla);
    expect(find.text(CifrasTexts.finDePartida), findsOneWidget);
    expect(find.text(CifrasMesaTexts.volverALaSala), findsNothing);
    expect(find.text(MesaTexts.esperandoAQuienAbre('Luis')), findsOneWidget);

    await montar(tester, luis, pantalla: pantalla);
    await tocar(tester, find.text(CifrasMesaTexts.volverALaSala));
    expect(luis.estado, isA<MesaSala>());
    expect(ana.estado, isA<MesaSala>());
    expect(eva.estado, isA<MesaSala>());
    expect(find.text(MesaTexts.salaTitulo), findsWidgets);
  }

  testWidgets('carta estable: el móvil de la mesa dice "Dato estable"', (tester) async {
    mazo = [_item(0, estable: true), _item(1, estable: true)];
    final m = await mesa(tester);
    await empezar(tester, m[0], pantalla: _normal);
    await montar(tester, m[0], pantalla: _normal);
    expect(find.text(CifrasTexts.datoEstable), findsOneWidget);
    expect(find.textContaining('Dato de'), findsNothing);
  });

  for (final p in [_normal, _grande]) {
    testWidgets('M1: partida completa por widgets con tres móviles (${p.nombre})', (tester) async {
      await partidaM1(tester, p);
    });
  }

  // ---------------------------------------------------------------------------
  // "Seguir sin X"
  // ---------------------------------------------------------------------------

  testWidgets('"Seguir sin X": solo quien abre, tras 20 s, y Eva queda fuera', (tester) async {
    final m = await mesa(tester);
    final (luis, ana, eva) = (m[0], m[1], m[2]);
    await empezar(tester, luis);

    await montar(tester, luis);
    await responder(tester, '7');
    // Mientras Eva sigue conectada hay que esperar la cuenta atrás.
    expect(find.text(MesaTexts.seguirSinCuenta('Ana', 20)), findsOneWidget);
    expect(find.text(MesaTexts.seguirSinCuenta('Eva', 20)), findsOneWidget);

    await montar(tester, ana);
    await responder(tester, '5');
    // Un invitado no tiene el botón.
    expect(find.textContaining('Seguir sin'), findsNothing);
    expect(find.text(MesaTexts.esperandoA(['Eva'])), findsOneWidget);

    await montar(tester, luis);
    expect(find.text(MesaTexts.seguirSinCuenta('Eva', 20)), findsOneWidget);
    await tester.pump(const Duration(seconds: 21));
    final boton = find.text(MesaTexts.seguirSin('Eva'));
    expect(boton, findsOneWidget);
    await tocar(tester, boton);

    // Todos los que quedan han respondido: se puede revelar sin Eva.
    expect(find.text(CifrasTexts.todosHanRespondido), findsOneWidget);
    await tocar(tester, find.text(CifrasTexts.revelar));
    expect(find.text('VALOR REAL'), findsOneWidget);
    expect(find.text('1.000.000 habitantes'), findsNothing);
    expect(find.text('Suman: Luis (+3)'), findsOneWidget);
    // Sin la respuesta de Eva y con dos jugadores, nadie paga.
    expect(find.text(CifrasTexts.nadiePaga(ConsequenceMode.puntos)), findsOneWidget);

    // Eva se queda mirando, sin botones de juego.
    await montar(tester, eva);
    expect(find.text(CifrasTexts.siguienteRonda), findsNothing);
    expect(find.text('VALOR REAL'), findsOneWidget);
  });

  // ---------------------------------------------------------------------------
  // M2 · Más o menos
  // ---------------------------------------------------------------------------

  testWidgets('M2: voto secreto con confirmación, revelado y fichas', (tester) async {
    final m = await mesa(tester, invitados: const ['Ana']);
    final (luis, ana) = (m[0], m[1]);
    await empezar(tester, luis, mecanica: 'Más o menos');

    await montar(tester, luis);
    expect(find.text(CifrasTexts.referenciaTitulo.toUpperCase()), findsOneWidget);
    await tocarLocal(tester, find.text(CifrasTexts.mas));
    await tocar(tester, find.text('Confirmar voto'));
    expect(find.text(MesaTexts.hechoEsperando), findsOneWidget);
    expect(find.text(MesaTexts.esperandoA(['Ana'])), findsOneWidget);

    // Ana vota lo contrario, sin ver el voto de Luis.
    await montar(tester, ana);
    expect(find.text(MesaTexts.hechoEsperando), findsNothing);
    await tocarLocal(tester, find.text(CifrasTexts.menos));
    await tocar(tester, find.text('Confirmar voto'));
    await tocar(tester, find.text(CifrasTexts.revelar));

    // Uno acierta y el otro paga una ficha.
    expect(find.text('VALOR REAL'), findsOneWidget);
    expect(find.text(CifrasTexts.acerto), findsOneWidget);
    expect(find.text(CifrasTexts.fallo), findsOneWidget);
    expect(find.textContaining('−1 ficha'), findsOneWidget);
    await sinSorbos(tester);
  });

  // ---------------------------------------------------------------------------
  // M3 · El farol
  // ---------------------------------------------------------------------------

  testWidgets('M3: el valor solo está en el móvil del Sabio hasta revelar', (tester) async {
    final m = await mesa(tester);
    await empezar(tester, m[0], mecanica: 'El farol');

    // El Sabio sale del azar de la mesa: se busca por pantalla.
    _Movil? sabio;
    for (final movil in m) {
      await montar(tester, movil);
      if (find.text(CifrasTexts.eresSabio).evaluate().isNotEmpty) sabio = movil;
    }
    expect(sabio, isNotNull);
    final votantes = [
      for (final movil in m)
        if (movil != sabio) movil,
    ];

    // Los demás esperan al Sabio y no ven el valor ni su etiqueta.
    for (final v in votantes) {
      await montar(tester, v);
      expect(find.text(CifrasMesaTexts.sabioEligiendo(sabio!.nombre)), findsOneWidget);
      expect(find.text(CifrasTexts.valorSoloTu.toUpperCase()), findsNothing);
      for (final real in _valoresReales) {
        expect(find.textContaining(real), findsNothing);
      }
    }

    // El Sabio ve el valor y se marca un farol.
    await montar(tester, sabio!);
    expect(find.text(CifrasTexts.valorSoloTu.toUpperCase()), findsOneWidget);
    await tocar(tester, find.textContaining('Marcarme un farol'));
    expect(find.text(CifrasMesaTexts.tuEleccion(farol: true)), findsOneWidget);

    // Los votantes ven la cifra falsa, no el valor, y votan en secreto.
    for (final v in votantes) {
      await montar(tester, v);
      expect(find.text(CifrasTexts.cifraQueEnsena(sabio.nombre).toUpperCase()), findsOneWidget);
      expect(find.text(CifrasTexts.valorSoloTu.toUpperCase()), findsNothing);
      for (final real in _valoresReales) {
        expect(find.textContaining(real), findsNothing);
      }
      await tocarLocal(tester, find.text(CifrasTexts.verdad));
      await tocar(tester, find.text('Confirmar voto'));
    }
    // Los dos se han dejado engañar: el Sabio gana y los votantes pagan.
    await tocar(tester, find.text(CifrasTexts.revelar));
    expect(find.text('VALOR REAL'), findsOneWidget);
    expect(find.text(CifrasTexts.sabioEnsenoFarol(sabio.nombre, true)), findsOneWidget);
    expect(find.text(CifrasTexts.fallo), findsNWidgets(2));
    expect(find.textContaining('−1 ficha'), findsNWidgets(2));
    await sinSorbos(tester);
  });

  // ---------------------------------------------------------------------------
  // Retos
  // ---------------------------------------------------------------------------

  testWidgets('en Retos a quien falla le toca un reto y no hay fichas ni Sorbos', (tester) async {
    final m = await mesa(tester, modo: ConsequenceMode.retos);
    final (luis, ana, eva) = (m[0], m[1], m[2]);
    await empezar(tester, luis);
    for (final (movil, digito) in [(luis, '7'), (ana, '5'), (eva, '1')]) {
      await montar(tester, movil);
      await responder(tester, digito);
    }
    await tocar(tester, find.text(CifrasTexts.revelar));
    expect(find.text(CifrasTexts.pagan(ConsequenceMode.retos)), findsOneWidget);
    expect(find.textContaining('ficha'), findsNothing);
    expect(find.textContaining('+3'), findsNothing);
    await sinSorbos(tester);
  });

  // ---------------------------------------------------------------------------
  // Salir
  // ---------------------------------------------------------------------------

  testWidgets('salir pide confirmación: invitado se va, quien abre cierra la mesa', (tester) async {
    final m = await mesa(tester, invitados: const ['Ana']);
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
    await tocar(tester, find.text(MesaTexts.cerrarMesa));
    // Cerrar la mesa avisa a los invitados y corta los canales cifrados: la
    // continuación de la pantalla vive en la zona del test (avanza con `pump`) y
    // el cierre necesita tiempo real, así que se alternan hasta que acabe.
    for (var i = 0; i < 100 && luis.estado is! MesaSinMesa; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await asentar(tester);
    expect(luis.estado, isA<MesaSinMesa>());
    expect(find.text('MENU'), findsOneWidget);

    // El invitado se queda sin mesa y lo ve, con una salida clara.
    await montar(tester, ana);
    expect(ana.estado, isA<MesaCerrada>());
    expect(find.text(MesaTexts.mesaCerradaTitulo), findsOneWidget);
    expect(find.text(MesaTexts.volver), findsOneWidget);
  });
}
