// Entrada numerica del juego de cifras (A3.1): teclado, escalas, vista previa en
// vivo con formato es-ES, accesibilidad y ausencia de desbordes a letra 2.0 en
// 320x568.
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/games/cifras/ui/cifras_number_input.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  double scale = 1.0,
  int decimales = 0,
  String? unidad,
  bool anio = false,
  bool mostrarEscalas = true,
  bool permitirCero = false,
  ValueChanged<double?>? onChanged,
  ValueChanged<double>? onSubmitted,
}) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CifrasNumberInput(
              decimales: decimales,
              unidad: unidad,
              anio: anio,
              mostrarEscalas: mostrarEscalas,
              permitirCero: permitirCero,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
}

Finder _tecla(String t) => find.widgetWithText(InkWell, t);
Finder get _borrar =>
    find.byWidgetPredicate((w) => w is InkWell && w.onLongPress != null);

Future<void> _teclear(WidgetTester tester, String teclas) async {
  for (final c in teclas.split('')) {
    await _tap(tester, _tecla(c));
  }
}

void main() {
  testWidgets('teclear con coma devuelve el valor y lo formatea es-ES', (
    tester,
  ) async {
    double? ultimo;
    await _pump(tester, decimales: 1, onChanged: (v) => ultimo = v);
    await _teclear(tester, '1234,5');
    expect(ultimo, 1234.5);
    expect(find.text('1.234,5'), findsWidgets);
    expect(find.textContaining('= 1.234,5'), findsOneWidget);
  });

  testWidgets('la escala multiplica y la vista previa abrevia', (tester) async {
    double? ultimo;
    await _pump(tester, unidad: 'habitantes', onChanged: (v) => ultimo = v);
    await _tap(tester, _tecla('× millón'));
    await _teclear(tester, '1,5');
    expect(ultimo, 1500000);
    expect(
      find.textContaining('= 1.500.000 habitantes (1,5 millones)'),
      findsOneWidget,
    );
  });

  testWidgets('cambiar de escala recalcula y pulsarla otra vez la quita', (
    tester,
  ) async {
    double? ultimo;
    await _pump(tester, onChanged: (v) => ultimo = v);
    await _teclear(tester, '8');
    expect(ultimo, 8);
    await _tap(tester, _tecla('× mil millones'));
    expect(ultimo, 8000000000);
    await _tap(tester, _tecla('× mil'));
    expect(ultimo, 8000);
    await _tap(tester, _tecla('× mil'));
    expect(ultimo, 8);
  });

  testWidgets('sin decimales y sin escala la coma esta desactivada', (
    tester,
  ) async {
    double? ultimo;
    await _pump(tester, decimales: 0, onChanged: (v) => ultimo = v);
    await _teclear(tester, '7');
    await _tap(tester, _tecla(','));
    await _teclear(tester, '5');
    expect(ultimo, 75);
  });

  testWidgets('con escala se admiten decimales aunque el item no los tenga', (
    tester,
  ) async {
    double? ultimo;
    await _pump(tester, decimales: 0, onChanged: (v) => ultimo = v);
    await _tap(tester, _tecla('× mil'));
    await _teclear(tester, '2,5');
    expect(ultimo, 2500);
    // Al quitar la escala sobra el decimal y se recorta.
    await _tap(tester, _tecla('× mil'));
    expect(ultimo, 2);
  });

  testWidgets('respeta los decimales del item', (tester) async {
    double? ultimo;
    await _pump(tester, decimales: 1, onChanged: (v) => ultimo = v);
    await _teclear(tester, '3,56');
    expect(ultimo, 3.5);
  });

  testWidgets('los anios no llevan punto de miles ni escalas', (tester) async {
    double? ultimo;
    await _pump(
      tester,
      anio: true,
      mostrarEscalas: false,
      unidad: 'año',
      onChanged: (v) => ultimo = v,
    );
    await _teclear(tester, '1969');
    expect(ultimo, 1969);
    expect(find.text('1969'), findsWidgets);
    expect(find.textContaining('1.969'), findsNothing);
    expect(find.textContaining('× '), findsNothing);
  });

  testWidgets('el cero solo vale si el juego lo permite', (tester) async {
    double? ultimo = -1;
    await _pump(tester, onChanged: (v) => ultimo = v);
    await _teclear(tester, '0');
    expect(ultimo, isNull);
    expect(find.textContaining('mayor que cero'), findsOneWidget);

    // Otro arbol para no reutilizar el estado del primer widget.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, permitirCero: true, onChanged: (v) => ultimo = v);
    await _teclear(tester, '0');
    expect(ultimo, 0);
  });

  testWidgets('una cifra desmesurada no es respuesta', (tester) async {
    double? ultimo = -1;
    await _pump(tester, onChanged: (v) => ultimo = v);
    await _teclear(tester, '999999999');
    expect(ultimo, 999999999);
    await _tap(tester, _tecla('× mil millones'));
    expect(ultimo, isNull);
    expect(find.textContaining('demasiado grande'), findsOneWidget);
  });

  testWidgets('borrar quita la ultima cifra y pulsacion larga lo borra todo', (
    tester,
  ) async {
    double? ultimo;
    await _pump(tester, onChanged: (v) => ultimo = v);
    await _teclear(tester, '123');
    await _tap(tester, _borrar);
    expect(ultimo, 12);
    await tester.ensureVisible(_borrar);
    await tester.longPress(_borrar);
    await tester.pump();
    expect(ultimo, isNull);
    expect(find.text(CifrasNumberInputTexts.hint), findsOneWidget);
  });

  testWidgets('confirmar solo se activa con una respuesta valida', (
    tester,
  ) async {
    double? enviado;
    await _pump(tester, onSubmitted: (v) => enviado = v);
    final boton = find.widgetWithText(
      FilledButton,
      CifrasNumberInputTexts.confirmar,
    );
    expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    await _teclear(tester, '42');
    expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);
    await _tap(tester, boton);
    expect(enviado, 42);
  });

  testWidgets('sin onSubmitted no hay boton de confirmar', (tester) async {
    await _pump(tester);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('semantica: teclas, escalas y borrar tienen etiqueta', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    expect(find.bySemanticsLabel('5'), findsOneWidget);
    expect(find.bySemanticsLabel(CifrasNumberInputTexts.coma), findsOneWidget);
    expect(
      find.bySemanticsLabel(CifrasNumberInputTexts.borrar),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Multiplicar por millón'), findsOneWidget);
    await _tap(tester, _tecla('× millón'));
    expect(
      find.bySemanticsLabel('Multiplicar por millón, activado'),
      findsOneWidget,
    );
    handle.dispose();
  });

  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets('sin desbordes ni objetivos pequenos con letra $scale', (
      tester,
    ) async {
      await _pump(
        tester,
        scale: scale,
        decimales: 2,
        unidad: 'millones de habitantes por kilómetro cuadrado',
        onSubmitted: (_) {},
      );
      // Estado pesado: cifra larga, escala mas larga y vista previa abreviada.
      await _teclear(tester, '123456789');
      await _tap(tester, _tecla('× mil'));
      expect(tester.takeException(), isNull);

      final ancho = tester.getSize(find.byType(CifrasNumberInput)).width;
      expect(ancho, lessThanOrEqualTo(288.0 + 0.01));

      // Todas las zonas tactiles miden 48 o mas en ambos ejes.
      for (final e in find.byType(InkWell).evaluate()) {
        final s = (e.renderObject as RenderBox).size;
        expect(s.width, greaterThanOrEqualTo(48));
        expect(s.height, greaterThanOrEqualTo(48));
      }

      // La pantalla desplaza hasta el boton de confirmar sin error.
      await tester.scrollUntilVisible(
        find.text(CifrasNumberInputTexts.confirmar),
        100,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
