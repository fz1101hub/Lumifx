import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/effects/engine/effect_player.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/effects/engine/light_output.dart';
import 'package:lumifx/src/core/sound/melodies.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/music_box/melody_lights.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/paths/path_story.dart';

import '../support/flash_count.dart';

/// Photosensitive eyes: what is not announced as flashing never flashes
/// more than three times in any one second, seen on the frames themselves.
void main() {
  const step = Duration(milliseconds: 20);

  List<List<LightFrame>> played(
    LightingEffect effect, {
    required int lamps,
    double speed = 1,
    bool soft = false,
  }) {
    final player = EffectPlayer(
      effect: effect,
      lightIds: [for (var i = 0; i < lamps; i++) '$i'],
      output: const NullLightOutput(),
      seed: 3,
      controls: EffectControls(speed: speed),
    )..softFlashes = soft;
    final length = effect.cycleLength * (1 / speed);
    return [
      for (var at = Duration.zero; at < length; at += step)
        (player..advance(at == Duration.zero ? at : step)).currentFrames,
    ];
  }

  final live = {
    for (final effect in effectCatalog)
      if (effect.usesCamera || effect.usesMicrophone) effect.id,
  };
  final calm = [
    for (final effect in effectCatalog)
      if (!effect.hasRapidFlashes && !live.contains(effect.id)) effect,
  ];

  for (final (lamps, speed) in [
    (1, 1.0),
    (3, 1.0),
    (5, 1.0),
    (1, 3.0),
    (4, 3.0)
  ]) {
    test('calm effects on $lamps lamps at speed $speed', () {
      expect(calm.length, greaterThan(30));
      for (final effect in calm) {
        expect(
            flashesPerSecond(played(effect, lamps: lamps, speed: speed), step),
            lessThanOrEqualTo(3),
            reason: effect.id);
      }
    });
  }

  test('tunes and choose-your-path stories', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (final effect in [
      for (final melody in [...lullabies, ...carols])
        melodyEffect(melody, times: 1, name: melody.id),
      for (final story in pathStories)
        for (final part in story.parts) story.effectOf(part, l10n),
      for (final story in listeningStories)
        for (final part in story.parts) story.effectOf(part, l10n),
    ]) {
      for (final lamps in [1, 4]) {
        expect(flashesPerSecond(played(effect, lamps: lamps), step),
            lessThanOrEqualTo(3),
            reason: effect.id);
      }
    }
  });

  test('the flashing ones too, once softened', () {
    for (final effect in effectCatalog) {
      if (!effect.hasRapidFlashes || live.contains(effect.id)) {
        continue;
      }
      for (final speed in [1.0, 3.0]) {
        expect(
            flashesPerSecond(
                played(effect, lamps: 3, speed: speed, soft: true), step),
            lessThanOrEqualTo(3),
            reason: '${effect.id} at $speed');
      }
    }
  });

  test('the stories are written that way: nothing is held back at speed 1', () {
    for (final effect in calm) {
      if (effect.kind != EffectKind.story) {
        continue;
      }
      final renderer = EffectRenderer(effect, slotCount: 3, seed: 3);
      expect(
          flashesPerSecond([
            for (var at = Duration.zero; at < effect.cycleLength; at += step)
              renderer.render(at),
          ], step),
          lessThanOrEqualTo(3),
          reason: effect.id);
    }
  });

  test('the count itself sees what flashes', () {
    List<List<LightFrame>> blinking(int every) => [
          for (var i = 0; i < 100; i++)
            [LightFrame(LightColor.white, i ~/ every % 2 == 0 ? 0.8 : 0.2)],
        ];
    expect(flashesPerSecond(blinking(5), step), 5);
    expect(flashesPerSecond(blinking(25), step), 1);
    expect(
        flashesPerSecond([
          for (var i = 0; i < 100; i++)
            [
              LightFrame(
                  i ~/ 5 % 2 == 0
                      ? LightColor.white
                      : const LightColor(0, 0, 1),
                  0.8)
            ],
        ], step),
        5,
        reason: 'colour alone');
  });
}
