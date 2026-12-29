import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/app_text.dart';
import '../common/look.dart';
import 'advent.dart';

/// Where the parts of the calendar's house stand: a wall with a window a
/// day, a roof under the snow, the garden before it.
class AdventHouse {
  AdventHouse({
    required this.width,
    required double height,
    required bool wide,
  }) : columns = wide ? 6 : 4 {
    final wall = math.min(width - 2 * 24, wide ? 700.0 : 470.0);
    cell = (wall - 2 * side) / columns;
    roof = wall * (wide ? 0.19 : 0.26);
    row = ((height - roof - head - sill - garden) / rows)
        .clamp(cell * 0.82, cell * 1.12);
    this.wall = Rect.fromLTWH(
        (width - wall) / 2, roof, wall, head + rows * row + sill + 12);
  }

  static const side = 10.0;

  /// Between the eaves and the first windows, for the lights.
  static const head = 26.0;
  static const sill = 8.0;
  static const garden = 66.0;

  final double width;
  final int columns;
  int get rows => Advent.days ~/ columns;
  late final double cell;
  late final double row;
  late final double roof;
  late final Rect wall;

  double get height => roof + head + rows * row + sill + garden;

  /// The window in place [i].
  Rect window(int i) => Rect.fromLTWH(wall.left + side + cell * (i % columns),
      wall.top + head + row * (i ~/ columns), cell, row);
}

/// The night around the house: stars, the moon and far hills.
class AdventSkyPainter extends CustomPainter {
  const AdventSkyPainter({this.moon});

  /// The middle of the moon, if it is out.
  final Offset? moon;

  @override
  bool shouldRepaint(AdventSkyPainter old) => old.moon != moon;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(24);
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00101A3E),
            Color(0xFF172453),
            Color(0xFF31407F),
            Color(0xFF6C5A92),
          ],
          stops: [0, 0.22, 0.62, 1],
        ).createShader(Offset.zero & size),
    );
    for (var i = 0; i < 90; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * w, random.nextDouble() * h * 0.62),
        0.5 + random.nextDouble() * 1.1,
        Paint()
          ..color =
              Look.paper.withValues(alpha: 0.25 + random.nextDouble() * 0.6),
      );
    }
    final moon = this.moon;
    if (moon == null) {
      return;
    }
    const r = 25.0;
    final halo = Rect.fromCircle(center: moon, radius: r * 2.1);
    canvas
      ..drawRect(
          halo,
          Paint()
            ..shader = const RadialGradient(colors: [
              Color(0x66FFE9B8),
              Color(0x22FFE0A0),
              Color(0x00FFE0A0),
            ], stops: [
              0,
              0.45,
              1
            ]).createShader(halo))
      ..drawPath(
          Path.combine(
              PathOperation.difference,
              Path()..addOval(Rect.fromCircle(center: moon, radius: r)),
              Path()
                ..addOval(Rect.fromCircle(
                    center: moon + const Offset(-r * 0.5, -r * 0.22),
                    radius: r * 0.86))),
          Paint()..color = const Color(0xFFFFEFC9));
  }
}

/// The house of the calendar, without its windows.
class AdventHousePainter extends CustomPainter {
  const AdventHousePainter(this.house, this.lamps);

  final AdventHouse house;

  /// The colours of the lights along the eaves: those of the room while a
  /// surprise plays.
  final List<Color> lamps;

