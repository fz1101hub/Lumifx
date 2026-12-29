import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';

/// A football.
class BallPainter extends CustomPainter {
  const BallPainter(this.lights);

  /// The colours of the team, shining on it.
  final List<Color> lights;

  @override
  bool shouldRepaint(BallPainter old) => old.lights != lights;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ball = Rect.fromCircle(center: at, radius: r);
    canvas
      ..drawCircle(
          at,
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.45),
              radius: 1.05,
              colors: [Colors.white, Color(0xFFE8ECF8), Color(0xFF8C97BF)],
              stops: [0, 0.55, 1],
            ).createShader(ball))
      ..save()
      ..clipPath(Path()..addOval(ball));
    Path patch(Offset centre, double size, double turn) => Path()
      ..addPolygon([
        for (var i = 0; i < 5; i++)
          centre +
              Offset(math.sin(turn + i * 1.2566),
                      -math.cos(turn + i * 1.2566)) *
                  size,
      ], true);
    final black = Paint()..color = const Color(0xFF1B2138);
    final seam = Paint()
      ..color = const Color(0xFF1B2138)
      ..strokeWidth = r * 0.035;
    canvas.drawPath(patch(at, r * 0.40, 0), black);
    for (var i = 0; i < 5; i++) {
      Offset way(double turn) =>
          Offset(math.sin(i * 1.2566 + turn), -math.cos(i * 1.2566 + turn));
      canvas
        ..drawPath(
            patch(at + way(0) * r * 1.02, r * 0.38, math.pi + i * 1.2566),
            black)
        ..drawLine(at + way(0) * r * 0.38, at + way(0) * r * 0.70, seam)
        ..drawLine(
            at + way(-0.33) * r * 0.78, at + way(-0.6283) * r * 0.86, seam)
        ..drawLine(at + way(0.33) * r * 0.78, at + way(0.6283) * r * 0.86, seam)
        ..drawLine(at + way(0.6283) * r * 0.86, at + way(0.6283) * r, seam);
    }
    // The team's colours along its edge.
    for (final (i, light) in lights.indexed) {
      canvas.drawArc(
          ball.deflate(r * 0.03),
          math.pi * 0.1 + i * math.pi * 0.8 / lights.length,
          math.pi * 0.8 / lights.length,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.07
            ..color = light.withValues(alpha: 0.75));
    }
    canvas.restore();
  }
}

/// The turn at a board game: the pawn of who plays, the time they have
/// left as a ring around it, or the die they rolled.
class TurnPainter extends CustomPainter {
  const TurnPainter({required this.color, this.left, this.rolled});

  final Color color;

  /// From 1 to 0; no ring when null.
  final double? left;
  final int? rolled;

  static const _pips = [
    [4],
    [0, 8],
    [0, 4, 8],
    [0, 2, 6, 8],
    [0, 2, 4, 6, 8],
    [0, 2, 3, 5, 6, 8],
  ];

  @override
  bool shouldRepaint(TurnPainter old) =>
      old.color != color || old.left != left || old.rolled != rolled;

