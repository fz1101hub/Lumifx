import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';
import 'advent_art.dart';

/// A box to open on its day: wrapped, or with its lid off and the light
/// of what was inside.
class GiftPainter extends CustomPainter {
  const GiftPainter(this.number, this.state, {this.lit = false});

  /// The nights left on its day; 0 is the big day.
  final int number;
  final AdventWindow state;

  /// Brighter than the others: today's.
  final bool lit;

  static const _papers = [
    (Color(0xFFE4556B), Color(0xFFFFE3B0)),
    (Color(0xFF3F7FD6), Color(0xFFFFF3E0)),
    (Color(0xFF2F9A74), Color(0xFFFFD36B)),
    (Color(0xFF8A5BD6), Color(0xFFFFB8D8)),
    (Color(0xFFE08A35), Color(0xFFFFF3E0)),
  ];

  @override
  bool shouldRepaint(GiftPainter old) =>
      old.number != number || old.state != state || old.lit != lit;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width * 0.74, size.height * 0.70);
    final foot = size.height * 0.94;
    final centre = size.width / 2;
    final box = Rect.fromLTWH(
        centre - side * 0.46, foot - side * 0.72, side * 0.92, side * 0.72);
    final lid = Rect.fromLTWH(
        centre - side / 2, box.top - side * 0.13, side, side * 0.22);
    final far = state == AdventWindow.shut;
    final big = number == 0;
    var (paper, ribbon) =
        big ? (Look.lamp, const Color(0xFFE4556B)) : _papers[number % 5];
    if (far) {
      paper = Color.lerp(paper, const Color(0xFF1A2140), 0.45)!;
      ribbon = Color.lerp(ribbon, const Color(0xFF1A2140), 0.35)!;
    }

    void glow(Offset at, double radius, double strength) {
      final area = Rect.fromCircle(center: at, radius: radius);
      canvas.drawRect(
          area,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              Look.lamp.withValues(alpha: strength),
              Look.lamp.withValues(alpha: strength * 0.35),
              Look.lamp.withValues(alpha: 0),
            ], stops: const [
              0.1,
              0.5,
              1
            ]).createShader(area));
    }

    // Its shadow on the shelf.
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(centre, foot),
            width: side * 1.1,
            height: side * 0.12),
        Paint()..color = const Color(0x66050812));
    if (state == AdventWindow.ready) {
      glow(box.center, side * 1.05, lit ? 0.85 : 0.34);
    }
    if (state == AdventWindow.open) {
      _light(canvas, box, side);
    }
    final body = RRect.fromRectAndRadius(box, Radius.circular(side * 0.05));
    canvas
      ..drawRRect(
          body,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(paper, Colors.white, 0.14)!,
                Color.lerp(paper, const Color(0xFF10142A), 0.22)!,
              ],
            ).createShader(box))
      ..drawRect(
          Rect.fromCenter(
              center: box.center, width: side * 0.15, height: box.height),
          Paint()..color = ribbon);
    if (state == AdventWindow.open) {
      // The dark inside, and the lid leaning on the side.
      canvas
        ..drawRect(Rect.fromLTWH(box.left, box.top, box.width, side * 0.05),
            Paint()..color = const Color(0xFFFFF1CC))
        ..save()
        ..translate(box.right - side * 0.02, foot - side * 0.03)
        ..rotate(-1.16);
      _lid(canvas, Rect.fromLTWH(0, -side * 0.2, side * 0.72, side * 0.2),
          paper, ribbon, side);
      canvas.restore();
      return;
    }
    _lid(canvas, lid, paper, ribbon, side);
    _bow(canvas, Offset(centre, lid.top), side, ribbon);
    // The nights left, on a tag; a star for the big day.
    final r = side * 0.215;
    final tag = box.center + Offset(0, side * 0.05);
    canvas.drawCircle(
        tag,
        r,
        Paint()
          ..color = lit
              ? const Color(0xFFFFF3D9)
              : far
                  ? const Color(0xFFCFC8D6)
                  : Look.paper);
    if (big) {
      canvas.drawPath(
          _star(tag, r * 0.74), Paint()..color = const Color(0xFFB5452F));
      return;
    }
    final text = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          fontFamily: Look.display,
          fontWeight: FontWeight.w700,
          fontSize: r * 1.24,
          height: 1,
          color: const Color(0xFF251B33),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, tag - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  void _light(Canvas canvas, Rect box, double side) {
    final beam = Path()
      ..moveTo(box.left + side * 0.04, box.top)
      ..lineTo(box.left - side * 0.14, box.top - side * 0.56)
      ..lineTo(box.right + side * 0.14, box.top - side * 0.56)
      ..lineTo(box.right - side * 0.04, box.top)
      ..close();
    canvas.drawPath(
        beam,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xD9FFDB94), Color(0x00FFDB94)],
          ).createShader(beam.getBounds()));
    final random = math.Random(number + 3);
    for (var i = 0; i < 6; i++) {
      final at = Offset(
        box.left + box.width * (0.08 + 0.84 * random.nextDouble()),
        box.top - side * (0.08 + 0.42 * random.nextDouble()),
      );
      canvas.drawPath(
          _star(at, side * (0.035 + 0.045 * random.nextDouble())),
          Paint()
            ..color = Look.party[i % Look.party.length]
                .withValues(alpha: 0.75 + 0.25 * random.nextDouble()));
    }
  }

  static void _lid(
      Canvas canvas, Rect lid, Color paper, Color ribbon, double side) {
    canvas
      ..drawRRect(
          RRect.fromRectAndRadius(lid, Radius.circular(side * 0.045)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(paper, Colors.white, 0.26)!,
                paper,
              ],
            ).createShader(lid))
      ..drawRect(
          Rect.fromCenter(
              center: lid.center, width: side * 0.17, height: lid.height),
          Paint()..color = Color.lerp(ribbon, Colors.white, 0.12)!);
  }

  static void _bow(Canvas canvas, Offset knot, double side, Color ribbon) {
    final light = Paint()..color = Color.lerp(ribbon, Colors.white, 0.18)!;
    for (final way in const [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(knot.dx, knot.dy)
        ..cubicTo(
            knot.dx + way * side * 0.10,
            knot.dy - side * 0.30,
            knot.dx + way * side * 0.40,
            knot.dy - side * 0.26,
            knot.dx + way * side * 0.30,
            knot.dy - side * 0.04)
        ..quadraticBezierTo(knot.dx + way * side * 0.18, knot.dy + side * 0.02,
            knot.dx, knot.dy);
      canvas
        ..drawPath(loop, light)
        ..drawPath(
            loop,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = side * 0.02
              ..color = const Color(0x40101428));
    }
    canvas.drawCircle(knot, side * 0.065, Paint()..color = ribbon);
  }

  static Path _star(Offset centre, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final at = centre +
          Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * 0.46);
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    return path..close();
  }
}
