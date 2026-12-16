// Icono de trago: chupito con líquido y burbujas. Unidad visual de "trago" en
// modo Tragos (D35); en Puntos no se usa (ahí va `ChipToken`).
//
// Un trago es un sorbo: no muestra un vaso lleno ni una botella, y no lleva
// marca. Acepta [size], una cifra opcional ([value], en una chapa pequeña) y la
// variante [water] (misma forma y mismo peso visual, líquido de agua) para el
// "o agua".
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../consequences/consequence_texts.dart';

const Color _kAmber = AppColors.gold;
const Color _kWater = AppColors.gameAzulClaro;

/// Icono de trago con cifra opcional y variante agua.
class DrinkToken extends StatelessWidget {
  const DrinkToken({
    super.key,
    this.size = 40,
    this.value,
    this.water = false,
  });

  final double size;

  /// Cifra opcional (p. ej. 3 en un boleto).
  final int? value;

  /// Variante agua: misma forma, líquido de agua.
  final bool water;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: drinkTokenLabel(water: water, value: value),
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DrinkPainter(value, water)),
      ),
    );
  }
}

class _DrinkPainter extends CustomPainter {
  _DrinkPainter(this.value, this.water);

  final int? value;
  final bool water;

  Color get _liquid => water ? _kWater : _kAmber;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    _shot(canvas, s);
    if (value != null) _badge(canvas, s, value!);
  }

  Paint _stroke(double s, Color c, {double w = 0.06}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  // Chupito: cuerpo cónico con base gruesa, líquido y burbujas.
  void _shot(Canvas canvas, double s) {
    final body = Path()
      ..moveTo(s * 0.16, s * 0.10)
      ..lineTo(s * 0.84, s * 0.10)
      ..lineTo(s * 0.70, s * 0.90)
      ..lineTo(s * 0.30, s * 0.90)
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.surfaceHigh);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(Rect.fromLTRB(0, s * 0.34, s, s), Paint()..color = _liquid);
    canvas.drawLine(
      Offset(0, s * 0.34),
      Offset(s, s * 0.34),
      _stroke(s, AppColors.paper.withValues(alpha: 0.7), w: 0.04),
    );
    // Base gruesa de vidrio.
    canvas.drawRect(
      Rect.fromLTRB(0, s * 0.80, s, s),
      Paint()..color = AppColors.paper.withValues(alpha: 0.35),
    );
    final b = Paint()..color = AppColors.paper.withValues(alpha: 0.75);
    canvas.drawCircle(Offset(s * 0.42, s * 0.62), s * 0.045, b);
    canvas.drawCircle(Offset(s * 0.56, s * 0.52), s * 0.035, b);
    canvas.drawCircle(Offset(s * 0.50, s * 0.72), s * 0.028, b);
    canvas.restore();
    canvas.drawPath(body, _stroke(s, AppColors.brass));
    canvas.drawLine(
      Offset(s * 0.16, s * 0.10),
      Offset(s * 0.84, s * 0.10),
      _stroke(s, AppColors.paper, w: 0.07),
    );
  }

  // Chapa con cifra en la esquina inferior derecha.
  void _badge(Canvas canvas, double s, int v) {
    final r = s * 0.25;
    final c = Offset(s - r, s - r);
    canvas.drawCircle(c, r, Paint()..color = AppColors.brass);
    canvas.drawCircle(c, r * 0.85, Paint()..color = AppColors.burgundy);
    var fs = r * 1.25;
    late TextPainter tp;
    while (true) {
      tp = TextPainter(
        text: TextSpan(
          text: '$v',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w700,
            fontSize: fs,
            height: 1,
            color: AppColors.paper,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      if (tp.width <= r * 1.3 || fs < 5) break;
      fs -= 1;
    }
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_DrinkPainter old) =>
      old.value != value || old.water != water;
}
