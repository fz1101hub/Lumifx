import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../common/cake_art.dart';
import '../common/look.dart';
import '../effects/light_color_ui.dart';
import 'birthday.dart';

/// What happens on the stage of a birthday.
enum BirthdayScene {
  /// The cake is ready, its candles still to be lit.
  ready,

  /// They light up one by one, with the lamps.
  candles,

  /// Blown out: smoke, then confetti.
  party,
}

/// The cake on its table, under the bunting, doing what the lamps do.
class BirthdayStage extends StatelessWidget {
  const BirthdayStage({
    required this.birthday,
    required this.scene,
    this.player,
    super.key,
  });

  final Birthday birthday;
  final BirthdayScene scene;

  /// Of the effect being played, if any.
  final EffectPlayer? player;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 15;
    // Lower while a name is being typed: the fields matter more.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final height = math.min(
        size.width * 0.86, size.height * (large || typing ? 0.26 : 0.42));
    final words = Theme.of(context).textTheme.titleLarge ??
        const TextStyle(fontFamily: Look.display);
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: StreamBuilder<List<LightFrame>>(
          stream: player?.frames,
          builder: (context, _) => RepaintBoundary(
            child: CustomPaint(
              painter: BirthdayStagePainter(
                birthday: birthday,
                scene: scene,
                seconds: player == null
                    ? null
                    : player!.position.inMilliseconds / 1000,
                frames: player?.currentFrames ?? const [],
                words: words,
                still: still,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BirthdayStagePainter extends CustomPainter {
  const BirthdayStagePainter({
    required this.birthday,
    required this.scene,
    required this.words,
    this.seconds,
    this.frames = const [],
    this.still = false,
  });

  final Birthday birthday;
  final BirthdayScene scene;

  /// How long it has been playing; null when it is not.
  final double? seconds;
  final List<LightFrame> frames;
  final TextStyle words;

  /// Without movement, for who asked for less of it.
  final bool still;

  static const _party = [
    Color(0xFFFF5C8A),
    Color(0xFFFFD24D),
    Color(0xFF4FC3FF),
    Color(0xFF7BE88A),
    Color(0xFFB98CFF),
  ];

  @override
  bool shouldRepaint(BirthdayStagePainter old) => true;

  /// How bright flame [i] of [count] is, [at] seconds into the candles.
  double _flame(int i, int count, double at) {
    // As the lamps do: one spark for each candle (see Birthday).
    final lit = 0.6 + 0.6 * (i * birthday.candles / count);
    final grown = ((at - lit) / 0.45).clamp(0.0, 1.0);
    if (still || grown < 1) {
      return grown;
    }
    final lamp = frames.isEmpty ? 0.4 : frames[i % frames.length].brightness;
    return (0.72 +
            0.35 * lamp +
            0.10 * math.sin(at * (7.1 + i % 3) + i * 1.9) +
            0.06 * math.sin(at * 13.7 + i * 4.1))
        .clamp(0.55, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final w = size.width;
    final h = size.height;
    final digits = birthday.age > 10 ? '${birthday.age}' : null;
    final count = digits?.length ?? birthday.candles;
    final at = seconds ?? 0;
    final party = scene == BirthdayScene.party;
    final flames = [
      for (var i = 0; i < count; i++)
        scene == BirthdayScene.candles ? _flame(i, count, at) : 0.0,
    ];
    // The room: lit, dark while the candles burn, dark for a breath once
    // they are out, then all colours.
    final light = switch (scene) {
      BirthdayScene.ready => 1.0,
      BirthdayScene.candles => 1 - 0.86 * (at / 0.6).clamp(0.0, 1.0),
      BirthdayScene.party =>
        seconds == null ? 1.0 : ((at - 1.9) / 0.35).clamp(0.12, 1.0),
    };
    Color seen(Color color) => Color.lerp(Look.night, color, light)!;

    void glow(Offset centre, double radius, Color color, double strength) {
      final area = Rect.fromCircle(center: centre, radius: radius);
      canvas.drawRect(
          area,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: strength),
              color.withValues(alpha: strength * 0.35),
              color.withValues(alpha: 0),
            ], stops: const [
              0,
              0.5,
              1
            ]).createShader(area));
    }

    // What the lamps shed on the wall.
    final lamps = party && frames.isNotEmpty
        ? [
            for (final frame in frames)
              (frame.color.toColor(), frame.brightness.clamp(0.0, 1.0)),
          ]
        : [for (final color in _party.take(3)) (color, 0.55 * light)];
    for (final (i, x) in const [0.18, 0.5, 0.82].indexed) {
      final (color, strength) = lamps[i % lamps.length];
      glow(Offset(w * x, h * (i == 1 ? 0.34 : 0.48)), h * 0.62, color,
          0.55 * strength);
    }

    // Balloons on either side.
    for (final (i, (x, y, r)) in const [
      (0.10, 0.42, 0.090), (0.20, 0.62, 0.070), //
      (0.90, 0.40, 0.086), (0.80, 0.60, 0.074),
    ].indexed) {
      final sway =
          party && !still ? math.sin(at * 1.3 + i * 2) * h * 0.012 : 0.0;
      _balloon(canvas, Offset(w * x + sway, h * y - sway.abs()), h * r,
          _party[(i * 2) % 5], light, Offset(w * x, h * 0.90));
    }

    _bunting(canvas, size, seen);

    // The table, gone in the dark towards the foot.
    final table = Rect.fromLTRB(0, h * 0.90, w, h);
    canvas.drawRect(
        table,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(const Color(0xFF1C2546), const Color(0xFF3B477C),
                  math.max(light, 0.35))!,
              const Color(0x00151C31),
            ],
          ).createShader(table));

    final cake = Size(math.min(w * 0.86, h * 0.98), h * 0.84);
    canvas
      ..save()
      ..translate((w - cake.width) / 2, h * 0.965 - cake.height);
    CakePainter(
      flames: flames,
      number: digits,
      name: birthday.name,
      smoke: party && seconds != null && !still ? at / 3.2 : null,
      light: light,
      words: words,
    ).paint(canvas, cake);
    canvas.restore();

    if (party && (seconds == null || at > 1.9)) {
      _confetti(canvas, size, seconds == null || still ? null : at - 1.9);
    }
  }

  void _balloon(Canvas canvas, Offset at, double r, Color color, double light,
      Offset tied) {
    final body = Rect.fromCenter(center: at, width: r * 1.76, height: r * 2.1);
    final seen = Color.lerp(Look.night, color, 0.12 + 0.88 * light)!;
    canvas
      ..drawPath(
          Path()
            ..moveTo(at.dx, body.bottom)
            ..quadraticBezierTo(
                at.dx + r * 0.4, (body.bottom + tied.dy) / 2, tied.dx, tied.dy),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Look.paper.withValues(alpha: 0.10 + 0.25 * light))
      ..drawPath(
          Path()
            ..moveTo(at.dx, body.bottom - r * 0.06)
            ..lineTo(at.dx + r * 0.16, body.bottom + r * 0.14)
            ..lineTo(at.dx - r * 0.16, body.bottom + r * 0.14)
            ..close(),
          Paint()..color = seen)
      ..drawOval(
          body,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              radius: 0.9,
              colors: [
                Color.lerp(seen, Colors.white, 0.55 * light)!,
                seen,
                Color.lerp(seen, Look.night, 0.35)!,
              ],
              stops: const [0, 0.45, 1],
            ).createShader(body));
  }

  void _bunting(Canvas canvas, Size size, Color Function(Color) seen) {
    final w = size.width;
    final h = size.height;
    final flags = math.max(9, (w / 44).round());
    Offset string(double x) =>
        Offset(w * x, h * 0.035 + math.sin(x * math.pi) * h * 0.10);
    final cord = Path()..moveTo(0, string(0).dy);
    for (var i = 1; i <= 24; i++) {
      cord.lineTo(string(i / 24).dx, string(i / 24).dy);
    }
    for (var i = 0; i < flags; i++) {
      final a = string((i + 0.10) / flags);
      final b = string((i + 0.90) / flags);
      final tip = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + h * 0.095);
      canvas.drawPath(Path()..addPolygon([a, b, tip], true),
          Paint()..color = seen(_party[i % 5]));
    }
    canvas.drawPath(
        cord,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = seen(Look.paper));
  }

  /// Falling for [at] seconds; settled when null.
  void _confetti(Canvas canvas, Size size, double? at) {
    final random = math.Random(8);
    for (var i = 0; i < 110; i++) {
      final x = random.nextDouble();
      final y = random.nextDouble();
      final fast = 0.16 + 0.16 * random.nextDouble();
      final turn = random.nextDouble() * 6.28;
      final long = 5 + 5 * random.nextDouble();
      final color = _party[i % 5];
      final double down;
      if (at == null) {
        down = y;
      } else {
        // From above, more for as long as the party lasts.
        final fallen = at * fast - y * 1.1;
        if (fallen < 0) {
          continue;
        }
        down = fallen % 1.1 - 0.05;
      }
      final spin = turn + (at ?? 0) * (2 + 3 * x);
      canvas
        ..save()
        ..translate(
            size.width * x + math.sin(spin * 0.7) * 8, size.height * down)
        ..rotate(spin)
        // Turning in the air, it shows more or less of itself.
        ..scale(1, 0.35 + 0.65 * math.cos(spin * 1.3).abs())
        ..drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset.zero, width: long, height: long * 0.62),
                const Radius.circular(1.6)),
            Paint()
              ..color = color.withValues(
                  alpha: down > 0.88 ? ((1.02 - down) / 0.14).clamp(0, 1) : 1))
        ..restore();
    }
  }
}
