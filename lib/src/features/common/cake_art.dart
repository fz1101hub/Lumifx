import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'look.dart';

/// A birthday cake with a candle for each year, or the years themselves as
/// candles when there are too many, and a name in icing.
class CakePainter extends CustomPainter {
  const CakePainter({
    required this.flames,
    this.number,
    this.name = '',
    this.smoke,
    this.light = 1,
    this.words = const TextStyle(fontFamily: Look.display),
  });

  /// How bright each candle burns, from 0 (out) to 1.
  final List<double> flames;

  /// Candles in the shape of these digits, in place of plain ones; one
  /// flame each.
  final String? number;
  final String name;

  /// How far the smoke of candles just blown out has risen, 0 to 1.
  final double? smoke;

  /// How well the cake is seen: 0 in the dark, 1 with the lights on.
  final double light;

  /// The font of the name.
  final TextStyle words;

  @override
  bool shouldRepaint(CakePainter old) => true;

  Color _seen(Color color, double glow) => Color.lerp(
      Color.lerp(color, Look.night, 0.72)!,
      color,
      math.max(light, glow).clamp(0.0, 1.0))!;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final u = math.min(size.width * 0.92, size.height * 1.15);
    final cx = size.width / 2;
    final foot = size.height * 0.95;
    final burning = flames.isEmpty
        ? 0.0
        : flames.fold(0.0, (sum, f) => sum + f) / flames.length;
    final glow = burning * 0.95;

