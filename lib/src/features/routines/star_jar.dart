import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A glass jar with the stars of a child, one by one until it is full.
class StarJarPainter extends CustomPainter {
  const StarJarPainter(this.stars);

  final int stars;

  /// More than these cannot be told apart.
  static const most = 60;

  @override
  bool shouldRepaint(StarJarPainter old) => old.stars != stars;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final at = Offset(size.width / 2, h * 0.56);
    final wide = math.min(size.width * 0.9, h * 0.86);
    final jar = Rect.fromCenter(center: at, width: wide, height: h * 0.80);
    final full = (stars / most).clamp(0.0, 1.0);
    final halo = Rect.fromCircle(center: at, radius: h * 0.74);
    if (stars > 0) {
      canvas.drawRect(
          halo,
          Paint()
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFC94D).withValues(alpha: 0.28 + 0.32 * full),
              const Color(0x00FFC94D),
            ]).createShader(halo));
    }
    final glass = RRect.fromRectAndCorners(jar,
        topLeft: Radius.circular(wide * 0.24),
        topRight: Radius.circular(wide * 0.24),
        bottomLeft: Radius.circular(wide * 0.18),
        bottomRight: Radius.circular(wide * 0.18));
    canvas.drawRRect(glass,
        Paint()..color = const Color(0xFFBFD0FF).withValues(alpha: 0.12));
    // Piled up from the bottom, a row above the other.
    final random = math.Random(3);
    final r = wide * 0.074;
    const row = 6;
    for (var i = 0; i < math.min(stars, most); i++) {
      final line = i ~/ row;
      final inLine = math.min(row, math.min(stars, most) - line * row);
      final x = (i % row - (inLine - 1) / 2) * wide * 0.142 +
          (line.isOdd ? r * 0.7 : -r * 0.2) +
          (random.nextDouble() - 0.5) * r * 0.5;
      final y = jar.bottom -
          r * 1.5 -
          line * h * 0.068 -
          (random.nextDouble() - 0.5) * r * 0.5;
      final turn = random.nextDouble() * 1.2;
      final star = Path()
        ..addPolygon([
          for (var k = 0; k < 10; k++)
            Offset(at.dx + x, y) +
                Offset(math.sin(turn + k * math.pi / 5),
                        -math.cos(turn + k * math.pi / 5)) *
                    (k.isEven ? r : r * 0.5),
        ], true);
      canvas.drawPath(
          star,
          Paint()
            ..color = const [
              Color(0xFFFFD866),
              Color(0xFFFFC23D),
              Color(0xFFFFE9A0),
            ][i % 3]);
    }
    canvas
      ..drawRRect(
          glass,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFFDCE6FF).withValues(alpha: 0.65))
      ..drawLine(
          Offset(jar.left + wide * 0.12, jar.top + h * 0.20),
          Offset(jar.left + wide * 0.12, jar.bottom - h * 0.22),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = wide * 0.035
            ..color = Colors.white.withValues(alpha: 0.35))
      // The lid.
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(at.dx, jar.top - h * 0.035),
                  width: wide * 0.72,
                  height: h * 0.11),
              Radius.circular(h * 0.035)),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFB98CFF), Color(0xFF7A5CE0)],
            ).createShader(jar));
  }
}