  @override
  void paint(Canvas canvas, Size size) {
    final at = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final halo = Rect.fromCircle(center: at, radius: r);
    canvas.drawRect(
        halo,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: 0.75),
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0),
          ], stops: const [
            0.1,
            0.55,
            1
          ]).createShader(halo));
    if (left case final left?) {
      final ring = Rect.fromCircle(center: at, radius: r * 0.80);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.09;
      canvas
        ..drawOval(ring, stroke..color = Look.lifted)
        ..drawArc(ring, -math.pi / 2, math.pi * 2 * left.clamp(0.0, 1.0), false,
            stroke..color = Color.lerp(color, Colors.white, 0.35)!);
    }
    final dice = rolled;
    if (dice == null || dice < 1 || dice > 6) {
      if (left == null) {
        _pawn(canvas, at + Offset(0, r * 0.56), r * 1.12);
      }
      return;
    }
    // Beside the seconds, or alone and larger.
    final s = left == null ? r * 0.92 : r * 0.44;
    canvas
      ..save()
      ..translate(at.dx, left == null ? at.dy : at.dy + r * 0.40)
      ..rotate(-0.12);
    final face = Rect.fromCenter(center: Offset.zero, width: s, height: s);
    canvas
      ..drawRRect(
          RRect.fromRectAndRadius(
              face.shift(Offset(s * 0.04, s * 0.08)), Radius.circular(s * 0.2)),
          Paint()..color = Look.night.withValues(alpha: 0.5))
      ..drawRRect(
          RRect.fromRectAndRadius(face, Radius.circular(s * 0.2)),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFDAD6CC)],
            ).createShader(face));
    for (final pip in _pips[dice - 1]) {
      canvas.drawCircle(
          Offset((pip % 3 - 1) * s * 0.27, (pip ~/ 3 - 1) * s * 0.27),
          s * 0.088,
          Paint()..color = const Color(0xFF26304F));
    }
    canvas.restore();
  }

  void _pawn(Canvas canvas, Offset foot, double s) {
    final box = Rect.fromLTWH(foot.dx - s / 2, foot.dy - s, s, s);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Color.lerp(color, Colors.white, 0.55)!,
          color,
          Color.lerp(color, Look.night, 0.45)!,
        ],
        stops: const [0.2, 0.5, 0.85],
      ).createShader(box);
    canvas
      ..drawOval(
          Rect.fromCenter(
              center: foot + Offset(0, s * 0.01),
              width: s * 0.84,
              height: s * 0.16),
          Paint()..color = Look.night.withValues(alpha: 0.5))
      ..drawPath(
          Path()
            ..moveTo(foot.dx - s * 0.34, foot.dy)
            ..quadraticBezierTo(foot.dx - s * 0.12, foot.dy - s * 0.24,
                foot.dx - s * 0.12, foot.dy - s * 0.64)
            ..lineTo(foot.dx + s * 0.12, foot.dy - s * 0.64)
            ..quadraticBezierTo(foot.dx + s * 0.12, foot.dy - s * 0.24,
                foot.dx + s * 0.34, foot.dy)
            ..close(),
          paint)
      ..drawCircle(foot - Offset(0, s * 0.77), s * 0.21, paint);
  }
}

/// How near the hidden thing is: a thermometer between ice and fire.
class ThermometerPainter extends CustomPainter {
  const ThermometerPainter({required this.heat, required this.color});

  /// From 0, icy, to 1.
  final double heat;
  final Color color;

  @override
  bool shouldRepaint(ThermometerPainter old) =>
      old.heat != heat || old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final at = Offset(w / 2, h / 2);
    final halo = Rect.fromCenter(center: at, width: w, height: h);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withValues(alpha: 0.55),
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0),
          ], stops: const [
            0,
            0.55,
            1
          ]).createShader(halo));
    // Snow while it is cold, sparks as it warms up.
    final random = math.Random(4);
    for (var i = 0; i < 54; i++) {
      final spot = Offset(random.nextDouble() * w, random.nextDouble() * h);
      final near = random.nextDouble();
      final cold = i.isEven;
      final seen = cold ? (1 - heat * 1.6) : (heat * 1.6 - 0.6);
      if (seen <= 0) {
        continue;
      }
      canvas.drawCircle(
          spot,
          (cold ? 1.4 : 1.2) + 2.4 * near,
          Paint()
            ..color = (cold
                    ? Colors.white
                    : Color.lerp(const Color(0xFFFFD36B),
                        const Color(0xFFFF6A2B), near)!)
                .withValues(alpha: (0.3 + 0.6 * near) * seen.clamp(0, 1)));
    }
    final r = h * 0.125;
    final wide = r * 1.02;
    final top = h * 0.06;
    final bulb = Offset(w / 2, h * 0.94 - r);
    final glass = Path.combine(
      PathOperation.union,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTRB(
                at.dx - wide / 2 - 7, top, at.dx + wide / 2 + 7, bulb.dy),
            Radius.circular(wide))),
      Path()..addOval(Rect.fromCircle(center: bulb, radius: r + 7)),
    );
    canvas.drawPath(glass, Paint()..color = Look.paper);
    final room = bulb.dy - r * 0.6 - top - wide * 0.7;
    final level = bulb.dy - r * 0.6 - room * (0.08 + 0.92 * heat);
    canvas
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(
                  at.dx - wide / 2, top + 7, at.dx + wide / 2, bulb.dy),
              Radius.circular(wide / 2)),
          Paint()..color = Look.shelf)
      ..drawPath(
          Path.combine(
              PathOperation.union,
              Path()
                ..addRRect(RRect.fromRectAndRadius(
                    Rect.fromLTRB(at.dx - wide / 2 + 4, level,
                        at.dx + wide / 2 - 4, bulb.dy),
                    Radius.circular(wide / 2))),
              Path()..addOval(Rect.fromCircle(center: bulb, radius: r - 2))),
          Paint()..color = color)
      ..drawCircle(bulb + Offset(-r * 0.32, -r * 0.32), r * 0.2,
          Paint()..color = Colors.white.withValues(alpha: 0.65));
    for (var i = 0; i < 7; i++) {
      final y = bulb.dy - r * 0.6 - room * (0.08 + 0.92 * i / 6);
      canvas.drawLine(
          Offset(at.dx + wide / 2 + 16, y),
          Offset(at.dx + wide / 2 + (i.isEven ? 38 : 28), y),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3
            ..color = Look.paper.withValues(alpha: i / 6 <= heat ? 0.95 : 0.4));
    }
  }
}

