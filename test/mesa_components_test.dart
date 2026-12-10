// B7.1: componentes compartidos de partida de la Mesa (estado de los asientos con
// "Seguir sin X", respuesta oculta con revelado simultaneo y voto secreto).
// Humo, letra 2.0 en 320x568 sin desbordes y reglas de cada pieza. Importan
// Flutter: los ejecuta el CI (`flutter test`); el arnes de Dart puro los salta.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/mesa_texts.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/ui/hidden_answer.dart';
import 'package:habinson/core/mesa/ui/secret_vote.dart';
import 'package:habinson/core/mesa/ui/seat_status.dart';
import 'package:material_ui/material_ui.dart';

typedef _Pantalla = ({Size size, double scale, String nombre});
const _pantallas = <_Pantalla>[
  (size: Size(400, 900), scale: 1.0, nombre: '400x900 letra 1.0'),
  (size: Size(320, 568), scale: 2.0, nombre: '320x568 letra 2.0'),
];

/// Controlador de mentira: estado fijo y `seguirSin` anotado.
class _CtrlFalso extends MesaController {
  _CtrlFalso(this._estado);

  final MesaState _estado;
  final saltados = <String>[];

  @override
  MesaState build() => _estado;

  @override
  void seguirSin(String asiento) => saltados.add(asiento);
}

const _luis = Asiento(
  id: 's0',
  nombre: 'Luis',
  color: 0xFFE8B84A,
  conectado: true,
);
const _ana = Asiento(
  id: 's1',
  nombre: 'Ana',
  color: 0xFF4C8DFF,
  conectado: true,
);
const _eva = Asiento(
  id: 's2',
  nombre: 'Eva',
  color: 0xFF3FA796,
  conectado: false,
);

MesaEnPartida _partida(MesaRol rol, {MesaModo modo = MesaModo.puntos}) =>
    MesaEnPartida(
      rol: rol,
      codigo: 'KTR-37',
      juego: 'cifras',
      info: MesaInfo(
        asientos: const [_luis, _ana, _eva],
        juegosComunes: const ['cifras'],
        modo: modo,
      ),
    );

