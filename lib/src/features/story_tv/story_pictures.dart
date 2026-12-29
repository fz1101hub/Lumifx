import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/effect_palette.dart';
import '../effects/light_color_ui.dart';
import '../effects/read_along.dart';
import '../home/feature_art.dart';

/// The pictures of a story as it goes on: one for each of its lines, lit
/// with the colours the lamps have at that point.
abstract final class StoryPictures {
  /// Line by line, for the stories that move from place to place. The
  /// others stay where their cover is.
  static const _places = <String, List<LightMotif>>{
    'world_aurora': [
      LightMotif.snowyVillage,
      LightMotif.aurora,
      LightMotif.aurora,
      LightMotif.forest,
      LightMotif.aurora,
      LightMotif.space,
    ],
    'world_cherry': [
      LightMotif.blossom,
      LightMotif.blossom,
      LightMotif.blossom,
      LightMotif.lanterns,
      LightMotif.blossom,
      LightMotif.blossom,
    ],
    'emerald_trickster': [
      LightMotif.eyes,
      LightMotif.bulbs,
      LightMotif.eyes,
      LightMotif.eyes,
      LightMotif.treasure,
      LightMotif.readingLamp,
    ],
    'enchanted_fairy': [
      LightMotif.blossom,
      LightMotif.forest,
      LightMotif.forest,
      LightMotif.wall,
      LightMotif.window,
      LightMotif.blossom,
    ],
    'goblin_mine': [
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.treasure,
      LightMotif.cave,
      LightMotif.candles,
    ],
    'sleeping_dragon': [
      LightMotif.dragon,
      LightMotif.dragon,
      LightMotif.dragon,
      LightMotif.dragon,
      LightMotif.dragon,
      LightMotif.sea,
      LightMotif.dragon,
    ],
    // The same room, with and without it.
    'mischievous_ghost': [
      LightMotif.ghost,
      LightMotif.ghost,
      LightMotif.window,
      LightMotif.ghost,
      LightMotif.ghost,
      LightMotif.ghost,
      LightMotif.window,
    ],
    'haunted_manor': [
      LightMotif.manor,
      LightMotif.storm,
      LightMotif.manor,
      LightMotif.candles,
      LightMotif.ghost,
      LightMotif.eyes,
      LightMotif.manor,
    ],
    'christmas_elves': [
      LightMotif.snowyVillage,
      LightMotif.snowyVillage,
      LightMotif.bulbs,
      LightMotif.snowyVillage,
      LightMotif.snowyVillage,
      LightMotif.snowyVillage,
      LightMotif.tree,
    ],
    'hidden_treasure': [
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.cave,
      LightMotif.treasure,
      LightMotif.treasure,
      LightMotif.island,
    ],
    'krakens_cove': [
      LightMotif.ship,
      LightMotif.ship,
      LightMotif.underwater,
      LightMotif.ship,
      LightMotif.ship,
      LightMotif.sea,
    ],
    'dinosaur_valley': [
      LightMotif.jungle,
      LightMotif.dinosaur,
      LightMotif.jungle,
      LightMotif.dinosaur,
      LightMotif.dinosaur,
      LightMotif.volcano,
    ],
    'deep_sea_glow': [
      LightMotif.underwater,
      LightMotif.underwater,
      LightMotif.underwater,
      LightMotif.underwater,
      LightMotif.underwater,
      LightMotif.underwater,
      LightMotif.sea,
    ],
    'vampires_castle': [
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.storm,
      LightMotif.eyes,
      LightMotif.dancers,
      LightMotif.candles,
    ],
    'trick_or_treat': [
      LightMotif.pumpkins,
      LightMotif.village,
      LightMotif.village,
      LightMotif.pumpkins,
      LightMotif.monsters,
      LightMotif.village,
      LightMotif.pumpkins,
      LightMotif.ghost,
      LightMotif.lanterns,
    ],
    'santas_workshop': [
      LightMotif.snowyVillage,
      LightMotif.snowyVillage,
      LightMotif.crayons,
      LightMotif.bulbs,
      LightMotif.snowyVillage,
      LightMotif.tree,
      LightMotif.snowyVillage,
    ],
    'silent_snowfall': [
      LightMotif.snowyVillage,
      LightMotif.window,
      LightMotif.window,
      LightMotif.aurora,
      LightMotif.tree,
      LightMotif.snowyVillage,
    ],
    'new_year_countdown': [
      LightMotif.city,
      LightMotif.city,
      LightMotif.fireworks,
      LightMotif.fireworks,
      LightMotif.confetti,
      LightMotif.sunset,
    ],
    'carnival_parade': [
      LightMotif.confetti,
      LightMotif.dancers,
      LightMotif.confetti,
      LightMotif.confetti,
      LightMotif.stage,
      LightMotif.dancers,
    ],
    'easter_egg_hunt': [
      LightMotif.hills,
      LightMotif.blossom,
      LightMotif.eggs,
      LightMotif.blossom,
      LightMotif.eggs,
      LightMotif.eggs,
      LightMotif.eggs,
    ],
    'festival_of_lights': [
      LightMotif.lanterns,
      LightMotif.candles,
      LightMotif.lanterns,
      LightMotif.fireworks,
      LightMotif.city,
      LightMotif.candles,
    ],
    'eight_little_lights': [
      LightMotif.candles,
      LightMotif.candles,
      LightMotif.candles,
      LightMotif.candles,
      LightMotif.candles,
      LightMotif.window,
    ],
    'lunar_new_year': [
      LightMotif.lanterns,
      LightMotif.lanterns,
      LightMotif.lanterns,
      LightMotif.fireworks,
      LightMotif.lanterns,
      LightMotif.lanterns,
    ],
    'cinderella': [
      LightMotif.hearth,
      LightMotif.window,
      LightMotif.forest,
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.village,
      LightMotif.hearts,
    ],
    'three_little_pigs': [
      LightMotif.village,
      LightMotif.village,
      LightMotif.hills,
      LightMotif.forest,
      LightMotif.village,
      LightMotif.cauldron,
      LightMotif.forest,
      LightMotif.hearth,
    ],
    'jack_and_the_beanstalk': [
      LightMotif.farm,
      LightMotif.beanstalk,
      LightMotif.beanstalk,
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.castle,
      LightMotif.beanstalk,
      LightMotif.treasure,
    ],
    'lighthouse_keeper': [
      LightMotif.lighthouse,
      LightMotif.lighthouse,
      LightMotif.lighthouse,
      LightMotif.sea,
      LightMotif.lighthouse,
      LightMotif.village,
      LightMotif.lighthouse,
    ],
    'sleepy_train': [
      LightMotif.train,
      LightMotif.train,
      LightMotif.city,
      LightMotif.mountains,
      LightMotif.train,
      LightMotif.train,
      LightMotif.window,
    ],
    'rocket_to_the_moon': [
      LightMotif.pads,
      LightMotif.rocket,
      LightMotif.rocket,
      LightMotif.space,
      LightMotif.space,
      LightMotif.space,
      LightMotif.space,
      LightMotif.rocket,
    ],
    'toy_box': [
      LightMotif.window,
      LightMotif.chest,
      LightMotif.window,
      LightMotif.stage,
      LightMotif.road,
      LightMotif.window,
      LightMotif.window,
      LightMotif.window,
    ],
    'world_stromboli': [
      LightMotif.volcano,
      LightMotif.volcano,
      LightMotif.volcano,
      LightMotif.volcano,
      LightMotif.sea,
      LightMotif.volcano,
    ],
  };

