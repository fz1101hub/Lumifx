import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';

/// The sky over a row of houses, as it is outside at that hour: the sun or
/// the moon where they would be, stars at night, and windows that light up
/// in the evening. The ground is the colour of the page below.
class HomeSky extends StatelessWidget {
  const HomeSky({required this.now, super.key});

  final DateTime now;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            isComplex: true,
            size: Size.infinite,
            // A quarter of an hour at a time: it need not be repainted more.
            painter: _SkyPainter((now.hour * 60 + now.minute) ~/ 15 / 4),
          ),
        ),
      );
}

/// The sky at an hour: above, half-way and at the horizon.
typedef _Sky = (double hour, Color top, Color middle, Color low);

const List<_Sky> _skies = [
  (0, Color(0xFF070B1A), Color(0xFF101A3C), Color(0xFF26336B)),
  (5, Color(0xFF0C1230), Color(0xFF2C2F66), Color(0xFF7D5A86)),
  (6.5, Color(0xFF23346E), Color(0xFF9A6A93), Color(0xFFFFB08A)),
  (8.5, Color(0xFF2B62A8), Color(0xFF5E9BD0), Color(0xFFFFE0B0)),
  (13, Color(0xFF1F66B5), Color(0xFF55A2DB), Color(0xFFB9E2F2)),
  (17, Color(0xFF285A9E), Color(0xFF7FA3C9), Color(0xFFFFD79A)),
  (19, Color(0xFF2A2A66), Color(0xFFB4547A), Color(0xFFFF9A5C)),
  (20.5, Color(0xFF141A44), Color(0xFF4B376F), Color(0xFFC96A6A)),
  (22, Color(0xFF0A1026), Color(0xFF182450), Color(0xFF3B3F7E)),
  (24, Color(0xFF070B1A), Color(0xFF101A3C), Color(0xFF26336B)),
];

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.hour);

  final double hour;

  @override
  bool shouldRepaint(_SkyPainter old) => old.hour != hour;

  /// 0 by day, 1 at night.
  double get _dark {
    final fromNoon = (hour - 13).abs();
    return ((fromNoon - 5) / 3).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final w = size.width;
    final h = size.height;
    final all = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(all);
    final next = _skies.indexWhere((sky) => sky.$1 > hour);
    final (from, top, middle, low) = _skies[next - 1];
    final (to, top2, middle2, low2) = _skies[next];
    final t = (hour - from) / (to - from);
    final horizon = Color.lerp(low, low2, t)!;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(top, top2, t)!,
            Color.lerp(middle, middle2, t)!,
            horizon,
          ],
          stops: const [0, 0.55, 0.92],
        ).createShader(all),
    );

    final dark = _dark;
    final random = math.Random(5);
    for (var i = 0; i < 46; i++) {
      final at = Offset(random.nextDouble() * w,
          math.pow(random.nextDouble(), 1.4) * h * 0.7);
      final size = 0.5 + random.nextDouble() * 0.9;
      canvas.drawCircle(
          at,
          size,
          Paint()
            ..color = Look.paper
                .withValues(alpha: dark * (0.35 + 0.6 * random.nextDouble())));
    }

    // The sun from six to nine in the evening, the moon the rest.
    final day = hour >= 6 && hour < 21;
    final along = day ? (hour - 6) / 15 : ((hour + 3) % 24) / 9;
    final r = math.min(h * 0.10, 26.0);
    // To the right of the greeting.
    final at = Offset(w * (0.62 + 0.33 * along),
        h * (0.80 - 0.50 * math.sin(math.pi * along).clamp(0.0, 1.0)));
    final glow = day ? const Color(0xFFFFE2A6) : const Color(0xFFC9D6FF);
    final around = Rect.fromCircle(center: at, radius: r * 5);
    canvas
      ..drawRect(
          around,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              glow.withValues(alpha: 0.6),
              glow.withValues(alpha: 0.16),
              glow.withValues(alpha: 0),
            ]).createShader(around))
      ..drawCircle(
          at, r, Paint()..color = day ? const Color(0xFFFFF4D8) : Look.paper);
    if (!day) {
      final spot = Paint()..color = const Color(0xFFD9DBE6);
      canvas
        ..drawCircle(at + Offset(-r * 0.3, -r * 0.2), r * 0.2, spot)
        ..drawCircle(at + Offset(r * 0.32, r * 0.28), r * 0.26, spot)
        ..drawCircle(at + Offset(r * 0.2, -r * 0.46), r * 0.12, spot);
    }

    _hills(canvas, size, 0.76, 0.16, Color.lerp(horizon, Look.night, 0.55)!, 1);
    _houses(canvas, size, dark);
    _hills(canvas, size, 0.96, 0.05, Look.night, 4);
    canvas
      ..drawRect(Rect.fromLTRB(0, h * 0.955, w, h), Paint()..color = Look.night)
      ..restore();
  }

  void _hills(
      Canvas canvas, Size size, double y, double rise, Color color, int turn) {
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 48; i++) {
      final x = i / 48;
      path.lineTo(
          x * size.width,
          size.height *
              (y -
                  rise *
                      (0.5 +
                          0.36 * math.sin(turn + x * 5.2) +
                          0.14 * math.sin(turn * 2 + x * 11))));
    }
    canvas.drawPath(
        path..lineTo(size.width, size.height), Paint()..color = color);
  }

  void _houses(Canvas canvas, Size size, double dark) {
    final random = math.Random(11);
    double between(double a, double b) => a + (b - a) * random.nextDouble();
    final h = size.height;
    final wall = Paint()..color = Color.lerp(Look.night, Colors.black, 0.25)!;
    var x = -12.0;
    while (x < size.width) {
      final wide = between(38, 62);
      final tall = h * between(0.10, 0.20);
      final foot = h * 0.97;
      final top = foot - tall;
      final roof = wide * between(0.42, 0.62);
      canvas
        ..drawPath(
            Path()
              ..addRect(Rect.fromLTRB(x, top, x + wide, h))
              ..moveTo(x - 4, top)
              ..lineTo(x + wide / 2, top - roof)
              ..lineTo(x + wide + 4, top)
              ..close(),
            wall)
        ..drawRect(
            Rect.fromLTWH(x + wide * 0.70, top - roof * 0.92, 5, roof * 0.7),
            wall);
      for (final part in const [0.28, 0.68]) {
        final lit = random.nextDouble() < 0.78;
        final pane = Rect.fromCenter(
            center: Offset(x + wide * part, top + tall * 0.36),
            width: 8,
            height: 10);
        if (!lit) {
          continue;
        }
        const warm = Color(0xFFFFD48A);
        final near = Rect.fromCircle(center: pane.center, radius: 20);
        canvas
          ..drawRect(
              near,
              Paint()
                ..blendMode = BlendMode.screen
                ..shader = RadialGradient(colors: [
                  warm.withValues(alpha: 0.5 * dark),
                  warm.withValues(alpha: 0),
                ]).createShader(near))
          ..drawRRect(
              RRect.fromRectAndRadius(pane, const Radius.circular(2)),
              Paint()
                ..color = Color.lerp(
                    const Color(0xFF31405F), const Color(0xFFFFE3AE), dark)!);
      }
      x += wide + (random.nextDouble() < 0.3 ? between(8, 30) : 2);
    }
  }
}
