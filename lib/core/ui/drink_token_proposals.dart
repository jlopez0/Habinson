// PROPUESTA (fase 3): iconos candidatos para sustituir a ChipToken y SipToken
// como unidad de "tragos". NO se usa todavía en la app. Ver
// docs/research/icono_trago/hoja_contacto.png.
//
// Un trago es un sorbo: ninguna propuesta muestra un vaso lleno ni una
// botella, y no llevan marca. Todas aceptan [size], una cifra opcional
// ([value], en una chapa pequeña) y la variante [water] (misma forma y mismo
// peso visual, líquido de agua) para el "o agua".
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Estilo de la propuesta.
enum DrinkTokenStyle {
  /// A: chupito con líquido y burbujas.
  shot,

  /// B: vaso corto con un hielo y brillo.
  tumbler,

  /// C: chapa con vaso estilizado y gota.
  cap,
}

const Color _kAmber = Color(0xFFE8A33A);
const Color _kWater = Color(0xFF6EC3E6);
const Color _kWaterDeep = Color(0xFF1F6F8B);

/// PROPUESTA. Icono de trago con cifra opcional y variante agua.
class DrinkToken extends StatelessWidget {
  const DrinkToken({
    super.key,
    this.style = DrinkTokenStyle.shot,
    this.size = 40,
    this.value,
    this.water = false,
  });

  final DrinkTokenStyle style;
  final double size;

  /// Cifra opcional (p. ej. 3 en un boleto).
  final int? value;

  /// Variante agua: misma forma, líquido de agua.
  final bool water;

  @override
  Widget build(BuildContext context) {
    final what = water
        ? 'Vaso azul'
        : 'Vaso ámbar'; // TODO-CONTENIDO: etiqueta por modo (consequence_texts)
    return Semantics(
      label: value == null ? what : '$what, $value',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DrinkPainter(style, value, water)),
      ),
    );
  }
}

class _DrinkPainter extends CustomPainter {
  _DrinkPainter(this.style, this.value, this.water);

  final DrinkTokenStyle style;
  final int? value;
  final bool water;

  Color get _liquid => water ? _kWater : _kAmber;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    switch (style) {
      case DrinkTokenStyle.shot:
        _shot(canvas, s);
      case DrinkTokenStyle.tumbler:
        _tumbler(canvas, s);
      case DrinkTokenStyle.cap:
        _cap(canvas, s);
    }
    if (value != null) _badge(canvas, s, value!);
  }

  Paint _stroke(double s, Color c, {double w = 0.06}) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  // A: chupito, cuerpo cónico con base gruesa, líquido y burbujas.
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

  // B: vaso corto, un hielo y un brillo.
  void _tumbler(Canvas canvas, double s) {
    final body = RRect.fromLTRBAndCorners(
      s * 0.14,
      s * 0.18,
      s * 0.86,
      s * 0.90,
      topLeft: Radius.circular(s * 0.05),
      topRight: Radius.circular(s * 0.05),
      bottomLeft: Radius.circular(s * 0.14),
      bottomRight: Radius.circular(s * 0.14),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.surfaceHigh);
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(Rect.fromLTRB(0, s * 0.42, s, s), Paint()..color = _liquid);
    canvas.drawRect(
      Rect.fromLTRB(0, s * 0.80, s, s),
      Paint()..color = AppColors.paper.withValues(alpha: 0.3),
    );
    // Hielo: cubo girado, medio sumergido.
    canvas.save();
    canvas.translate(s * 0.55, s * 0.50);
    canvas.rotate(0.38);
    final ice = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.28, height: s * 0.28),
      Radius.circular(s * 0.05),
    );
    canvas.drawRRect(
      ice,
      Paint()..color = AppColors.paper.withValues(alpha: 0.55),
    );
    canvas.drawRRect(ice, _stroke(s, AppColors.paper, w: 0.035));
    canvas.restore();
    // Brillo vertical.
    canvas.drawLine(
      Offset(s * 0.25, s * 0.30),
      Offset(s * 0.25, s * 0.62),
      _stroke(s, AppColors.paper.withValues(alpha: 0.6), w: 0.06),
    );
    canvas.restore();
    canvas.drawRRect(body, _stroke(s, AppColors.brass));
  }

  // C: chapa (ficha) con vaso estilizado y una gota.
  void _cap(Canvas canvas, double s) {
    final c = Offset(s / 2, s / 2);
    final r = s / 2;
    final fill = water ? _kWaterDeep : AppColors.burgundy;
    canvas.drawCircle(c, r * 0.97, Paint()..color = AppColors.brass);
    canvas.drawCircle(c, r * 0.88, Paint()..color = fill);
    // Aro de puntos, como la ficha.
    const n = 20;
    final dash = _stroke(s, AppColors.paper.withValues(alpha: 0.8), w: 0.04)
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.76),
        i * 2 * math.pi / n,
        math.pi / n,
        false,
        dash,
      );
    }
    // Vaso estilizado.
    final glass = Path()
      ..moveTo(s * 0.33, s * 0.38)
      ..lineTo(s * 0.67, s * 0.38)
      ..lineTo(s * 0.62, s * 0.70)
      ..lineTo(s * 0.38, s * 0.70)
      ..close();
    canvas.save();
    canvas.clipPath(glass);
    canvas.drawRect(Rect.fromLTRB(0, s * 0.50, s, s), Paint()..color = _liquid);
    canvas.restore();
    canvas.drawPath(glass, _stroke(s, AppColors.paper, w: 0.05));
    // Gota encima.
    final drop = Path()
      ..moveTo(s * 0.5, s * 0.16)
      ..quadraticBezierTo(s * 0.60, s * 0.27, s * 0.5, s * 0.31)
      ..quadraticBezierTo(s * 0.40, s * 0.27, s * 0.5, s * 0.16);
    canvas.drawPath(drop, Paint()..color = _liquid);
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
      old.style != style || old.value != value || old.water != water;
}