Future<void> _montar(
  WidgetTester tester,
  Widget hijo, {
  _Pantalla pantalla = const (size: Size(400, 900), scale: 1.0, nombre: ''),
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = pantalla.size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(pantalla.scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: hijo,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

MesaAsientoEstado _asiento(
  String id,
  String nombre,
  MesaEstadoAsiento estado, {
  bool esMio = false,
}) => MesaAsientoEstado(
  id: id,
  nombre: nombre,
  color: 0xFF4C8DFF,
  estado: estado,
  esMio: esMio,
);

void main() {
  group('MesaSeatStatus', () {
    final asientos = [
      _asiento('s0', 'Luis', MesaEstadoAsiento.respondio, esMio: true),
      _asiento('s1', 'Ana', MesaEstadoAsiento.espera),
      _asiento('s2', 'Eva', MesaEstadoAsiento.sinConexion),
    ];

    for (final p in _pantallas) {
      testWidgets('humo: respondio, espera y sin conexion (${p.nombre})', (
        tester,
      ) async {
        await _montar(
          tester,
          MesaSeatStatus(asientos: asientos, onSeguirSin: (_) {}),
          pantalla: p,
        );
        expect(find.text(MesaComponentTexts.yaRespondio), findsOneWidget);
        expect(find.text(MesaComponentTexts.esperando), findsOneWidget);
        expect(find.text(MesaTexts.sinConexion), findsOneWidget);
        expect(find.text(MesaTexts.esperandoA(['Ana', 'Eva'])), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('10 asientos con todos los botones (${p.nombre})', (
        tester,
      ) async {
        final diez = [
          for (var i = 0; i < 10; i++)
            _asiento('s$i', 'Jugadora larga $i', MesaEstadoAsiento.sinConexion),
        ];
        await _montar(
          tester,
          MesaSeatStatus(asientos: diez, onSeguirSin: (_) {}),
          pantalla: p,
        );
        expect(
          find.text(MesaTexts.seguirSin('Jugadora larga 0')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('sin onSeguirSin (invitado) no hay boton "Seguir sin"', (
      tester,
    ) async {
      await _montar(tester, MesaSeatStatus(asientos: asientos));
      expect(find.textContaining('Seguir sin'), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets(
      'con onSeguirSin: sin conexion activo al momento, el que espera a los 20 s, '
      'nunca el propio ni quien ya respondio',
      (tester) async {
        final saltados = <String>[];
        await _montar(
          tester,
          MesaSeatStatus(asientos: asientos, onSeguirSin: saltados.add),
        );

        // Eva (sin conexion): activo. Ana (espera): cuenta atras y desactivado.
        expect(find.text(MesaTexts.seguirSin('Eva')), findsOneWidget);
        expect(
          find.text(MesaTexts.seguirSinCuenta('Ana', kMesaSeguirSinSegundos)),
          findsOneWidget,
        );
        // Luis (propio, respondio): sin boton.
        expect(find.textContaining('Seguir sin Luis'), findsNothing);

        await tester.tap(find.text(MesaTexts.seguirSinCuenta('Ana', 20)));
        await tester.pump();
        expect(saltados, isEmpty);

        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(
          find.text(
            MesaTexts.seguirSinCuenta('Ana', kMesaSeguirSinSegundos - 5),
          ),
          findsOneWidget,
        );
        for (var i = 0; i < kMesaSeguirSinSegundos - 5; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.text(MesaTexts.seguirSin('Ana')), findsOneWidget);

        await tester.tap(find.text(MesaTexts.seguirSin('Ana')));
        await tester.tap(find.text(MesaTexts.seguirSin('Eva')));
        expect(saltados, ['s1', 's2']);
      },
    );

    testWidgets('la ayuda cambia con Retos, Fichas y votacion', (tester) async {
      final uno = [_asiento('s1', 'Eva', MesaEstadoAsiento.sinConexion)];
      await _montar(tester, MesaSeatStatus(asientos: uno, onSeguirSin: (_) {}));
      expect(
        find.text(MesaTexts.seguirSinAyuda('Eva', retos: false)),
        findsOneWidget,
      );

      await _montar(
        tester,
        MesaSeatStatus(asientos: uno, onSeguirSin: (_) {}, retos: true),
      );
      expect(
        find.text(MesaTexts.seguirSinAyuda('Eva', retos: true)),
        findsOneWidget,
      );

      await _montar(
        tester,
        MesaSeatStatus(asientos: uno, onSeguirSin: (_) {}, esVoto: true),
      );
      expect(find.text(MesaTexts.seguirSinVoto('Eva')), findsOneWidget);
    });

    testWidgets('una fase nueva reinicia la cuenta atras', (tester) async {
      final espera = [_asiento('s1', 'Ana', MesaEstadoAsiento.espera)];
      Widget w(Object fase) =>
          MesaSeatStatus(asientos: espera, onSeguirSin: (_) {}, faseKey: fase);
      await _montar(tester, w(1));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text(MesaTexts.seguirSin('Ana')), findsOneWidget);

      await _montar(tester, w(2));
      expect(
        find.text(MesaTexts.seguirSinCuenta('Ana', kMesaSeguirSinSegundos)),
        findsOneWidget,
      );
    });

    testWidgets('todos respondieron: sin "Esperando a" ni botones', (
      tester,
    ) async {
      await _montar(
        tester,
        MesaSeatStatus(
          asientos: [_asiento('s1', 'Ana', MesaEstadoAsiento.respondio)],
          onSeguirSin: (_) {},
        ),
      );
      expect(find.textContaining('Esperando a'), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
    });
  });

  group('MesaSeatStatusMesa (con el controlador)', () {
    Future<_CtrlFalso> montar(
      WidgetTester tester,
      MesaState estado, {
      Set<String> respondieron = const {'s0'},
      _Pantalla pantalla = const (size: Size(400, 900), scale: 1.0, nombre: ''),
    }) async {
      final ctrl = _CtrlFalso(estado);
      await _montar(
        tester,
        MesaSeatStatusMesa(yo: 's0', respondieron: respondieron),
        pantalla: pantalla,
        overrides: [mesaControllerProvider.overrideWith(() => ctrl)],
      );
      return ctrl;
    }

    for (final p in _pantallas) {
      testWidgets(
        'quien abre la mesa ve "Seguir sin" y llama al controlador (${p.nombre})',
        (tester) async {
          final ctrl = await montar(
            tester,
            _partida(MesaRol.anfitrion),
            pantalla: p,
          );
          expect(find.text(MesaTexts.sinConexion), findsOneWidget);
          await tester.ensureVisible(find.text(MesaTexts.seguirSin('Eva')));
          await tester.tap(find.text(MesaTexts.seguirSin('Eva')));
          expect(ctrl.saltados, ['s2']);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('un invitado no ve "Seguir sin" (${p.nombre})', (
        tester,
      ) async {
        await montar(tester, _partida(MesaRol.invitado), pantalla: p);
        expect(find.text(MesaTexts.sinConexion), findsOneWidget);
        expect(find.textContaining('Seguir sin'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('esperados deja fuera a los asientos que ya no cuentan', (
      tester,
    ) async {
      final ctrl = _CtrlFalso(_partida(MesaRol.anfitrion));
      await _montar(
        tester,
        const MesaSeatStatusMesa(
          yo: 's0',
          respondieron: {'s0'},
          esperados: {'s0', 's1'},
        ),
        overrides: [mesaControllerProvider.overrideWith(() => ctrl)],
      );
      expect(find.text('Eva'), findsNothing);
      expect(find.text('Ana'), findsOneWidget);
    });

    testWidgets('sin mesa no pinta nada', (tester) async {
      await montar(tester, const MesaSinMesa());
      expect(find.byType(Card), findsNothing);
    });
  });

  group('MesaHiddenAnswers', () {
    const respuestas = [
      MesaRespuestaOculta(
        id: 's0',
        nombre: 'Luis',
        color: 0xFFE8B84A,
        respondio: true,
        valor: '1.200',
        nota: 'Clavado',
        esMio: true,
        destacada: true,
      ),
      MesaRespuestaOculta(
        id: 's1',
        nombre: 'Ana',
        color: 0xFF4C8DFF,
        respondio: true,
        valor: '987654',
        nota: 'A 5 de la cifra',
      ),
      MesaRespuestaOculta(
        id: 's2',
        nombre: 'Eva',
        color: 0xFF3FA796,
        respondio: false,
      ),
    ];

    for (final p in _pantallas) {
      testWidgets('humo antes y despues de revelar (${p.nombre})', (
        tester,
      ) async {
        await _montar(
          tester,
          const MesaHiddenAnswers(respuestas: respuestas, revelado: false),
          pantalla: p,
        );
        expect(find.text(MesaComponentTexts.yaRespondio), findsNWidgets(2));
        expect(find.text(MesaComponentTexts.esperando), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _montar(
          tester,
          const MesaHiddenAnswers(respuestas: respuestas, revelado: true),
          pantalla: p,
        );
        expect(find.text('987654'), findsOneWidget);
        expect(find.text('A 5 de la cifra'), findsOneWidget);
        expect(find.text(MesaComponentTexts.noRespondio), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'antes de revelar no aparece el valor ajeno (ni en semantica)',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _montar(
          tester,
          const MesaHiddenAnswers(respuestas: respuestas, revelado: false),
        );
        expect(find.text('987654'), findsNothing);
        expect(find.text('A 5 de la cifra'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('987654')), findsNothing);
        // El valor propio si se ve como "Tu respuesta".
        expect(
          find.text(MesaComponentTexts.tuRespuesta('1.200')),
          findsOneWidget,
        );
        expect(find.text('Clavado'), findsNothing);
        handle.dispose();
      },
    );

    testWidgets('al revelar salen todos los valores a la vez', (tester) async {
      await _montar(
        tester,
        const MesaHiddenAnswers(respuestas: respuestas, revelado: true),
      );
      expect(find.text('1.200'), findsOneWidget);
      expect(find.text('987654'), findsOneWidget);
      expect(find.text(MesaComponentTexts.yaRespondio), findsNothing);
    });
  });

  group('MesaSecretVote', () {
    const opciones = [
      MesaOpcionVoto(id: 's1', etiqueta: 'Ana', color: 0xFF4C8DFF),
      MesaOpcionVoto(id: 's2', etiqueta: 'Eva', color: 0xFF3FA796),
      MesaOpcionVoto(id: 'nadie', etiqueta: 'Nadie, que vote otra persona'),
    ];

    for (final p in _pantallas) {
      testWidgets('humo (${p.nombre})', (tester) async {
        await _montar(
          tester,
          MesaSecretVote(opciones: opciones, onVotar: (_) {}),
          pantalla: p,
        );
        expect(find.text(MesaComponentTexts.elige), findsOneWidget);
        expect(find.text(MesaComponentTexts.votoSecreto), findsOneWidget);
        expect(find.text('Ana'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('elegir y confirmar envia un solo voto y bloquea', (
      tester,
    ) async {
      final votos = <String>[];
      await _montar(
        tester,
        MesaSecretVote(opciones: opciones, onVotar: votos.add),
      );

      // Sin elegir, confirmar esta desactivado.
      final confirmar = find.widgetWithText(
        FilledButton,
        MesaComponentTexts.confirmarVoto,
      );
      expect(tester.widget<FilledButton>(confirmar).onPressed, isNull);

      await tester.tap(find.text('Ana'));
      await tester.tap(find.text('Eva')); // cambia de idea antes de confirmar
      await tester.pump();
      expect(votos, isEmpty);

      await tester.tap(confirmar);
      await tester.pump();
      expect(votos, ['s2']);

      // Bloqueado: esperando, sin boton y sin poder cambiar.
      expect(find.text(MesaTexts.hechoEsperando), findsOneWidget);
      expect(confirmar, findsNothing);
      await tester.tap(find.text('Ana'));
      await tester.pump();
      expect(votos, ['s2']);
    });

    testWidgets('con un voto ya registrado sale bloqueado', (tester) async {
      await _montar(
        tester,
        MesaSecretVote(
          opciones: opciones,
          onVotar: (_) => fail('no vota'),
          votoEnviado: 's1',
        ),
      );
      expect(find.text(MesaTexts.hechoEsperando), findsOneWidget);
      expect(find.text(MesaComponentTexts.confirmarVoto), findsNothing);
      await tester.tap(find.text('Eva'));
      await tester.pump();
    });

    testWidgets('las opciones son botones seleccionables para el lector', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _montar(
        tester,
        MesaSecretVote(opciones: opciones, onVotar: (_) {}),
      );
      await tester.tap(find.text('Ana'));
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Ana')),
        matchesSemantics(
          label: 'Ana',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });
}