/// A light bulb, out or lit in a colour.
class BulbPainter extends CustomPainter {
  const BulbPainter(this.color);

  final Color? color;

  @override
  bool shouldRepaint(BulbPainter old) => old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final at = Offset(w / 2, h * 0.54);
    final r = size.shortestSide * 0.24;
    final color = this.color;
    if (color != null) {
      final halo =
          Rect.fromCircle(center: at, radius: size.shortestSide * 0.62);
      canvas.drawRect(
          halo,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.9),
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0),
            ], stops: const [
              0.2,
              0.55,
              1
            ]).createShader(halo));
    }
    canvas
      ..drawLine(
          Offset(w / 2, 0),
          Offset(w / 2, at.dy - r * 1.7),
          Paint()
            ..strokeWidth = 3
            ..color = Look.lifted)
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: at - Offset(0, r * 1.42),
                  width: r * 0.86,
                  height: r * 0.72),
              Radius.circular(r * 0.16)),
          Paint()..color = const Color(0xFF66729A));
    final glass = Path.combine(
        PathOperation.union,
        Path()..addOval(Rect.fromCircle(center: at, radius: r)),
        Path()
          ..addPolygon([
            at + Offset(-r * 0.43, -r * 1.15),
            at + Offset(r * 0.43, -r * 1.15),
            at + Offset(r * 0.88, -r * 0.42),
            at + Offset(-r * 0.88, -r * 0.42),
          ], true));
    canvas
      ..drawPath(
          glass,
          Paint()
            ..shader = RadialGradient(
              colors: color == null
                  ? const [Color(0xFF3A4672), Color(0xFF222C4E)]
                  : [Colors.white, Color.lerp(color, Colors.white, 0.18)!],
            ).createShader(Rect.fromCircle(center: at, radius: r * 1.15)))
      ..drawPath(
          Path()
            ..moveTo(at.dx - r * 0.26, at.dy - r * 0.9)
            ..lineTo(at.dx - r * 0.20, at.dy)
            ..lineTo(at.dx - r * 0.06, at.dy - r * 0.26)
            ..lineTo(at.dx + r * 0.06, at.dy)
            ..lineTo(at.dx + r * 0.20, at.dy - r * 0.26)
            ..lineTo(at.dx + r * 0.26, at.dy - r * 0.9),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.055
            ..color = color == null
                ? const Color(0xFF66729A)
                : const Color(0xFFFFB84D));
  }
}

/// How loud it is, on a dial with the colours the lamps would take.
class GaugePainter extends CustomPainter {
  const GaugePainter({required this.level, required this.colorAt});

  /// From 0, silence, to 1.
  final double level;
  final Color Function(double level) colorAt;

  @override
  bool shouldRepaint(GaugePainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width * 0.44, size.height * 0.80);
    final at = Offset(size.width / 2, size.height * 0.92);
    final now = colorAt(level);
    final halo = Rect.fromCircle(center: at, radius: r * 1.35);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, at.dy + r * 0.1))
      ..drawRect(
          halo,
          Paint()
            ..shader = RadialGradient(colors: [
              now.withValues(alpha: 0.5),
              now.withValues(alpha: 0.16),
              now.withValues(alpha: 0),
            ], stops: const [
              0.1,
              0.55,
              1
            ]).createShader(halo))
      ..restore();
    const parts = 21;
    for (var i = 0; i < parts; i++) {
      final here = (i + 0.5) / parts;
      final color = colorAt(here);
      canvas.drawArc(
          Rect.fromCircle(center: at, radius: r * 0.86),
          math.pi + (i + 0.14) * math.pi / parts,
          math.pi / parts * 0.72,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.24
            ..color = here <= level
                ? Color.lerp(color, Colors.white, 0.15)!
                : Color.lerp(color, Look.night, 0.72)!);
    }
    final angle = math.pi + level.clamp(0.0, 1.0) * math.pi;
    canvas
      ..drawLine(
          at,
          at + Offset(math.cos(angle), math.sin(angle)) * r * 0.66,
          Paint()
            ..color = Look.paper
            ..strokeCap = StrokeCap.round
            ..strokeWidth = r * 0.055)
      ..drawCircle(at, r * 0.10, Paint()..color = Look.paper);
  }
}
