import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/listening/room_ears.dart';
import 'package:lumifx/src/features/stickers/stickers.dart';

import '../support/room_sounds.dart';

void main() {
  RoomEars ears(Ask ask) => RoomEars(sampleRate: RoomSounds.rate)
    ..add(RoomSounds.quiet(1))
    ..listenFor(ask);

  test('three claps are three claps, a voice is none', () {
    final heard = ears(Ask.clap);
    for (var i = 1; i <= 3; i++) {
      expect(heard.isDone, isFalse);
      heard.add(RoomSounds.clap(loud: 0.3 + 0.2 * i));
      expect(heard.clapsHeard, i);
    }
    expect(heard.isDone, isTrue);

    final talk = ears(Ask.clap)
      ..add(RoomSounds.voice(1.5))
      ..add(RoomSounds.quiet(0.3))
      ..add(RoomSounds.voice(0.8, loud: 0.4))
      ..add(RoomSounds.blow(1));
    expect(talk.clapsHeard, 0);
    // And a clap after it still is one.
    talk
      ..add(RoomSounds.quiet(0.3))
      ..add(RoomSounds.clap());
    expect(talk.clapsHeard, 1);
  });

  test('blowing, roaring and singing count as long as they last', () {
    for (final (ask, sound, enough) in [
      (Ask.blow, RoomSounds.blow(0.5), 2),
      (Ask.roar, RoomSounds.voice(0.5), 2),
      (Ask.sing, RoomSounds.voice(0.6, loud: 0.08), 3),
      (Ask.whisper, RoomSounds.whisper(0.5), 2),
    ]) {
      final heard = ears(ask)..add(RoomSounds.quiet(4));
      expect(heard.progress, 0, reason: ask.name);
      var last = 0.0;
      for (var i = 1; i <= enough; i++) {
        expect(heard.isDone, isFalse, reason: '${ask.name} $i');
        heard.add(sound);
        expect(heard.progress, greaterThan(last), reason: ask.name);
        last = heard.progress;
        // A breath in between takes nothing back.
        heard.add(RoomSounds.quiet(0.5));
        expect(heard.progress, closeTo(last, 0.05), reason: ask.name);
        last = heard.progress;
      }
      expect(heard.isDone, isTrue, reason: ask.name);
    }
  });

  test('a shout is not a whisper', () {
    final heard = ears(Ask.whisper)..add(RoomSounds.voice(2, loud: 0.5));
    expect(heard.isDone, isFalse);
  });

  test('quiet has to last, and a noise takes some of it away', () {
    final heard = ears(Ask.hush)..add(RoomSounds.quiet(2));
    final before = heard.progress;
    expect(before, inInclusiveRange(0.4, 0.7));
    heard.add(RoomSounds.voice(0.5));
    expect(heard.progress, lessThan(before));
    heard.add(RoomSounds.quiet(3));
    expect(heard.isDone, isTrue);
  });

  test('a room with a fan on is as good as any other', () {
    RoomEars noisy(Ask ask) => RoomEars(sampleRate: RoomSounds.rate)
      ..add(RoomSounds.quiet(6, hum: 0.03))
      ..listenFor(ask);
    expect(
        (noisy(Ask.hush)..add(RoomSounds.quiet(4, hum: 0.03))).isDone, isTrue);
    expect((noisy(Ask.sing)..add(RoomSounds.quiet(4, hum: 0.03))).progress, 0);
    expect((noisy(Ask.clap)..add(RoomSounds.clap())).clapsHeard, 1);
  });

  test('every story asks four times and ends on its own', () {
    final library =
        EffectLibrary(PreferencesController(store: InMemoryKeyValueStore()));
    final asked = <Ask>{};
    for (final story in listeningStories) {
      expect(story.parts.where((p) => p.ask != null), hasLength(4));
      expect(story.parts.last.ask, isNull);
      expect(story.after(story.parts.last), isNull);
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        for (final part in story.parts) {
          final effect = story.effectOf(part, l10n);
          final (backStory, backPart) = ListeningStory.of(effect)!;
          expect((backStory, backPart), (story, part));
          expect(effect.isGenerated, isTrue);
          final lines = narrationOf(effect, l10n, library);
          if (part.ask case final ask?) {
            asked.add(ask);
            // The empty line that waits for the voice to finish.
            expect(lines.last, (part.seconds, ''));
            // The lamps stay on while the story waits.
            final waiting = EffectRenderer(effect, slotCount: 2, seed: 1)
                .render(Duration(seconds: part.seconds + 40));
            expect(waiting.first.brightness, greaterThan(0), reason: effect.id);
            expect(Sticker.ofEffect(effect), isNull);
          } else {
            expect(Sticker.ofEffect(effect), Sticker.ears(story.id));
          }
        }
      }
    }
    expect(asked, Ask.values.toSet());
  });

  test('the title of each story is its own in every language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      expect({for (final s in listeningStories) s.title(l10n)}, hasLength(3),
          reason: '$locale');
    }
    expect(lookupAppLocalizations(const Locale('it')).askHush, isNotEmpty);
  });
}
