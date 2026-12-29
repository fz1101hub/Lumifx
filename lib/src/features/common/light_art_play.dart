part of 'light_art.dart';

/// The pictures of parties and games.
extension _Play on _Scene {
  RRect _round(Rect rect, double radius) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  Paint _fill(Color color) => Paint()..color = color;

  /// Lit from above: lighter at the top, night at the foot.
  Paint _shaded(Rect rect, Color color, {double dark = 0.5}) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(color, Colors.white, 0.22)!,
        Color.lerp(color, Look.night, dark)!,
      ],
    ).createShader(rect);

  void _cakeOnTable() {
    _glow(Offset(w * 0.5, h * 0.5), math.max(w, h) * 0.62, main, strength: 0.7);
    _glow(Offset(w * 0.12, h * 0.3), u * 0.6, light(1), strength: 0.45);
    _glow(Offset(w * 0.88, h * 0.3), u * 0.6, light(2), strength: 0.45);
    _cut(Path()..addRect(Rect.fromLTRB(0, h * 0.86, w, h)), 0.04);
    canvas
      ..save()
      ..translate(w * 0.5 - u * 0.5, h * 0.92 - u * 0.86);
    const CakePainter(flames: [1, 0.9, 1, 0.85, 1])
        .paint(canvas, Size(u, u * 0.90));
    canvas.restore();
  }

  /// A road of light with lanterns coming along it.
  void _road() {
    _stars(24);
    final far = Offset(w * 0.5, h * 0.30);
    _glow(far, u * 0.75, main, strength: 0.8);
    _glow(Offset(w * 0.5, h), u * 0.9, light(1), strength: 0.45);
    final road = Path()
      ..moveTo(far.dx - u * 0.03, far.dy)
      ..lineTo(far.dx + u * 0.03, far.dy)
      ..lineTo(w * 0.5 + u * 0.62, h)
      ..lineTo(w * 0.5 - u * 0.62, h)
      ..close();
    canvas.drawPath(
        road,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              main.withValues(alpha: 0.05),
              Color.lerp(main, light(1), 0.5)!.withValues(alpha: 0.42),
            ],
          ).createShader(road.getBounds()));
    for (final (i, (ahead, side)) in const [
      (3.2, 0.2),
      (2.0, -0.55),
      (1.1, 0.6),
      (0.42, -0.42),
      (0.0, 0.1),
    ].indexed) {
      final s = 1 / (1 + ahead * 1.15);
      final at = Offset(
          w * 0.5 + side * u * 0.62 * s, far.dy + (h * 0.84 - far.dy) * s);
      final r = u * 0.105 * s;
      _glow(at, r * 3.4, light(i), strength: 0.8);
      canvas
        ..drawCircle(at, r, _fill(Color.lerp(light(i), Colors.white, 0.35)!))
        ..drawCircle(at + Offset(-r * 0.25, -r * 0.3), r * 0.42,
            _fill(Colors.white.withValues(alpha: 0.75)));
    }
  }

  /// A house in the snow with a window for each day.
  void _calendar() {
    _stars(26);
    _behind(0.8);
    _pines(0.88, 0.34, 0.30, 8);
    final wide = u * 0.70;
    final left = w * 0.5 - wide / 2;
    final top = h * 0.40;
    final foot = h * 0.94;
    final wall = Rect.fromLTRB(left, top, left + wide, foot);
    canvas
      ..drawRect(wall, _shaded(wall, const Color(0xFF6B3240), dark: 0.35))
      ..drawPath(
          Path()
            ..moveTo(left - u * 0.07, top)
            ..lineTo(w * 0.5, top - u * 0.30)
            ..lineTo(left + wide + u * 0.07, top)
            ..close(),
          _fill(const Color(0xFFEAF1FF)));
    const columns = 4;
    final rows = math.max(2, ((foot - top) / (u * 0.155)).floor());
    final cell = wide / columns;
    final step = (foot - top - u * 0.03) / rows;
    const shutters = [Color(0xFF2E6A52), Color(0xFF9A3440), Color(0xFF394B8C)];
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final pane = Rect.fromLTWH(left + cell * column + cell * 0.18,
            top + u * 0.03 + step * row + step * 0.1, cell * 0.64, step * 0.72);
        if (row == 0 || random.nextDouble() < 0.4) {
          _glow(pane.center, pane.longestSide * 1.5, light(row + column),
              strength: 0.55);
          canvas.drawRRect(_round(pane, cell * 0.10),
              _fill(Color.lerp(light(row + column), Colors.white, 0.45)!));
        } else {
          canvas
            ..drawRRect(_round(pane, cell * 0.10),
                _fill(shutters[(row * 2 + column) % 3]))
            ..drawLine(
                pane.topCenter,
                pane.bottomCenter,
                Paint()
                  ..color = Look.night.withValues(alpha: 0.5)
                  ..strokeWidth = u * 0.006);
        }
      }
    }
    _snow(26);
    canvas.drawPath(
        Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.93)
          ..quadraticBezierTo(w * 0.3, h * 0.89, w * 0.55, h * 0.94)
          ..quadraticBezierTo(w * 0.8, h * 0.98, w, h * 0.92)
          ..lineTo(w, h),
        _fill(const Color(0xFFC9D6F2)));
  }

  /// A pitch under the floodlights, the stands in the colours of the team.
  void _stadium() {
    final far = h * 0.60;
    _glow(Offset(w * 0.5, far), math.max(w, h) * 0.7, main, strength: 0.6);
    // The crowd.
    final rows = math.max(4, (h * 0.30 / (u * 0.042)).round());
    final across = math.max(16, (w / (u * 0.05)).round());
    for (var row = 0; row < rows; row++) {
      for (var i = 0; i < across; i++) {
        final band = i * lights.length ~/ across;
        final x = (i + (row.isEven ? 0.25 : 0.75)) / across * w;
        final y =
            far - u * 0.03 - row * u * 0.042 + (x / w - 0.5).abs() * -u * 0.05;
        canvas.drawCircle(
          Offset(x, y),
          u * 0.017,
          _fill(Color.lerp(
              Color.lerp(light(band), Colors.white, between(0, 0.35))!,
              Look.night,
              between(0.05, 0.55))!),
        );
      }
    }
    // The grass, mown in stripes towards the horizon.
    final grass = Rect.fromLTRB(0, far, w, h);
    canvas.drawRect(
        grass,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3FA35A), Color(0xFF14502D)],
          ).createShader(grass));
    for (var i = -6; i < 6; i += 2) {
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.5 + i * w * 0.07, far)
          ..lineTo(w * 0.5 + (i + 1) * w * 0.07, far)
          ..lineTo(w * 0.5 + (i + 1) * w * 0.22, h)
          ..lineTo(w * 0.5 + i * w * 0.22, h),
        _fill(Colors.white.withValues(alpha: 0.06)),
      );
    }
    final chalk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.010
      ..color = Colors.white.withValues(alpha: 0.75);
    canvas
      ..drawLine(Offset(0, far), Offset(w, far), chalk)
      ..drawOval(
          Rect.fromCenter(
              center: Offset(w * 0.5, h * 0.98),
              width: u * 0.95,
              height: u * 0.34),
          chalk);
    // The goal.
    final posts = Rect.fromLTRB(
        w * 0.5 - u * 0.20, far - u * 0.15, w * 0.5 + u * 0.20, far);
    final net = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = u * 0.004;
    for (var i = 1; i < 12; i++) {
      final x = posts.left + posts.width * i / 12;
      canvas.drawLine(Offset(x, posts.top), Offset(x, posts.bottom), net);
    }
    for (var i = 1; i < 5; i++) {
      final y = posts.top + posts.height * i / 5;
      canvas.drawLine(Offset(posts.left, y), Offset(posts.right, y), net);
    }
    canvas.drawPath(
        Path()
          ..moveTo(posts.left, posts.bottom)
          ..lineTo(posts.left, posts.top)
          ..lineTo(posts.right, posts.top)
          ..lineTo(posts.right, posts.bottom),
        chalk..strokeWidth = u * 0.016);
    // The floodlights.
    for (final x in const [0.09, 0.91]) {
      final head = Offset(w * x, h * 0.13);
      canvas.drawRect(
          Rect.fromLTRB(head.dx - u * 0.010, head.dy, head.dx + u * 0.010, far),
          _fill(paper(0.12)));
      _glow(head, u * 0.55, const Color(0xFFF4F7FF), strength: 0.75);
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
            head + Offset((i % 3 - 1) * u * 0.044, (i ~/ 3 - 0.5) * u * 0.044),
            u * 0.017,
            _fill(Colors.white));
      }
    }
  }

  /// Two dice and the players' pawns under a lamp.
  void _tokens() {
    final table = h * 0.62;
    _glow(Offset(w * 0.5, h * 0.25), math.max(w, h) * 0.75, main,
        strength: 0.65);
    final wood = Rect.fromLTRB(0, table, w, h);
    canvas.drawRect(wood, _shaded(wood, const Color(0xFF6A4632), dark: 0.7));
    void pawn(double x, double y, double s, Color color) {
      final foot = Offset(w * 0.5 + x * u, h * y);
      final box = Rect.fromCenter(
          center: foot - Offset(0, s * 0.5), width: s, height: s);
      _glow(foot - Offset(0, s * 0.4), s * 1.3, color, strength: 0.4);
      canvas
        ..drawOval(
            Rect.fromCenter(center: foot, width: s * 0.86, height: s * 0.20),
            _fill(Look.night.withValues(alpha: 0.45)))
        ..drawPath(
            Path()
              ..moveTo(foot.dx - s * 0.34, foot.dy)
              ..quadraticBezierTo(foot.dx - s * 0.12, foot.dy - s * 0.24,
                  foot.dx - s * 0.12, foot.dy - s * 0.66)
              ..lineTo(foot.dx + s * 0.12, foot.dy - s * 0.66)
              ..quadraticBezierTo(foot.dx + s * 0.12, foot.dy - s * 0.24,
                  foot.dx + s * 0.34, foot.dy)
              ..close(),
            _shaded(box, color))
        ..drawCircle(
            foot - Offset(0, s * 0.78),
            s * 0.21,
            _shaded(
                Rect.fromCircle(
                    center: foot - Offset(0, s * 0.78), radius: s * 0.21),
                color,
                dark: 0.3));
    }

    pawn(-0.44, 0.74, u * 0.30, light(1));
    pawn(-0.24, 0.68, u * 0.26, light(2));
    pawn(0.46, 0.72, u * 0.30, light(3));
    void die(Offset at, double s, double turn, List<int> pips) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(turn);
      final face = Rect.fromCenter(center: Offset.zero, width: s, height: s);
      canvas
        ..drawRRect(_round(face.shift(Offset(s * 0.04, s * 0.09)), s * 0.2),
            _fill(Look.night.withValues(alpha: 0.45)))
        ..drawRRect(
            _round(face, s * 0.2), _shaded(face, Look.paper, dark: 0.12));
      for (final pip in pips) {
        canvas.drawCircle(
            Offset((pip % 3 - 1) * s * 0.27, (pip ~/ 3 - 1) * s * 0.27),
            s * 0.085,
            _fill(const Color(0xFF26304F)));
      }
      canvas.restore();
    }

    die(Offset(w * 0.5 - u * 0.02, h * 0.58), u * 0.27, -0.22,
        const [0, 2, 4, 6, 8]);
    die(Offset(w * 0.5 + u * 0.22, h * 0.68), u * 0.23, 0.30, const [0, 4, 8]);
  }

  /// Someone hides: eyes in the dark, and a torch that looks for them.
  void _eyes() {
    final from = Offset(-u * 0.05, h * 0.98);
    final to = Offset(w * 0.56, h * 0.40);
    final way = to - from;
    final across = Offset(-way.dy, way.dx) / way.distance * u * 0.30;
    canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx + across.dx, to.dy + across.dy)
          ..lineTo(to.dx - across.dx, to.dy - across.dy)
          ..close(),
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [
              main.withValues(alpha: 0.65),
              main.withValues(alpha: 0.10),
            ],
          ).createShader(Rect.fromPoints(from, to)));
    _glow(to, u * 0.46, main, strength: 0.75);
    // A curtain and an armchair.
    final cloth = Path()..moveTo(w * 0.5 + u * 0.02, 0);
    for (var i = 0; i < 6; i++) {
      final x = w * 0.5 + u * (0.02 + 0.09 * i);
      cloth.quadraticBezierTo(
          x + u * 0.045, h * 0.88 + u * 0.05, x + u * 0.09, h * 0.88);
    }
    canvas.drawPath(
        cloth..lineTo(w * 0.5 + u * 0.56, 0),
        _shaded(Rect.fromLTRB(0, 0, w, h), const Color(0xFF7A3A78),
            dark: 0.62));
    for (var i = 1; i < 6; i++) {
      final x = w * 0.5 + u * (0.02 + 0.09 * i);
      canvas.drawLine(
          Offset(x, 0),
          Offset(x, h * 0.88),
          Paint()
            ..color = Look.night.withValues(alpha: 0.35)
            ..strokeWidth = u * 0.012);
    }
    canvas
      ..drawRRect(
          _round(Rect.fromLTWH(w * 0.5 - u * 0.62, h * 0.58, u * 0.40, h * 0.5),
              u * 0.08),
          _fill(const Color(0xFF274A62)))
      ..drawRRect(
          _round(Rect.fromLTWH(w * 0.5 - u * 0.70, h * 0.72, u * 0.56, h * 0.4),
              u * 0.06),
          _fill(const Color(0xFF1C3850)));
    void look(Offset at, double s, double aside) {
      for (final side in const [-1.0, 1.0]) {
        final eye = at + Offset(side * s * 0.62, 0);
        canvas
          ..drawOval(
              Rect.fromCenter(center: eye, width: s * 0.92, height: s * 1.14),
              _fill(Look.paper))
          ..drawCircle(eye + Offset(aside * s * 0.18, s * 0.08), s * 0.27,
              _fill(Look.night));
      }
    }

    look(Offset(w * 0.5 + u * 0.26, h * 0.42), u * 0.082, -1);
    look(Offset(w * 0.5 - u * 0.42, h * 0.535), u * 0.062, 1);
    look(Offset(w * 0.5 + u * 0.68, h * 0.72), u * 0.052, -1);
    _cut(Path()..addRect(Rect.fromLTRB(0, h * 0.92, w, h)), 0.02);
  }

  /// Bubbles with a question in each team's colour.
  void _questions() {
    _behind(0.7);
    void bubble(double x, double y, double s, Color color, bool left) {
      final at = Offset(w * 0.5 + x * u, h * y);
      final box = Rect.fromCenter(center: at, width: s * 1.2, height: s);
      _glow(at, s * 1.4, color, strength: 0.5);
      canvas.drawPath(
          Path.combine(
              PathOperation.union,
              Path()..addRRect(_round(box, s * 0.34)),
              Path()
                ..moveTo(at.dx + (left ? -0.30 : 0.10) * s, at.dy + s * 0.40)
                ..lineTo(at.dx + (left ? -0.44 : 0.44) * s, at.dy + s * 0.78)
                ..lineTo(at.dx + (left ? -0.02 : 0.34) * s, at.dy + s * 0.40)
                ..close()),
          _shaded(box, color, dark: 0.28));
      final text = TextPainter(
        text: TextSpan(
          text: '?',
          style: TextStyle(
            fontFamily: Look.display,
            fontWeight: FontWeight.w700,
            fontSize: s * 0.86,
            height: 1,
            color: Look.night,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, at - Offset(text.width / 2, text.height / 2));
      text.dispose();
    }

    bubble(-0.34, 0.36, u * 0.30, light(0), true);
    bubble(0.36, 0.30, u * 0.26, light(1), false);
    bubble(0.04, 0.58, u * 0.36, light(2), true);
    if (w > h * 1.5) {
      bubble(-0.82, 0.60, u * 0.24, light(3), true);
      bubble(0.80, 0.62, u * 0.28, light(3), false);
    }
  }

  void _trafficLight() {
    _glow(Offset(w * 0.5, h * 0.4), math.max(w, h) * 0.6, light(2),
        strength: 0.5);
    _city(0.92, 0.42, 0.24);
    final box = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.46), width: u * 0.30, height: u * 0.76);
    canvas
      ..drawRect(
          Rect.fromLTRB(
              w * 0.5 - u * 0.022, box.bottom, w * 0.5 + u * 0.022, h),
          _fill(const Color(0xFF232B47)))
      ..drawRRect(_round(box, u * 0.10), _shaded(box, const Color(0xFF2C3557)));
    for (var i = 0; i < 3; i++) {
      final at = Offset(w * 0.5, box.top + u * (0.15 + 0.23 * i));
      final on = i == 2;
      final color = light(i);
      if (on) {
        _glow(at, u * 0.62, color, strength: 0.95);
      }
      final lens = Rect.fromCircle(center: at, radius: u * 0.088);
      canvas.drawCircle(
          at,
          u * 0.088,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: on
                  ? [Color.lerp(color, Colors.white, 0.75)!, color]
                  : [
                      Color.lerp(color, Look.night, 0.35)!,
                      Color.lerp(color, Look.night, 0.70)!,
                    ],
            ).createShader(lens));
    }
  }

  /// Dancers who have just stopped, each in a pose.
  void _dancers() {
    final floor = h * 0.90;
    for (final (i, x) in const [0.5, 0.18, 0.82].indexed) {
      _glow(Offset(w * x, h * 0.46), u * 0.62, light(i), strength: 0.75);
    }
    canvas.drawRect(Rect.fromLTRB(0, floor, w, h), _fill(paper(0.06)));
    void figure(double x, double s, List<Offset> arms, List<Offset> legs) {
      final hip = Offset(w * 0.5 + x * math.min(u, w * 0.70), floor - s * 0.42);
      final neck = hip - Offset(0, s * 0.32);
      Offset p(Offset from, Offset to) => from + to * s;
      final limb = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = s * 0.105
        ..color = Color.lerp(Look.night, Colors.black, 0.35)!;
      canvas
        ..drawLine(hip, neck, limb..strokeWidth = s * 0.17)
        ..drawCircle(neck - Offset(0, s * 0.155), s * 0.115, _fill(limb.color));
      limb.strokeWidth = s * 0.082;
      for (final (from, bends) in [(neck, arms), (hip, legs)]) {
        for (var i = 0; i + 1 < bends.length; i += 2) {
          canvas.drawPath(
              Path()
                ..moveTo(from.dx, from.dy)
                ..lineTo(p(from, bends[i]).dx, p(from, bends[i]).dy)
                ..lineTo(p(from, bends[i + 1]).dx, p(from, bends[i + 1]).dy),
              limb);
        }
      }
    }

    figure(0, u * 0.74, const [
      Offset(-0.20, -0.10), Offset(-0.26, -0.36), //
      Offset(0.20, -0.08), Offset(0.36, -0.28),
    ], const [
      Offset(-0.12, 0.20), Offset(-0.20, 0.42), //
      Offset(0.17, 0.12), Offset(0.10, 0.34),
    ]);
    figure(-0.52, u * 0.58, const [
      Offset(-0.24, 0.02), Offset(-0.40, -0.16), //
      Offset(0.22, 0.04), Offset(0.38, 0.18),
    ], const [
      Offset(-0.20, 0.20), Offset(-0.24, 0.42), //
      Offset(0.20, 0.20), Offset(0.24, 0.42),
    ]);
    figure(0.52, u * 0.58, const [
      Offset(-0.20, -0.14), Offset(-0.06, -0.40), //
      Offset(0.20, 0.10), Offset(0.06, 0.24),
    ], const [
      Offset(-0.06, 0.22), Offset(-0.02, 0.42), //
      Offset(0.24, 0.10), Offset(0.44, 0.24),
    ]);
  }

  /// A lens over things of every colour, one of them the right one.
  void _lens() {
    _glow(Offset(w * 0.5, h * 0.5), math.max(w, h) * 0.6, main, strength: 0.5);
    final shapes = math.max(9, (w / u * 11).round());
    for (var i = 0; i < shapes; i++) {
      final at =
          Offset((i + between(0.2, 0.8)) / shapes * w, between(0.12, 0.88) * h);
      final s = u * between(0.06, 0.10);
      final color = Color.lerp(light(i), Look.night, 0.30)!;
      final box = Rect.fromCenter(center: at, width: s * 1.7, height: s * 1.7);
      switch (i % 3) {
        case 0:
          canvas.drawCircle(at, s * 0.9, _shaded(box, color));
        case 1:
          canvas
            ..save()
            ..translate(at.dx, at.dy)
            ..rotate(between(-0.5, 0.5))
            ..drawRRect(
                _round(
                    Rect.fromCenter(
                        center: Offset.zero, width: s * 1.6, height: s * 1.6),
                    s * 0.4),
                _fill(color))
            ..restore();
        default:
          canvas.drawPath(
              Path()
                ..moveTo(at.dx, at.dy - s)
                ..lineTo(at.dx + s, at.dy + s * 0.8)
                ..lineTo(at.dx - s, at.dy + s * 0.8)
                ..close(),
              _fill(color));
      }
    }
    final at = Offset(w * 0.5 - u * 0.03, h * 0.45);
    final r = u * 0.24;
    _glow(at, r * 2.4, main, strength: 0.8);
    canvas
      ..drawCircle(at, r, _fill(Color.lerp(Look.night, main, 0.35)!))
      ..drawPath(
          _star(at, r * 0.62), _fill(Color.lerp(main, Colors.white, 0.35)!))
      ..drawLine(
          at + Offset(r * 0.78, r * 0.78),
          at + Offset(r * 1.65, r * 1.65),
          Paint()
            ..color = const Color(0xFF8A5A2B)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = u * 0.062)
      ..drawCircle(
          at,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.036
            ..color = Look.paper)
      ..drawArc(
          Rect.fromCircle(center: at, radius: r * 0.78),
          3.5,
          0.9,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = u * 0.018
            ..color = Colors.white.withValues(alpha: 0.7));
  }

  Path _star(Offset at, double r, {double turn = 0}) => Path()
    ..addPolygon([
      for (var i = 0; i < 10; i++)
        at +
            Offset(math.sin(turn + i * math.pi / 5),
                    -math.cos(turn + i * math.pi / 5)) *
                (i.isEven ? r : r * 0.46),
    ], true);

  /// The keys of a piano, some lit as they are played.
  void _keys() {
    final top = h * 0.34;
    final count = math.max(7, (w / (u * 0.15)).round());
    final wide = w / count;
    for (var i = 0; i < count; i++) {
      final played = i % 3 == 1 || i % 7 == 5;
      final color = light(i);
      final key = Rect.fromLTRB(
          i * wide + wide * 0.05, top, (i + 1) * wide - wide * 0.05, h * 1.1);
      if (played) {
        _glow(Offset(key.center.dx, top), u * 0.42, color, strength: 0.85);
      }
      canvas.drawRRect(
          _round(key, wide * 0.14),
          _shaded(
              key,
              played
                  ? Color.lerp(color, Colors.white, 0.25)!
                  : const Color(0xFFE9E4D8),
              dark: played ? 0.35 : 0.62));
    }
    for (var i = 0; i < count - 1; i++) {
      if (const [0, 1, 3, 4, 5].contains(i % 7)) {
        canvas.drawRRect(
            _round(
                Rect.fromLTRB((i + 0.70) * wide, top - u * 0.01,
                    (i + 1.30) * wide, top + (h - top) * 0.52),
                wide * 0.10),
            _fill(const Color(0xFF0C1122)));
      }
    }
  }

  /// Fire on one side, ice on the other.
  void _fireAndIce() {
    final cold = light(0);
    final hot = light(1);
    _glow(Offset(w * 0.12, h * 0.6), math.max(w, h) * 0.6, cold, strength: 0.8);
    _glow(Offset(w * 0.88, h * 0.6), math.max(w, h) * 0.6, hot, strength: 0.8);
    final floor = h * 0.92;
    // Closer together in a narrow picture.
    final near = math.min(u, w * 0.62);
    for (final (x, tall, lean) in const [
      (-0.62, 0.36, -0.05), (-0.46, 0.60, 0.02), (-0.32, 0.44, 0.05), //
      (-0.20, 0.26, 0.04), (-0.78, 0.24, -0.06),
    ]) {
      final foot = Offset(w * 0.5 + x * near, floor);
      final tip = foot + Offset(lean, -tall) * u;
      final half = u * 0.075;
      canvas
        ..drawPath(
            Path()
              ..moveTo(foot.dx - half, foot.dy)
              ..lineTo(tip.dx - half * 0.5, tip.dy + u * 0.08)
              ..lineTo(tip.dx, tip.dy)
              ..lineTo(foot.dx, foot.dy)
              ..close(),
            _fill(Color.lerp(cold, Colors.white, 0.65)!))
        ..drawPath(
            Path()
              ..moveTo(foot.dx, foot.dy)
              ..lineTo(tip.dx, tip.dy)
              ..lineTo(tip.dx + half * 0.6, tip.dy + u * 0.10)
              ..lineTo(foot.dx + half, foot.dy)
              ..close(),
            _fill(Color.lerp(cold, Look.night, 0.15)!));
    }
    for (final (x, tall) in const [
      (0.24, 0.30), (0.38, 0.52), (0.54, 0.66), (0.68, 0.46), (0.80, 0.28), //
    ]) {
      _flame(Offset(w * 0.5 + x * near, floor), u * tall);
    }
    _cut(Path()..addRect(Rect.fromLTRB(0, floor - 1, w, h)), 0.03);
  }

  /// How loud it is: a dial from green to red.
  void _gauge() {
    final at = Offset(w * 0.5, h * 0.70);
    final r = u * 0.46;
    for (var i = 0; i < 3; i++) {
      final angle = math.pi + (i + 0.5) * math.pi / 3;
      _glow(
          at + Offset(math.cos(angle), math.sin(angle)) * r, u * 0.5, light(i),
          strength: 0.6);
    }
    final arc = Rect.fromCircle(center: at, radius: r);
    for (var i = 0; i < 15; i++) {
      final on = i < 9;
      final color = light(i ~/ 5);
      canvas.drawArc(
          arc,
          math.pi + (i + 0.12) * math.pi / 15,
          math.pi / 15 * 0.76,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.12
            ..color = on
                ? Color.lerp(color, Colors.white, 0.18)!
                : Color.lerp(color, Look.night, 0.66)!);
    }
    const angle = math.pi + 8.6 * math.pi / 15;
    canvas
      ..drawLine(
          at,
          at + Offset(math.cos(angle), math.sin(angle)) * r * 0.78,
          Paint()
            ..color = Look.paper
            ..strokeCap = StrokeCap.round
            ..strokeWidth = u * 0.030)
      ..drawCircle(at, u * 0.055, _fill(Look.paper));
  }

  /// Four big buttons of light, one of them lit.
  void _pads() {
    final s = u * 0.36;
    final centre = Offset(w * 0.5, h * 0.48);
    for (var i = 0; i < 4; i++) {
      final at = centre +
          Offset((i.isEven ? -0.55 : 0.55) * s, (i < 2 ? -0.55 : 0.55) * s);
      final lit = i == 1;
      final color = light(i);
      final box = Rect.fromCenter(center: at, width: s, height: s);
      _glow(at, s * (lit ? 1.9 : 0.95), color, strength: lit ? 0.95 : 0.4);
      canvas.drawRRect(
          _round(box, s * 0.26),
          Paint()
            ..shader = RadialGradient(
              colors: lit
                  ? [Color.lerp(color, Colors.white, 0.75)!, color]
                  : [
                      Color.lerp(color, Look.night, 0.25)!,
                      Color.lerp(color, Look.night, 0.55)!,
                    ],
            ).createShader(box));
    }
  }

  /// Bulbs along a wire, to be counted.
  void _bulbs() {
    final count = math.max(5, (w / (u * 0.21)).round());
    Offset wire(double x) =>
        Offset(x * w, h * 0.14 + math.sin(x * math.pi * 2).abs() * u * 0.13);
    final line = Path()..moveTo(0, wire(0).dy);
    for (var i = 1; i <= 40; i++) {
      line.lineTo(wire(i / 40).dx, wire(i / 40).dy);
    }
    for (var i = 0; i < count; i++) {
      _glow(wire((i + 0.5) / count) + Offset(0, u * 0.17), u * 0.44, light(i),
          strength: 0.75);
    }
    canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.012
          ..color = const Color(0xFF3B4670));
    for (var i = 0; i < count; i++) {
      final at = wire((i + 0.5) / count);
      final centre = at + Offset(0, u * 0.17);
      final glass = Rect.fromCircle(center: centre, radius: u * 0.075);
      canvas
        ..drawRRect(
            _round(
                Rect.fromCenter(
                    center: at + Offset(0, u * 0.06),
                    width: u * 0.062,
                    height: u * 0.085),
                u * 0.012),
            _fill(const Color(0xFF4A5684)))
        ..drawPath(
            Path()
              ..addOval(glass)
              ..addPolygon([
                centre + Offset(-u * 0.034, -u * 0.095),
                centre + Offset(u * 0.034, -u * 0.095),
                centre + Offset(u * 0.066, -u * 0.03),
                centre + Offset(-u * 0.066, -u * 0.03),
              ], true),
            Paint()
              ..shader = RadialGradient(colors: [
                Colors.white,
                Color.lerp(light(i), Colors.white, 0.25)!,
              ]).createShader(glass));
    }
  }

  void _crayons() {
    _behind(0.85);
    final count = math.max(6, (w / (u * 0.145)).round());
    final wide = w / count;
    for (var i = 0; i < count; i++) {
      final color = Color.lerp(light(i), Colors.white, 0.10)!;
      final x = (i + 0.5) * wide;
      final top = h * (0.26 + 0.17 * ((i * 5) % 4) / 3);
      final half = wide * 0.40;
      final body = Rect.fromLTRB(x - half, top + u * 0.16, x + half, h * 1.1);
      canvas
        ..drawPath(
            Path()
              ..moveTo(x, top)
              ..lineTo(x + half, top + u * 0.165)
              ..lineTo(x - half, top + u * 0.165)
              ..close(),
            _fill(const Color(0xFFEBCFA4)))
        ..drawPath(
            Path()
              ..moveTo(x, top)
              ..lineTo(x + half * 0.42, top + u * 0.068)
              ..lineTo(x - half * 0.42, top + u * 0.068)
              ..close(),
            _fill(color))
        ..drawRect(body, _shaded(body, color, dark: 0.45))
        ..drawRect(
            Rect.fromLTRB(
                x - half * 0.36, body.top, x - half * 0.02, body.bottom),
            _fill(Colors.white.withValues(alpha: 0.16)));
    }
  }

  /// A barn at dusk, and who lives there.
  void _farm() {
    _behind(0.62);
    _disc(Offset(w * 0.5 + u * 0.44, h * 0.30), u * 0.10);
    _hills(0.70, 0.12, 0.42);
    final foot = Offset(w * 0.5 - u * 0.22, h * 0.86);
    final s = u * 0.52;
    Offset p(double x, double y) => foot + Offset(x * s, -y * s);
    final barn = Path()
      ..addPolygon([
        p(-0.5, 0), p(-0.5, 0.52), p(-0.36, 0.82), p(0, 1.02), //
        p(0.36, 0.82), p(0.5, 0.52), p(0.5, 0),
      ], true);
    canvas.drawPath(
        barn,
        _shaded(Rect.fromPoints(p(-0.5, 1), p(0.5, 0)), const Color(0xFFB8463F),
            dark: 0.55));
    final trim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..color = Look.paper.withValues(alpha: 0.85);
    final door = Rect.fromPoints(p(-0.20, 0.44), p(0.20, 0));
    canvas
      ..drawPath(barn, trim)
      ..drawRect(door, _fill(const Color(0xFFFFCF7D)));
    _glow(door.center, s * 0.6, const Color(0xFFFFC266), strength: 0.6);
    canvas
      ..drawRect(door, trim)
      ..drawLine(door.topLeft, door.bottomRight, trim)
      ..drawLine(door.topRight, door.bottomLeft, trim);
    _lit(
        Rect.fromCenter(center: p(0, 0.72), width: s * 0.13, height: s * 0.13));
    _hills(0.88, 0.05, 0.05);
    // Who lives there, come to look.
    void face(FarmAnimal animal, double x, double y, double size) {
      final side = u * size;
      canvas
        ..save()
        ..translate(w * 0.5 + x * u - side / 2, h * y - side / 2);
      AnimalPainter(animal).paint(canvas, Size(side, side));
      canvas.restore();
    }

    face(FarmAnimal.duck, 0.02, 0.88, 0.20);
    face(FarmAnimal.cow, 0.28, 0.76, 0.42);
    if (w > h * 1.4) {
      face(FarmAnimal.pig, -0.76, 0.80, 0.34);
      face(FarmAnimal.cat, 0.70, 0.84, 0.28);
    }
  }

  /// Red, green and blue where they meet.
  void _mixing() {
    final r = u * 0.27;
    final centre = Offset(w * 0.5, h * 0.535);
    for (var i = 0; i < 3; i++) {
      final angle = -math.pi / 2 + i * math.pi * 2 / 3;
      final at = centre + Offset(math.cos(angle), math.sin(angle)) * r * 0.62;
      _glow(at, r * 2.2, light(i), strength: 0.4);
      canvas.drawCircle(
          at,
          r,
          Paint()
            ..blendMode = BlendMode.screen
            ..color = light(i).withValues(alpha: 0.88));
    }
  }

  /// A tooth on the pillow, and the dust of a fairy.
  void _pillow() {
    _stars(20);
    _glow(Offset(w * 0.5, h * 0.42), math.max(w, h) * 0.6, main, strength: 0.7);
    _glow(Offset(w * 0.5 + u * 0.3, h * 0.2), u * 0.6, light(1), strength: 0.6);
    final bed = Rect.fromLTRB(0, h * 0.76, w, h);
    canvas.drawRect(bed, _shaded(bed, const Color(0xFF5A4B9A), dark: 0.55));
    final at = Offset(w * 0.5, h * 0.72);
    final wide = u * 0.92;
    final tall = u * 0.38;
    final soft = Rect.fromCenter(center: at, width: wide, height: tall);
    canvas.drawPath(
        Path()
          ..moveTo(soft.left - u * 0.03, soft.top + tall * 0.06)
          ..quadraticBezierTo(at.dx, soft.top - tall * 0.16,
              soft.right + u * 0.03, soft.top + tall * 0.06)
          ..quadraticBezierTo(
              soft.right - u * 0.05, at.dy, soft.right + u * 0.03, soft.bottom)
          ..quadraticBezierTo(at.dx, soft.bottom + tall * 0.18,
              soft.left - u * 0.03, soft.bottom)
          ..quadraticBezierTo(
              soft.left + u * 0.05, at.dy, soft.left - u * 0.03, soft.top),
        _shaded(soft, const Color(0xFFF3EEFF), dark: 0.36));
    final t = u * 0.115;
    final tooth = at - Offset(0, tall * 0.16);
    _glow(tooth, u * 0.34, const Color(0xFFFFF3C8), strength: 0.9);
    canvas.drawPath(
        Path()
          ..moveTo(tooth.dx, tooth.dy - t * 0.74)
          ..cubicTo(
              tooth.dx + t * 0.5,
              tooth.dy - t * 1.15,
              tooth.dx + t * 1.15,
              tooth.dy - t * 0.7,
              tooth.dx + t * 0.86,
              tooth.dy + t * 0.1)
          ..cubicTo(
              tooth.dx + t * 0.76,
              tooth.dy + t * 0.5,
              tooth.dx + t * 0.72,
              tooth.dy + t,
              tooth.dx + t * 0.5,
              tooth.dy + t)
          ..cubicTo(tooth.dx + t * 0.26, tooth.dy + t, tooth.dx + t * 0.3,
              tooth.dy + t * 0.34, tooth.dx, tooth.dy + t * 0.34)
          ..cubicTo(
              tooth.dx - t * 0.3,
              tooth.dy + t * 0.34,
              tooth.dx - t * 0.26,
              tooth.dy + t,
              tooth.dx - t * 0.5,
              tooth.dy + t)
          ..cubicTo(tooth.dx - t * 0.72, tooth.dy + t, tooth.dx - t * 0.76,
              tooth.dy + t * 0.5, tooth.dx - t * 0.86, tooth.dy + t * 0.1)
          ..cubicTo(tooth.dx - t * 1.15, tooth.dy - t * 0.7, tooth.dx - t * 0.5,
              tooth.dy - t * 1.15, tooth.dx, tooth.dy - t * 0.74),
        _fill(Colors.white));
    // The trail she left.
    for (var i = 0; i < 16; i++) {
      final along = i / 15;
      final spot = Offset(
          tooth.dx + u * (0.62 - 0.60 * along),
          h * 0.10 +
              (tooth.dy - h * 0.16) * along * along +
              math.sin(along * 7) * u * 0.05);
      if (i % 3 == 0) {
        _glow(spot, u * 0.07, light(2), strength: 0.8);
        canvas.drawPath(_star(spot, u * (0.018 + 0.016 * (1 - along))),
            _fill(Color.lerp(light(2), Colors.white, 0.4)!));
      } else {
        _dot(spot, u * 0.007, light(i));
      }
    }
  }

  void _trophy() {
    _glow(Offset(w * 0.5, h * 0.45), math.max(w, h) * 0.6, main,
        strength: 0.75);
    _confettiFall(46);
    final foot = Offset(w * 0.5, h * 0.88);
    final s = u * 0.74;
    Offset p(double x, double y) => foot + Offset(x * s, -y * s);
    final cup = Path()
      ..moveTo(p(-0.27, 0.96).dx, p(0, 0.96).dy)
      ..lineTo(p(0.27, 0.96).dx, p(0, 0.96).dy)
      ..cubicTo(p(0.27, 0).dx, p(0, 0.58).dy, p(0.14, 0).dx, p(0, 0.44).dy,
          p(0.05, 0).dx, p(0, 0.38).dy)
      ..lineTo(p(0.05, 0).dx, p(0, 0.22).dy)
      ..lineTo(p(0.17, 0).dx, p(0, 0.15).dy)
      ..lineTo(p(-0.17, 0).dx, p(0, 0.15).dy)
      ..lineTo(p(-0.05, 0).dx, p(0, 0.22).dy)
      ..lineTo(p(-0.05, 0).dx, p(0, 0.38).dy)
      ..cubicTo(p(-0.14, 0).dx, p(0, 0.44).dy, p(-0.27, 0).dx, p(0, 0.58).dy,
          p(-0.27, 0).dx, p(0, 0.96).dy);
    final gold = Paint()
      ..shader = const LinearGradient(colors: [
        Color(0xFFB9791E),
        Color(0xFFFFE9A8),
        Color(0xFFFFC94D),
        Color(0xFF9A5F14),
      ], stops: [
        0,
        0.34,
        0.6,
        1
      ]).createShader(Rect.fromPoints(p(-0.36, 1), p(0.36, 0)));
    for (final side in const [-1.0, 1.0]) {
      canvas.drawArc(
          Rect.fromCenter(
              center: p(side * 0.27, 0.74), width: s * 0.30, height: s * 0.32),
          side < 0 ? math.pi / 2 : -math.pi / 2,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..color = const Color(0xFFE0A33A));
    }
    canvas
      ..drawPath(cup, gold)
      ..drawRRect(_round(Rect.fromPoints(p(-0.22, 0.15), p(0.22, 0)), s * 0.03),
          _fill(const Color(0xFF2B355C)))
      ..drawPath(_star(p(0, 0.72), s * 0.10), _fill(Colors.white));
  }

  void _confettiFall(int count) {
    for (var i = 0; i < count; i++) {
      canvas
        ..save()
        ..translate(between(0, w), between(0, 0.96) * h)
        ..rotate(between(0, 3.14))
        ..drawRRect(
            _round(
                Rect.fromCenter(
                    center: Offset.zero,
                    width: u * between(0.02, 0.045),
                    height: u * between(0.012, 0.022)),
                u * 0.005),
            _fill(Color.lerp(light(i), Colors.white, 0.2)!))
        ..restore();
    }
  }

  /// A chest, shut with light at its seams or open on its treasure.
  void _chest({required bool open}) {
    _glow(Offset(w * 0.5, h * 0.52), math.max(w, h) * 0.62, main,
        strength: open ? 0.85 : 0.5);
    _cut(Path()..addRect(Rect.fromLTRB(0, h * 0.86, w, h)), 0.05);
    final s = u * 0.62;
    final foot = Offset(w * 0.5, h * 0.90);
    Offset p(double x, double y) => foot + Offset(x * s, -y * s);
    const wood = Color(0xFF8A5530);
    const iron = Color(0xFFE2B354);
    final box = Rect.fromPoints(p(-0.62, 0.50), p(0.62, 0));
    if (open) {
      // The lid behind, leaning back.
      final lid = Path()
        ..moveTo(p(-0.60, 0.50).dx, p(0, 0.50).dy)
        ..lineTo(p(-0.52, 0).dx, p(0, 0.86).dy)
        ..quadraticBezierTo(
            p(-0.46, 0).dx, p(0, 1.02).dy, p(-0.30, 0).dx, p(0, 1.02).dy)
        ..lineTo(p(0.30, 0).dx, p(0, 1.02).dy)
        ..quadraticBezierTo(
            p(0.46, 0).dx, p(0, 1.02).dy, p(0.52, 0).dx, p(0, 0.86).dy)
        ..lineTo(p(0.60, 0).dx, p(0, 0.50).dy)
        ..close();
      canvas.drawPath(lid, _fill(const Color(0xFF4A2C1C)));
      _glow(p(0, 0.62), s * 0.9, const Color(0xFFFFD36B), strength: 0.95);
      // Coins and gems over the brim.
      for (var i = 0; i < 26; i++) {
        final x = between(-0.52, 0.52);
        final y = 0.50 + between(0, 0.24) * (1 - (x / 0.56).abs());
        canvas
          ..drawCircle(p(x, y), s * 0.062, _fill(const Color(0xFFE09A2B)))
          ..drawCircle(
              p(x, y + 0.012), s * 0.052, _fill(const Color(0xFFFFD866)));
      }
      for (final (x, y, i) in const [
        (-0.26, 0.68, 1),
        (0.05, 0.76, 2),
        (0.30, 0.66, 3)
      ]) {
        final at = p(x, y);
        final g = s * 0.10;
        final gem = Color.lerp(light(i), Colors.white, 0.15)!;
        canvas
          ..drawPath(
              Path()
                ..addPolygon([
                  at + Offset(-g, -g * 0.2),
                  at + Offset(-g * 0.5, -g * 0.8),
                  at + Offset(g * 0.5, -g * 0.8),
                  at + Offset(g, -g * 0.2),
                  at + Offset(0, g),
                ], true),
              _fill(gem))
          ..drawPath(
              Path()
                ..addPolygon([
                  at + Offset(-g * 0.42, -g * 0.2),
                  at + Offset(g * 0.42, -g * 0.2),
                  at + Offset(0, g),
                ], true),
              _fill(Color.lerp(gem, Colors.white, 0.5)!));
      }
    } else {
      final lid = Path()
        ..moveTo(p(-0.66, 0.48).dx, p(0, 0.48).dy)
        ..lineTo(p(-0.66, 0).dx, p(0, 0.62).dy)
        ..quadraticBezierTo(
            p(-0.60, 0).dx, p(0, 0.90).dy, p(-0.34, 0).dx, p(0, 0.90).dy)
        ..lineTo(p(0.34, 0).dx, p(0, 0.90).dy)
        ..quadraticBezierTo(
            p(0.60, 0).dx, p(0, 0.90).dy, p(0.66, 0).dx, p(0, 0.62).dy)
        ..lineTo(p(0.66, 0).dx, p(0, 0.48).dy)
        ..close();
      canvas.drawPath(
          lid,
          _shaded(Rect.fromPoints(p(-0.66, 0.90), p(0.66, 0.48)), wood,
              dark: 0.35));
      for (final x in const [-0.40, 0.40]) {
        canvas.drawRect(
            Rect.fromPoints(p(x - 0.05, 0.90), p(x + 0.05, 0.48)), _fill(iron));
      }
      _glow(p(0, 0.49), s * 0.8, const Color(0xFFFFD36B), strength: 0.5);
      canvas.drawRect(Rect.fromPoints(p(-0.62, 0.515), p(0.62, 0.485)),
          _fill(const Color(0xFFFFE9A8)));
    }
    canvas.drawRRect(_round(box, s * 0.04), _shaded(box, wood, dark: 0.45));
    for (final y in const [0.17, 0.33]) {
      canvas.drawLine(
          p(-0.62, y),
          p(0.62, y),
          Paint()
            ..color = Look.night.withValues(alpha: 0.28)
            ..strokeWidth = s * 0.012);
    }
    for (final x in const [-0.40, 0.40]) {
      canvas.drawRect(
          Rect.fromPoints(p(x - 0.05, 0.50), p(x + 0.05, 0)), _fill(iron));
    }
    canvas
      ..drawRRect(
          _round(Rect.fromPoints(p(-0.10, 0.54), p(0.10, 0.28)), s * 0.03),
          _fill(iron))
      ..drawCircle(p(0, 0.42), s * 0.035, _fill(Look.night))
      ..drawRect(
          Rect.fromPoints(p(-0.014, 0.42), p(0.014, 0.33)), _fill(Look.night));
  }

  /// Monsters that are more afraid than frightening.
  void _monsters() {
    _stars(12);
    _glow(Offset(w * 0.5, h * 0.55), math.max(w, h) * 0.6, main, strength: 0.7);
    void monster(double x, double s, Color color, int eyes, bool horns) {
      final near = math.min(u, w * 0.72);
      canvas
        ..save()
        ..translate(w * 0.5 + x * near - s / 2, h * 0.95 - s * 1.24);
      MonsterPainter(color, eyes: eyes, horns: horns)
          .paint(canvas, Size(s, s * 1.24));
      canvas.restore();
    }

    monster(-0.40, u * 0.48, light(1), 1, false);
    monster(0.42, u * 0.42, light(2), 3, true);
    monster(0, u * 0.62, light(0), 2, true);
  }
}
