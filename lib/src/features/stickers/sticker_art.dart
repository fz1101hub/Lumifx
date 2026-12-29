import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/light_art.dart';
import '../common/look.dart';
import 'stickers.dart';

/// A sticker as [child] has it: cut out with its border, or gold.
class StickerPainter extends CustomPainter {
  const StickerPainter(this.sticker, this.child, {this.gold = false});

  final Sticker sticker;
  final String child;
  final bool gold;

  @override
  bool shouldRepaint(StickerPainter old) =>
      old.sticker.id != sticker.id || old.child != child || old.gold != gold;

  @override
  void paint(Canvas canvas, Size size) {
    final (:shape, :border, :seed) = stickerLook(child, sticker.id);
    final area = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.shortestSide * 0.94,
        height: size.shortestSide * 0.94);
    final edge = area.width * 0.055;
    final cut = stickerPath(shape, area);
    canvas
      ..drawPath(
          cut.shift(Offset(0, area.width * 0.022)),
          Paint()
            ..color = const Color(0x73050812)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, edge * 0.7))
      ..drawPath(
          cut,
          gold
              ? (Paint()
                ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF0B8),
                    Color(0xFFE2A93B),
                    Color(0xFFFFE28A),
                    Color(0xFFB9791F),
                    Color(0xFFFFE7A0),
                  ],
                  stops: [0, 0.28, 0.5, 0.76, 1],
                ).createShader(area))
              : (Paint()..color = border));
    final inner = area.deflate(gold ? edge * 1.35 : edge);
    canvas
      ..save()
      ..clipPath(stickerPath(shape, inner))
      ..translate(inner.left, inner.top);
    LightArtPainter(
      motif: sticker.art.motif,
      lights: sticker.art.lights,
      seed: seed,
    ).paint(canvas, inner.size);
    // The sheen of the paper.
    canvas.drawRect(
        Offset.zero & inner.size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: gold ? 0.36 : 0.26),
              Colors.white.withValues(alpha: 0.02),
              Colors.white.withValues(alpha: gold ? 0.20 : 0.08),
              Colors.white.withValues(alpha: 0),
            ],
            stops: const [0, 0.36, 0.52, 0.62],
          ).createShader(Offset.zero & inner.size));
    canvas.restore();
    if (gold) {
      for (final (dx, dy, r) in const [
        (0.86, 0.13, 0.085),
        (0.12, 0.76, 0.06),
        (0.93, 0.62, 0.045),
      ]) {
        _sparkle(
            canvas,
            Offset(area.left + area.width * dx, area.top + area.height * dy),
            area.width * r);
      }
    }
  }

  static void _sparkle(Canvas canvas, Offset at, double r) {
    final path = Path()..moveTo(at.dx, at.dy - r);
    for (var i = 1; i <= 4; i++) {
      final tip = at +
          Offset(math.cos(-math.pi / 2 + i * math.pi / 2),
                  math.sin(-math.pi / 2 + i * math.pi / 2)) *
              r;
      path.quadraticBezierTo(at.dx, at.dy, tip.dx, tip.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = const Color(0xFFFFFCEB));
  }
}

/// Where a sticker not won yet will go.
class StickerGapPainter extends CustomPainter {
  const StickerGapPainter(this.sticker, this.child);

  final Sticker sticker;
  final String child;

  @override
  bool shouldRepaint(StickerGapPainter old) =>
      old.sticker.id != sticker.id || old.child != child;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.90;
    final area = Rect.fromCenter(
        center: size.center(Offset.zero), width: side, height: side);
    final path = stickerPath(stickerLook(child, sticker.id).shape, area);
    canvas.drawPath(path, Paint()..color = const Color(0x33101A38));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.018
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF55608C);
    for (final metric in path.computeMetrics()) {
      final dashes = (metric.length / (side * 0.09)).round();
      final step = metric.length / dashes;
      for (var i = 0; i < dashes; i++) {
        canvas.drawPath(metric.extractPath(i * step, (i + 0.52) * step), line);
      }
    }
    final mark = TextPainter(
      text: TextSpan(
        text: '?',
        style: TextStyle(
          fontFamily: Look.display,
          fontWeight: FontWeight.w700,
          fontSize: side * 0.40,
          height: 1,
          color: const Color(0xFF55608C),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    mark
      ..paint(canvas, area.center - Offset(mark.width / 2, mark.height / 2))
      ..dispose();
  }
}

/// A packet with a sticker inside; [torn] from 0, sealed, to 1, open with
/// its top gone.
class StickerPacketPainter extends CustomPainter {
  const StickerPacketPainter(this.torn);

  final double torn;

  @override
  bool shouldRepaint(StickerPacketPainter old) => old.torn != torn;

  @override
  void paint(Canvas canvas, Size size) {
    final h = math.min(size.height * 0.94, size.width * 1.26);
    final w = h * 0.74;
    final area =
        Rect.fromCenter(center: size.center(Offset.zero), width: w, height: h);
    final cut = area.top + h * 0.17;
    final fade =
        1 - Curves.easeIn.transform(((torn - 0.45) / 0.55).clamp(0, 1));
    if (fade <= 0) {
      return;
    }
    canvas.saveLayer(
        area.inflate(w), Paint()..color = Colors.white.withValues(alpha: fade));

    Path zigzag(double y, {required bool above}) {
      const teeth = 11;
      final path = Path()..moveTo(area.left, above ? area.top : area.bottom);
      path.lineTo(area.left, y);
      for (var i = 1; i <= teeth * 2; i++) {
        path.lineTo(area.left + w * i / (teeth * 2),
            y + (i.isOdd ? h * 0.018 : -h * 0.004));
      }
      return path
        ..lineTo(area.right, above ? area.top : area.bottom)
        ..close();
    }

    final paper = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFB84D), Color(0xFFFF6F91), Color(0xFF7C5CFF)],
      ).createShader(area);
    // What was torn off flies up and turns.
    canvas
      ..save()
      ..translate(area.right, cut)
      ..rotate(torn * 0.7)
      ..translate(-area.right + torn * w * 0.10, -cut - torn * h * 0.22)
      ..drawPath(zigzag(cut, above: true), paper);
    _crimps(canvas, Rect.fromLTRB(area.left, area.top, area.right, cut), h);
    canvas
      ..restore()
      ..drawPath(zigzag(cut, above: false), paper);
    _crimps(
        canvas,
        Rect.fromLTRB(
            area.left, area.bottom - h * 0.10, area.right, area.bottom),
        h);
    // A star of light on the front.
    final centre = Offset(area.center.dx, area.center.dy + h * 0.06);
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = centre +
          Offset(math.cos(a), math.sin(a)) * (w * (i.isEven ? 0.29 : 0.135));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas
      ..drawCircle(centre, w * 0.40, Paint()..color = const Color(0x33FFFFFF))
      ..drawPath(star, Paint()..color = const Color(0xFFFFF6DC))
      ..drawRect(
          Rect.fromLTRB(area.left, cut + h * 0.03, area.right, area.bottom),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0),
              ],
              stops: const [0, 0.34, 0.5, 0.66],
            ).createShader(area))
      ..restore();
  }

  /// The pressed edge of a packet.
  static void _crimps(Canvas canvas, Rect band, double h) {
    final line = Paint()
      ..color = const Color(0x40FFFFFF)
      ..strokeWidth = h * 0.006;
    for (var y = band.top + h * 0.022;
        y < band.top + h * 0.09;
        y += h * 0.022) {
      canvas.drawLine(Offset(band.left, y), Offset(band.right, y), line);
    }
  }
}
