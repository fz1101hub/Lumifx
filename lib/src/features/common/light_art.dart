import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../bedtime/monster_art.dart';
import '../effects/effect_palette.dart';
import '../learn/farm.dart';
import '../learn/farm_art.dart';
import 'cake_art.dart';
import 'look.dart';

part 'light_art_play.dart';

/// What the picture of an effect shows: a wall lit by lamps for a scene, a
/// paper theatre lit from behind for a story, a stage for a show.
enum LightMotif {
  wall,
  hearth,
  readingLamp,
  aurora,
  sunset,
  storm,
  sea,
  ship,
  lighthouse,
  island,
  underwater,
  city,
  fireworks,
  castle,
  manor,
  village,
  snowyVillage,
  forest,
  jungle,
  tree,
  hills,
  sheep,
  pumpkins,
  eggs,
  train,
  beanstalk,
  mountains,
  dragon,
  volcano,
  cave,
  dinosaur,
  dunes,
  savanna,
  space,
  rocket,
  window,
  ghost,
  cauldron,
  lanterns,
  candles,
  blossom,
  hearts,
  confetti,
  stage,
  bars,
  screen,

  // Parties and games.
  cake,
  calendar,
  stadium,
  tokens,
  eyes,
  questions,
  trafficLight,
  dancers,
  lens,
  keys,
  road,
  fireAndIce,
  gauge,
  pads,
  bulbs,
  crayons,
  farm,
  mixing,
  pillow,
  trophy,
  chest,
  treasure,
  monsters;

  static const _ofEffect = {
    'aperitivo': city,
    'aurora': aurora,
    'candlelit_dinner': candles,
    'disco': stage,
    'fireplace': hearth,
    'ocean': sea,
    'reading_light': readingLamp,
    'sunset': sunset,
    'thunderstorm': storm,
    'candlelight_carol': candles,
    'carnival_parade': confetti,
    'christmas_elves': tree,
    'cinderella': castle,
    'counting_sheep': sheep,
    'deep_sea_glow': underwater,
    'dinosaur_valley': dinosaur,
    'easter_egg_hunt': eggs,
    'eight_little_lights': candles,
    'emerald_trickster': forest,
    'enchanted_fairy': forest,
    'festival_of_lights': lanterns,
    'goblin_mine': cave,
    'haunted_manor': manor,
    'hidden_treasure': island,
    'jack_and_the_beanstalk': beanstalk,
    'krakens_cove': ship,
    'lighthouse_keeper': lighthouse,
    'lunar_new_year': lanterns,
    'meteor_shower': space,
    'mischievous_ghost': ghost,
    'new_year_countdown': fireworks,
    'pumpkin_patch': pumpkins,
    'rocket_to_the_moon': rocket,
    'santas_workshop': snowyVillage,
    'silent_snowfall': tree,
    'sleeping_dragon': dragon,
    'sleepy_train': train,
    'three_little_pigs': village,
    'toy_box': window,
    'trick_or_treat': pumpkins,
    'valentines_glow': hearts,
    'vampires_castle': castle,
    'witches_cauldron': cauldron,
    'world_amazon': jungle,
    'world_aurora': aurora,
    'world_cherry': blossom,
    'world_sahara': dunes,
    'world_savanna': savanna,
    'world_stromboli': volcano,
    'tv_sync': screen,
    'show_blue_danube': sea,
    'show_canon_in_d': candles,
    'show_carol_of_the_bells': tree,
    'show_gymnopedie': window,
    'show_happy_birthday': confetti,
    'show_mountain_king': cave,
    'show_neon': city,
    'show_ode_to_joy': fireworks,
    'show_russian_dance': snowyVillage,
    'show_spring': blossom,
    'show_sugar_plum_fairy': forest,
    'show_toccata': manor,
    'show_william_tell': mountains,
  };

  /// For the stories made in the app, which have no picture of their own.
  static const _places = [hills, forest, village, castle, mountains, sea];

  /// What the parties and the games play, by the first word of its id.
  static const _ofPlay = {
    'advent': calendar,
    'birthday': cake,
    'board': tokens,
    'colourword': crayons,
    'countdown': fireworks,
    'counting': bulbs,
    'farm': farm,
    'goal': stadium,
    'haunted': manor,
    'hideseek': eyes,
    'hotcold': fireAndIce,
    'mix': mixing,
    'monsters': monsters,
    'morse': lighthouse,
    'noise': gauge,
    'piano': keys,
    'rhythm': road,
    'dragon': dragon,
    'boat': ship,
    'wood': forest,
    'bravo': confetti,
    'quiz': questions,
    'simon': pads,
    'starshop': trophy,
    'tooth': pillow,
    'treasure': treasure,
    'redLightGreenLight': trafficLight,
    'statues': dancers,
    'colourHunt': lens,
    'cinema': screen,
    'dream': space,
    'feeling': hearts,
    'guardian': window,
    'moon': window,
    'nap': window,
    'sing': stage,
  };

  static LightMotif? _play(String id) {
    if (!id.startsWith(LightingEffect.generatedPrefix)) {
      return null;
    }
    final words = id
        .substring(LightingEffect.generatedPrefix.length)
        .split(RegExp('[:-]'));
    // After what kind of thing it is: `rt:`, `game:`.
    return _ofPlay[words.first] ?? _ofPlay[words.elementAtOrNull(1)];
  }

  static LightMotif of(LightingEffect effect) =>
      _ofEffect[effect.id] ??
      _play(effect.id) ??
      switch (effect.kind) {
        EffectKind.scene => wall,
        EffectKind.story => _places[_seedOf(effect.id) % _places.length],
        EffectKind.show => stage,
        EffectKind.interactive => bars,
      };
}

/// The same number for the same text on every phone.
int _seedOf(String text) =>
    text.codeUnits.fold(7, (sum, unit) => (sum * 31 + unit) & 0x3FFFFFFF);

/// The colours of [palette] a lamp can show: dark ones are walls, not
/// lights, and two alike are one.
List<Color> lightsOf(List<Color> palette, {int most = 5}) {
  final lights = <HSVColor>[];
  for (final color in palette) {
    final hsv = HSVColor.fromColor(color);
    if (hsv.value < 0.4) {
      continue;
    }
    final alike = lights.any((other) {
      final apart = (other.hue - hsv.hue).abs();
      return math.min(apart, 360 - apart) < 16 &&
          (other.saturation - hsv.saturation).abs() < 0.25;
    });
    if (!alike) {
      lights.add(hsv.withValue(math.max(hsv.value, 0.85)));
    }
  }
  if (lights.isEmpty) {
    return palette.isEmpty
        ? const [Look.lamp]
        : [HSVColor.fromColor(palette.first).withValue(0.7).toColor()];
  }
  if (lights.length > most) {
    return [
      for (var i = 0; i < most; i++)
        lights[i * lights.length ~/ most].toColor(),
    ];
  }
  return [for (final light in lights) light.toColor()];
}

/// The picture of an effect, painted with the very colours it plays.
class LightArt extends StatelessWidget {
  const LightArt(this.effect, {this.colors, super.key});

  final LightingEffect effect;

  /// Instead of the effect's own: a variant's.
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          size: Size.infinite,
          painter: LightArtPainter(
            motif: LightMotif.of(effect),
            lights: lightsOf(colors ?? effectPalette(effect)),
            seed: _seedOf(effect.id),
          ),
        ),
      );
}

class LightArtPainter extends CustomPainter {
  const LightArtPainter({
    required this.motif,
    required this.lights,
    this.seed = 0,
  });

  final LightMotif motif;
  final List<Color> lights;
  final int seed;

  @override
  bool shouldRepaint(LightArtPainter old) =>
      old.motif != motif ||
      old.seed != seed ||
      old.lights.length != lights.length ||
      [
        for (var i = 0; i < lights.length; i++) lights[i] != old.lights[i],
      ].contains(true);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _Scene(canvas, size, lights, math.Random(seed)).paint(motif);
    canvas.restore();
  }
}

/// One picture being painted.
class _Scene {
  _Scene(this.canvas, this.size, this.lights, this.random)
      : w = size.width,
        h = size.height,
        // Shapes keep their proportions in a wide or a tall picture.
        u = math.min(size.height, size.width * 0.9);

  final Canvas canvas;
  final Size size;
  final List<Color> lights;
  final math.Random random;
  final double w;
  final double h;
  final double u;

  Color light(int i) => lights[i % lights.length];
  Color get main => lights.first;

  /// The most colourful of the lights, for what they shine on: a white one
  /// leaves grey walls.
  late final Color tint = lights.reduce((a, b) =>
      HSVColor.fromColor(b).saturation > HSVColor.fromColor(a).saturation + 0.3
          ? b
          : a);

  /// Paper at a distance: 0 is close and black, 1 far and full of light.
  Color paper(double far) =>
      Color.lerp(Color.lerp(Look.night, Colors.black, 0.45), tint, far * 0.62)!;

  double between(double a, double b) => a + (b - a) * random.nextDouble();