  @override
  bool shouldRepaint(AdventHousePainter old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(5);
    final w = size.width;
    final wall = house.wall;
    final ground = house.height - AdventHouse.garden + 16;
    void hill(double y, double rise, Color color) => canvas.drawPath(
        Path()
          ..moveTo(0, size.height)
          ..lineTo(0, y)
          ..quadraticBezierTo(w * 0.24, y - rise, w * 0.52, y)
          ..quadraticBezierTo(w * 0.80, y + rise * 0.7, w, y - rise * 0.4)
          ..lineTo(w, size.height)
          ..close(),
        Paint()..color = color);
    void pine(double x, double foot, double tall, Color color) {
      for (var tier = 0; tier < 3; tier++) {
        final top = foot - tall + tall * 0.24 * tier;
        final low = top + tall * (0.36 + 0.08 * tier);
        final half = tall * (0.15 + 0.07 * tier);
        canvas
          ..drawPath(
              Path()
                ..moveTo(x, top)
                ..lineTo(x + half, low)
                ..lineTo(x - half, low)
                ..close(),
              Paint()..color = color)
          // Snow on every branch.
          ..drawPath(
              Path()
                ..moveTo(x, top)
                ..lineTo(x + half * 0.52, top + (low - top) * 0.52)
                ..quadraticBezierTo(x, top + (low - top) * 0.40,
                    x - half * 0.52, top + (low - top) * 0.52)
                ..close(),
              Paint()..color = const Color(0xFFD5E0FA));
      }
    }

    hill(ground - 26, 34, const Color(0xFF8E9BCB));
    pine(wall.left - 12, ground - 6, 150, const Color(0xFF1F3A4A));
    pine(wall.right + 16, ground - 2, 118, const Color(0xFF1B3444));
    if (wall.left > 110) {
      for (final (x, tall) in const [
        (0.30, 200.0), (0.62, 140.0), (0.05, 170.0), //
      ]) {
        pine(wall.left * x, ground, tall, const Color(0xFF1B3444));
        pine(w - wall.left * (1 - x) * 0.8, ground, tall * 0.9,
            const Color(0xFF1F3A4A));
      }
    }

    // The chimney.
    final stack = Rect.fromLTWH(
        wall.left + wall.width * 0.72, house.roof * 0.18, 30, house.roof * 0.6);
    canvas
      ..drawRect(stack, Paint()..color = const Color(0xFF6A3040))
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(stack.left - 5, stack.top - 7, 40, 12),
              const Radius.circular(6)),
          Paint()..color = const Color(0xFFF3F7FF));

    // The wall, brick by brick.
    canvas.drawRect(
        wall,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8C3F48), Color(0xFF5A2838)],
          ).createShader(wall));
    for (var i = 0; i < 110; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(
                wall.left + 4 + random.nextDouble() * (wall.width - 26),
                wall.top + (random.nextDouble() * wall.height ~/ 9) * 9,
                16,
                6),
            const Radius.circular(1.5)),
        Paint()
          ..color = (i.isEven ? Colors.white : Colors.black)
              .withValues(alpha: i.isEven ? 0.05 : 0.10),
      );
    }
    // Under the eaves it is darker.
    final shade = Rect.fromLTWH(wall.left, wall.top, wall.width, 34);
    canvas.drawRect(
        shade,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99150A18), Color(0x00150A18)],
          ).createShader(shade));

    // The roof, deep in snow.
    final ridge = Offset(wall.center.dx, 6);
    final left = Offset(wall.left - 16, wall.top + 2);
    final right = Offset(wall.right + 16, wall.top + 2);
    final snow = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(left.dx - 4, left.dy - 12, left.dx + 12, left.dy - 16)
      ..lineTo(ridge.dx - 14, ridge.dy + 6)
      ..quadraticBezierTo(ridge.dx, ridge.dy - 6, ridge.dx + 14, ridge.dy + 6)
      ..lineTo(right.dx - 12, right.dy - 16)
      ..quadraticBezierTo(right.dx + 4, right.dy - 12, right.dx, right.dy);
    final drips = (wall.width / 26).round();
    final step = (right.dx - left.dx) / drips;
    for (var i = 0; i < drips; i++) {
      final from = right.dx - step * i;
      final long = 6.0 + 7 * ((i * 7) % 5) / 4;
      snow.cubicTo(from, right.dy + long, from - step, right.dy + long,
          from - step, right.dy);
    }
    final roof = Rect.fromLTRB(left.dx, ridge.dy, right.dx, right.dy + 12);
    canvas.drawPath(
        snow..close(),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFB9C8F0)],
          ).createShader(roof));
    // A star behind the attic's round window.
    final attic = Offset(wall.center.dx, wall.top - house.roof * 0.36);
    final eye = house.roof * 0.19;
    final halo = Rect.fromCircle(center: attic, radius: eye * 2.2);
    canvas
      ..drawRect(
          halo,
          Paint()
            ..shader = const RadialGradient(colors: [
              Color(0x99FFC463),
              Color(0x00FFC463),
            ]).createShader(halo))
      ..drawCircle(attic, eye + 3, Paint()..color = const Color(0xFF6A3040))
      ..drawCircle(attic, eye, Paint()..color = const Color(0xFFFFD98F))
      ..drawPath(starPath(attic, eye * 0.68),
          Paint()..color = const Color(0xFFB5452F));

    // The lights along the eaves.
    if (lamps.isNotEmpty) {
      final loops = math.max(3, (wall.width / 118).round());
      final wide = wall.width / loops;
      Offset wire(double x) => Offset(wall.left + x * wide,
          wall.top + 13 + 11 * math.sin((x - x.floorToDouble()) * math.pi));
      final cord = Path()..moveTo(wire(0).dx, wire(0).dy);
      for (var i = 1; i <= loops * 12; i++) {
        cord.lineTo(wire(i / 12).dx, wire(i / 12).dy);
      }
      canvas.drawPath(
          cord,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = const Color(0xFF1C2A24));
      for (var i = 0; i < loops * 4; i++) {
        final at = wire((i + 0.5) / 4) + const Offset(0, 4);
        final color = lamps[i % lamps.length];
        final glow = Rect.fromCircle(center: at, radius: 17);
        canvas
          ..drawRect(
              glow,
              Paint()
                ..shader = RadialGradient(colors: [
                  color.withValues(alpha: color.a * 0.85),
                  color.withValues(alpha: 0),
                ]).createShader(glow))
          ..drawOval(Rect.fromCenter(center: at, width: 6.5, height: 9),
              Paint()..color = Color.lerp(color, Colors.white, 0.45)!);
      }
    }

    // The garden.
    hill(ground + 4, 12, const Color(0xFFDCE6FF));
    final path = Path()
      ..moveTo(wall.center.dx - 16, ground + 2)
      ..quadraticBezierTo(
          wall.center.dx - 34, ground + 28, wall.center.dx - 58, size.height)
      ..lineTo(wall.center.dx + 44, size.height)
      ..quadraticBezierTo(
          wall.center.dx + 2, ground + 28, wall.center.dx + 16, ground + 2);
    canvas.drawPath(path, Paint()..color = const Color(0x3D6D7BB0));
    _snowman(canvas, Offset(wall.right - 36, ground + 30));
    pine(wall.left + 14, ground + 26, 62, const Color(0xFF2B5A4E));
  }

  void _snowman(Canvas canvas, Offset foot) {
    final body = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFAFC0EA)],
      ).createShader(Rect.fromLTWH(foot.dx - 18, foot.dy - 62, 36, 62));
    final twig = Paint()
      ..color = const Color(0xFF4A3328)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
          foot + const Offset(-11, -27), foot + const Offset(-27, -38), twig)
      ..drawLine(
          foot + const Offset(11, -27), foot + const Offset(26, -40), twig)
      ..drawCircle(foot + const Offset(0, -10), 16, body)
      ..drawCircle(foot + const Offset(0, -29), 11.5, body)
      ..drawCircle(foot + const Offset(0, -45), 9, body)
      // A scarf, a hat, a carrot.
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: foot + const Offset(0, -37.5), width: 17, height: 5),
              const Radius.circular(3)),
          Paint()..color = const Color(0xFFD94B4B))
      ..drawRect(Rect.fromLTWH(foot.dx + 4, foot.dy - 37, 5, 12),
          Paint()..color = const Color(0xFFD94B4B))
      ..drawRect(Rect.fromLTWH(foot.dx - 10, foot.dy - 54, 20, 3.4),
          Paint()..color = const Color(0xFF1B2342))
      ..drawRect(Rect.fromLTWH(foot.dx - 6.5, foot.dy - 65, 13, 12),
          Paint()..color = const Color(0xFF1B2342))
      ..drawPath(
          Path()
            ..moveTo(foot.dx, foot.dy - 46)
            ..lineTo(foot.dx - 9, foot.dy - 43)
            ..lineTo(foot.dx, foot.dy - 42.5)
            ..close(),
          Paint()..color = const Color(0xFFFF8A3C));
    final coal = Paint()..color = const Color(0xFF1B2342);
    for (final at in const [
      Offset(-3.4, -48), Offset(3.4, -48), Offset(0, -31), Offset(0, -26), //
    ]) {
      canvas.drawCircle(foot + at, 1.3, coal);
    }
  }
}

