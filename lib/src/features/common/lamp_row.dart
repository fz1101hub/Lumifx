import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/effects/engine/light_frame.dart';
import '../effects/light_color_ui.dart';
import 'look.dart';

/// The lamps of a room in a row at the foot of a wall, each lighting it and
/// the floor before it with what it shows at this instant.
class LampRowPainter extends CustomPainter {
  const LampRowPainter(this.frames, {this.floor = 0});

  /// The height of the floor before them.
  final double floor;

  final List<LightFrame> frames;

  @override
  bool shouldRepaint(LampRowPainter old) =>
      !identical(old.frames, frames) || old.floor != floor;

  @override
  void paint(Canvas canvas, Size size) {
    if (frames.isEmpty || size.isEmpty) {
      return;
    }
    final room = size.width / frames.length;
    final foot = size.height - floor - 7;
    final reach = math.min(foot * 0.6, math.max(room * 0.95, 70.0));
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (final (i, frame) in frames.indexed) {
      final level = math.pow(frame.brightness.clamp(0.0, 1.0), 0.6).toDouble();
      if (level < 0.02) {
        continue;
      }
      final color = frame.color.toColor();
      final area = Rect.fromCircle(center: Offset.zero, radius: reach);
      final light = Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.25)!
                .withValues(alpha: 0.95 * level),
            color.withValues(alpha: 0.5 * level),
            color.withValues(alpha: 0.14 * level),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.32, 0.68, 1],
        ).createShader(area);
      canvas
        ..save()
        ..translate((i + 0.5) * room, foot)
        ..save()
        ..scale(1, 1.55)
        ..drawRect(Rect.fromLTRB(-reach, -reach, reach, 0), light)
        ..restore()
        ..scale(1, floor / reach)
        ..drawRect(Rect.fromLTRB(-reach, 0, reach, reach), light)
        ..restore();
    }
    canvas.restore();
    final wide = math.min(room * 0.5, 34.0);
    for (final (i, frame) in frames.indexed) {
      final level = math.pow(frame.brightness.clamp(0.0, 1.0), 0.6).toDouble();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset((i + 0.5) * room, foot),
              width: wide,
              height: math.min(13, wide * 0.5)),
          const Radius.circular(7),
        ),
        Paint()
          ..color = Color.lerp(Look.lifted,
              Color.lerp(frame.color.toColor(), Colors.white, 0.55), level)!,
      );
    }
  }
}
