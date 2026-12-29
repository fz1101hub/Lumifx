import 'package:flutter/material.dart';

import '../common/look.dart';

/// A monster more afraid than frightening.
class MonsterPainter extends CustomPainter {
  const MonsterPainter(this.color, {this.eyes = 2, this.horns = true});

  final Color color;

  /// One, two or three.
  final int eyes;
  final bool horns;

  @override
  bool shouldRepaint(MonsterPainter old) =>
      old.color != color || old.eyes != eyes || old.horns != horns;

  @override
  void paint(Canvas canvas, Size size) {
    // As tall as the picture, horns and all, standing at its foot.
    final s = size.height / 1.24;
    final foot = Offset(size.width / 2, size.height * 0.98);
    Offset p(double x, double y) => foot + Offset(x * s, -y * s);
    Paint fill(Color color) => Paint()..color = color;
    final body = Path()
      ..moveTo(p(-0.40, 0).dx, p(0, 0).dy)
      ..cubicTo(p(-0.50, 0).dx, p(0, 0.60).dy, p(-0.40, 0).dx, p(0, 1.0).dy,
          p(0, 0).dx, p(0, 1.0).dy)
      ..cubicTo(p(0.40, 0).dx, p(0, 1.0).dy, p(0.50, 0).dx, p(0, 0.60).dy,
          p(0.40, 0).dx, p(0, 0).dy);
    for (var i = 0; i < 4; i++) {
      final right = 0.40 - 0.2 * i;
      body.quadraticBezierTo(p(right - 0.1, 0).dx,
          p(0, i.isEven ? 0.12 : -0.02).dy, p(right - 0.2, 0).dx, p(0, 0).dy);
    }
    if (horns) {
      for (final side in const [-1.0, 1.0]) {
        canvas.drawPath(
            Path()
              ..moveTo(p(side * 0.12, 0).dx, p(0, 0.94).dy)
              ..quadraticBezierTo(p(side * 0.34, 0).dx, p(0, 1.02).dy,
                  p(side * 0.30, 0).dx, p(0, 1.22).dy)
              ..quadraticBezierTo(p(side * 0.46, 0).dx, p(0, 1.0).dy,
                  p(side * 0.30, 0).dx, p(0, 0.84).dy)
              ..close(),
            fill(const Color(0xFFFFE6B8)));
      }
    }
    final box = Rect.fromPoints(p(-0.45, 1), p(0.45, 0));
    canvas.drawPath(
        body..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.22)!,
              Color.lerp(color, Look.night, 0.38)!,
            ],
          ).createShader(box));
    for (var i = 0; i < eyes; i++) {
      final at = p((i - (eyes - 1) / 2) * 0.28, 0.66);
      final r = s * (eyes == 1 ? 0.18 : 0.125);
      canvas
        ..drawCircle(at, r, fill(Colors.white))
        ..drawCircle(at + Offset(r * 0.15, r * 0.2), r * 0.52, fill(Look.night))
        ..drawCircle(at + Offset(r * 0.35, 0), r * 0.16, fill(Colors.white));
    }
    canvas
      ..drawPath(
          Path()
            ..moveTo(p(-0.16, 0).dx, p(0, 0.38).dy)
            ..quadraticBezierTo(
                p(0, 0).dx, p(0, 0.26).dy, p(0.16, 0).dx, p(0, 0.38).dy),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.035
            ..color = Look.night)
      ..drawPath(
          Path()
            ..addPolygon(
                [p(-0.09, 0.35), p(-0.02, 0.33), p(-0.05, 0.27)], true),
          fill(Colors.white));
  }
}
