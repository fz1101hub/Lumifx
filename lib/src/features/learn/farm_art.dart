import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';
import 'farm.dart';

/// The face of an animal of the farm.
class AnimalPainter extends CustomPainter {
  const AnimalPainter(this.animal, {this.happy = false});

  final FarmAnimal animal;

  /// With its eyes shut for joy.
  final bool happy;

  @override
  bool shouldRepaint(AnimalPainter old) =>
      old.animal != animal || old.happy != happy;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(r);
    _Face(canvas, happy).draw(animal);
    canvas.restore();
  }
}

/// Drawn in a circle of radius 1 around the origin.
class _Face {
  _Face(this.canvas, this.happy);

  final Canvas canvas;
  final bool happy;

  static const _ink = Color(0xFF241A2E);

  Paint _p(Color color) => Paint()..color = color;

  Paint _line(Color color, double wide) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = wide
    ..color = color;

  void _oval(double x, double y, double rx, double ry, Color color,
      {double turn = 0}) {
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(turn)
      ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
          _p(color))
      ..restore();
  }

  /// The same on the left and on the right.
  void _pair(double x, double y, double rx, double ry, Color color,
      {double turn = 0}) {
    _oval(-x, y, rx, ry, color, turn: -turn);
    _oval(x, y, rx, ry, color, turn: turn);
  }

  void _shape(List<Offset> points, Color color) =>
      canvas.drawPath(Path()..addPolygon(points, true), _p(color));

  void _eyes(double x, double y, [double r = 0.095]) {
    for (final side in const [-1.0, 1.0]) {
      if (happy) {
        canvas.drawArc(
            Rect.fromCircle(center: Offset(side * x, y + r * 0.5), radius: r),
            math.pi,
            math.pi,
            false,
            _line(_ink, r * 0.6));
      } else {
        canvas
          ..drawCircle(Offset(side * x, y), r, _p(_ink))
          ..drawCircle(Offset(side * x + r * 0.34, y - r * 0.36), r * 0.34,
              _p(Colors.white));
      }
    }
  }

  void _smile(double y, double wide, double deep, [double line = 0.045]) =>
      canvas.drawPath(
          Path()
            ..moveTo(-wide, y)
            ..quadraticBezierTo(0, y + deep * 2, wide, y),
          _line(_ink, line));

  void _cheeks(double x, double y) =>
      _pair(x, y, 0.13, 0.09, const Color(0x66FF6F8E));

  void draw(FarmAnimal animal) {
    switch (animal) {
      case FarmAnimal.cow:
        const coat = Color(0xFFFFF8EE);
        const patch = Color(0xFF4A3140);
        _pair(0.80, -0.26, 0.27, 0.13, patch, turn: 0.35);
        _pair(0.79, -0.25, 0.16, 0.07, const Color(0xFFF2A3AE), turn: 0.35);
        for (final side in const [-1.0, 1.0]) {
          canvas.drawPath(
              Path()
                ..moveTo(side * 0.26, -0.62)
                ..quadraticBezierTo(side * 0.52, -0.70, side * 0.46, -0.96)
                ..quadraticBezierTo(side * 0.66, -0.66, side * 0.42, -0.48)
                ..close(),
              _p(const Color(0xFFE8D2A6)));
        }
        final head = RRect.fromRectAndRadius(
            const Rect.fromLTRB(-0.60, -0.74, 0.60, 0.78),
            const Radius.circular(0.52));
        canvas
          ..drawRRect(head, _p(coat))
          ..save()
          ..clipRRect(head);
        _oval(-0.44, -0.30, 0.36, 0.46, patch, turn: 0.2);
        _oval(0.52, -0.62, 0.26, 0.24, patch);
        canvas.restore();
        _oval(0, 0.46, 0.60, 0.36, const Color(0xFFF6B3BB));
        _pair(0.22, 0.40, 0.075, 0.095, const Color(0xFFB8606E));
        _smile(0.58, 0.20, 0.08);
        // Seen on the dark patch as well.
        _oval(-0.28, -0.14, 0.15, 0.15, const Color(0xFFFFF8EE));
        _eyes(0.28, -0.14);
      case FarmAnimal.pig:
        const skin = Color(0xFFFFB3C1);
        const dark = Color(0xFFE9849A);
        for (final side in const [-1.0, 1.0]) {
          _shape([
            Offset(side * 0.30, -0.66), Offset(side * 0.80, -0.92), //
            Offset(side * 0.78, -0.30),
          ], dark);
        }
        _oval(0, 0.05, 0.84, 0.78, skin);
        _cheeks(0.56, 0.24);
        _oval(0, 0.24, 0.35, 0.26, const Color(0xFFFF9DB0));
        _pair(0.13, 0.24, 0.065, 0.10, const Color(0xFFB4536B));
        _eyes(0.36, -0.12);
        _smile(0.57, 0.16, 0.06);
      case FarmAnimal.duck:
        const down = Color(0xFFFFD84D);
        canvas.drawPath(
            Path()
              ..moveTo(-0.10, -0.70)
              ..quadraticBezierTo(-0.16, -0.98, 0.10, -0.98)
              ..quadraticBezierTo(0.02, -0.86, 0.12, -0.70),
            _p(down));
        _oval(0, 0, 0.78, 0.80, down);
        _cheeks(0.52, 0.18);
        _oval(0, 0.34, 0.44, 0.20, const Color(0xFFF07F1E));
        _oval(0, 0.25, 0.46, 0.17, const Color(0xFFFF9D33));
        _pair(0.12, 0.20, 0.032, 0.022, const Color(0xFFB65A10));
        _eyes(0.32, -0.16, 0.11);
      case FarmAnimal.frog:
        const skin = Color(0xFF6CCB5F);
        _pair(0.44, -0.52, 0.27, 0.28, skin);
        _oval(0, 0.10, 0.90, 0.68, skin);
        _oval(0, 0.40, 0.62, 0.32, const Color(0xFFC6EFA0));
        _pair(0.44, -0.54, 0.18, 0.19, Colors.white);
        _eyes(0.44, -0.52, 0.11);
        _pair(0.10, 0.06, 0.03, 0.022, const Color(0xFF347A33));
        _smile(0.24, 0.48, 0.16, 0.05);
      case FarmAnimal.cat:
        const fur = Color(0xFFF7A54A);
        const dark = Color(0xFFD97E26);
        for (final side in const [-1.0, 1.0]) {
          _shape([
            Offset(side * 0.70, -0.16), Offset(side * 0.68, -0.98), //
            Offset(side * 0.12, -0.62),
          ], fur);
          _shape([
            Offset(side * 0.60, -0.40), Offset(side * 0.60, -0.80), //
            Offset(side * 0.30, -0.60),
          ], const Color(0xFFFFC7C0));
        }
        _oval(0, 0.06, 0.82, 0.74, fur);
        for (final x in const [-0.16, 0.0, 0.16]) {
          canvas.drawLine(
              Offset(x, -0.64), Offset(x * 0.8, -0.40), _line(dark, 0.075));
        }
        _pair(0.17, 0.32, 0.24, 0.19, const Color(0xFFFFEBD2));
        _shape(const [
          Offset(-0.09, 0.14), Offset(0.09, 0.14), Offset(0, 0.25), //
        ], const Color(0xFFD9566B));
        canvas.drawPath(
            Path()
              ..moveTo(-0.18, 0.34)
              ..quadraticBezierTo(-0.06, 0.46, 0, 0.27)
              ..quadraticBezierTo(0.06, 0.46, 0.18, 0.34),
            _line(_ink, 0.04));
        for (final side in const [-1.0, 1.0]) {
          for (final y in const [0.20, 0.34]) {
            canvas.drawLine(
                Offset(side * 0.44, y + 0.02),
                Offset(side * 0.94, y + (y - 0.27) * 0.9),
                _line(Look.paper, 0.03));
          }
        }
        _eyes(0.34, -0.06, 0.11);
      case FarmAnimal.dog:
        const fur = Color(0xFFC98B54);
        const dark = Color(0xFF7A4A2A);
        _oval(0, 0, 0.72, 0.78, fur);
        _oval(0, -0.36, 0.15, 0.42, const Color(0xFFFFF1DD));
        _oval(0, 0.36, 0.44, 0.36, const Color(0xFFFFF1DD));
        canvas.drawPath(
            Path()
              ..moveTo(-0.12, 0.52)
              ..lineTo(0.12, 0.52)
              ..lineTo(0.12, 0.70)
              ..arcToPoint(const Offset(-0.12, 0.70),
                  radius: const Radius.circular(0.12))
              ..close(),
            _p(const Color(0xFFFF7E8E)));
        _oval(0, 0.18, 0.15, 0.11, _ink);
        canvas
          ..drawLine(
              const Offset(0, 0.28), const Offset(0, 0.42), _line(_ink, 0.04))
          ..drawPath(
              Path()
                ..moveTo(-0.24, 0.42)
                ..quadraticBezierTo(-0.10, 0.58, 0, 0.42)
                ..quadraticBezierTo(0.10, 0.58, 0.24, 0.42),
              _line(_ink, 0.045));
        _pair(0.70, -0.08, 0.20, 0.50, dark, turn: -0.18);
        _eyes(0.30, -0.14);
      case FarmAnimal.horse:
        const coat = Color(0xFFB9724A);
        const mane = Color(0xFF4E2C22);
        for (final side in const [-1.0, 1.0]) {
          _shape([
            Offset(side * 0.16, -0.66), Offset(side * 0.40, -1.0), //
            Offset(side * 0.46, -0.50),
          ], coat);
        }
        canvas
          ..drawRRect(
              RRect.fromRectAndRadius(
                  const Rect.fromLTRB(-0.48, -0.74, 0.48, 0.62),
                  const Radius.circular(0.40)),
              _p(coat))
          ..drawPath(
              Path()
                ..moveTo(-0.10, -0.60)
                ..lineTo(0.10, -0.60)
                ..lineTo(0.05, 0.26)
                ..lineTo(-0.05, 0.26)
                ..close(),
              _p(const Color(0xFFFFF1DD)));
        _oval(0, 0.56, 0.46, 0.34, const Color(0xFFE9B08C));
        _pair(0.18, 0.50, 0.055, 0.085, const Color(0xFF7A3F2C));
        _smile(0.70, 0.16, 0.05);
        canvas.drawPath(
            Path()
              ..moveTo(-0.24, -0.72)
              ..quadraticBezierTo(0, -1.06, 0.26, -0.72)
              ..quadraticBezierTo(0.24, -0.38, 0.02, -0.28)
              ..quadraticBezierTo(0.04, -0.46, -0.08, -0.52)
              ..quadraticBezierTo(-0.10, -0.40, -0.20, -0.36)
              ..close(),
            _p(mane));
        _eyes(0.30, -0.10);
      case FarmAnimal.rooster:
        const red = Color(0xFFE5433D);
        for (final (x, y, r) in const [
          (-0.26, -0.66, 0.18), (0.0, -0.76, 0.21), (0.26, -0.66, 0.18), //
        ]) {
          canvas.drawCircle(Offset(x, y), r, _p(red));
        }
        _oval(0, 0.04, 0.68, 0.74, const Color(0xFFFFF6E6));
        _pair(0.10, 0.60, 0.11, 0.20, red, turn: 0.15);
        _shape(const [
          Offset(-0.24, 0.14), Offset(0.24, 0.14), Offset(0, 0.52), //
        ], const Color(0xFFF59B23));
        _shape(const [
          Offset(-0.24, 0.14), Offset(0, 0.02), Offset(0.24, 0.14), //
        ], const Color(0xFFFFB942));
        _cheeks(0.44, 0.18);
        _eyes(0.28, -0.12, 0.10);
    }
  }
}