/// Snow in the air; it falls while [seconds] go by.
class SnowfallPainter extends CustomPainter {
  const SnowfallPainter(this.seconds);

  final double seconds;

  @override
  bool shouldRepaint(SnowfallPainter old) => old.seconds != seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(11);
    final flakes = (size.width * size.height / 6400).round().clamp(30, 160);
    for (var i = 0; i < flakes; i++) {
      final near = random.nextDouble();
      final x = random.nextDouble();
      final y = random.nextDouble();
      final sway = random.nextDouble() * 6.28;
      final fallen =
          (y * size.height + seconds * (22 + 46 * near)) % (size.height + 12);
      canvas.drawCircle(
        Offset(x * size.width + math.sin(seconds * 0.9 + sway) * 9 * near,
            fallen - 6),
        0.9 + 1.7 * near,
        Paint()..color = Colors.white.withValues(alpha: 0.28 + 0.5 * near),
      );
    }
  }
}

/// A five-pointed star.
Path starPath(Offset at, double r) => Path()
  ..addPolygon([
    for (var i = 0; i < 10; i++)
      at +
          Offset(math.sin(i * math.pi / 5), -math.cos(i * math.pi / 5)) *
              (i.isEven ? r : r * 0.46),
  ], true);

/// How a window of the calendar is.
enum AdventWindow {
  /// Its day is still to come.
  shut,