  /// The stories with pictures of their own, and how many (for the tests:
  /// one for each line).
  static Map<String, int> get counts =>
      _places.map((id, places) => MapEntry(id, places.length));

  /// The picture of line [index] of [effect], whose lines appear at the
  /// seconds [times]; before the first one, its cover.
  static FeatureArt of(LightingEffect effect, List<int> times, int? index) {
    final cover = LightMotif.of(effect);
    if (index == null || index >= times.length) {
      return (motif: cover, lights: lightsOf(effectPalette(effect)));
    }
    final from = Duration(seconds: times[index]);
    final to = index + 1 < times.length
        ? Duration(seconds: times[index + 1])
        : effect.cycleLength;
    final motif = _places[effect.id]?.elementAtOrNull(index) ??
        // A tale made up or written by the user, which nobody drew.
        (!storyNarration.containsKey(effect.id) &&
                effect.events.any((e) =>
                    e.type == EffectEventTypes.lightning &&
                    e.at >= from &&
                    e.at < to)
            ? LightMotif.storm
            : cover);
    final colours = _coloursIn(effect, from, to);
    return (
      motif: motif,
      lights: lightsOf(colours.isEmpty ? effectPalette(effect) : colours),
    );
  }

  /// The colours of the lamps between [from] and [to]: what they rest on,
  /// then what comes over it.
  static List<Color> _coloursIn(
      LightingEffect effect, Duration from, Duration to) {
    List<Color> of(EffectEvent event) => [
          if (event.parameters['palette'] case final List<Object?> palette)
            for (final hex in palette.whereType<String>())
              LightColor.fromHex(hex).toColor(),
          if (event.parameters['color'] case final String hex)
            LightColor.fromHex(hex).toColor(),
        ];
    EffectEvent? rest;
    final over = <Color>[];
    for (final event in effect.events) {
      if (event.type == EffectEventTypes.ambientPalette) {
        if (event.at <= from ||
            (event.at < to && (rest == null || rest.at < from))) {
          rest = event;
        }
      } else if (event.at < to && event.end > from) {
        over.addAll(of(event));
      }
    }
    return [if (rest != null) ...of(rest), ...over];
  }

