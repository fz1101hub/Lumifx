import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/speech/speaker.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/calm/breathing.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_interactive.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_scenes.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_seasonal.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_stories.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/effects/read_aloud.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_story.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_camera_input.dart';
import '../support/fake_sound_player.dart';

class _FakeSpeaker implements Speaker {
  final said = <(String, String)>[];
  final styles = <SpeechStyle>[];
  int stops = 0;

  /// Answers at once unless a test takes over with [starts] and [ends].
  bool prompt = true;
  VoidCallback? starts;
  VoidCallback? ends;

  @override
  Duration startDelay = const Duration(milliseconds: 350);

  final prepared = <String>[];

  @override
  Future<void> prepare(String language) async => prepared.add(language);

  @override
  Future<void> speak(String text, String language,
      {SpeechStyle style = SpeechStyle.call,
      VoidCallback? onStart,
      VoidCallback? onDone}) async {
    said.add((text, language));
    styles.add(style);
    starts = onStart;
    ends = onDone;
    if (prompt) {
      onStart?.call();
      onDone?.call();
    }
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<List<SpeechVoice>> voices(String language) async => const [];
}

Future<void> _wait([int ms = 50]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late PreferencesController preferences;
  late PlaybackController playback;
  late _FakeSpeaker speaker;
  late ReadAloud readAloud;
  var locale = const Locale('it');

  setUp(() async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await bridge.initialize();
    preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setReadAloud(true);
    playback = PlaybackController(
      effect: emeraldTrickster,
      bridge: bridge,
      preferences: preferences,
      audioInput: FakeAudioInput(),
      resolveEffect: effectById,
      sound: FakeSoundPlayer(),
      camera: FakeCameraInput(),
    );
    speaker = _FakeSpeaker();
    locale = const Locale('it');
    readAloud = ReadAloud(
      playback: playback,
      preferences: preferences,
      library: EffectLibrary(preferences),
      speaker: speaker,
      locale: () => locale,
    )..start();
  });

  tearDown(() async {
    readAloud.dispose();
    await playback.stop(restore: false);
    playback.dispose();
  });

  final italian = lookupAppLocalizations(const Locale('it'));

  test('reads each line once, in the app language, as the story reaches it',
      () async {
    await playback.start();
    await _wait();
    expect(speaker.said, [(italian.narrationEmeraldTrickster1, 'it-IT')]);
    expect(speaker.styles, [SpeechStyle.story], reason: 'told, not called');

    // The golden spark at 8 s comes with the second line, which starts a
    // moment before so the voice is on time.
    playback.player!.advance(const Duration(milliseconds: 7700));
    await _wait();
    final [spark, dash] = sentencesOf(italian.narrationEmeraldTrickster2);
    expect(speaker.said.map((s) => s.$1), [
      italian.narrationEmeraldTrickster1,
      spark,
    ]);

    // More frames inside the same line say nothing new.
    playback.player!.advance(const Duration(seconds: 1));
    await _wait();
    expect(speaker.said, hasLength(2));

    // It dashes off as the words say so.
    playback.player!.advance(const Duration(seconds: 1));
    await _wait();
    expect(speaker.said.last.$1, dash);
  });

  test('a sentence with a light of its own is said as the light comes',
      () async {
    await playback.switchEffect(witchesCauldron);
    await playback.start();
    await _wait();
    final [oops, crackle, flash] =
        sentencesOf(italian.narrationWitchesCauldron3);
    final player = playback.player!;
    player.advance(const Duration(milliseconds: 20800));
    await _wait();
    expect(speaker.said.last.$1, oops);

    // The voice takes its time over the next word: no lightning before it.
    speaker.prompt = false;
    player.advance(const Duration(seconds: 2));
    await _wait();
    expect(speaker.said.last.$1, crackle);
    player.advance(const Duration(milliseconds: 900));
    expect(player.position, lessThan(const Duration(seconds: 23)));

    speaker.starts!();
    player.advance(const Duration(milliseconds: 200));
    expect(player.position, greaterThan(const Duration(seconds: 23)));

    speaker.ends!();
    player.advance(const Duration(milliseconds: 600));
    await _wait();
    expect(speaker.said.last.$1, flash);
  });

  test('quiet when paused, and picks up without repeating itself', () async {
    await playback.start();
    await _wait();
    await playback.pause();
    expect(speaker.stops, 1);

    await playback.resume();
    await _wait();
    expect(speaker.said, hasLength(1), reason: 'the same line, not again');
  });