    // The plate.
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, foot), width: u * 0.88, height: u * 0.075),
      Paint()..color = _seen(const Color(0xFF8FA0D8), glow * 0.7),
    );
    final lower =
        Rect.fromLTRB(cx - u * 0.36, foot - u * 0.24, cx + u * 0.36, foot);
    final upper = Rect.fromLTRB(
        cx - u * 0.255, foot - u * 0.415, cx + u * 0.255, foot - u * 0.215);
    _tier(canvas, lower, const Color(0xFFF07FAE), const Color(0xFFFFF1DC), glow,
        u, 9);
    _tier(canvas, upper, const Color(0xFF8E7BFF), const Color(0xFFFFE3EF), glow,
        u, 7);

    // Sugar pearls.
    const pearls = [Color(0xFFFFD36B), Color(0xFF7FE0FF), Color(0xFFFFFFFF)];
    for (var i = 0; i < 11; i++) {
      canvas.drawCircle(
        Offset(lower.left + lower.width * (i + 0.5) / 11, foot - u * 0.026),
        u * 0.013,
        Paint()..color = _seen(pearls[i % 3], glow),
      );
    }
    _name(canvas, lower, glow, u);

    // Candles.
    final top = upper.top + u * 0.008;
    final digits = number;
    if (digits != null) {
      _digits(canvas, digits, Offset(cx, top), u);
    } else {
      final count = flames.length;
      final step = math.min(u * 0.07, u * 0.43 / math.max(1, count));
      const wax = [
        Color(0xFFFF8FB4),
        Color(0xFF7FD8FF),
        Color(0xFFFFD774),
        Color(0xFFA9F0B5),
        Color(0xFFD0A9FF),
      ];
      for (var i = 0; i < count; i++) {
        final x = cx + (i - (count - 1) / 2) * step;
        final tall = u * (0.115 + 0.012 * (i % 2));
        final body =
            Rect.fromLTRB(x - u * 0.0135, top - tall, x + u * 0.0135, top);
        canvas.drawRRect(
          RRect.fromRectAndCorners(body,
              topLeft: Radius.circular(u * 0.006),
              topRight: Radius.circular(u * 0.006)),
          Paint()..color = _seen(wax[i % wax.length], glow),
        );
        final stripe = Paint()
          ..color = Colors.white.withValues(alpha: 0.18 + 0.42 * light)
          ..strokeWidth = u * 0.006;
        for (var s = 0; s < 3; s++) {
          final y = body.bottom - tall * (0.2 + 0.28 * s);
          canvas.drawLine(
              Offset(body.left, y), Offset(body.right, y - u * 0.012), stripe);
        }
        _flame(canvas, Offset(x, body.top), flames[i], u * 0.062, u);
        _puff(canvas, Offset(x, body.top), i, u);
      }
    }

    // What the flames shed on the cake.
    if (burning > 0.02) {
      final area =
          Rect.fromCircle(center: Offset(cx, top - u * 0.12), radius: u * 0.62);
      canvas.drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFB45A).withValues(alpha: 0.42 * burning),
            const Color(0xFFFF8A3C).withValues(alpha: 0.13 * burning),
            const Color(0x00FF8A3C),
          ], stops: const [
            0,
            0.5,
            1
          ]).createShader(area),
      );
    }
  }

  void _tier(Canvas canvas, Rect rect, Color sponge, Color cream, double glow,
      double u, int drips) {
    final shape = RRect.fromRectAndCorners(rect,
        topLeft: Radius.circular(u * 0.03),
        topRight: Radius.circular(u * 0.03),
        bottomLeft: Radius.circular(u * 0.014),
        bottomRight: Radius.circular(u * 0.014));
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _seen(Color.lerp(sponge, Colors.white, 0.18)!, glow),
            _seen(Color.lerp(sponge, Colors.black, 0.22)!, glow),
          ],
        ).createShader(rect),
    );
    // The icing runs down its side.
    final path = Path()
      ..moveTo(rect.left, rect.top + u * 0.03)
      ..lineTo(rect.left, rect.top + u * 0.05);
    final wide = rect.width / drips;
    for (var i = 0; i < drips; i++) {
      final long = u * (0.022 + 0.026 * ((i * 5 + drips) % 4) / 3);
      final x = rect.left + wide * i;
      path
        ..lineTo(x, rect.top + u * 0.045)
        ..cubicTo(x, rect.top + u * 0.05 + long * 1.4, x + wide,
            rect.top + u * 0.05 + long * 1.4, x + wide, rect.top + u * 0.045);
    }
    path.lineTo(rect.right, rect.top);
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawPath(
          path
            ..lineTo(rect.left, rect.top)
            ..close(),
          Paint()..color = _seen(cream, glow))
      ..restore();
  }

  void _name(Canvas canvas, Rect tier, double glow, double u) {
    if (name.isEmpty) {
      return;
    }
    final text = TextPainter(
      text: TextSpan(
        text: name,
        style: words.copyWith(
          fontSize: u * 0.088,
          fontWeight: FontWeight.w700,
          color: _seen(const Color(0xFFFFFBF2), glow),
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final scale = math.min(1.0, tier.width * 0.86 / math.max(1.0, text.width));
    canvas
      ..save()
      ..translate(
          tier.center.dx, tier.bottom - u * 0.085 - text.height * scale / 2)
      ..scale(scale);
    text.paint(canvas, Offset(-text.width / 2, 0));
    canvas.restore();
    text.dispose();
  }

  void _digits(Canvas canvas, String digits, Offset foot, double u) {
    final wide = u * 0.115;
    for (var i = 0; i < digits.length; i++) {
      final x = foot.dx + (i - (digits.length - 1) / 2) * wide;
      final flame = i < flames.length ? flames[i] : 0.0;
      final text = TextPainter(
        text: TextSpan(
          text: digits[i],
          style: TextStyle(
            fontFamily: Look.display,
            fontSize: u * 0.20,
            fontWeight: FontWeight.w700,
            height: 1,
            color: _seen(
                i.isEven ? const Color(0xFFFFD774) : const Color(0xFFFF9FC0),
                flame),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final top = foot.dy - text.height * 0.80;
      text.paint(canvas, Offset(x - text.width / 2, top - text.height * 0.08));
      final wick = Offset(x, top + text.height * 0.045);
      text.dispose();
      _flame(canvas, wick, flame, u * 0.07, u);
      _puff(canvas, wick, i, u);
    }
  }

  void _flame(Canvas canvas, Offset wick, double level, double tall, double u) {
    canvas.drawLine(
        wick,
        wick - Offset(0, u * 0.014),
        Paint()
          ..color = const Color(0xFF3A2A20)
          ..strokeWidth = u * 0.005);
    if (level <= 0.02) {
      return;
    }
    final foot = wick - Offset(0, u * 0.008);
    final high = tall * (0.72 + 0.4 * level);
    final halo =
        Rect.fromCircle(center: foot - Offset(0, high * 0.5), radius: u * 0.13);
    canvas
      ..drawRect(
          halo,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              const Color(0xFFFFC463).withValues(alpha: 0.75 * level),
              const Color(0xFFFF9A3C).withValues(alpha: 0.2 * level),
              const Color(0x00FF9A3C),
            ], stops: const [
              0,
              0.4,
              1
            ]).createShader(halo))
      ..drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..cubicTo(
              foot.dx - high * 0.42,
              foot.dy - high * 0.2,
              foot.dx - high * 0.12,
              foot.dy - high * 0.6,
              foot.dx,
              foot.dy - high)
          ..cubicTo(foot.dx + high * 0.12, foot.dy - high * 0.6,
              foot.dx + high * 0.42, foot.dy - high * 0.2, foot.dx, foot.dy),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xFFFF9A3C), Color(0xFFFFF6D6)],
          ).createShader(Rect.fromLTRB(
              foot.dx - high, foot.dy - high, foot.dx + high, foot.dy)),
      );
  }

  void _puff(Canvas canvas, Offset wick, int i, double u) {
    final risen = smoke;
    if (risen == null || risen <= 0 || risen >= 1) {
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = u * (0.008 + 0.012 * risen)
      ..color = Look.paper.withValues(alpha: 0.42 * (1 - risen));
    final path = Path()..moveTo(wick.dx, wick.dy - u * 0.02);
    for (var k = 1; k <= 12; k++) {
      final along = k / 12 * risen;
      path.lineTo(
          wick.dx + math.sin(along * 9 + i * 1.7) * u * 0.022 * (0.3 + along),
          wick.dy - u * 0.02 - along * u * 0.30);
    }
    canvas.drawPath(path, paint);
  }
}
