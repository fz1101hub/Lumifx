import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/features/bedtime/monster_art.dart';
import 'package:lumifx/src/features/bedtime/moon_screen.dart';
import 'package:lumifx/src/features/calm/feeling_art.dart';
import 'package:lumifx/src/features/calm/feelings.dart';
import 'package:lumifx/src/features/common/light_art.dart';
import 'package:lumifx/src/features/effects/light_color_ui.dart';
import 'package:lumifx/src/features/fun/advent_art.dart';
import 'package:lumifx/src/features/fun/birthday.dart';
import 'package:lumifx/src/features/fun/birthday_stage.dart';
import 'package:lumifx/src/features/fun/countdown_art.dart';
import 'package:lumifx/src/features/fun/game_art.dart';
import 'package:lumifx/src/features/fun/hide_and_seek.dart';
import 'package:lumifx/src/features/fun/light_games.dart';
import 'package:lumifx/src/features/home/app_features.dart';
import 'package:lumifx/src/features/home/feature_art.dart';
import 'package:lumifx/src/features/kids/kids_mode.dart';
import 'package:lumifx/src/features/learn/farm.dart';
import 'package:lumifx/src/features/learn/farm_art.dart';
import 'package:lumifx/src/features/routines/star_jar.dart';

const _size = Size(180, 160);

/// What [painter] paints over black, four bytes for each point.
Future<Uint8List> _paint(CustomPainter painter, [Size size = _size]) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = Colors.black);
  painter.paint(canvas, size);
  final image = await recorder
      .endRecording()
      .toImage(size.width.toInt(), size.height.toInt());
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