  void paint(LightMotif motif) {
    _back();
    switch (motif) {
      case LightMotif.wall:
        _wall();
      case LightMotif.hearth:
        _hearth();
      case LightMotif.readingLamp:
        _readingLamp();
      case LightMotif.aurora:
        _stars(24);
        _aurora();
        _ridge(0.80, 0.16, 0.30);
        _pines(0.90, 0.20, 0.04, 9);
      case LightMotif.sunset:
        _disc(Offset(w * 0.5, h * 0.60), u * 0.24);
        _sea(0.66);
      case LightMotif.storm:
        _storm();
      case LightMotif.sea:
        _stars(14);
        _behind(0.62);
        _sea(0.60);
      case LightMotif.ship:
        _behind(0.60);
        _disc(Offset(w * 0.68, h * 0.34), u * 0.14);
        _ship();
        _sea(0.66);
        _tentacles();
      case LightMotif.lighthouse:
        _lighthouse();
      case LightMotif.island:
        _disc(Offset(w * 0.34, h * 0.50), u * 0.19);
        _sea(0.66);
        _island();
      case LightMotif.underwater:
        _underwater();
      case LightMotif.city:
        _behind(0.75);
        _city(0.86, 0.46, 0.34);
        _city(0.94, 0.36, 0.06, lit: true);
      case LightMotif.fireworks:
        _stars(16);
        _bursts();
        _city(0.96, 0.26, 0.05, lit: true);
      case LightMotif.castle:
        _behind(0.70);
        _stars(20);
        _disc(Offset(w * 0.72, h * 0.27), u * 0.12);
        _ridge(0.78, 0.18, 0.36);
        _castle();
        _hills(0.90, 0.05, 0.02);
      case LightMotif.manor:
        _behind(0.70);
        _disc(Offset(w * 0.30, h * 0.30), u * 0.16);
        _pines(0.84, 0.24, 0.30, 8);
        _manor();
        _hills(0.90, 0.04, 0.02);
      case LightMotif.village:
      case LightMotif.snowyVillage:
        _behind(0.72);
        _stars(20);
        _hills(0.72, 0.10, 0.36);
        _village();
        if (motif == LightMotif.snowyVillage) {
          _snow(30);
        }
        _hills(0.92, 0.03, 0.02);
      case LightMotif.forest:
        _behind(0.66);
        _pines(0.78, 0.44, 0.44, 9);
        _pines(0.88, 0.50, 0.20, 7);
        _hills(0.92, 0.05, 0.02);
        _fireflies(16);
      case LightMotif.jungle:
        _behind(0.55);
        _hills(0.70, 0.16, 0.40);
        _jungle();
        _fireflies(12);
      case LightMotif.tree:
        _behind(0.62);
        _snow(34);
        _pines(0.82, 0.30, 0.34, 8);
        _litTree();
        _hills(0.90, 0.05, 0.02);
      case LightMotif.hills:
        _behind(0.60);
        _stars(18);
        _hills(0.66, 0.12, 0.44);
        _hills(0.78, 0.10, 0.22);
        _hills(0.90, 0.08, 0.03);
      case LightMotif.sheep:
        _behind(0.60);
        _stars(26);
        _disc(Offset(w * 0.74, h * 0.28), u * 0.13);
        _hills(0.70, 0.10, 0.36);
        _sheep();
        _hills(0.92, 0.06, 0.02);
      case LightMotif.pumpkins:
        _behind(0.62);
        _disc(Offset(w * 0.70, h * 0.30), u * 0.15);
        _hills(0.72, 0.10, 0.34);
        _hills(0.86, 0.05, 0.05);
        _pumpkins();
      case LightMotif.eggs:
        _behind(0.58);
        _hills(0.66, 0.12, 0.44);
        _hills(0.84, 0.06, 0.08);
        _eggs();
      case LightMotif.train:
        _behind(0.60);
        _stars(22);
        _ridge(0.70, 0.22, 0.38);
        _train();
      case LightMotif.beanstalk:
        _behind(0.70);
        _beanstalk();
        _hills(0.90, 0.06, 0.02);
      case LightMotif.mountains:
        _behind(0.72);
        _stars(20);
        _ridge(0.80, 0.42, 0.42);
        _ridge(0.90, 0.32, 0.18);
        _hills(0.94, 0.05, 0.02);
      case LightMotif.dragon:
        _behind(0.66);
        _stars(24);
        _disc(Offset(w * 0.24, h * 0.26), u * 0.10);
        _ridge(0.80, 0.34, 0.40);
        _dragon();
        _hills(0.94, 0.04, 0.02);
      case LightMotif.volcano:
        _volcano();
        _sea(0.80);
      case LightMotif.cave:
        _cave();
      case LightMotif.dinosaur:
        _behind(0.62);
        _disc(Offset(w * 0.30, h * 0.42), u * 0.18);
        _ridge(0.76, 0.22, 0.38);
        _dinosaur();
        _hills(0.90, 0.05, 0.02);
      case LightMotif.dunes:
        _disc(Offset(w * 0.66, h * 0.40), u * 0.18);
        _dunes(0.62, 0.48);
        _dunes(0.76, 0.24);
        _dunes(0.90, 0.04);
      case LightMotif.savanna:
        _disc(Offset(w * 0.62, h * 0.56), u * 0.25);
        _hills(0.80, 0.03, 0.26);
        _acacia(Offset(w * 0.30, h * 0.90), u * 0.60);
        _acacia(Offset(w * 0.84, h * 0.86), u * 0.30);
        _hills(0.90, 0.02, 0.02);
      case LightMotif.space:
        _space();
        _meteors();
      case LightMotif.rocket:
        _space();
        _rocket();
      case LightMotif.window:
        _window();
        _toys();
      case LightMotif.ghost:
        _window();
        _ghost();
      case LightMotif.cauldron:
        _cauldron();
      case LightMotif.lanterns:
        _lanterns();
      case LightMotif.candles:
        _candles();
      case LightMotif.blossom:
        _blossom();
      case LightMotif.hearts:
        _hearts();
      case LightMotif.confetti:
        _confetti();
      case LightMotif.stage:
        _stage();
      case LightMotif.bars:
        _bars();
      case LightMotif.screen:
        _screen();
      case LightMotif.cake:
        _cakeOnTable();
      case LightMotif.calendar:
        _calendar();
      case LightMotif.stadium:
        _stadium();
      case LightMotif.tokens:
        _tokens();
      case LightMotif.eyes:
        _eyes();
      case LightMotif.questions:
        _questions();
      case LightMotif.trafficLight:
        _trafficLight();
      case LightMotif.dancers:
        _dancers();
      case LightMotif.lens:
        _lens();
      case LightMotif.road:
        _road();
      case LightMotif.keys:
        _keys();
      case LightMotif.fireAndIce:
        _fireAndIce();
      case LightMotif.gauge:
        _gauge();
      case LightMotif.pads:
        _pads();
      case LightMotif.bulbs:
        _bulbs();
      case LightMotif.crayons:
        _crayons();
      case LightMotif.farm:
        _farm();
      case LightMotif.mixing:
        _mixing();
      case LightMotif.pillow:
        _pillow();
      case LightMotif.trophy:
        _trophy();
      case LightMotif.chest:
        _chest(open: false);
      case LightMotif.treasure:
        _chest(open: true);
      case LightMotif.monsters:
        _monsters();
    }
  }

  // Light.