  /// It may be opened: light shows through the shutters.
  ready,

  /// Open, with its surprise in sight.
  open;

  /// Said to who cannot see it.
  String label(AppLocalizations l10n) => switch (this) {
        open => l10n.surpriseOpened,
        ready => l10n.surpriseReady,
        shut => l10n.surpriseShut,
      };
}

/// One window of the calendar.
class AdventWindowPainter extends CustomPainter {
  const AdventWindowPainter(this.day, this.state, {this.lit = false});

  final int day;
  final AdventWindow state;

  /// Brighter than the others: today's, or the one playing.
  final bool lit;

  static const _wood = [
    Color(0xFF2F7A5B),
    Color(0xFFB0413E),
    Color(0xFF3F58A8),
    Color(0xFFB07A2C),
  ];

  @override
  bool shouldRepaint(AdventWindowPainter old) =>
      old.day != day || old.state != state || old.lit != lit;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wide = math.min(w * 0.56, h * 0.62);
    final tall = math.min(h * 0.74, wide * 1.34);
    final pane = Rect.fromCenter(
        center: Offset(w / 2, h * 0.48), width: wide, height: tall);
    RRect arch(Rect rect) => RRect.fromRectAndCorners(rect,
        topLeft: Radius.circular(rect.width * 0.34),
        topRight: Radius.circular(rect.width * 0.34),
        bottomLeft: const Radius.circular(2),
        bottomRight: const Radius.circular(2));
    final (sky, foot) = _behind;
    if (state != AdventWindow.shut) {
      final glow = state == AdventWindow.ready ? Look.lamp : foot;
      final area =
          Rect.fromCircle(center: pane.center, radius: math.max(w, h) * 0.66);
      final strong = lit ? 0.95 : 0.42;
      canvas.drawRect(
          area,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              glow.withValues(alpha: strong),
              glow.withValues(alpha: strong * 0.4),
              glow.withValues(alpha: 0),
            ], stops: const [
              0.2,
              0.55,
              1
            ]).createShader(area));
    }
    final far = state == AdventWindow.shut;
    canvas.drawRRect(
        arch(pane.inflate(w * 0.035)),
        Paint()
          ..color = lit
              ? const Color(0xFFFFE2A8)
              : far
                  ? const Color(0xFF9C8FA6)
                  : const Color(0xFFE9DFD2));
    final wood = Color.lerp(_wood[(day * 7) % _wood.length],
        const Color(0xFF1A1734), far ? 0.42 : 0.05)!;
    if (state == AdventWindow.open) {
      canvas
        ..save()
        ..clipRRect(arch(pane))
        ..drawRect(
            pane,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [sky, foot],
              ).createShader(pane));
      _surprise(canvas, pane);
      canvas.restore();
      // The shutters, open on either side.
      for (final side in const [-1.0, 1.0]) {
        final hinge = pane.center.dx + side * (wide / 2 + w * 0.03);
        final out = hinge + side * w * 0.145;
        final leaf = Path()
          ..moveTo(hinge, pane.top + tall * 0.14)
          ..lineTo(out, pane.top + tall * 0.20)
          ..lineTo(out, pane.bottom + tall * 0.05)
          ..lineTo(hinge, pane.bottom)
          ..close();
        canvas.drawPath(leaf, Paint()..color = wood);
        for (var i = 1; i < 6; i++) {
          final y = pane.top + tall * (0.17 + 0.145 * i);
          canvas.drawLine(
              Offset(hinge + side * w * 0.025, y),
              Offset(out - side * w * 0.02, y + tall * 0.02),
              Paint()
                ..color = Look.night.withValues(alpha: 0.35)
                ..strokeWidth = 1.4);
        }
      }
    } else {
      canvas
        ..save()
        ..clipRRect(arch(pane))
        ..drawRect(
            pane,
            Paint()
              ..shader = LinearGradient(colors: [
                Color.lerp(wood, Colors.white, 0.12)!,
                wood,
              ]).createShader(pane));
      for (var y = pane.top + tall * 0.10; y < pane.bottom; y += tall * 0.105) {
        canvas.drawLine(
            Offset(pane.left + wide * 0.07, y),
            Offset(pane.right - wide * 0.07, y),
            Paint()
              ..color = state == AdventWindow.ready
                  ? Look.lamp.withValues(alpha: lit ? 0.75 : 0.40)
                  : Look.night.withValues(alpha: 0.30)
              ..strokeWidth = tall * 0.022);
      }
      canvas
        ..drawLine(
            pane.topCenter,
            pane.bottomCenter,
            Paint()
              ..color = state == AdventWindow.ready
                  ? const Color(0xFFFFE9B8)
                  : Look.night.withValues(alpha: 0.55)
              ..strokeWidth = lit ? 3.2 : 2)
        ..restore();
      // The number, on a plate.
      final r = wide * 0.335;
      canvas.drawCircle(
          pane.center,
          r,
          Paint()
            ..color = lit
                ? Look.lamp
                : far
                    ? const Color(0xFFCFC8D6)
                    : Look.paper);
      final text = TextPainter(
        text: TextSpan(
          text: '$day',
          style: TextStyle(
            fontFamily: Look.display,
            fontWeight: FontWeight.w700,
            fontSize: r * 1.22,
            height: 1,
            color: const Color(0xFF251B33),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, pane.center - Offset(text.width / 2, text.height / 2));
      text.dispose();
    }
    // Snow on the sill.
    final sill = Rect.fromLTRB(pane.left - w * 0.07, pane.bottom + w * 0.012,
        pane.right + w * 0.07, pane.bottom + w * 0.085);
    canvas
      ..drawRRect(RRect.fromRectAndRadius(sill, Radius.circular(w * 0.04)),
          Paint()..color = const Color(0xFFEFF4FF))
      ..drawOval(
          Rect.fromCenter(
              center: Offset(pane.left + wide * (0.2 + 0.6 * ((day % 5) / 4)),
                  sill.top + w * 0.012),
              width: wide * 0.46,
              height: w * 0.075),
          Paint()..color = const Color(0xFFEFF4FF));
  }

  /// The colours behind the surprise of the day, from above.
  (Color, Color) get _behind => day == Advent.days
      ? const (Color(0xFF7A2446), Color(0xFFFFB65C))
      : switch (Advent.motifOf(day)) {
          AdventMotif.snow => const (Color(0xFF3B63C4), Color(0xFFA8D4FF)),
          AdventMotif.star => const (Color(0xFF1B2468), Color(0xFF7A74E0)),
          AdventMotif.bells => const (Color(0xFF9C2740), Color(0xFFFF9868)),
          AdventMotif.candy => const (Color(0xFF1F6B55), Color(0xFF9BEBC0)),
          AdventMotif.aurora => const (Color(0xFF0D2050), Color(0xFF1E6E78)),
          AdventMotif.fire => const (Color(0xFF6A2018), Color(0xFFFFA24D)),
        };

  void _surprise(Canvas canvas, Rect pane) {
    final u = pane.width;
    final at = pane.center + Offset(0, u * 0.05);
    const gold = Color(0xFFFFD866);
    final fill = Paint();
    if (day == Advent.days) {
      for (var tier = 0; tier < 3; tier++) {
        final top = at.dy - u * 0.36 + u * 0.18 * tier;
        final half = u * (0.17 + 0.075 * tier);
        canvas.drawPath(
            Path()
              ..moveTo(at.dx, top)
              ..lineTo(at.dx + half, top + u * 0.30)
              ..lineTo(at.dx - half, top + u * 0.30)
              ..close(),
            fill..color = const Color(0xFF1E6B4C));
      }
      for (final (i, spot) in const [
        Offset(-0.07, -0.13), Offset(0.09, -0.03), Offset(-0.13, 0.08), //
        Offset(0.04, 0.13), Offset(0.19, 0.22), Offset(-0.18, 0.24),
      ].indexed) {
        canvas.drawCircle(
            at + spot * u,
            u * 0.034,
            fill
              ..color = const [
                Color(0xFFFF6B6B),
                gold,
                Color(0xFF7FD8FF),
              ][i % 3]);
      }
      canvas.drawPath(
          starPath(at + Offset(0, -u * 0.38), u * 0.13), fill..color = gold);
      return;
    }
    switch (Advent.motifOf(day)) {
      case AdventMotif.snow:
        final line = Paint()
          ..color = Colors.white
          ..strokeCap = StrokeCap.round
          ..strokeWidth = u * 0.065;
        for (var i = 0; i < 6; i++) {
          final way =
              Offset(math.sin(i * math.pi / 3), math.cos(i * math.pi / 3));
          final turn = Offset(way.dy, -way.dx);
          canvas
            ..drawLine(at, at + way * u * 0.34, line)
            ..drawLine(
                at + way * u * 0.20, at + (way * 0.30 + turn * 0.10) * u, line)
            ..drawLine(
                at + way * u * 0.20, at + (way * 0.30 - turn * 0.10) * u, line);
        }
      case AdventMotif.star:
        canvas.drawPath(
            Path()
              ..moveTo(at.dx + u * 0.22, at.dy - u * 0.24)
              ..lineTo(at.dx - u * 0.48, at.dy + u * 0.42)
              ..lineTo(at.dx + u * 0.02, at.dy - u * 0.02)
              ..close(),
            fill..color = const Color(0x99FFF1C0));
        canvas
          ..drawPath(starPath(at + Offset(u * 0.14, -u * 0.14), u * 0.25),
              fill..color = gold)
          ..drawCircle(at + Offset(-u * 0.27, -u * 0.27), u * 0.028,
              fill..color = Look.paper)
          ..drawCircle(at + Offset(u * 0.28, u * 0.26), u * 0.024,
              fill..color = Look.paper);
      case AdventMotif.bells:
        canvas
          ..drawCircle(at + Offset(0, u * 0.27), u * 0.075,
              fill..color = const Color(0xFFC98A1E))
          ..drawPath(
              Path()
                ..moveTo(at.dx - u * 0.33, at.dy + u * 0.24)
                ..quadraticBezierTo(at.dx - u * 0.20, at.dy + u * 0.10,
                    at.dx - u * 0.20, at.dy - u * 0.08)
                ..arcToPoint(Offset(at.dx + u * 0.20, at.dy - u * 0.08),
                    radius: Radius.circular(u * 0.20))
                ..quadraticBezierTo(at.dx + u * 0.20, at.dy + u * 0.10,
                    at.dx + u * 0.33, at.dy + u * 0.24)
                ..close(),
              fill..color = gold)
          ..drawCircle(at + Offset(0, -u * 0.30), u * 0.055,
              fill..color = const Color(0xFFE4443F))
          ..drawOval(
              Rect.fromCenter(
                  center: at + Offset(-u * 0.12, -u * 0.31),
                  width: u * 0.20,
                  height: u * 0.12),
              fill)
          ..drawOval(
              Rect.fromCenter(
                  center: at + Offset(u * 0.12, -u * 0.31),
                  width: u * 0.20,
                  height: u * 0.12),
              fill);
      case AdventMotif.candy:
        final cane = Path()
          ..moveTo(at.dx + u * 0.12, at.dy + u * 0.38)
          ..lineTo(at.dx + u * 0.12, at.dy - u * 0.14)
          ..arcToPoint(Offset(at.dx - u * 0.20, at.dy - u * 0.14),
              radius: Radius.circular(u * 0.16), clockwise: false)
          ..lineTo(at.dx - u * 0.20, at.dy - u * 0.05);
        canvas.drawPath(
            cane,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = u * 0.15
              ..color = Colors.white);
        final stripe = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.15
          ..color = const Color(0xFFE23B42);
        for (final metric in cane.computeMetrics()) {
          for (var d = u * 0.05; d < metric.length; d += u * 0.17) {
            canvas.drawPath(
                metric.extractPath(d, math.min(d + u * 0.08, metric.length)),
                stripe);
          }
        }
      case AdventMotif.aurora:
        for (final (i, color) in const [
          Color(0xFF9B7BFF), Color(0xFF3FE0C0), Color(0xFF8CFFA0), //
        ].indexed) {
          final y = at.dy - u * (0.26 - 0.17 * i);
          canvas.drawPath(
              Path()
                ..moveTo(pane.left, y)
                ..cubicTo(pane.left + u * 0.3, y - u * 0.30, at.dx,
                    y + u * 0.26, pane.right, y - u * 0.10)
                ..lineTo(pane.right, y + u * 0.10)
                ..cubicTo(at.dx, y + u * 0.44, pane.left + u * 0.3,
                    y - u * 0.10, pane.left, y + u * 0.18)
                ..close(),
              fill..color = color.withValues(alpha: 0.72));
        }
        canvas.drawPath(
            Path()
              ..moveTo(pane.left, pane.bottom)
              ..lineTo(pane.left, pane.bottom - u * 0.14)
              ..quadraticBezierTo(at.dx, pane.bottom - u * 0.32, pane.right,
                  pane.bottom - u * 0.10)
              ..lineTo(pane.right, pane.bottom),
            fill..color = const Color(0xFF0A1530));
      case AdventMotif.fire:
        void flame(double x, double tall, Color color) {
          final foot = at + Offset(x * u, u * 0.34);
          final t = tall * u;
          canvas.drawPath(
              Path()
                ..moveTo(foot.dx, foot.dy)
                ..cubicTo(foot.dx - t * 0.52, foot.dy - t * 0.16,
                    foot.dx - t * 0.16, foot.dy - t * 0.6, foot.dx, foot.dy - t)
                ..cubicTo(foot.dx + t * 0.16, foot.dy - t * 0.6,
                    foot.dx + t * 0.52, foot.dy - t * 0.16, foot.dx, foot.dy),
              fill..color = color);
        }
        flame(-0.12, 0.50, const Color(0xFFFF6A2B));
        flame(0.12, 0.56, const Color(0xFFFF6A2B));
        flame(0, 0.74, const Color(0xFFFF8F33));
        flame(0, 0.42, const Color(0xFFFFE28A));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: at + Offset(0, u * 0.38),
                    width: u * 0.66,
                    height: u * 0.12),
                Radius.circular(u * 0.06)),
            fill..color = const Color(0xFF4A2418));
    }
  }
}