  static const width = 1280;
  static const height = 720;

  /// The part of the screen the picture takes; the words go below it.
  static const pictureHeight = 0.84;

  /// [art] as a PNG for the upper part of a television's screen; with
  /// [words], the whole screen, for the ones that only show pictures.
  static Future<Uint8List> png(
    FeatureArt art, {
    List<String> words = const [],
    ui.TextDirection direction = ui.TextDirection.ltr,
  }) async {
    const scale = 2.0;
    const size = Size(width / scale, height / scale);
    final tall = words.isEmpty ? (height * pictureHeight).round() : height;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    LightArtPainter(motif: art.motif, lights: art.lights, seed: 3)
        .paint(canvas, Size(size.width, size.height * pictureHeight));
    if (words.isNotEmpty) {
      _write(canvas, size, words, direction);
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, tall);
    picture.dispose();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  static void _write(Canvas canvas, Size size, List<String> words,
      ui.TextDirection direction) {
    final wide = size.width * 0.86;
    final written = [
      for (final (i, text) in words.indexed)
        TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: Look.text,
              fontSize: i == 0 ? 21 : 16,
              fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
              height: 1.3,
              color: i == 0 ? Look.paper : Look.lamp,
            ),
          ),
          textAlign: TextAlign.center,
          textDirection: direction,
          maxLines: 4,
          ellipsis: '…',
        )..layout(minWidth: wide, maxWidth: wide),
    ];
    final tall = written.fold(0.0, (sum, text) => sum + text.height);
    // Televisions cut a little off at the edges.
    final top = size.height * 0.94 - tall;
    final shade = Offset.zero & size;
    canvas.drawRect(
      shade,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Look.night.withValues(alpha: 0),
            Look.night.withValues(alpha: 0.72),
            Look.night,
          ],
          stops: const [0.56, 0.74, pictureHeight],
        ).createShader(shade),
    );
    var y = top;
    for (final text in written) {
      text.paint(canvas, Offset((size.width - wide) / 2, y));
      y += text.height;
      text.dispose();
    }
  }
}