  test('a line cut short by a pause is told again', () async {
    speaker.prompt = false;
    await playback.start();
    await _wait();
    speaker.starts!();
    await playback.pause();
    await playback.resume();
    await _wait();
    expect(speaker.said, hasLength(2));
    expect(speaker.said.last, speaker.said.first);
  });

  test('after TV Sync a story starts from its own first words', () async {
    await playback.switchEffect(tvSync);
    await playback.start();
    await _wait();
    playback.player!.advance(const Duration(seconds: 33));
    await playback.switchEffect(emeraldTrickster);
    await _wait();
    expect(speaker.said.map((s) => s.$1), [italian.narrationEmeraldTrickster1]);
  });

  test('a story of one line tells it on every pass', () async {
    await preferences.saveUserStory(UserStory(
      id: 'story:1',
      name: 'Short',
      colors: const ['#000033', '#112266'],
      length: 20,
      moments: const [
        StoryMoment(at: 5, kind: StoryMomentKind.spark, words: 'A star'),
        StoryMoment(at: 5, kind: StoryMomentKind.spell, words: 'and a moon'),
      ],
    ));
    await playback.switchEffect(EffectLibrary(preferences).byId('story:1')!);
    await playback.start();
    await _wait();
    for (var i = 0; i < 9; i++) {
      playback.player!.advance(const Duration(seconds: 5));
      await _wait(5);
    }
    // Both moments of the same second, at 5, 25 and 45 s.
    expect(speaker.said.map((s) => s.$1), List.filled(3, 'A star and a moon'));
  });

  test('says nothing with the setting off, and stops when turned off',
      () async {
    await preferences.setReadAloud(false);
    await playback.start();
    await _wait();
    expect(speaker.said, isEmpty);

    await preferences.setReadAloud(true);
    await _wait();
    expect(speaker.said, hasLength(1));
    await preferences.setReadAloud(false);
    expect(speaker.stops, 1);
  });

  test('a story played again starts from its first words', () async {
    await playback.start();
    await _wait();
    await playback.stop(restore: false);
    await _wait();
    await playback.start();
    await _wait();
    expect(speaker.said.map((s) => s.$1), [
      italian.narrationEmeraldTrickster1,
      italian.narrationEmeraldTrickster1,
    ]);
  });

  test('another story cuts the words of the last one short', () async {
    await playback.start();
    await _wait();
    expect(speaker.stops, 0);
    await playback.switchEffect(enchantedFairy);
    await _wait();
    expect(speaker.stops, 1, reason: 'not queued after the old line');
    expect(speaker.said.map((s) => s.$1), [
      italian.narrationEmeraldTrickster1,
      italian.narrationEnchantedFairy1,
    ]);
  });

  test('scenes have no words to read', () async {
    await playback.switchEffect(ocean);
    await playback.start();
    await _wait();
    expect(speaker.said, isEmpty);
  });

  test('an unsupported phone language falls back to English', () async {
    locale = const Locale('sv');
    await playback.start();
    await _wait();
    final english = lookupAppLocalizations(const Locale('en'));
    expect(speaker.said, [(english.narrationEmeraldTrickster1, 'en-US')]);
  });

  test('every app language has a voice', () {
    for (final l in AppLocalizations.supportedLocales) {
      expect(speechLanguage(l.languageCode), startsWith(l.languageCode));
    }
  });

