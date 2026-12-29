import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'feelings.dart';

/// A lamp with the face of a feeling, glowing in its colour.
class FeelingPainter extends CustomPainter {
  const FeelingPainter(this.feeling, this.color);

  final Feeling feeling;
  final Color color;

  static const _ink = Color(0xFF231B33);

  @override
  bool shouldRepaint(FeelingPainter old) =>
      old.feeling != feeling || old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.shortestSide / 2);
    final halo = Rect.fromCircle(center: Offset.zero, radius: 1.35);
    final face = Rect.fromCircle(center: Offset.zero, radius: 0.84);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.085
      ..color = _ink;
    final ink = Paint()..color = _ink;
    canvas
      ..drawRect(
          halo,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.75),
              color.withValues(alpha: 0.30),
              color.withValues(alpha: 0),
            ], stops: const [
              0.45,
              0.72,
              1
            ]).createShader(halo))
      ..drawOval(
          face,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.25, -0.40),
              radius: 0.95,
              colors: [
                Color.lerp(color, Colors.white, 0.62)!,
                Color.lerp(color, Colors.white, 0.14)!,
              ],
            ).createShader(face));

    void curve(double x, double y, double wide, double deep) => canvas.drawPath(
        Path()
          ..moveTo(x - wide, y)
          ..quadraticBezierTo(x, y + deep * 2, x + wide, y),
        line);
    void eyes([double r = 0.10]) {
      for (final x in const [-0.30, 0.30]) {
        canvas
          ..drawCircle(Offset(x, -0.12), r, ink)
          ..drawCircle(Offset(x + r * 0.35, -0.12 - r * 0.4), r * 0.33,
              Paint()..color = Colors.white);
      }
    }

    void brows(double inner, double outer) {
      for (final side in const [-1.0, 1.0]) {
        canvas.drawLine(
            Offset(side * 0.16, inner), Offset(side * 0.46, outer), line);
      }
    }

    switch (feeling) {
      case Feeling.happy:
        for (final x in const [-0.30, 0.30]) {
          canvas.drawArc(
              Rect.fromCircle(center: Offset(x, -0.08), radius: 0.14),
              math.pi,
              math.pi,
              false,
              line);
        }
        canvas
          ..drawPath(
              Path()
                ..moveTo(-0.42, 0.14)
                ..lineTo(0.42, 0.14)
                ..quadraticBezierTo(0.36, 0.60, 0, 0.60)
                ..quadraticBezierTo(-0.36, 0.60, -0.42, 0.14)
                ..close(),
              ink)
          ..drawOval(
              Rect.fromCenter(
                  center: const Offset(0, 0.50), width: 0.38, height: 0.18),
              Paint()..color = const Color(0xFFFF7E8E));
      case Feeling.calm:
        for (final x in const [-0.30, 0.30]) {
          curve(x, -0.12, 0.14, 0.07);
        }
        curve(0, 0.26, 0.26, 0.10);
      case Feeling.sad:
        brows(-0.42, -0.30);
        eyes();
        curve(0, 0.42, 0.26, -0.11);
        canvas.drawPath(
            Path()
              ..moveTo(0.40, 0.02)
              ..quadraticBezierTo(0.54, 0.24, 0.40, 0.28)
              ..quadraticBezierTo(0.26, 0.24, 0.40, 0.02),
            Paint()..color = const Color(0xFFE6F3FF));
      case Feeling.angry:
        brows(-0.24, -0.42);
        eyes(0.09);
        canvas.drawPath(
            Path()
              ..moveTo(-0.30, 0.40)
              ..lineTo(-0.15, 0.30)
              ..lineTo(0, 0.40)
              ..lineTo(0.15, 0.30)
              ..lineTo(0.30, 0.40),
            line..strokeJoin = StrokeJoin.round);
      case Feeling.worried:
        brows(-0.46, -0.34);
        eyes(0.12);
        canvas.drawPath(
            Path()
              ..moveTo(-0.28, 0.36)
              ..cubicTo(-0.14, 0.22, -0.08, 0.48, 0.06, 0.34)
              ..cubicTo(0.14, 0.26, 0.20, 0.42, 0.28, 0.32),
            line);
      case Feeling.tired:
        for (final x in const [-0.30, 0.30]) {
          canvas.drawLine(
              Offset(x - 0.14, -0.08), Offset(x + 0.14, -0.08), line);
        }
        canvas.drawOval(
            Rect.fromCenter(
                center: const Offset(0, 0.30), width: 0.24, height: 0.30),
            ink);
        for (final (x, y, s) in const [
          (0.52, -0.62, 0.17),
          (0.76, -0.88, 0.12)
        ]) {
          canvas.drawPath(
              Path()
                ..moveTo(x - s / 2, y - s / 2)
                ..lineTo(x + s / 2, y - s / 2)
                ..lineTo(x - s / 2, y + s / 2)
                ..lineTo(x + s / 2, y + s / 2),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = 0.055
                ..color = Colors.white);
        }
    }
    canvas.restore();
  }
}