  void _back() => canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(Look.night, light(1), 0.12)!,
              Color.lerp(Look.night, tint, 0.38)!,
            ],
          ).createShader(Offset.zero & size),
      );

  void _glow(Offset at, double radius, Color color,
      {double strength = 0.8, double tall = 1}) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(1, tall);
    final area = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: strength),
              color.withValues(alpha: strength * 0.42),
              color.withValues(alpha: strength * 0.1),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.35, 0.7, 1],
          ).createShader(area),
      )
      ..restore();
  }

  /// The light behind the paper: the first colour in the middle, the
  /// others around it.
  void _behind(double y) {
    _glow(Offset(w * 0.5, h * y), math.max(w, h) * 0.75, main, strength: 0.85);
    for (var i = 1; i < lights.length; i++) {
      final side = i.isEven ? 0.5 + 0.22 * i : 0.5 - 0.22 * i;
      _glow(Offset(w * side.clamp(-0.05, 1.05), h * (y - 0.12 * i)),
          math.max(w, h) * 0.5, light(i),
          strength: 0.6);
    }
    _glow(Offset(w * 0.5, h * (y + 0.06)), u * 0.5, Look.paper, strength: 0.35);
  }

  void _dot(Offset at, double radius, Color color) {
    _glow(at, radius * 5, color, strength: 0.7);
    canvas.drawCircle(
        at, radius, Paint()..color = Color.lerp(color, Colors.white, 0.7)!);
  }

  void _stars(int count) {
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(
        Offset(between(0, w), between(0, h * 0.55)),
        between(0.4, 1.3) * u / 160,
        Paint()..color = Look.paper.withValues(alpha: between(0.35, 0.95)),
      );
    }
  }

  void _fireflies(int count) {
    for (var i = 0; i < count; i++) {
      _dot(Offset(between(0.05, 0.95) * w, between(0.25, 0.9) * h),
          between(0.006, 0.014) * u, light(i + 1));
    }
  }

  void _snow(int count) {
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(
        Offset(between(0, w), between(0, h * 0.9)),
        between(0.004, 0.014) * u,
        Paint()..color = Colors.white.withValues(alpha: between(0.3, 0.85)),
      );
    }
  }

  void _disc(Offset at, double radius) {
    _glow(at, radius * 3.4, main, strength: 0.7);
    canvas.drawCircle(
      at,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(main, Colors.white, 0.78)!,
            Color.lerp(light(1), Colors.white, 0.3)!,
          ],
        ).createShader(Rect.fromCircle(center: at, radius: radius)),
    );
  }

  // Paper.

  void _cut(Path path, double far) =>
      canvas.drawPath(path, Paint()..color = paper(far));

  void _hills(double y, double rise, double far) {
    final phase = between(0, 6.28);
    final waves = between(1.1, 1.9);
    final path = Path()..moveTo(0, h);
    for (var i = 0; i <= 40; i++) {
      final x = i / 40;
      path.lineTo(
          x * w,
          h * y -
              h *
                  rise *
                  (0.5 +
                      0.35 * math.sin(phase + x * 6.28 * waves * 0.6) +
                      0.15 * math.sin(phase * 2 + x * 6.28 * waves * 1.4)));
    }
    _cut(path..lineTo(w, h), far);
  }

  void _ridge(double y, double rise, double far) {
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * (y - rise * between(0.2, 0.6)));
    var x = 0.0;
    var up = true;
    while (x < 1) {
      x += between(0.09, 0.17);
      path.lineTo(
          x * w, h * (y - rise * (up ? between(0.7, 1) : between(0.15, 0.45))));
      up = !up;
    }
    _cut(path..lineTo(w * 1.2, h), far);
  }

  void _dunes(double y, double far) {
    final peak = between(0.3, 0.7);
    _cut(
        Path()
          ..moveTo(0, h)
          ..lineTo(0, h * y)
          ..quadraticBezierTo(
              w * peak * 0.7, h * (y - 0.02), w * peak, h * (y - 0.13))
          ..quadraticBezierTo(
              w * (peak + 0.12), h * (y - 0.01), w, h * (y + 0.02))
          ..lineTo(w, h),
        far);
  }

  void _pines(double y, double tall, double far, int count) {
    final path = Path()..addRect(Rect.fromLTRB(0, h * y, w, h));
    for (var i = 0; i < count; i++) {
      final x = (i + between(0.15, 0.85)) / count * w;
      _pine(path, Offset(x, h * y), h * tall * between(0.6, 1));
    }
    _cut(path, far);
  }

  void _pine(Path path, Offset foot, double tall) {
    for (var tier = 0; tier < 3; tier++) {
      final top = foot.dy - tall + tall * 0.24 * tier;
      final low = top + tall * (0.36 + 0.08 * tier);
      final half = tall * (0.13 + 0.06 * tier);
      path
        ..moveTo(foot.dx, top)
        ..lineTo(foot.dx + half, low)
        ..lineTo(foot.dx - half, low)
        ..close();
    }
    path.addRect(Rect.fromLTRB(foot.dx - tall * 0.03, foot.dy - tall * 0.1,
        foot.dx + tall * 0.03, foot.dy + 1));
  }

  void _lit(Rect pane, [Color? color]) {
    final warm = color ?? const Color(0xFFFFD48A);
    _glow(pane.center, pane.longestSide * 2.4, warm, strength: 0.5);
    canvas.drawRRect(
        RRect.fromRectAndCorners(pane,
            topLeft: Radius.circular(pane.width / 2),
            topRight: Radius.circular(pane.width / 2)),
        Paint()..color = Color.lerp(warm, Colors.white, 0.35)!);
  }

  // A room with its lamps.

  void _wall() {
    final floor = h * 0.80;
    final count = lights.length.clamp(3, 4);
    final places = [
      for (var i = 0; i < count; i++)
        w * ((i + 0.5) / count + between(-0.06, 0.06)),
    ];
    for (final (i, x) in places.indexed) {
      _glow(Offset(x, floor), u * between(0.55, 0.75), light(i),
          strength: 0.95, tall: between(1.1, 1.6) * h / u);
    }
    canvas.drawRect(
      Rect.fromLTRB(0, floor, w, h),
      Paint()..color = paper(0.05).withValues(alpha: 0.86),
    );
    for (final (i, x) in places.indexed) {
      // On the floor, less of it.
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(0, floor, w, h));
      _glow(Offset(x, floor), u * 0.55, light(i), strength: 0.5, tall: 0.4);
      canvas.restore();
      _glow(Offset(x, floor), u * 0.16, Colors.white, strength: 0.75);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(x, floor + u * 0.012),
                width: u * 0.10,
                height: u * 0.05),
            Radius.circular(u * 0.025)),
        Paint()..color = Color.lerp(light(i), Colors.white, 0.82)!,
      );
    }
  }

  void _hearth() {
    final mouth = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.60), width: u * 0.72, height: u * 0.56);
    _glow(mouth.center, math.max(w, h) * 0.8, main, strength: 0.75);
    final bricks = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.006
      ..color = Look.night.withValues(alpha: 0.35);
    final row = u * 0.075;
    for (var y = 0; y * row < h; y++) {
      canvas.drawLine(Offset(0, y * row), Offset(w, y * row), bricks);
      for (var x = y.isEven ? 0.0 : -0.09 * u; x < w; x += u * 0.18) {
        canvas.drawLine(Offset(x, y * row), Offset(x, (y + 1) * row), bricks);
      }
    }
    _cut(
        Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromLTRB(mouth.left - u * 0.13, mouth.top - u * 0.14,
                  mouth.right + u * 0.13, mouth.top - u * 0.06),
              Radius.circular(u * 0.015)))
          ..addRect(Rect.fromLTRB(0, mouth.bottom, w, h)),
        0.05);
    canvas.drawRRect(
        RRect.fromRectAndCorners(mouth,
            topLeft: Radius.circular(u * 0.16),
            topRight: Radius.circular(u * 0.16)),
        Paint()..color = paper(0));
    _glow(mouth.bottomCenter - Offset(0, u * 0.1), u * 0.42, light(0),
        strength: 0.95);
    for (final (dx, tall) in const [
      (-0.20, 0.24), (0.21, 0.22), (-0.10, 0.36), (0.12, 0.33), (0.0, 0.42), //
    ]) {
      _flame(
          Offset(mouth.center.dx + dx * u, mouth.bottom - u * 0.05), u * tall);
    }
    final log = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = u * 0.055
      ..color = paper(0.16);
    canvas
      ..drawLine(mouth.bottomCenter + Offset(-u * 0.24, -u * 0.03),
          mouth.bottomCenter + Offset(u * 0.20, -u * 0.075), log)
      ..drawLine(mouth.bottomCenter + Offset(-u * 0.18, -u * 0.08),
          mouth.bottomCenter + Offset(u * 0.25, -u * 0.03), log);
  }

  void _readingLamp() {
    final at = Offset(w * 0.62, h * 0.36);
    _glow(at, math.max(w, h) * 0.8, main, strength: 0.6);
    canvas.drawPath(
      Path()
        ..moveTo(at.dx - u * 0.12, at.dy)
        ..lineTo(at.dx + u * 0.12, at.dy)
        ..lineTo(at.dx + u * 0.52, h)
        ..lineTo(at.dx - u * 0.52, h)
        ..close(),
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(main, Colors.white, 0.5)!.withValues(alpha: 0.85),
            main.withValues(alpha: 0.12),
          ],
        ).createShader(Rect.fromLTRB(0, at.dy, w, h)),
    );
    _cut(
        Path()
          ..addRect(Rect.fromLTRB(
              at.dx - u * 0.012, 0, at.dx + u * 0.012, at.dy - u * 0.1))
          ..moveTo(at.dx - u * 0.05, at.dy - u * 0.14)
          ..lineTo(at.dx + u * 0.05, at.dy - u * 0.14)
          ..lineTo(at.dx + u * 0.16, at.dy)
          ..lineTo(at.dx - u * 0.16, at.dy)
          ..close(),
        0.03);
    _glow(at, u * 0.2, Colors.white, strength: 0.8);
    // An open book in its light.
    final book = Offset(at.dx, h * 0.86);
    canvas.drawPath(
      Path()
        ..moveTo(book.dx, book.dy)
        ..quadraticBezierTo(book.dx - u * 0.14, book.dy - u * 0.08,
            book.dx - u * 0.26, book.dy - u * 0.02)
        ..lineTo(book.dx - u * 0.26, book.dy + u * 0.04)
        ..quadraticBezierTo(
            book.dx - u * 0.14, book.dy - u * 0.02, book.dx, book.dy + u * 0.06)
        ..quadraticBezierTo(book.dx + u * 0.14, book.dy - u * 0.02,
            book.dx + u * 0.26, book.dy + u * 0.04)
        ..lineTo(book.dx + u * 0.26, book.dy - u * 0.02)
        ..quadraticBezierTo(
            book.dx + u * 0.14, book.dy - u * 0.08, book.dx, book.dy),
      Paint()..color = Look.paper,
    );
  }

  void _aurora() {
    for (var i = 0; i < math.max(3, lights.length); i++) {
      final color = light(i);
      final base = h * between(0.50, 0.70);
      final phase = between(0, 6.28);
      final curl = between(0.03, 0.07);
      final start = -0.1 + i * 0.26;
      for (var k = 0; k < 26; k++) {
        final t = k / 26;
        final x = (start + t * 0.62) * w;
        final foot = base + h * curl * math.sin(phase + t * 7);
        final tall = h * (0.34 + 0.16 * math.sin(phase * 2 + t * 5));
        final ray = Rect.fromLTRB(x, foot - tall, x + w * 0.034, foot);
        canvas.drawRect(
          ray,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                color.withValues(alpha: 0),
                color.withValues(alpha: 0.62 * math.sin(math.pi * t)),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 0.22, 1],
            ).createShader(ray),
        );
      }
    }
  }

  void _storm() {
    _glow(Offset(w * 0.6, h * 0.2), math.max(w, h) * 0.7, light(0),
        strength: 0.7);
    for (var i = 0; i < 9; i++) {
      canvas.drawCircle(
        Offset(w * (i / 8), h * between(0.02, 0.16)),
        u * between(0.16, 0.26),
        Paint()..color = paper(0.32),
      );
    }
    final bolt = Path()..moveTo(w * 0.60, h * 0.22);
    for (final (x, y) in const [
      (0.52, 0.47), (0.585, 0.47), (0.50, 0.80), //
      (0.68, 0.40), (0.605, 0.40), (0.67, 0.22),
    ]) {
      bolt.lineTo(w * 0.6 + (x - 0.6) * u * 1.5, h * y);
    }
    _glow(Offset(w * 0.58, h * 0.45), u * 0.7, const Color(0xFFDCE6FF),
        strength: 0.75);
    canvas.drawPath(bolt..close(), Paint()..color = const Color(0xFFF6F9FF));
    for (var i = 0; i < 46; i++) {
      final from = Offset(between(0, w), between(0.25, 0.95) * h);
      canvas.drawLine(
        from,
        from + Offset(-u * 0.02, u * 0.075),
        Paint()
          ..strokeWidth = u * 0.006
          ..color = Colors.white.withValues(alpha: 0.28),
      );
    }
    _hills(0.92, 0.08, 0.03);
  }

  // The sea and what is on it.

  void _sea(double y) {
    final water = Rect.fromLTRB(0, h * y, w, h);
    canvas.drawRect(
      water,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(paper(0.4), light(1), 0.4)!,
            paper(0.05),
          ],
        ).createShader(water),
    );
    // The light on the water, broken by the waves.
    for (var i = 0; i < 26; i++) {
      final down = (i + random.nextDouble()) / 26;
      final wide = u * (0.09 + 0.24 * down) * between(0.4, 1);
      final at = Offset(w * 0.5 + between(-1, 1) * u * (0.10 + 0.42 * down),
          h * (y + (1 - y) * down));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: wide, height: u * 0.011),
            Radius.circular(u * 0.006)),
        Paint()
          ..color = Color.lerp(light(i), Colors.white, 0.4)!
              .withValues(alpha: 0.75 * (1 - down * 0.75)),
      );
    }
  }

  void _ship() {
    final at = Offset(w * 0.42, h * 0.69);
    final s = u * 0.5;
    Offset p(double x, double y) => at + Offset(x * s, y * s);
    Path shape(List<(double, double)> points) =>
        Path()..addPolygon([for (final (x, y) in points) p(x, y)], true);
    _cut(
        shape(const [
          (-0.42, -0.16), (0.46, -0.20), (0.30, 0.06), (-0.30, 0.06), //
        ]),
        0.02);
    for (final (x, tall, wide) in const [
      (-0.20, 0.62, 0.17), (0.05, 0.78, 0.21), (0.27, 0.56, 0.14), //
    ]) {
      _cut(
          Path()
            ..addRect(
                Rect.fromPoints(p(x - 0.008, -tall - 0.06), p(x + 0.008, 0))),
          0.02);
      _cut(
          Path()
            ..moveTo(p(x, -tall).dx, p(x, -tall).dy)
            ..quadraticBezierTo(p(x + wide * 1.5, -tall * 0.6).dx,
                p(0, -tall * 0.6).dy, p(x + wide, -0.24).dx, p(0, -0.24).dy)
            ..lineTo(p(x - wide * 0.7, -0.24).dx, p(0, -0.24).dy)
            ..quadraticBezierTo(p(x + wide * 0.1, 0).dx, p(0, -tall * 0.55).dy,
                p(x, -tall).dx, p(x, -tall).dy),
          0.12);
    }
    _lit(Rect.fromCenter(
        center: p(-0.30, -0.10), width: s * 0.05, height: s * 0.05));
    _lit(Rect.fromCenter(
        center: p(-0.18, -0.10), width: s * 0.05, height: s * 0.05));
  }

  void _tentacles() {
    for (final (x, tall, lean) in const [
      (0.80, 0.36, -0.10), (0.90, 0.24, -0.08), (0.12, 0.26, 0.09), //
    ]) {
      final foot = Offset(w * x, h * 0.92);
      canvas.drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..cubicTo(
              foot.dx - lean * u,
              foot.dy - tall * u * 0.5,
              foot.dx + lean * u * 1.4,
              foot.dy - tall * u,
              foot.dx + lean * u * 2.2,
              foot.dy - tall * u * 0.72),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = u * 0.05
          ..color = paper(0.02),
      );
    }
  }

  void _lighthouse() {
    _stars(26);
    _behind(0.72);
    final lamp = Offset(w * 0.32, h * 0.30);
    for (final (turn, long) in const [(0.10, 1.6), (math.pi - 0.16, 0.9)]) {
      canvas
        ..save()
        ..translate(lamp.dx, lamp.dy)
        ..rotate(turn);
      final beam = Rect.fromLTRB(0, -u, w * long, u);
      canvas
        ..drawPath(
          Path()
            ..moveTo(0, -u * 0.015)
            ..lineTo(w * long, -u * 0.20)
            ..lineTo(w * long, u * 0.20)
            ..lineTo(0, u * 0.015),
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = LinearGradient(colors: [
              const Color(0xFFFFF3D0).withValues(alpha: 0.9),
              const Color(0xFFFFE2A0).withValues(alpha: 0),
            ]).createShader(beam),
        )
        ..restore();
    }
    _sea(0.74);
    final s = u * 0.5;
    _cut(
        Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.80)
          ..quadraticBezierTo(lamp.dx, h * 0.68, lamp.dx + u * 0.34, h * 0.88)
          ..lineTo(lamp.dx + u * 0.5, h),
        0.02);
    _cut(
        Path()
          ..moveTo(lamp.dx - s * 0.09, lamp.dy + s * 0.08)
          ..lineTo(lamp.dx + s * 0.09, lamp.dy + s * 0.08)
          ..lineTo(lamp.dx + s * 0.15, h * 0.80)
          ..lineTo(lamp.dx - s * 0.15, h * 0.80)
          ..close()
          ..addRect(Rect.fromCenter(
              center: lamp + Offset(0, s * 0.09),
              width: s * 0.27,
              height: s * 0.035))
          ..moveTo(lamp.dx - s * 0.11, lamp.dy - s * 0.07)
          ..lineTo(lamp.dx, lamp.dy - s * 0.18)
          ..lineTo(lamp.dx + s * 0.11, lamp.dy - s * 0.07)
          ..close(),
        0.10);
    _glow(lamp, u * 0.34, const Color(0xFFFFE2A0), strength: 0.9);
    canvas.drawRect(
        Rect.fromCenter(center: lamp, width: s * 0.14, height: s * 0.14),
        Paint()..color = const Color(0xFFFFF7E0));
  }

  void _island() {
    final foot = Offset(w * 0.64, h * 0.80);
    _cut(
        Path()
          ..addOval(Rect.fromCenter(
              center: foot + Offset(0, u * 0.07),
              width: u * 0.86,
              height: u * 0.22)),
        0.03);
    final top = foot + Offset(-u * 0.10, -u * 0.46);
    final trunk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = u * 0.032
      ..color = paper(0.03);
    canvas.drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..quadraticBezierTo(
              foot.dx + u * 0.03, foot.dy - u * 0.26, top.dx, top.dy),
        trunk);
    for (final (dx, dy) in const [
      (-0.24, 0.04), (-0.18, -0.10), (-0.02, -0.16), //
      (0.16, -0.12), (0.24, 0.02), (0.14, 0.13),
    ]) {
      final tip = top + Offset(dx * u, dy * u);
      final mid = Offset.lerp(top, tip, 0.5)! + Offset(0, -u * 0.07);
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(
              mid.dx, mid.dy + u * 0.055, top.dx, top.dy + u * 0.01),
        Paint()..color = paper(0.03),
      );
    }
    // The chest, ajar.
    final chest = Rect.fromCenter(
        center: foot + Offset(u * 0.20, -u * 0.04),
        width: u * 0.16,
        height: u * 0.09);
    _glow(chest.topCenter, u * 0.2, const Color(0xFFFFD36A), strength: 0.9);
    canvas.drawRRect(RRect.fromRectAndRadius(chest, Radius.circular(u * 0.012)),
        Paint()..color = paper(0.03));
  }

  void _underwater() {
    for (var i = 0; i < 6; i++) {
      final x = w * between(-0.05, 1.05);
      final beam = Rect.fromLTRB(0, 0, w, h * 0.95);
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + u * 0.10, 0)
          ..lineTo(x + u * between(0.0, 0.5), h)
          ..lineTo(x - u * 0.24, h)
          ..close(),
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              light(i).withValues(alpha: 0.55),
              light(i).withValues(alpha: 0),
            ],
          ).createShader(beam),
      );
    }
    _glow(Offset(w * 0.5, h * 0.7), u * 0.8, light(2), strength: 0.4);
    for (final (x, y, s) in const [
      (0.34, 0.42, 0.13), (0.68, 0.30, 0.09), (0.58, 0.62, 0.07), //
    ]) {
      _jellyfish(Offset(w * x, h * y), u * s, light((x * 10).round()));
    }
    for (var i = 0; i < 15; i++) {
      final foot = Offset(w * (i + between(0, 1)) / 15, h);
      final tall = u * between(0.12, 0.34);
      final sway = u * between(-0.07, 0.07);
      canvas.drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..cubicTo(foot.dx + sway, foot.dy - tall * 0.4, foot.dx - sway,
              foot.dy - tall * 0.7, foot.dx + sway, foot.dy - tall),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = u * 0.024
          ..color = paper(0.04),
      );
    }
    for (var i = 0; i < 16; i++) {
      canvas.drawCircle(
          Offset(between(0, w), between(0.1, 0.9) * h),
          between(0.005, 0.016) * u,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.004
            ..color = Colors.white.withValues(alpha: 0.6));
    }
  }

  void _jellyfish(Offset at, double r, Color color) {
    _glow(at, r * 3, color, strength: 0.8);
    final skin = Paint()..color = Color.lerp(color, Colors.white, 0.55)!;
    canvas.drawPath(
        Path()
          ..moveTo(at.dx - r, at.dy)
          ..arcToPoint(Offset(at.dx + r, at.dy), radius: Radius.circular(r))
          ..quadraticBezierTo(at.dx, at.dy + r * 0.3, at.dx - r, at.dy),
        skin);
    for (var i = -2; i <= 2; i++) {
      final x = at.dx + i * r * 0.34;
      canvas.drawPath(
        Path()
          ..moveTo(x, at.dy)
          ..quadraticBezierTo(
              x + r * 0.3, at.dy + r * 0.7, x - r * 0.1, at.dy + r * 1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.07
          ..color = skin.color.withValues(alpha: 0.7),
      );
    }
  }

  // Houses.

  void _city(double y, double tall, double far, {bool lit = false}) {
    var x = -0.02 * w;
    while (x < w) {
      final wide = u * between(0.10, 0.19);
      final top = h * (y - tall * between(0.35, 1));
      final block = Rect.fromLTRB(x, top, x + wide, h);
      _cut(Path()..addRect(block), far);
      if (lit) {
        final step = u * 0.042;
        for (var r = top + step; r < h - step; r += step) {
          for (var c = x + step * 0.7; c < x + wide - step * 0.6; c += step) {
            if (random.nextDouble() < 0.38) {
              canvas.drawRect(
                  Rect.fromCenter(
                      center: Offset(c, r),
                      width: step * 0.38,
                      height: step * 0.5),
                  Paint()
                    ..color = Color.lerp(light(random.nextInt(9)),
                            const Color(0xFFFFE3B0), 0.7)!
                        .withValues(alpha: between(0.5, 1)));
            }
          }
        }
      }
      x += wide + u * between(0, 0.02);
    }
  }

  void _castle() {
    final foot = Offset(w * 0.46, h * 0.90);
    final s = u * 0.72;
    final path = Path();
    void tower(double x, double wide, double tall, {double roof = 0.16}) {
      final left = foot.dx + (x - wide / 2) * s;
      final top = foot.dy - tall * s;
      path
        ..addRect(Rect.fromLTRB(left, top, left + wide * s, foot.dy))
        ..moveTo(left - 0.02 * s, top)
        ..lineTo(left + wide * s / 2, top - roof * s)
        ..lineTo(left + (wide + 0.02) * s, top)
        ..close();
    }

    path.addRect(Rect.fromLTRB(
        foot.dx - 0.34 * s, foot.dy - 0.30 * s, foot.dx + 0.34 * s, foot.dy));
    for (var i = 0; i < 9; i++) {
      final x = foot.dx + (-0.34 + i * 0.08) * s;
      path.addRect(Rect.fromLTWH(x, foot.dy - 0.335 * s, 0.042 * s, 0.05 * s));
    }
    tower(-0.36, 0.12, 0.46);
    tower(0.36, 0.12, 0.42);
    tower(-0.13, 0.13, 0.58, roof: 0.20);
    tower(0.10, 0.16, 0.76, roof: 0.24);
    _cut(path, 0.06);
    for (final (x, y) in const [
      (0.10, 0.66), (0.10, 0.48), (-0.13, 0.48), //
      (-0.36, 0.37), (0.36, 0.33), (-0.02, 0.36),
    ]) {
      _lit(Rect.fromCenter(
          center: foot + Offset(x * s, -y * s),
          width: s * 0.034,
          height: s * 0.062));
    }
    _lit(Rect.fromLTRB(
        foot.dx - 0.05 * s, foot.dy - 0.17 * s, foot.dx + 0.05 * s, foot.dy));
  }

  void _manor() {
    final foot = Offset(w * 0.60, h * 0.90);
    final s = u * 0.74;
    Offset p(double x, double y) => foot + Offset(x * s, -y * s);
    final path = Path();
    void part(double x, double wide, double tall, double roof, double lean) =>
        path.addPolygon([
          p(x, 0),
          p(x, tall),
          p(x - 0.03, tall),
          p(x + wide * 0.5 + lean, tall + roof),
          p(x + wide + 0.03, tall),
          p(x + wide, tall),
          p(x + wide, 0),
        ], true);
    part(-0.40, 0.30, 0.30, 0.18, 0.02);
    part(-0.12, 0.26, 0.42, 0.24, -0.02);
    part(0.12, 0.30, 0.28, 0.16, 0.01);
    part(0.20, 0.12, 0.56, 0.22, 0.02);
    path.addRect(Rect.fromPoints(p(-0.34, 0.54), p(-0.30, 0.36)));
    _cut(path, 0.05);
    for (final (x, y) in const [
      (-0.31, 0.19), (-0.19, 0.19), (-0.03, 0.30), (0.05, 0.30), //
      (0.26, 0.45), (0.01, 0.50), (0.35, 0.17),
    ]) {
      _lit(
          Rect.fromCenter(center: p(x, y), width: s * 0.042, height: s * 0.078),
          light(1));
    }
  }

  void _village() {
    var x = w * 0.5 - u * 0.62;
    for (var i = 0; i < 5; i++) {
      final wide = u * between(0.19, 0.25);
      final tall = u * between(0.14, 0.24);
      final foot = h * (0.92 - 0.02 * (i % 2));
      final top = foot - tall;
      final path = Path()
        ..addRect(Rect.fromLTRB(x, top, x + wide, h))
        ..moveTo(x - u * 0.02, top)
        ..lineTo(x + wide / 2, top - wide * 0.62)
        ..lineTo(x + wide + u * 0.02, top)
        ..close()
        ..addRect(Rect.fromLTWH(
            x + wide * 0.70, top - wide * 0.52, u * 0.03, wide * 0.42));
      _cut(path, i.isEven ? 0.05 : 0.14);
      for (final part in const [0.3, 0.7]) {
        _lit(Rect.fromCenter(
            center: Offset(x + wide * part, top + tall * 0.42),
            width: u * 0.034,
            height: u * 0.052));
      }
      x += wide + u * between(0.0, 0.05);
    }
  }

  void _window() {
    final pane = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.44), width: u * 0.62, height: u * 0.66);
    _glow(pane.center, u * 0.95, main, strength: 0.7);
    final arch = RRect.fromRectAndCorners(pane,
        topLeft: Radius.circular(u * 0.31),
        topRight: Radius.circular(u * 0.31));
    canvas
      ..save()
      ..clipRRect(arch)
      ..drawRect(
          pane,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(light(1), Look.night, 0.45)!,
                Color.lerp(main, Colors.white, 0.25)!,
              ],
            ).createShader(pane));
    canvas.drawCircle(pane.center + Offset(u * 0.13, -u * 0.13), u * 0.075,
        Paint()..color = Look.paper);
    canvas.restore();
    final bar = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.026
      ..color = paper(0.03);
    canvas
      ..drawRRect(arch, bar)
      ..drawLine(pane.topCenter, pane.bottomCenter, bar)
      ..drawLine(pane.centerLeft, pane.centerRight, bar);
    // Its light on the floor.
    canvas.drawPath(
      Path()
        ..moveTo(pane.left, h * 0.84)
        ..lineTo(pane.right, h * 0.84)
        ..lineTo(pane.right + u * 0.18, h)
        ..lineTo(pane.left - u * 0.18, h),
      Paint()
        ..blendMode = BlendMode.screen
        ..color = main.withValues(alpha: 0.3),
    );
  }

  void _toys() {
    final floor = h * 0.93;
    final toy = Paint()..color = paper(0.02);
    canvas
      ..drawCircle(
          Offset(w * 0.5 - u * 0.26, floor - u * 0.075), u * 0.075, toy)
      ..drawCircle(Offset(w * 0.5 - u * 0.26, floor - u * 0.18), u * 0.055, toy)
      ..drawCircle(
          Offset(w * 0.5 - u * 0.305, floor - u * 0.23), u * 0.022, toy)
      ..drawCircle(
          Offset(w * 0.5 - u * 0.215, floor - u * 0.23), u * 0.022, toy)
      ..drawRect(
          Rect.fromLTWH(
              w * 0.5 + u * 0.12, floor - u * 0.11, u * 0.11, u * 0.11),
          toy)
      ..drawRect(
          Rect.fromLTWH(
              w * 0.5 + u * 0.24, floor - u * 0.11, u * 0.11, u * 0.11),
          toy)
      ..drawRect(
          Rect.fromLTWH(
              w * 0.5 + u * 0.18, floor - u * 0.22, u * 0.11, u * 0.11),
          toy)
      ..drawRect(Rect.fromLTRB(0, floor, w, h), toy);
  }

  void _ghost() {
    _cut(Path()..addRect(Rect.fromLTRB(0, h * 0.93, w, h)), 0.02);
    final at = Offset(w * 0.5 - u * 0.12, h * 0.60);
    final r = u * 0.15;
    _glow(at, r * 3, light(1), strength: 0.7);
    final sheet = Path()
      ..moveTo(at.dx - r, at.dy + r * 1.5)
      ..lineTo(at.dx - r, at.dy)
      ..arcToPoint(Offset(at.dx + r, at.dy), radius: Radius.circular(r))
      ..lineTo(at.dx + r, at.dy + r * 1.5);
    for (var i = 0; i < 4; i++) {
      final right = at.dx + r - i * r / 2;
      sheet.quadraticBezierTo(right - r / 4, at.dy + r * (i.isEven ? 1.1 : 1.9),
          right - r / 2, at.dy + r * 1.5);
    }
    canvas.drawPath(sheet..close(), Paint()..color = Look.paper);
    final dark = Paint()..color = Look.night;
    canvas
      ..drawOval(
          Rect.fromCenter(
              center: at + Offset(-r * 0.32, -r * 0.05),
              width: r * 0.24,
              height: r * 0.36),
          dark)
      ..drawOval(
          Rect.fromCenter(
              center: at + Offset(r * 0.32, -r * 0.05),
              width: r * 0.24,
              height: r * 0.36),
          dark)
      ..drawOval(
          Rect.fromCenter(
              center: at + Offset(0, r * 0.48),
              width: r * 0.34,
              height: r * 0.40),
          dark);
  }

  // Woods, fields and animals.

  void _jungle() {
    void leaf(Offset foot, double long, double turn, double far) {
      canvas
        ..save()
        ..translate(foot.dx, foot.dy)
        ..rotate(turn);
      _cut(
          Path()
            ..quadraticBezierTo(-long * 0.30, -long * 0.45, 0, -long)
            ..quadraticBezierTo(long * 0.30, -long * 0.45, 0, 0),
          far);
      canvas
        ..drawLine(
            Offset.zero,
            Offset(0, -long * 0.92),
            Paint()
              ..strokeWidth = long * 0.018
              ..color = paper(far + 0.16))
        ..restore();
    }

    for (final (layer, far) in const [0.24, 0.05].indexed) {
      final count = layer == 0 ? 11 : 9;
      for (var i = 0; i < count; i++) {
        final x = (i + between(0, 1)) / count;
        leaf(
            Offset(w * x, h * 1.04),
            u * between(0.34, 0.62) * (1 - 0.2 * layer),
            between(-0.7, 0.7),
            far);
      }
    }
    // From above too: one looks out of the thick of it.
    for (var i = 0; i < 7; i++) {
      final left = i.isEven;
      leaf(
          Offset(left ? -u * 0.04 : w + u * 0.04, h * between(0, 0.30)),
          u * between(0.30, 0.48),
          left ? between(1.5, 2.3) : -between(1.5, 2.3),
          0.05);
    }
  }

  void _dragon() {
    final at = Offset(w * 0.54, h * 0.92);
    final s = u * 0.74;
    Offset p(double x, double y) => at + Offset(x * s, -y * s);
    final skin = Paint()..color = paper(0.04);
    // The back, a hill with a crest; the tail comes round in front.
    final back = Path()..moveTo(p(-0.36, 0).dx, p(0, 0).dy);
    const steps = 9;
    Offset along(double t) => p(-0.36 + 0.86 * t,
        0.42 * math.pow(math.sin(math.pi * t), 0.7).toDouble());
    for (var i = 1; i <= steps; i++) {
      final from = along((i - 1) / steps);
      final to = along(i / steps);
      final out = Offset(-(to - from).dy, (to - from).dx);
      final tip = Offset.lerp(from, to, 0.5)! - out / out.distance * s * 0.085;
      back
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(to.dx, to.dy);
    }
    canvas
      ..drawPath(back..close(), skin)
      ..drawPath(
          Path()
            ..moveTo(p(0.44, 0.05).dx, p(0, 0.05).dy)
            ..quadraticBezierTo(
                p(0.72, 0).dx, p(0, 0.02).dy, p(0.68, 0).dx, p(0, 0.24).dy)
            ..lineTo(p(0.76, 0).dx, p(0, 0.20).dy)
            ..lineTo(p(0.69, 0).dx, p(0, 0.33).dy)
            ..lineTo(p(0.60, 0).dx, p(0, 0.22).dy)
            ..lineTo(p(0.66, 0).dx, p(0, 0.24).dy)
            ..quadraticBezierTo(
                p(0.66, 0).dx, p(0, 0.10).dy, p(0.40, 0).dx, p(0, 0.14).dy),
          skin)
      // The head on the ground, horns back, eye closed.
      ..drawPath(
          Path()
            ..moveTo(p(-0.22, 0).dx, p(0, 0).dy)
            ..lineTo(p(-0.24, 0).dx, p(0, 0.26).dy)
            ..lineTo(p(-0.16, 0).dx, p(0, 0.36).dy)
            ..lineTo(p(-0.31, 0).dx, p(0, 0.25).dy)
            ..quadraticBezierTo(
                p(-0.46, 0).dx, p(0, 0.24).dy, p(-0.60, 0).dx, p(0, 0.12).dy)
            ..quadraticBezierTo(
                p(-0.68, 0).dx, p(0, 0.10).dy, p(-0.67, 0).dx, p(0, 0.03).dy)
            ..lineTo(p(-0.62, 0).dx, p(0, 0).dy)
            ..close(),
          skin)
      ..drawPath(
          Path()
            ..moveTo(p(-0.42, 0).dx, p(0, 0.15).dy)
            ..quadraticBezierTo(
                p(-0.38, 0).dx, p(0, 0.11).dy, p(-0.33, 0).dx, p(0, 0.15).dy),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = s * 0.014
            ..color = const Color(0xFFFFD48A));
    _glow(p(-0.68, 0.10), s * 0.24, const Color(0xFFFF9A3C), strength: 0.7);
    for (final (x, y, r) in const [
      (-0.72, 0.18, 0.030), (-0.70, 0.30, 0.045), (-0.76, 0.44, 0.060), //
    ]) {
      canvas.drawCircle(
          p(x, y), r * s, Paint()..color = Look.paper.withValues(alpha: 0.35));
    }
  }

  void _litTree() {
    final foot = Offset(w * 0.5, h * 0.92);
    final tall = h * 0.74;
    final path = Path();
    _pine(path, foot, tall);
    _cut(path, 0.05);
    for (var i = 0; i < 20; i++) {
      final down = between(0.16, 0.84);
      _dot(
          Offset(
              foot.dx +
                  (i.isEven ? 1 : -1) * between(0.15, 1) * tall * 0.20 * down,
              foot.dy - tall * (1 - down)),
          u * 0.011,
          light(i));
    }
    _dot(foot - Offset(0, tall), u * 0.022, const Color(0xFFFFDD8A));
  }

  void _sheep() {
    for (final (x, y, s) in const [
      (0.24, 0.80, 0.15), (0.52, 0.72, 0.12), (0.76, 0.82, 0.17), //
    ]) {
      final at = Offset(w * x, h * y);
      final r = u * s * 0.32;
      final leg = Paint()..color = paper(0.02);
      for (final dx in const [-0.9, -0.4, 0.4, 0.9]) {
        canvas.drawRect(
            Rect.fromLTWH(at.dx + dx * r, at.dy, r * 0.22, r * 1.7), leg);
      }
      final wool = Paint()..color = Color.lerp(main, Colors.white, 0.75)!;
      for (final (dx, dy) in const [
        (-1.0, 0.0), (-0.5, -0.6), (0.2, -0.7), (0.9, -0.3), //
        (0.8, 0.4), (0.0, 0.3), (-0.6, 0.4),
      ]) {
        canvas.drawCircle(at + Offset(dx * r, dy * r), r * 0.72, wool);
      }
      canvas.drawOval(
          Rect.fromCenter(
              center: at + Offset(r * 1.7, -r * 0.4),
              width: r * 1.1,
              height: r * 0.8),
          leg);
    }
  }

  void _pumpkins() {
    for (final (x, y, s) in const [
      (0.26, 0.88, 0.30), (0.76, 0.90, 0.24), (0.53, 0.82, 0.17), //
    ]) {
      final at = Offset(w * x, h * y);
      final r = u * s * 0.5;
      _glow(at, r * 2.2, const Color(0xFFFF8A1F), strength: 0.7);
      for (final (dx, shade) in const [
        (-0.55, 0.25), (0.55, 0.25), (-0.28, 0.12), (0.28, 0.12), (0.0, 0.0), //
      ]) {
        canvas.drawOval(
            Rect.fromCenter(
                center: at + Offset(dx * r, 0),
                width: r * 1.0,
                height: r * 1.45),
            Paint()
              ..color = Color.lerp(
                  const Color(0xFFE8681A), Look.night, 0.25 + shade)!);
      }
      canvas.drawRect(
          Rect.fromCenter(
              center: at - Offset(0, r * 0.82),
              width: r * 0.16,
              height: r * 0.34),
          Paint()..color = paper(0.05));
      final glow = Paint()..color = const Color(0xFFFFE08A);
      for (final side in const [-1, 1]) {
        canvas.drawPath(
            Path()
              ..moveTo(at.dx + side * r * 0.52, at.dy - r * 0.05)
              ..lineTo(at.dx + side * r * 0.16, at.dy - r * 0.05)
              ..lineTo(at.dx + side * r * 0.38, at.dy - r * 0.34)
              ..close(),
            glow);
      }
      canvas.drawPath(
          Path()
            ..moveTo(at.dx - r * 0.58, at.dy + r * 0.16)
            ..quadraticBezierTo(
                at.dx, at.dy + r * 0.40, at.dx + r * 0.58, at.dy + r * 0.16)
            ..quadraticBezierTo(
                at.dx, at.dy + r * 0.92, at.dx - r * 0.58, at.dy + r * 0.16),
          glow);
    }
  }

  void _eggs() {
    for (final (i, (x, y, s)) in const [
      (0.18, 0.86, 0.17), (0.40, 0.90, 0.21), //
      (0.62, 0.84, 0.15), (0.82, 0.90, 0.20),
    ].indexed) {
      final egg = Rect.fromCenter(
          center: Offset(w * x, h * y), width: u * s * 0.78, height: u * s);
      final color = Color.lerp(light(i), Colors.white, 0.25)!;
      _glow(egg.center, u * s * 1.3, color, strength: 0.5);
      canvas
        ..save()
        ..clipPath(Path()..addOval(egg))
        ..drawRect(egg, Paint()..color = color);
      for (final band in const [0.30, 0.62]) {
        canvas.drawRect(
            Rect.fromLTWH(egg.left, egg.top + egg.height * band, egg.width,
                egg.height * 0.12),
            Paint()..color = Color.lerp(light(i + 1), Colors.white, 0.6)!);
      }
      canvas.restore();
    }
  }

  void _train() {
    final rail = h * 0.90;
    _cut(Path()..addRect(Rect.fromLTRB(0, rail, w, h)), 0.02);
    final s = u * 0.30;
    final front = w * 0.5 + u * 0.44;
    final dark = Paint()..color = paper(0.04);
    for (var i = 0; i < 4; i++) {
      final right = front - i * s * 1.12;
      final car =
          Rect.fromLTRB(right - s, rail - s * 0.62, right, rail - s * 0.1);
      canvas.drawRRect(
          RRect.fromRectAndRadius(car, Radius.circular(s * 0.1)), dark);
      if (i == 0) {
        canvas
          ..drawRect(
              Rect.fromLTWH(car.left, car.top - s * 0.26, s * 0.42, s * 0.3),
              dark)
          ..drawRect(
              Rect.fromLTWH(
                  car.right - s * 0.3, car.top - s * 0.24, s * 0.14, s * 0.26),
              dark);
        _glow(
            Offset(car.right, car.center.dy), s * 1.6, const Color(0xFFFFE7B0),
            strength: 0.9);
        for (final (dx, dy, r) in const [
          (0.0, 0.45, 0.13), (-0.24, 0.66, 0.18), (-0.60, 0.84, 0.23), //
        ]) {
          canvas.drawCircle(
              Offset(car.right - s * 0.23 + dx * s, car.top - dy * s),
              r * s,
              Paint()..color = Look.paper.withValues(alpha: 0.5));
        }
      } else {
        for (final part in const [0.22, 0.5, 0.78]) {
          _lit(Rect.fromCenter(
              center: Offset(car.left + s * part, car.top + s * 0.2),
              width: s * 0.17,
              height: s * 0.2));
        }
      }
      for (final part in const [0.24, 0.76]) {
        canvas.drawCircle(
            Offset(car.left + s * part, rail - s * 0.08), s * 0.11, dark);
      }
    }
  }

  void _beanstalk() {
    final x = w * 0.5;
    for (var i = 0; i < 12; i++) {
      canvas.drawCircle(
          Offset(w * i / 11, h * between(0.02, 0.10)),
          u * between(0.10, 0.18),
          Paint()
            ..color = Color.lerp(light(1), Colors.white, 0.6)!
                .withValues(alpha: 0.55));
    }
    final stem = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = paper(0.05);
    for (final turn in const [0.0, math.pi]) {
      final path = Path()..moveTo(x + math.sin(turn) * u * 0.05, h);
      for (var i = 1; i <= 40; i++) {
        final up = i / 40;
        path.lineTo(x + math.sin(turn + up * 11) * u * 0.055, h * (1 - up));
      }
      canvas.drawPath(path, stem..strokeWidth = u * 0.036);
    }
    for (var i = 0; i < 9; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final at = Offset(x + side * u * 0.04, h * (0.86 - i * 0.085));
      final tip = at + Offset(side * u * between(0.16, 0.26), -u * 0.07);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(
              at.dx + side * u * 0.06, at.dy - u * 0.13, tip.dx, tip.dy)
          ..quadraticBezierTo(
              at.dx + side * u * 0.13, at.dy + u * 0.03, at.dx, at.dy),
        Paint()..color = paper(0.05),
      );
    }
    _fireflies(8);
  }

  void _volcano() {
    _stars(24);
    final top = Offset(w * 0.5, h * 0.36);
    _glow(top, math.max(w, h) * 0.7, main, strength: 0.95);
    _glow(top - Offset(0, u * 0.12), u * 0.42, const Color(0xFFFFD08A),
        strength: 0.8);
    for (var i = 0; i < 26; i++) {
      final angle = -math.pi / 2 + between(-0.8, 0.8);
      final far = u * between(0.06, 0.36);
      _dot(top + Offset(math.cos(angle) * far, math.sin(angle) * far),
          u * between(0.004, 0.011), light(i));
    }
    _cut(
        Path()
          ..moveTo(w * 0.5 - u * 0.95, h)
          ..quadraticBezierTo(
              w * 0.5 - u * 0.26, h * 0.70, top.dx - u * 0.10, top.dy)
          ..lineTo(top.dx + u * 0.10, top.dy)
          ..quadraticBezierTo(
              w * 0.5 + u * 0.26, h * 0.70, w * 0.5 + u * 0.95, h),
        0.08);
    for (final (dx, long) in const [(-0.03, 0.36), (0.04, 0.24)]) {
      canvas.drawPath(
        Path()
          ..moveTo(top.dx + dx * u, top.dy)
          ..cubicTo(
              top.dx + dx * u * 2,
              top.dy + u * long * 0.4,
              top.dx - dx * u,
              top.dy + u * long * 0.7,
              top.dx + dx * u * 3.4,
              top.dy + u * long),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = u * 0.02
          ..color = const Color(0xFFFF9A3C),
      );
    }
  }

  void _cave() {
    _behind(0.66);
    final edge = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final hole = Path()..moveTo(w * 0.08, h);
    for (var i = 0; i <= 14; i++) {
      final angle = math.pi - i / 14 * math.pi;
      final rough = between(0.86, 1.08);
      hole.lineTo(w * 0.5 + math.cos(angle) * w * 0.42 * rough,
          h * 0.86 - math.sin(angle) * h * 0.72 * rough);
    }
    hole.lineTo(w * 0.92, h);
    canvas.drawPath(edge..addPath(hole..close(), Offset.zero),
        Paint()..color = paper(0.02));
    for (var i = 0; i < 9; i++) {
      final foot = Offset(w * (0.12 + 0.095 * i), h * between(0.88, 0.98));
      final tall = u * between(0.10, 0.24);
      final color = light(i);
      _glow(foot - Offset(0, tall * 0.4), tall * 1.3, color, strength: 0.7);
      canvas.drawPath(
        Path()
          ..moveTo(foot.dx - tall * 0.22, foot.dy)
          ..lineTo(foot.dx - tall * 0.12, foot.dy - tall * 0.7)
          ..lineTo(foot.dx + tall * 0.05, foot.dy - tall)
          ..lineTo(foot.dx + tall * 0.20, foot.dy - tall * 0.6)
          ..lineTo(foot.dx + tall * 0.24, foot.dy)
          ..close(),
        Paint()..color = Color.lerp(color, Colors.white, 0.35)!,
      );
    }
  }

  void _dinosaur() {
    final at = Offset(w * 0.60, h * 0.74);
    final s = u * 0.50;
    final skin = Paint()..color = paper(0.05);
    final thick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = skin.color;
    canvas
      ..drawOval(
          Rect.fromCenter(center: at, width: s * 0.70, height: s * 0.38), skin)
      ..drawPath(
          Path()
            ..moveTo(at.dx - s * 0.22, at.dy - s * 0.04)
            ..cubicTo(at.dx - s * 0.46, at.dy - s * 0.20, at.dx - s * 0.34,
                at.dy - s * 0.62, at.dx - s * 0.46, at.dy - s * 0.74),
          thick..strokeWidth = s * 0.13)
      ..drawOval(
          Rect.fromCenter(
              center: at + Offset(-s * 0.52, -s * 0.76),
              width: s * 0.24,
              height: s * 0.13),
          skin)
      ..drawPath(
          Path()
            ..moveTo(at.dx + s * 0.26, at.dy)
            ..quadraticBezierTo(at.dx + s * 0.62, at.dy + s * 0.02,
                at.dx + s * 0.80, at.dy + s * 0.24),
          thick..strokeWidth = s * 0.09);
    for (final dx in const [-0.24, -0.10, 0.12, 0.25]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(
                  at.dx + dx * s - s * 0.05, at.dy, s * 0.11, s * 0.46),
              Radius.circular(s * 0.04)),
          skin);
    }
  }

  void _acacia(Offset foot, double tall) {
    final wood = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = tall * 0.05
      ..color = paper(0.03);
    final fork = foot - Offset(tall * 0.03, tall * 0.42);
    canvas.drawLine(foot, fork, wood);
    for (final dx in const [-0.30, 0.02, 0.30]) {
      canvas.drawLine(fork, foot + Offset(dx * tall, -tall * 0.78),
          wood..strokeWidth = tall * 0.026);
    }
    for (final (dx, dy, wide) in const [
      (-0.26, 0.80, 0.56), (0.24, 0.82, 0.60), (0.0, 0.92, 0.70), //
    ]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: foot + Offset(dx * tall, -dy * tall),
              width: wide * tall,
              height: tall * 0.17),
          Paint()..color = paper(0.03));
    }
  }

  // The sky above.

  void _space() {
    _glow(Offset(w * 0.25, h * 0.35), u * 0.9, light(0), strength: 0.6);
    _glow(Offset(w * 0.85, h * 0.20), u * 0.7, light(1), strength: 0.5);
    _stars(46);
    _dotted(Offset(w * 0.80, h * 0.26), u * 0.10);
    final r = math.max(w, h) * 0.9;
    final ground = Offset(w * 0.5, h * 0.82 + r);
    _glow(Offset(w * 0.5, h * 0.84), math.max(w, h) * 0.6, main, strength: 0.6);
    canvas
      ..drawCircle(ground, r, Paint()..color = paper(0.10))
      ..drawCircle(
          ground,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.012
            ..color =
                Color.lerp(main, Colors.white, 0.6)!.withValues(alpha: 0.8));
    for (final (x, y, s) in const [
      (0.22, 0.95, 0.10), (0.56, 0.92, 0.07), (0.80, 0.97, 0.12), //
    ]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(w * x, h * y), width: u * s, height: u * s * 0.3),
          Paint()..color = paper(0.02));
    }
  }

  /// A small planet with a ring.
  void _dotted(Offset at, double r) {
    final color = Color.lerp(light(2), Colors.white, 0.25)!;
    _glow(at, r * 2.4, color, strength: 0.6);
    canvas
      ..drawCircle(at, r, Paint()..color = color)
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-0.35)
      ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 3.3, height: r * 0.8),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.13
            ..color = Look.paper.withValues(alpha: 0.8))
      ..restore();
  }

  void _meteors() {
    for (final (x, y, long) in const [
      (0.22, 0.52, 0.42), (0.52, 0.36, 0.32), (0.66, 0.62, 0.24), //
    ]) {
      final head = Offset(w * x, h * y);
      final tail = head + Offset(u * long, -u * long * 0.62);
      canvas.drawLine(
          head,
          tail,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = u * 0.014
            ..shader = LinearGradient(colors: [
              Colors.white,
              light((x * 10).round()).withValues(alpha: 0),
            ]).createShader(Rect.fromLTRB(head.dx, tail.dy, tail.dx, head.dy)));
      _dot(head, u * 0.014, light((x * 10).round()));
    }
  }

  void _rocket() {
    final at = Offset(w * 0.44, h * 0.42);
    final s = u * 0.34;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(0.42);
    _glow(Offset(0, s * 0.85), s * 1.2, const Color(0xFFFFA23C),
        strength: 0.95);
    canvas
      ..drawPath(
          Path()
            ..moveTo(-s * 0.13, s * 0.46)
            ..quadraticBezierTo(-s * 0.12, s * 0.9, 0, s * 1.15)
            ..quadraticBezierTo(s * 0.12, s * 0.9, s * 0.13, s * 0.46),
          Paint()..color = const Color(0xFFFFE2A0))
      ..drawPath(
          Path()
            ..moveTo(-s * 0.19, s * 0.12)
            ..lineTo(-s * 0.40, s * 0.52)
            ..lineTo(s * 0.40, s * 0.52)
            ..lineTo(s * 0.19, s * 0.12)
            ..close(),
          Paint()..color = Color.lerp(light(1), Colors.white, 0.1)!)
      ..drawPath(
          Path()
            ..moveTo(0, -s * 0.62)
            ..cubicTo(
                s * 0.30, -s * 0.30, s * 0.26, s * 0.24, s * 0.15, s * 0.48)
            ..lineTo(-s * 0.15, s * 0.48)
            ..cubicTo(-s * 0.26, s * 0.24, -s * 0.30, -s * 0.30, 0, -s * 0.62),
          Paint()..color = Look.paper)
      ..drawCircle(Offset(0, -s * 0.12), s * 0.095, Paint()..color = Look.shelf)
      ..drawCircle(Offset(0, -s * 0.12), s * 0.06,
          Paint()..color = Color.lerp(main, Colors.white, 0.3)!)
      ..restore();
  }

  void _bursts() {
    _behind(0.92);
    for (final (i, (x, y, r)) in const [
      (0.30, 0.34, 0.27), (0.70, 0.26, 0.22), (0.58, 0.55, 0.15), //
    ].indexed) {
      final at = Offset(w * x, h * y);
      final color = light(i);
      _glow(at, u * r * 1.5, color, strength: 0.75);
      for (var k = 0; k < 18; k++) {
        final angle = k / 18 * 2 * math.pi;
        final way = Offset(math.cos(angle), math.sin(angle));
        final tip = at + way * (u * r);
        canvas.drawLine(
            at + way * (u * r * 0.32),
            tip,
            Paint()
              ..strokeCap = StrokeCap.round
              ..strokeWidth = u * 0.009
              ..color = Color.lerp(color, Colors.white, 0.35)!);
        canvas.drawCircle(tip, u * 0.009, Paint()..color = Colors.white);
      }
    }
  }

  // Small lights.

  void _cauldron() {
    final at = Offset(w * 0.5, h * 0.70);
    final r = u * 0.27;
    final brew = light(0);
    _glow(at - Offset(0, r * 0.6), u * 0.95, brew, strength: 0.95);
    for (var i = 0; i < 15; i++) {
      final color = light(i);
      final bubble = Offset(
          at.dx + between(-1, 1) * r * 0.9, at.dy - r * between(0.7, 2.5));
      canvas.drawCircle(
          bubble,
          r * between(0.04, 0.13),
          Paint()
            ..color =
                Color.lerp(color, Colors.white, 0.35)!.withValues(alpha: 0.75));
    }
    canvas.drawOval(
        Rect.fromCenter(
            center: at - Offset(0, r * 0.62),
            width: r * 1.75,
            height: r * 0.44),
        Paint()..color = Color.lerp(brew, Colors.white, 0.4)!);
    _cut(
        Path()
          ..moveTo(at.dx - r * 0.95, at.dy - r * 0.62)
          ..quadraticBezierTo(
              at.dx, at.dy - r * 0.30, at.dx + r * 0.95, at.dy - r * 0.62)
          ..cubicTo(at.dx + r * 1.45, at.dy + r * 0.2, at.dx + r * 0.8,
              at.dy + r * 0.9, at.dx, at.dy + r * 0.9)
          ..cubicTo(at.dx - r * 0.8, at.dy + r * 0.9, at.dx - r * 1.45,
              at.dy + r * 0.2, at.dx - r * 0.95, at.dy - r * 0.62)
          ..addRect(Rect.fromLTWH(0, h * 0.94, w, h * 0.06)),
        0.04);
    for (final dx in const [-0.6, -0.2, 0.2, 0.6]) {
      final foot = Offset(at.dx + dx * r, h * 0.945);
      _glow(foot, r * 0.6, const Color(0xFFFF8A1F), strength: 0.8);
      _flame(foot, r * 0.34);
    }
  }

  void _flame(Offset foot, double tall) => canvas.drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..cubicTo(
              foot.dx - tall * 0.42,
              foot.dy - tall * 0.2,
              foot.dx - tall * 0.12,
              foot.dy - tall * 0.6,
              foot.dx,
              foot.dy - tall)
          ..cubicTo(foot.dx + tall * 0.12, foot.dy - tall * 0.6,
              foot.dx + tall * 0.42, foot.dy - tall * 0.2, foot.dx, foot.dy),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: const [Color(0xFFFF9A3C), Color(0xFFFFF3C8)],
          ).createShader(Rect.fromLTRB(
              foot.dx - tall, foot.dy - tall, foot.dx + tall, foot.dy)),
      );

  void _candles() {
    final shelf = h * 0.90;
    final count = (w / (u * 0.17)).floor().clamp(4, 9);
    final step = w / count;
    _glow(Offset(w * 0.5, h * 0.6), math.max(w, h) * 0.7, main, strength: 0.5);
    _cut(Path()..addRect(Rect.fromLTRB(0, shelf, w, h)), 0.03);
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) * step;
      final tall = u * between(0.20, 0.40);
      final wick = Offset(x, shelf - tall);
      _glow(wick - Offset(0, u * 0.05), u * 0.34, light(i), strength: 0.7);
      final wax = Rect.fromLTRB(x - u * 0.036, wick.dy, x + u * 0.036, shelf);
      canvas.drawRRect(
        RRect.fromRectAndCorners(wax,
            topLeft: Radius.circular(u * 0.012),
            topRight: Radius.circular(u * 0.012)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(light(i), Colors.white, 0.72)!,
              Color.lerp(light(i), Look.night, 0.62)!,
            ],
          ).createShader(wax),
      );
      _flame(wick - Offset(0, u * 0.006), u * 0.10);
    }
  }

  void _lanterns() {
    _behind(0.90);
    _stars(14);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.006
      ..color = Look.paper.withValues(alpha: 0.45);
    for (final (i, (x, y, s)) in const [
      (0.10, 0.34, 0.15), (0.30, 0.56, 0.22), (0.52, 0.32, 0.17), //
      (0.72, 0.60, 0.24), (0.91, 0.36, 0.16),
    ].indexed) {
      final at = Offset(w * x, h * y);
      final box =
          Rect.fromCenter(center: at, width: u * s, height: u * s * 0.86);
      final color = light(i);
      canvas.drawLine(Offset(at.dx, 0), box.topCenter, line);
      _glow(at, u * s * 1.7, color, strength: 0.85);
      canvas.drawOval(
          box,
          Paint()
            ..shader = RadialGradient(colors: [
              Color.lerp(color, Colors.white, 0.75)!,
              color,
            ]).createShader(box));
      for (final part in const [0.36, 0.74]) {
        canvas.drawOval(
            Rect.fromCenter(
                center: at, width: box.width * part, height: box.height),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.004
              ..color = Look.night.withValues(alpha: 0.35));
      }
      final cap = Paint()..color = paper(0.08);
      canvas
        ..drawRect(
            Rect.fromCenter(
                center: box.topCenter,
                width: box.width * 0.4,
                height: u * 0.02),
            cap)
        ..drawRect(
            Rect.fromCenter(
                center: box.bottomCenter,
                width: box.width * 0.4,
                height: u * 0.02),
            cap)
        ..drawLine(
            box.bottomCenter, box.bottomCenter + Offset(0, u * s * 0.4), line);
    }
  }

  void _blossom() {
    _behind(0.55);
    _disc(Offset(w * 0.64, h * 0.44), u * 0.22);
    final wood = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = paper(0.03);
    final branch = [
      for (var i = 0; i <= 12; i++)
        Offset(w * (-0.05 + 0.085 * i),
            h * (0.80 - 0.045 * i) + math.sin(i * 0.9) * u * 0.03),
    ];
    for (var i = 0; i + 1 < branch.length; i++) {
      canvas.drawLine(branch[i], branch[i + 1],
          wood..strokeWidth = u * 0.055 * (1 - i / 14));
    }
    final blooms = <Offset>[...branch.skip(2)];
    for (final i in const [3, 5, 7, 9]) {
      final tip = branch[i] +
          Offset(u * 0.16, -u * between(0.16, 0.30) * (i.isEven ? 1 : -0.6));
      canvas.drawLine(branch[i], tip, wood..strokeWidth = u * 0.014);
      blooms
        ..add(tip)
        ..add(Offset.lerp(branch[i], tip, 0.6)!);
    }
    for (final (i, at) in blooms.indexed) {
      for (var k = 0; k < 3; k++) {
        _petals(
            at + Offset(between(-0.06, 0.06) * u, between(-0.06, 0.06) * u),
            u * between(0.022, 0.036),
            Color.lerp(light(i), Colors.white, 0.55)!);
      }
    }
    for (var i = 0; i < 12; i++) {
      _petal(Offset(between(0, w), between(0.4, 1) * h), u * 0.016,
          between(0, 6.28), Color.lerp(light(i), Colors.white, 0.5)!);
    }
  }

  void _petals(Offset at, double r, Color color) {
    for (var i = 0; i < 5; i++) {
      final angle = i / 5 * 2 * math.pi;
      canvas.drawCircle(at + Offset(math.cos(angle), math.sin(angle)) * r * 0.8,
          r * 0.62, Paint()..color = color);
    }
    canvas.drawCircle(at, r * 0.3, Paint()..color = const Color(0xFFFFE9A8));
  }

  void _petal(Offset at, double r, double turn, Color color) => canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(turn)
    ..drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.1),
        Paint()..color = color)
    ..restore();

  void _hearts() {
    _glow(Offset(w * 0.5, h * 0.5), math.max(w, h) * 0.8, main, strength: 0.7);
    for (final (i, (x, y, s)) in const [
      (0.14, 0.30, 0.11), (0.86, 0.24, 0.14), (0.24, 0.72, 0.16), //
      (0.78, 0.70, 0.12), (0.66, 0.14, 0.07), (0.36, 0.16, 0.08),
      (0.50, 0.46, 0.34),
    ].indexed) {
      final at = Offset(w * x, h * y);
      final r = u * s;
      final color = light(i);
      _glow(at, r * 1.7, color, strength: 0.75);
      final box = Rect.fromCenter(center: at, width: r * 1.2, height: r * 1.2);
      canvas.drawPath(
        Path()
          ..moveTo(at.dx, at.dy + r * 0.52)
          ..cubicTo(at.dx - r * 0.95, at.dy - r * 0.05, at.dx - r * 0.5,
              at.dy - r * 0.72, at.dx, at.dy - r * 0.24)
          ..cubicTo(at.dx + r * 0.5, at.dy - r * 0.72, at.dx + r * 0.95,
              at.dy - r * 0.05, at.dx, at.dy + r * 0.52),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.55)!, color],
          ).createShader(box),
      );
    }
  }

  void _confetti() {
    _behind(0.75);
    for (final (row, y) in const [0.10, 0.26].indexed) {
      final path = Path()..moveTo(0, h * y);
      final flags = <Offset>[];
      for (var i = 0; i <= 10; i++) {
        final x = i / 10;
        final at =
            Offset(w * x, h * y + math.sin(x * math.pi) * u * 0.10 * (row + 1));
        path.lineTo(at.dx, at.dy);
        flags.add(at);
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.006
            ..color = Look.paper.withValues(alpha: 0.7));
      for (final (i, at) in flags.indexed) {
        canvas.drawPath(
            Path()
              ..moveTo(at.dx - u * 0.04, at.dy)
              ..lineTo(at.dx + u * 0.04, at.dy)
              ..lineTo(at.dx, at.dy + u * 0.10)
              ..close(),
            Paint()..color = Color.lerp(light(i + row), Colors.white, 0.15)!);
      }
    }
    for (var i = 0; i < 70; i++) {
      canvas
        ..save()
        ..translate(between(0, w), between(0.35, 1) * h)
        ..rotate(between(0, 3.14))
        ..drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset.zero,
                    width: u * between(0.02, 0.045),
                    height: u * between(0.012, 0.022)),
                Radius.circular(u * 0.005)),
            Paint()..color = Color.lerp(light(i), Colors.white, 0.2)!)
        ..restore();
    }
  }

  // Music.

  void _stage() {
    final floor = h * 0.84;
    final count = math.max(3, math.min(5, lights.length));
    for (var i = 0; i < count; i++) {
      final from = Offset(w * (i + 0.5) / count, -u * 0.04);
      final to = Offset(
          w * (0.5 + 0.44 * math.sin(i * 2.4 + random.nextDouble())), floor);
      final color = light(i);
      final half = u * 0.17;
      canvas.drawPath(
        Path()
          ..moveTo(from.dx - u * 0.012, from.dy)
          ..lineTo(from.dx + u * 0.012, from.dy)
          ..lineTo(to.dx + half, to.dy)
          ..lineTo(to.dx - half, to.dy)
          ..close(),
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.5)!.withValues(alpha: 0.95),
              color.withValues(alpha: 0.28),
            ],
          ).createShader(Rect.fromLTRB(0, 0, w, floor)),
      );
      _glow(from, u * 0.2, Color.lerp(color, Colors.white, 0.5)!,
          strength: 0.9);
      canvas.drawOval(
        Rect.fromCenter(center: to, width: half * 2.1, height: u * 0.09),
        Paint()
          ..blendMode = BlendMode.screen
          ..color = color.withValues(alpha: 0.75),
      );
    }
    // The curtains.
    for (final left in const [true, false]) {
      final path = Path();
      Offset p(double x, double y) => Offset(left ? x * u : w - x * u, y * h);
      path
        ..moveTo(p(-0.1, -0.1).dx, p(0, -0.1).dy)
        ..lineTo(p(0.20, 0).dx, p(0, -0.1).dy)
        ..quadraticBezierTo(
            p(0.16, 0).dx, p(0, 0.5).dy, p(0.06, 0).dx, p(0, 0.68).dy)
        ..quadraticBezierTo(
            p(0.12, 0).dx, p(0, 0.85).dy, p(0.13, 0).dx, p(0, 1.1).dy)
        ..lineTo(p(-0.1, 0).dx, p(0, 1.1).dy);
      _cut(path, 0.05);
    }
  }

  void _bars() {
    final middle = h * 0.56;
    final count = (w / (u * 0.105)).floor().clamp(7, 40);
    final step = w / count;
    _glow(Offset(w * 0.5, middle), math.max(w, h) * 0.65, main, strength: 0.5);
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) / count;
      final swell = math.sin(math.pi * x);
      final tall = u *
          (0.10 +
              0.52 *
                  swell *
                  (0.45 + 0.55 * math.sin(i * 1.7 + seedOffset).abs()));
      final along = x * (lights.length - 1);
      final color = lights.length == 1
          ? main
          : Color.lerp(light(along.floor()), light(along.ceil()),
              along - along.floor())!;
      final at = Offset(x * w, middle);
      _glow(at, tall * 0.75, color, strength: 0.4);
      final bar = Rect.fromCenter(center: at, width: step * 0.46, height: tall);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar, Radius.circular(step * 0.23)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.6)!,
              color,
            ],
          ).createShader(bar),
      );
    }
  }

  late final double seedOffset = between(0, 6);

  void _screen() {
    final tv = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.46), width: u * 1.0, height: u * 0.56);
    final around = [
      ...lights,
      const Color(0xFFFF5CA8),
      const Color(0xFFFFB03D)
    ];
    for (final (i, at) in [
      tv.topLeft, tv.topRight, tv.bottomRight, tv.bottomLeft, //
    ].indexed) {
      _glow(at, u * 0.62, around[i % around.length], strength: 0.9);
    }
    canvas
      ..drawRRect(RRect.fromRectAndRadius(tv, Radius.circular(u * 0.025)),
          Paint()..color = paper(0))
      ..drawRRect(
          RRect.fromRectAndRadius(
              tv.deflate(u * 0.02), Radius.circular(u * 0.012)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                for (final color in around)
                  Color.lerp(color, Look.night, 0.35)!,
              ],
            ).createShader(tv))
      ..drawRect(
          Rect.fromCenter(
              center: tv.bottomCenter + Offset(0, u * 0.045),
              width: u * 0.34,
              height: u * 0.02),
          Paint()..color = paper(0));
  }
}