  group('the lights follow the voice', () {
    setUp(() => speaker.prompt = false);

    test('they wait for its first word', () async {
      await playback.start();
      await _wait();
      final player = playback.player!;
      expect(speaker.said, hasLength(1));
      player.advance(const Duration(seconds: 1));
      expect(player.position, Duration.zero, reason: 'nothing heard yet');
      speaker.starts!();
      player.advance(const Duration(seconds: 1));
      expect(player.position, greaterThanOrEqualTo(const Duration(seconds: 1)));
    });

    test('and for a long line to end before the next', () async {
      await playback.start();
      await _wait();
      final player = playback.player!;
      speaker.starts!();
      // The golden spark is due at 8 s, but the voice is still busy.
      player.advance(const Duration(milliseconds: 7700));
      await _wait();
      player.advance(const Duration(seconds: 3));
      await _wait();
      expect(speaker.said, hasLength(1));
      expect(player.position, lessThan(const Duration(seconds: 8)));

      speaker.ends!();
      await _wait(100);
      expect(speaker.said, hasLength(2));
      player.advance(const Duration(seconds: 3));
      expect(player.position, const Duration(milliseconds: 7999),
          reason: 'the spark waits for its word');
      speaker.starts!();
      player.advance(const Duration(milliseconds: 10));
      expect(player.position, greaterThanOrEqualTo(const Duration(seconds: 8)));
    });

    test('and for the question of a story that listens', () async {
      final l10n = lookupAppLocalizations(const Locale('it'));
      final part = sneezyDragon.parts.first;
      speaker.prompt = false;
      await playback.switchEffect(sneezyDragon.effectOf(part, l10n));
      await playback.start();
      await _wait();
      for (final (at, text) in spokenLinesOf(
          playback.effect, ListeningStory.narrationOf(part, l10n))) {
        if (text.isEmpty) {
          break;
        }
        playback.player!
            .advance(Duration(seconds: at) - playback.player!.position);
        await _wait();
        expect(speaker.said.last.$1, text);
        speaker.starts!();
        if (at < 11) {
          speaker.ends!();
        }
      }
      // Still asking: the listening does not begin.
      playback.player!.advance(const Duration(milliseconds: 4700));
      await _wait();
      playback.player!.advance(const Duration(seconds: 9));
      await _wait();
      expect(
          playback.player!.position, lessThan(Duration(seconds: part.seconds)));
      final said = speaker.said.length;
      speaker.ends!();
      playback.player!.advance(const Duration(seconds: 2));
      await _wait();
      expect(playback.player!.position,
          greaterThanOrEqualTo(Duration(seconds: part.seconds)));
      expect(speaker.said, hasLength(said));
    });

    test('in two languages, the light comes again with its word', () async {
      await preferences.setSecondLanguage('en');
      speaker.prompt = false;
      final story = effectById('haunted_manor')!;
      final italian = lookupAppLocalizations(const Locale('it'));
      final english = lookupAppLocalizations(const Locale('en'));
      await playback.switchEffect(story);
      await playback.start();
      await _wait();
      final player = playback.player!;
      expect(speaker.said.last, (italian.narrationHauntedManor1, 'it-IT'));
      speaker.starts!();
      speaker.ends!();
      expect(speaker.said.last, (english.narrationHauntedManor1, 'en-US'));
      // Nothing of its own to show again: only the opening background.
      speaker.starts!();
      expect(player.over, isNull);
      // The next line waits for the second language too.
      player.advance(const Duration(milliseconds: 4700));
      await _wait();
      player.advance(const Duration(seconds: 3));
      await _wait();
      expect(player.position, lessThan(const Duration(seconds: 5)));
      expect(speaker.said, hasLength(2));
      speaker.ends!();
      await _wait(100);
      expect(speaker.said.last.$2, 'it-IT');
      speaker.starts!();
      speaker.ends!();
      expect(speaker.said.last.$2, 'en-US');
      expect(player.over, isNull);
      speaker.starts!();
      expect(player.over, isNotNull, reason: 'the lights of the second line');
      expect(player.over!.id, contains('echo:haunted_manor:5'));

      // A second voice that never comes is not waited for for ever.
      final waits = Stopwatch()..start();
      speaker.ends!();
      player.advance(const Duration(seconds: 5));
      await _wait(100);
      speaker.starts!();
      speaker.ends!();
      expect(speaker.said.last.$2, 'en-US');
      while (player.position < const Duration(seconds: 12) &&
          waits.elapsed < const Duration(seconds: 6)) {
        await _wait(100);
        player.advance(const Duration(milliseconds: 300));
      }
      expect(player.position, greaterThan(const Duration(seconds: 11)));
    });

    test('paused in the middle of a line, it does not stay stuck', () async {
      await playback.start();
      await _wait();
      await playback.pause();
      await playback.resume();
      await _wait();
      speaker.starts!();
      final player = playback.player!;
      final before = player.position;
      player.advance(const Duration(seconds: 1));
      expect(player.position - before,
          greaterThanOrEqualTo(const Duration(seconds: 1)));
    });

    test('a voice that never answers is not waited for twice', () async {
      await playback.start();
      await _wait(2700);
      final player = playback.player!;
      expect(player.position, greaterThan(Duration.zero));
      player.advance(const Duration(seconds: 8));
      await _wait();
      expect(speaker.said, hasLength(2));
      expect(player.position, greaterThan(const Duration(seconds: 8)));
    });

    test('a breath keeps its own pace', () async {
      await playback.switchEffect(
          BreathingPattern.box.effect(minutes: 1, name: 'Breathe'));
      await playback.start();
      await _wait();
      expect(speaker.said, isNotEmpty);
      playback.player!.advance(const Duration(seconds: 3));
      expect(playback.player!.position,
          greaterThanOrEqualTo(const Duration(seconds: 3)));
    });

    test('the voice is made ready before it is needed', () {
      expect(speaker.prepared, ['it-IT']);
    });
  });
}
