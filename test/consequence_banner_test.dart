import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequence_banner.dart';
import 'package:habinson/core/consequences/consequences.dart';

Widget _wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

void main() {
  testWidgets('puntos: "−2 en la Copa"', (t) async {
    await t.pumpWidget(_wrap(const ConsequenceBanner(
        losses: {'Ana': 2, 'Luis': 0}, mode: ConsequenceMode.puntos)));
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('−2 en la Copa'), findsOneWidget);
    expect(find.text('Luis'), findsNothing);
  });

  testWidgets('tragos: alternativa del agua visible y sin tope (D28)', (t) async {
    await t.pumpWidget(_wrap(const ConsequenceBanner(
        losses: {'Ana': 10, 'Luis': 1}, mode: ConsequenceMode.tragos)));
    expect(find.text('10 sorbos · o agua'), findsOneWidget);
    expect(find.text('1 sorbo · o agua'), findsOneWidget);
    expect(find.textContaining('o agua'), findsNWidgets(2));
    expect(find.textContaining('reto'), findsNothing);
  });

  testWidgets('sin pérdidas no pinta nada', (t) async {
    await t.pumpWidget(_wrap(const ConsequenceBanner(
        losses: {'Ana': 0}, mode: ConsequenceMode.tragos)));
    expect(find.byType(Card), findsNothing);
  });
}
