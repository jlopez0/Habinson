import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:habinson/core/consequences/adult_dialog.dart';
import 'package:habinson/core/consequences/consequence_banner.dart';
import 'package:habinson/core/consequences/consequence_texts.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/consequences/sorbos_flag.dart';
import 'package:habinson/core/settings/settings_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Aviso de pausa (>= 10 tragos en una ronda) y aviso al activar Tragos (D35).

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Widget _wrap(Widget w) => MaterialApp(home: Scaffold(body: w));

class _Host extends StatefulWidget {
  const _Host({required this.losses, required this.mode, this.roundKey});
  final Map<String, int> losses;
  final ConsequenceMode mode;
  final String? roundKey;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ConsequenceBanner(
        losses: widget.losses,
        mode: widget.mode,
        roundKey: widget.roundKey,
      ),
      TextButton(
        onPressed: () => setState(() => _taps++),
        child: Text('toques $_taps'),
      ),
    ],
  );
}

void main() {
  setUp(() => pauseRegistry.clear());

  group('aviso de pausa', () {
    testWidgets('con 10 tragos sale una vez y no bloquea', (t) async {
      await t.pumpWidget(
        _wrap(
          const _Host(
            losses: {'Ana': 10, 'Luis': 1},
            mode: ConsequenceMode.tragos,
            roundKey: 'r1',
          ),
        ),
      );
      await _settle(t);
      expect(find.text(pauseNoticeText), findsOneWidget);
      expect(find.text(pauseNoticeAction), findsOneWidget);

      // No bloquea: la pantalla sigue respondiendo con el aviso a la vista.
      await t.tap(find.text('toques 0'));
      await t.pump();
      expect(find.text('toques 1'), findsOneWidget);

      // Repintar la misma ronda no repite el aviso.
      await t.tap(find.text(pauseNoticeAction));
      await _settle(t);
      expect(find.text(pauseNoticeText), findsNothing);
      await t.tap(find.text('toques 1'));
      await _settle(t);
      expect(find.text(pauseNoticeText), findsNothing);
    });

    testWidgets('con 9 tragos no sale', (t) async {
      await t.pumpWidget(
        _wrap(
          const ConsequenceBanner(
            losses: {'Ana': 9},
            mode: ConsequenceMode.tragos,
            roundKey: 'r2',
          ),
        ),
      );
      await _settle(t);
      expect(find.text(pauseNoticeText), findsNothing);
    });

    testWidgets('en Puntos no sale aunque la cifra sea alta', (t) async {
      await t.pumpWidget(
        _wrap(
          const ConsequenceBanner(
            losses: {'Ana': 12},
            mode: ConsequenceMode.puntos,
            roundKey: 'r3',
          ),
        ),
      );
      await _settle(t);
      expect(find.text(pauseNoticeText), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('showPauseNoticeOnce: una vez por ronda y persona', (t) async {
      late BuildContext ctx;
      await t.pumpWidget(
        _wrap(
          Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      showPauseNoticeOnce(ctx, 'ronda-a', ['Ana']);
      await _settle(t);
      expect(find.text(pauseNoticeText), findsOneWidget);

      ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
      await _settle(t);
      showPauseNoticeOnce(ctx, 'ronda-a', ['Ana']);
      await _settle(t);
      expect(find.text(pauseNoticeText), findsNothing);

      // Otra persona en la misma ronda, o la misma persona en otra ronda: sí avisa.
      showPauseNoticeOnce(ctx, 'ronda-a', ['Luis']);
      await _settle(t);
      expect(find.text(pauseNoticeText), findsOneWidget);
      showPauseNoticeOnce(ctx, 'ronda-b', ['Luis']);
      await _settle(t);
      expect(find.text(pauseNoticeText), findsWidgets);
    });
  });

  group('aviso al activar Tragos', () {
    Future<void> pumpDialogHost(
      WidgetTester t, {
      bool sorbos = true,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            sorbosEnabledProvider.overrideWithValue(sorbos),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => TextButton(
                  onPressed: () => ensureAdult(context, ref),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('confirmar el +18 activa Tragos y sale la moderación', (t) async {
      await pumpDialogHost(t);
      await t.tap(find.text('abrir'));
      await _settle(t);
      expect(find.text(adultDialogBody), findsOneWidget);

      await t.tap(find.text(adultDialogConfirm));
      await _settle(t);
      expect(find.text(moderationOnActivate), findsOneWidget);
      final c = ProviderScope.containerOf(t.element(find.text('abrir')));
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
    });

    testWidgets('"Seguir sin +18" deja Puntos y no sale aviso', (t) async {
      await pumpDialogHost(t);
      await t.tap(find.text('abrir'));
      await _settle(t);
      await t.tap(find.text(adultDialogDecline));
      await _settle(t);
      expect(find.text(moderationOnActivate), findsNothing);
      final c = ProviderScope.containerOf(t.element(find.text('abrir')));
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
    });

    testWidgets('sin alcohol (SORBOS=false) el diálogo no habla de tragos', (
      t,
    ) async {
      await pumpDialogHost(t, sorbos: false);
      await t.tap(find.text('abrir'));
      await _settle(t);
      expect(find.text(adultDialogBodyNoAlcohol), findsOneWidget);
      expect(find.text(adultDialogFallbackNoAlcohol), findsOneWidget);
      expect(find.textContaining('trago'), findsNothing);
      expect(find.textContaining('alcohol'), findsNothing);

      await t.tap(find.text(adultDialogConfirm));
      await _settle(t);
      expect(find.text(moderationOnActivate), findsNothing);
    });
  });
}