/// How much of [channel] (0 red, 1 green, 2 blue) there is from the column
/// [from] to [to], as parts of the width.
double _sum(Uint8List bytes, int channel, {double from = 0, double to = 1}) {
  final width = _size.width.toInt();
  var sum = 0.0;
  for (var i = 0; i < bytes.length ~/ 4; i++) {
    final x = i % width / width;
    if (x >= from && x < to) {
      sum += bytes[i * 4 + channel];
    }
  }
  return sum;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every party and game has a picture', () {
    final ids = {for (final feature in appFeatures) feature.id};
    for (final id in featureArt.keys) {
      expect(ids, contains(id), reason: 'no feature is called $id');
    }
    for (final feature in appFeatures) {
      if (feature.group == FeatureGroup.games) {
        expect(featureArt.keys, contains(feature.id));
      }
    }
    for (final activity in KidsActivity.values) {
      expect(activity.art.lights, isNotEmpty);
    }
  });

  test('what a game plays keeps its picture in the mini-player', () {
    const pictures = {
      LightGame.redLightGreenLight: LightMotif.trafficLight,
      LightGame.statues: LightMotif.dancers,
      LightGame.colourHunt: LightMotif.lens,
    };
    for (final game in LightGame.values) {
      expect(
          LightMotif.of(GamePlan.random(game, math.Random(1)).effect('Game')),
          pictures[game]);
    }
    expect(LightMotif.of(HideAndSeek.effect('Hide', 10)), LightMotif.eyes);
  });

  group('the picture of a countdown', () {
    LightMotif of(String name) => countdownArt(name).motif;

    test('follows its name, in every language', () {
      const names = {
        LightMotif.cake: [
          'Mia\'s birthday',
          'Compleanno di Mia',
          'Geburtstag von Mia',
          'Anniversaire de Mia',
          'Cumpleaños de Mia',
          'Verjaardag van Mia',
          'Aniversário da Mia',
          'ミアの誕生日',
        ],
        LightMotif.tree: [
          'Christmas',
          'Natale',
          'Weihnachten',
          'Noël',
          'Navidad',
          'Kerst',
          'Natal',
          'クリスマス',
        ],
        LightMotif.island: [
          'Summer holidays',
          'Vacanze al mare',
          'Urlaub',
          'Vacances d\'été',
          'Vacaciones',
          'Vakantie',
          'Férias',
          '夏休み',
        ],
        LightMotif.stadium: ['Cup final', 'La partita', 'Endspiel', '試合'],
        LightMotif.mountains: ['Settimana bianca', 'Ski trip'],
      };
      for (final MapEntry(key: motif, value: all) in names.entries) {
        for (final name in all) {
          expect(of(name), motif, reason: name);
        }
      }
    });

    test('only looks at whole words', () {
      expect(of('Natalie comes over'), isNot(LightMotif.tree));
      expect(of('Marea'), isNot(LightMotif.island));
    });

    test('stays the same for any other name', () {
      expect(of('Grandma'), of('Grandma'));
      expect({for (final name in 'abcd'.split('')) of(name)}, hasLength(4));
      expect(countdownArt('').lights, isNotEmpty);
    });
  });

  test('the moon shines from the side the sun is on, and more as it grows',
      () async {
    MoonPainter moon(double lit, {bool waxing = true}) => MoonPainter(
        lit: lit,
        onRight: waxing,
        light: const Color(0xFFDCE6FF),
        dark: const Color(0xFF1A2450));
    var last = -1.0;
    for (final lit in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final light = _sum(await _paint(moon(lit)), 0);
      expect(light, greaterThan(last), reason: '$lit');
      last = light;
    }
    for (final waxing in [true, false]) {
      final bytes = await _paint(moon(0.3, waxing: waxing));
      final left = _sum(bytes, 0, to: 0.5);
      final right = _sum(bytes, 0, from: 0.5);
      expect(right > left, waxing);
    }
  });

  test('the thermometer goes from blue to red', () async {
    Future<double> redness(double heat, Color color) async {
      final bytes = await _paint(ThermometerPainter(heat: heat, color: color));
      return _sum(bytes, 0) / _sum(bytes, 2);
    }

    expect(await redness(0, Colors.blue), lessThan(1));
    expect(await redness(1, Colors.red), greaterThan(1));
  });

  test('every star earned is one more in the jar, until it is full', () async {
    var last = -1.0;
    for (final stars in [0, 1, 6, 23, StarJarPainter.most]) {
      final gold = _sum(await _paint(StarJarPainter(stars)), 0);
      expect(gold, greaterThan(last), reason: '$stars stars');
      last = gold;
    }
    expect(_sum(await _paint(const StarJarPainter(4000)), 0), last);
  });

  test('every other picture can be painted, however small', () async {
    final house = AdventHouse(width: 180, height: 160, wide: false);
    final painters = <CustomPainter>[
      const BallPainter([Colors.red, Colors.white]),
      const TurnPainter(color: Colors.red),
      const TurnPainter(color: Colors.red, left: 0.4, rolled: 5),
      for (var dice = 1; dice <= 6; dice++)
        TurnPainter(color: Colors.blue, rolled: dice),
      const BulbPainter(null),
      const BulbPainter(Colors.green),
      GaugePainter(level: 0.5, colorAt: (level) => Colors.amber),
      for (final eyes in [1, 2, 3]) MonsterPainter(Colors.green, eyes: eyes),
      const NightSkyPainter(moonlight: 1),
      for (final animal in FarmAnimal.values) ...[
        AnimalPainter(animal, happy: false),
        AnimalPainter(animal, happy: true),
      ],
      for (final feeling in Feeling.values)
        FeelingPainter(feeling, LightColor.fromHex(feeling.color).toColor()),
      const AdventSkyPainter(moon: Offset(140, 30)),
      AdventHousePainter(house, const [Colors.red]),
      const SnowfallPainter(3),
      for (final window in AdventWindow.values)
        for (final day in [1, 24])
          AdventWindowPainter(day, window, lit: day == 24),
    ];
    for (final painter in painters) {
      for (final size in const [_size, Size(24, 24)]) {
        final bytes = await _paint(painter, size);
        expect(bytes.any((byte) => byte != 0 && byte != 255), isTrue,
            reason: '$painter');
      }
    }
  });

  test('the candles on the cake light up one by one, and go out', () async {
    BirthdayStagePainter stage(BirthdayScene scene, double? seconds) =>
        BirthdayStagePainter(
          birthday: Birthday(name: 'Mia', age: 6),
          scene: scene,
          words: const TextStyle(),
          seconds: seconds,
          still: true,
        );
    Future<double> light(double seconds) async =>
        _sum(await _paint(stage(BirthdayScene.candles, seconds)), 0);
    // The room is dark by then, and only the flames change.
    expect(await light(8), greaterThan(await light(2.5)));
    for (final scene in BirthdayScene.values) {
      for (final seconds in [null, 0.0, 1.0, 30.0]) {
        expect(await _paint(stage(scene, seconds)), isNotEmpty);
      }
    }
  });
}
