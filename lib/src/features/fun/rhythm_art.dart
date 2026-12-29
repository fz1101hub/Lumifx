import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/look.dart';
import 'rhythm.dart';

/// The road of light: lanterns come out of the dark along it, each to be
/// caught as it reaches the ring.
class RhythmPainter extends CustomPainter {
  RhythmPainter({
    required this.game,
    required this.position,
    required this.colors,
    required this.hit,
    required this.sinceHit,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final RhythmGame game;

  /// Where the music is, in seconds, as it is seen.
  final double Function() position;

  /// The colours of the notes at this point, from low to high.
  final List<Color> Function() colors;

  /// How the last tap went (null for one with no note), and how long ago.
  final RhythmHit? Function() hit;
  final double Function() sinceHit;

  @override
  bool shouldRepaint(RhythmPainter old) => old.game != game;

  @override
  void paint(Canvas canvas, Size size) {
    final now = position();
    final palette = colors();
    final u = math.min(size.width, size.height * 0.62);
    final ring = Offset(size.width / 2, size.height * 0.76);
    final far = Offset(size.width / 2, size.height * 0.23);
    final r = u * 0.125;
    final heat = (game.streak / 16).clamp(0.0, 1.0);
    final lamp = Color.lerp(
        palette[palette.length ~/ 2], const Color(0xFFFFD98A), heat)!;

    // The road: two edges that meet far away, and the glow at its end.
    final road = Path()
      ..moveTo(far.dx - u * 0.02, far.dy)
      ..lineTo(far.dx + u * 0.02, far.dy)
      ..lineTo(ring.dx + u * 0.46, size.height)
      ..lineTo(ring.dx - u * 0.46, size.height)
      ..close();
    canvas
      ..drawPath(
          road,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                lamp.withValues(alpha: 0),
                lamp.withValues(alpha: 0.10 + 0.14 * heat),
              ],
            ).createShader(road.getBounds()))
      ..drawCircle(
          far,
          u * 0.34,
          Paint()
            ..shader = RadialGradient(colors: [
              lamp.withValues(alpha: 0.34 + 0.3 * heat),
              lamp.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(center: far, radius: u * 0.34)));
    // The beat of the road: lines that run towards the ring.
    for (var k = 0; k < 9; k++) {
      final t = (k + 1 - (now * 1.6) % 1) / 9;
      final s = _near(t * 2.4);
      final y = far.dy + (ring.dy - far.dy) * s;
      final wide = u * 0.40 * s;
      canvas.drawLine(
          Offset(ring.dx - wide, y),
          Offset(ring.dx + wide, y),
          Paint()
            ..color = lamp.withValues(alpha: 0.20 * s)
            ..strokeWidth = math.max(0.5, 3 * s));
    }

    // The ring.
    final since = sinceHit();
    final last = hit();
    final caught = last == RhythmHit.perfect || last == RhythmHit.good;
    final answer = caught && since < 0.45 ? 1 - since / 0.45 : 0.0;
    canvas
      ..drawCircle(
          ring,
          r * (2.3 + answer),
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              lamp.withValues(alpha: 0.30 + 0.35 * heat + 0.35 * answer),
              lamp.withValues(alpha: 0),
            ]).createShader(
                Rect.fromCircle(center: ring, radius: r * (2.3 + answer))))
      ..drawCircle(
          ring,
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              Color.lerp(Color.lerp(Look.night, lamp, 0.35)!, Colors.white,
                  0.9 * answer)!,
              Color.lerp(Look.night, lamp, 0.12 + 0.75 * answer)!,
            ]).createShader(Rect.fromCircle(center: ring, radius: r)))
      ..drawCircle(
          ring,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * (0.12 + 0.10 * answer)
            ..color = Color.lerp(lamp, Colors.white, 0.35 + 0.5 * answer)!);

    // The lanterns, the farthest first.
    for (var i = game.notes.length - 1; i >= 0; i--) {
      final note = game.notes[i];
      final ahead = note.at.inMicroseconds / 1e6 - now;
      final result = game.results[i];
      if (ahead > game.level.lead || ahead < -0.7) {
        continue;
      }
      if (result == RhythmHit.perfect || result == RhythmHit.good) {
        continue;
      }
      final color = _colorAt(palette, note.place);
      final s = ahead >= 0 ? _near(ahead) : 1 - ahead * 0.9;
      final side =
          (note.place - 0.5) * u * 0.85 * math.min(1, ahead.abs() * 0.9);
      final centre = Offset(
        ring.dx + side * s,
        far.dy + (ring.dy - far.dy) * s,
      );
      final fade = ahead >= 0
          ? ((game.level.lead - ahead) / 0.35).clamp(0.0, 1.0)
          : (1 + ahead / 0.7).clamp(0.0, 1.0) *
              (result == RhythmHit.missed ? 0.45 : 1);
      _lantern(canvas, centre, r * 0.80 * s, color, fade);
    }

    if (answer > 0) {
      _sparks(canvas, ring, r, _colorAt(palette, _lastPlace), since,
          last == RhythmHit.perfect);
    }
  }

  double get _lastPlace => switch (game.lastNote) {
        final i? => game.notes[i].place,
        null => 0.5,
      };

  /// How near something [ahead] seconds away looks: 1 at the ring.
  static double _near(double ahead) => 1 / (1 + ahead * 2.4);

  static Color _colorAt(List<Color> palette, double place) {
    final at = place * (palette.length - 1);
    final i = at.floor().clamp(0, palette.length - 1);
    final j = math.min(i + 1, palette.length - 1);
    return Color.lerp(palette[i], palette[j], at - i)!;
  }

  static void _lantern(
      Canvas canvas, Offset at, double r, Color color, double fade) {
    canvas
      ..drawCircle(
          at,
          r * 2.2,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.6 * fade),
              color.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(center: at, radius: r * 2.2)))
      ..drawCircle(
          at,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.25, -0.35),
              colors: [
                Color.lerp(color, Colors.white, 0.8)!.withValues(alpha: fade),
                color.withValues(alpha: fade),
                Color.lerp(color, Look.night, 0.35)!.withValues(alpha: fade),
              ],
              stops: const [0, 0.55, 1],
            ).createShader(Rect.fromCircle(center: at, radius: r)))
      ..drawCircle(
          at,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.10
            ..color = Colors.white.withValues(alpha: 0.65 * fade));
  }

  static void _sparks(Canvas canvas, Offset at, double r, Color color,
      double since, bool perfect) {
    final t = (since / 0.45).clamp(0.0, 1.0);
    final out = Curves.easeOut.transform(t);
    canvas.drawCircle(
        at,
        r * (1 + 1.5 * out),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16 * (1 - t)
          ..color =
              Color.lerp(color, Colors.white, 0.4)!.withValues(alpha: 1 - t));
    final rays = perfect ? 14 : 7;
    for (var i = 0; i < rays; i++) {
      final angle = i * 2 * math.pi / rays + 0.3;
      final reach =
          r * (1.2 + (perfect ? 2.0 : 1.2) * out * (0.8 + 0.2 * (i % 3)));
      canvas.drawCircle(
          at + Offset(math.cos(angle), math.sin(angle)) * reach,
          r * 0.11 * (1 - t),
          Paint()
            ..color = (perfect && i.isEven ? const Color(0xFFFFF0C0) : color)
                .withValues(alpha: 1 - t * t));
    }
  }
}
