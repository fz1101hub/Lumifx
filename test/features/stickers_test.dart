import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart';
import 'package:lumifx/l10n/generated/app_localizations_en.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/calm/breathing.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/home/app_features.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/paths/path_story.dart';
import 'package:lumifx/src/features/stickers/sticker_watch.dart';
import 'package:lumifx/src/features/stickers/stickers.dart';
import 'package:lumifx/src/features/timers/light_timer.dart';

import '../support/fake_audio_input.dart';

void main() {
  final l10n = AppLocalizationsEn();

  Future<PreferencesController> load(InMemoryKeyValueStore store) async {
    final preferences = PreferencesController(store: store);
    await preferences.load();
    return preferences;
  }

  test('every sticker has its own id, a name and a place to win it', () async {
    final library = EffectLibrary(await load(InMemoryKeyValueStore()));
    final all = Sticker.all(library);
    expect({for (final s in all) s.id}, hasLength(all.length));
    expect(all.length, greaterThan(70));
    for (final sticker in all) {
      expect(sticker.title(l10n), isNot(sticker.id), reason: sticker.id);
      if (sticker.effectId case final id?) {
        expect(library.byId(id), isNotNull, reason: id);
      }
      if (sticker.featureId case final id?) {
        expect(appFeatures.where((f) => f.id == id), hasLength(1), reason: id);
      }
    }
  });

  test('every effect followed to its end has a sticker in the album', () async {
    final library = EffectLibrary(await load(InMemoryKeyValueStore()));
    final ids = {for (final s in Sticker.all(library)) s.id};
    final ending = lostStar.parts.firstWhere((p) => p.isEnding);
    for (final effect in [
      BreathingPattern.flowerCandle.effect(minutes: 1, name: 'x'),
      LightTimer.teeth.effect(name: 'x', tune: true),
      lostStar.effectOf(ending, l10n),
    ]) {
      expect(ids, contains(Sticker.ofEffect(effect)), reason: effect.id);
    }
    // Not halfway through a story with choices, nor for a timer of your own.
    expect(Sticker.ofEffect(lostStar.effectOf(lostStar.start, l10n)), isNull);
    expect(Sticker.ofEffect(LightTimer.free.effect(name: 'x')), isNull);
    expect(Sticker.ofEffect(library.byId('ocean')!), isNull);
  });

  test('each child has their own album; three times makes gold', () async {
    final store = InMemoryKeyValueStore();
    final preferences = await load(store);
    final told = <String>[];
    preferences.onStickerPacket = told.add;
    final mia = await preferences.addChild('Mia');
    final leo = await preferences.addChild('Leo');
    preferences.earnSticker('farm', child: mia);
    preferences.earnSticker('farm');
    await preferences.openStickerPacket('farm', child: leo);
    preferences.earnSticker('farm');
    // Told of the first and of the golden one, not of the one between.
    expect(told, [mia, leo]);
    preferences.earnSticker('farm');
    expect(told, [mia, leo, leo]);

    await pumpEventQueue();
    final next = await load(store);
    expect(next.stickersOf(mia), {'farm': 1});
    expect(next.stickersOf(leo), {'farm': 3});
    expect(next.stickerPacketsOf(mia), {'farm'});
    expect(next.stickerPacketsOf(leo), {'farm'});
    await next.removeChild(leo);
    expect(next.stickersOf(leo), isEmpty);
    expect(next.stickerPacketsOf(leo), isEmpty);
    expect(next.stickersOf(mia), {'farm': 1});
  });

  test('the same sticker looks different in two albums', () async {
    final library = EffectLibrary(await load(InMemoryKeyValueStore()));
    final all = Sticker.all(library);
    final same = all
        .where((s) => stickerLook('cmia', s.id) == stickerLook('cleo', s.id));
    expect(same, isEmpty);
    // And every cut is used.
    expect({for (final s in all) stickerLook('', s.id).shape},
        StickerShape.values.toSet());
    for (final shape in StickerShape.values) {
      final bounds =
          stickerPath(shape, const Rect.fromLTWH(10, 10, 100, 100)).getBounds();
      expect(bounds.width, inInclusiveRange(80, 102), reason: shape.name);
      expect(bounds.top, greaterThan(8), reason: shape.name);
      expect(bounds.bottom, lessThan(112), reason: shape.name);
    }
  });

  testWidgets('a story followed to its end gives its sticker, once',
      (tester) async {
    final preferences = await load(InMemoryKeyValueStore());
    final library = EffectLibrary(preferences);
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final story = library.byId('sleeping_dragon')!;
    final playback = PlaybackController(
      effect: story,
      bridge: bridge,
      preferences: preferences,
      audioInput: FakeAudioInput(),
    );
    final watch = StickerWatch(playback: playback, preferences: preferences)
      ..start();
    addTearDown(playback.dispose);
    addTearDown(watch.dispose);
    Future<void> play(double share) async {
      final end = story.cycleLength * share;
      while (playback.player!.position < end) {
        playback.player!.advance(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));
      }
    }

    // Left halfway: nothing.
    await playback.start();
    await play(0.5);
    await playback.stop();
    await tester.pump(const Duration(seconds: 2));
    expect(preferences.stickersOf(''), isEmpty);

    await playback.start();
    await play(1.4);
    expect(preferences.stickersOf(''), {Sticker.story('sleeping_dragon'): 1});
    await playback.stop();
    await tester.pump(const Duration(seconds: 2));
  });
}
