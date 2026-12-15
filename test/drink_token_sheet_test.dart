// Genera docs/research/icono_trago/*.png. Solo se ejecuta con la variable de
// entorno GEN_ICON_SHEET=1; por defecto queda omitido. Hoja del chupito (DrinkToken).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:habinson/app/theme.dart';
import 'package:habinson/core/ui/drink_token.dart';

Widget _cell(double size, int? v, bool water) => Padding(
  padding: const EdgeInsets.all(8),
  child: DrinkToken(size: size, value: v, water: water),
);

Future<void> _save(
  WidgetTester t,
  Widget w,
  Size sz,
  String path,
  double ratio,
) async {
  final key = GlobalKey();
  t.view.physicalSize = sz;
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: Container(color: AppColors.background, child: w),
        ),
      ),
    ),
  );
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  final run = Platform.environment['GEN_ICON_SHEET'] == '1';
  testWidgets('hoja de contacto', skip: !run, (t) async {
    final fb = File('assets/fonts/AlfaSlabOne-Regular.ttf').readAsBytesSync();
    final loader = FontLoader(AppFonts.display)
      ..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(fb))));
    await loader.load();
    const dir = 'docs/research/icono_trago';
    const sizes = [24.0, 48.0, 96.0];
    final cells = <Widget>[const SizedBox(width: 8)];
    for (final sz in sizes) {
      cells
        ..add(_cell(sz, null, false))
        ..add(_cell(sz, 3, false))
        ..add(_cell(sz, 3, true))
        ..add(const SizedBox(width: 12));
    }
    await _save(
      t,
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(mainAxisSize: MainAxisSize.min, children: cells),
      ),
      const Size(1000, 200),
      '$dir/hoja_contacto.png',
      1,
    );
    await _save(
      t,
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _cell(96, 3, false),
            _cell(96, 3, true),
            _cell(48, null, false),
            _cell(24, null, false),
          ],
        ),
      ),
      const Size(600, 200),
      '$dir/a_chupito.png',
      2,
    );
  });
}
