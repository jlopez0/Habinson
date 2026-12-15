import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:habinson/core/consequences/consequence_texts.dart';
import 'package:habinson/core/ui/drink_token.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

Finder _sem(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  testWidgets('sin cifra: tamano pedido y etiqueta "Trago"', (t) async {
    await t.pumpWidget(_wrap(const DrinkToken(size: 48)));
    expect(t.getSize(find.byType(DrinkToken)), const Size(48, 48));
    expect(_sem('Trago'), findsOneWidget);
  });

  testWidgets('con cifra: la etiqueta dice cuantos tragos', (t) async {
    await t.pumpWidget(_wrap(const DrinkToken(value: 3)));
    expect(_sem('3 tragos'), findsOneWidget);
    await t.pumpWidget(_wrap(const DrinkToken(value: 1)));
    expect(_sem('1 trago'), findsOneWidget);
  });

  testWidgets('agua: mismo tamano que el trago y etiqueta propia', (t) async {
    await t.pumpWidget(
      _wrap(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DrinkToken(size: 40, value: 2),
            DrinkToken(size: 40, water: true),
          ],
        ),
      ),
    );
    final sizes = t
        .widgetList(find.byType(DrinkToken))
        .map((w) => t.getSize(find.byWidget(w)));
    expect(sizes.toSet(), {const Size(40, 40)});
    expect(_sem('Agua'), findsOneWidget);
  });

  test('etiquetas de accesibilidad', () {
    expect(drinkTokenLabel(water: true, value: 3), 'Agua, 3');
    expect(drinkTokenLabel(water: false, value: 10), '10 tragos');
  });
}
