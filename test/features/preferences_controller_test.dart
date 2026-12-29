import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/bedtime/dream_diary.dart';
import 'package:lumifx/src/core/audio/audio_input.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_story.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/playlists/playlist.dart';

void main() {
  test('favorites toggle, newest first', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.toggleFavorite('ocean');
    await preferences.toggleFavorite('disco');
    expect(preferences.favorites, ['disco', 'ocean']);
    await preferences.toggleFavorite('ocean');
    expect(preferences.favorites, ['disco']);
  });

  test('the speaker\'s delay is kept, within bounds', () async {
    final store = InMemoryKeyValueStore();
    final preferences = PreferencesController(store: store);
    expect(preferences.soundDelay, Duration.zero);
    await preferences.setSoundDelay(const Duration(milliseconds: 240));
    final again = PreferencesController(store: store);
    await again.load();
    expect(again.soundDelay, const Duration(milliseconds: 240));
    await again.setSoundDelay(const Duration(seconds: 5));
    expect(again.soundDelay, PreferencesController.maxSoundDelay);
  });

  test('recents are unique, newest first and capped', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    for (var i = 0; i < 12; i++) {
      await preferences.recordPlayed('effect-$i');
    }
    await preferences.recordPlayed('effect-5');
    expect(preferences.recents.first, 'effect-5');
    expect(preferences.recents, hasLength(PreferencesController.maxRecents));
    expect(preferences.recents.where((id) => id == 'effect-5'), hasLength(1));
  });

  test('everything survives a restart', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    await first.toggleFavorite('ocean');
    await first.recordPlayed('disco');
    await first.setLastTarget('area:123');
    await first.setDefaultControls(
      const EffectControls(brightness: 0.4, intensity: 0.6, speed: 2),
    );
    await first.setSoftFlashes(true);
    await first.setFlashWarningShown(true);
    await first.setVariant('aurora', 'rose_gold');
    await first.setVariant('ocean', 'lagoon');
    await first.setVariant('ocean', null);
    await first.setLightExcluded('r1', 'l2', true);
    await first.setLightExcluded('r1', 'l3', true);
    await first.setLightExcluded('r1', 'l2', false);
    await first.setMusicSource(MusicSource.phoneAudio);
    await first.saveUserScene(const UserScene(
      id: 'user:1',
      name: 'Mine',
      colors: ['#FF0000', '#00FF00', '#0000FF'],
      motion: SceneMotion.flicker,
    ));
    await first.savePlaylist(const Playlist(
      id: 'p1',
      name: 'Evening',
      effectIds: ['ocean', 'user:1'],
      each: Duration(minutes: 5),
      shuffle: true,
    ));

    final second = PreferencesController(store: store);
    await second.load();
    expect(second.musicSource, MusicSource.phoneAudio);
    expect(second.userScenes.single.colors, hasLength(3));
    expect(second.userScenes.single.motion, SceneMotion.flicker);
    final playlist = second.playlists.single;
    expect(playlist.name, 'Evening');
    expect(playlist.effectIds, ['ocean', 'user:1']);
    expect(playlist.each, const Duration(minutes: 5));
    expect(playlist.shuffle, isTrue);

    // Deleting the scene takes it out of the playlist too.
    await second.deleteUserScene('user:1');
    expect(second.userScenes, isEmpty);
    expect(second.playlists.single.effectIds, ['ocean']);
    expect(second.softFlashes, isTrue);
    expect(second.flashWarningShown, isTrue);
    expect(second.variantOf('aurora'), 'rose_gold');
    expect(second.variantOf('ocean'), isNull);
    expect(second.excludedLights('r1'), ['l3']);
    expect(second.excludedLights('r2'), isEmpty);
    expect(second.favorites, ['ocean']);
    expect(second.recents, ['disco']);
    expect(second.lastTarget, 'area:123');
    expect(second.defaultControls.brightness, 0.4);
    expect(second.defaultControls.intensity, 0.6);
    expect(second.defaultControls.speed, 2);
  });

  test('the home keeps some features first, in order, and hides others',
      () async {
    final store = InMemoryKeyValueStore();
    final preferences = PreferencesController(store: store);
    for (final id in ['bedtime', 'cinema', 'moon']) {
      expect(await preferences.setPinned(id, true), isTrue);
    }
    await preferences.setHidden('nfcStickers', true);
    await preferences.movePinned('moon', 'bedtime');
    expect(preferences.homePinned, ['moon', 'bedtime', 'cinema']);
    await preferences.movePinned('moon', 'cinema');
    expect(preferences.homePinned, ['bedtime', 'cinema', 'moon']);

    final again = PreferencesController(store: store);
    await again.load();
    expect(again.homePinned, ['bedtime', 'cinema', 'moon']);
    expect(again.homeHidden, {'nfcStickers'});

    // Kept first after being hidden: it shows again.
    await again.setPinned('nfcStickers', true);
    expect(again.homeHidden, isEmpty);
    for (var i = again.homePinned.length;
        i < PreferencesController.maxPinned;
        i++) {
      await again.setPinned('f$i', true);
    }
    expect(await again.setPinned('one more', true), isFalse);
    expect(await again.setPinned('moon', true), isTrue,
        reason: 'already there');
    expect(again.homePinned, hasLength(PreferencesController.maxPinned));

    await again.resetHome();
    expect(again.homePinned, isEmpty);
  });

  test('dreams are kept per child, newest first, and read back', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    await first.saveDream(Dream.told(
        id: 'd1', child: '', date: DateTime(2026, 10, 26, 7), words: 'snow'));
    await first.saveDream(Dream.told(
        id: 'd2', child: '', date: DateTime(2026, 10, 27, 7), words: 'qwerty'));
    await first.saveDream(Dream.told(
        id: 'd3', child: 'c2', date: DateTime(2026, 10, 27, 7), words: 'fire'));
    expect([for (final d in first.dreamsOf('')) d.id], ['d2', 'd1']);
    expect(first.dreamsOf('')[0].colors, Dream.dreamy,
        reason: 'no known word: dreamy colours');

    final second = PreferencesController(store: store);
    await second.load();
    expect(second.dreamsOf('c2').single.words, 'fire');
    expect(second.dreamsOf('c2').single.motion, SceneMotion.flicker);
    await second.deleteDream('d1');
    expect([for (final d in second.dreamsOf('')) d.id], ['d2']);
    expect(Dream.fromJson({'id': 'x'}), isNull);
  });

  test('bedtimes are kept per child, one per evening', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    first.recordBedtime(DateTime(2026, 10, 26, 20, 40));
    first.recordBedtime(DateTime(2026, 10, 26, 21, 5));
    first.recordBedtime(DateTime(2026, 10, 28, 0, 20));
    first.recordBedtime(DateTime(2026, 10, 27, 20, 30), child: 'c2');
    expect(first.bedtimesOf(''), [
      DateTime(2026, 10, 26, 21, 5),
      DateTime(2026, 10, 28, 0, 20),
    ]);
    await Future<void>.delayed(Duration.zero);

    final second = PreferencesController(store: store);
    await second.load();
    expect(second.bedtimesOf('c2'), [DateTime(2026, 10, 27, 20, 30)]);
    expect(second.bedtimesOf(''), hasLength(2));
  });

  test('the games remember their best and the language chosen', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    expect(first.recordCountingScore(4), isTrue);
    expect(first.recordCountingScore(3), isFalse);
    expect(first.recordPianoEcho(5), isTrue);
    expect(first.recordPianoEcho(4), isFalse);
    await first.setLearnLanguage('fr');
    expect(first.kidsActivities, isNull);
    await first.setKidsActivities(['piano']);
    expect(first.napMinutes, isNull);
    expect(first.teethTune, isTrue);
    await first.setNapMinutes(90);
    await first.setGoalTeam('brazil');
    await first.setToothFairy((child: 'c1', at: DateTime(2026, 10, 28, 6)));
    expect(first.speechVoiceFor('it-IT'), isNull);
    await first.setSpeechVoice('it-IT', 'com.apple.voice.enhanced.it-IT.Luca');
    await first.setSpeechVoice('de-DE', 'de-de-x-deb-local');
    await first.setSpeechVoice('de-DE', null);
    await first.setNoiseLimit('quiet');
    await first.setTeethTune(false);

    final second = PreferencesController(store: store);
    await second.load();
    expect(second.countingBest, 4);
    expect(second.learnLanguage, 'fr');
    expect(second.kidsActivities, ['piano']);
    expect(second.napMinutes, 90);
    expect(second.goalTeam, 'brazil');
    expect(second.toothFairy?.child, 'c1');
    expect(second.toothFairy?.at, DateTime(2026, 10, 28, 6));
    expect(
        second.speechVoices, {'it-IT': 'com.apple.voice.enhanced.it-IT.Luca'},
        reason: 'German went back to the automatic voice');
    expect(second.noiseLimit, 'quiet');
    expect(second.teethTune, isFalse);
    expect(second.pianoEchoBest, 5);
  });

  test('corrupt data is ignored', () async {
    final store = InMemoryKeyValueStore()
      ..values['lumifx.preferences.v1'] = '{not json';
    final preferences = PreferencesController(store: store);
    await preferences.load();
    expect(preferences.favorites, isEmpty);
  });

  test('what cannot be understood is put aside, not written over', () async {
    const broken = '{"favorites":["ocean"],"children":[{';
    final store = InMemoryKeyValueStore()
      ..values['lumifx.preferences.v1'] = broken;
    final preferences = PreferencesController(store: store);
    await preferences.load();
    await preferences.toggleFavorite('aurora');
    expect(store.values[PreferencesController.brokenKey], broken);
    expect(store.values['lumifx.preferences.v1'], contains('aurora'));
  });

  test('a value of the wrong kind costs that value only', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    await first.toggleFavorite('ocean');
    await first.addChild('Mia');
    await first.setKidsLocked(true);
    final json = jsonDecode(store.values['lumifx.preferences.v1']!) as Map;
    for (final key in json.keys.toList()) {
      if (['favorites', 'children', 'kidsLocked'].contains(key)) {
        continue;
      }
      final second = PreferencesController(
          store: InMemoryKeyValueStore()
            ..values['lumifx.preferences.v1'] = jsonEncode({
              ...json,
              key: json[key] is String ? 42 : 'nonsense',
            }));
      await second.load();
      expect(second.favorites, ['ocean'], reason: '$key');
      expect(second.children.single.name, 'Mia', reason: '$key');
      expect(second.kidsLocked, isTrue, reason: '$key');
    }
  });

  test('a store that cannot be read is tried again, never written over',
      () async {
    final store = _FailingStore(2)
      ..values['lumifx.preferences.v1'] = '{"favorites":["ocean"]}';
    final lucky = PreferencesController(store: store);
    await lucky.load();
    expect(lucky.favorites, ['ocean'], reason: 'the third time it answers');

    store.failures = 99;
    final unlucky = PreferencesController(store: store);
    await unlucky.load();
    expect(unlucky.isLoaded, isTrue);
    expect(unlucky.isFirstRun, isFalse);
    await unlucky.toggleFavorite('aurora');
    expect(unlucky.favorites, ['aurora'], reason: 'works for this session');
    expect(store.values['lumifx.preferences.v1'], '{"favorites":["ocean"]}');
  });

  test('the phone\'s own mark is random and stays the same', () async {
    final store = InMemoryKeyValueStore();
    final first = PreferencesController(store: store);
    await first.load();
    final id = first.phoneId;
    expect(id, matches(RegExp(r'^[0-9a-z]{6}$')));
    await Future<void>.delayed(Duration.zero);
    final second = PreferencesController(store: store);
    await second.load();
    expect(second.phoneId, id);
    expect(PreferencesController(store: InMemoryKeyValueStore()).phoneId,
        isNot(id));
  });

  test('the countdown there is no room for is refused, none is lost', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    Countdown at(int i) =>
        Countdown(id: 'c$i', name: 'Trip $i', date: DateTime(2027, 1, 1 + i));
    for (var i = 0; i < Countdown.maxCountdowns; i++) {
      expect(await preferences.saveCountdown(at(i)), isTrue);
    }
    expect(await preferences.saveCountdown(at(99)), isFalse);
    expect(preferences.countdowns, hasLength(Countdown.maxCountdowns));
    expect(preferences.countdowns.first.name, 'Trip 0');
    expect(await preferences.saveCountdown(at(3)), isTrue, reason: 'an edit');
  });

  test('a routine left without steps has all of them again', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    final step = await preferences.addCustomStep('Violin', 0, '#FF0000');
    await preferences.setRoutineSteps('evening', ['custom:${step!.id}']);
    expect(preferences.routineSteps('evening'), hasLength(1));
    await preferences.removeCustomStep(step.id);
    expect(preferences.routineSteps('evening'), isNull);
  });

  test('a dream told at length is cut, not lost', () {
    final dream = Dream.fromJson({
      ...Dream.told(id: 'd', child: '', date: DateTime(2026), words: 'x')
          .toJson(),
      'words': '\u{1F98A}' * (Dream.maxWords + 10),
    })!;
    expect(dream.words.runes, hasLength(Dream.maxWords));
    expect(dream.words.runes.every((r) => r == 0x1F98A), isTrue,
        reason: 'no half character at the cut');
  });

  test('a change while loading never wipes what was saved', () async {
    final store = _SlowStore();
    final first = PreferencesController(store: store);
    await first.load();
    await first.toggleFavorite('ocean');
    await first.addChild('Mia');
    await first.setKidsLocked(true);

    // The next start: the read is slow and something changes meanwhile.
    final second = PreferencesController(store: store);
    store.hold();
    final loading = second.load();
    await second.toggleFavorite('fireplace');
    expect(store.values.values.single, contains('ocean'),
        reason: 'nothing written while loading');
    store.release();
    await loading;
    await Future<void>.delayed(Duration.zero);

    final third = PreferencesController(store: store);
    await third.load();
    expect(third.favorites, contains('ocean'));
    expect(third.children.map((c) => c.name), contains('Mia'));
    expect(third.kidsLocked, isTrue);
  });

  test('a finger on a slider is not written down at every step', () async {
    final store = _CountingStore();
    final preferences = PreferencesController(store: store);
    await preferences.load();
    store.writes = 0;
    late Future<void> last;
    for (var i = 1; i <= 60; i++) {
      last = preferences.setSoundVolume(i / 60);
    }
    await last;
    expect(store.writes, lessThanOrEqualTo(2));
    final again = PreferencesController(store: store);
    await again.load();
    expect(again.soundVolume, 1);
  });

  test('a story of ones own deleted is no longer the one for bedtime',
      () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    final story =
        UserStory(id: 'story:1', name: 'Mine', colors: ['#FF8800', '#220044']);
    await preferences.saveUserStory(story);
    await preferences.setBedtime(story: story.id);
    await preferences.deleteUserStory(story.id);
    expect(preferences.bedtimeStory, PreferencesController.defaultBedtimeStory);
  });
}

class _CountingStore extends InMemoryKeyValueStore {
  int writes = 0;

  @override
  Future<void> write(String key, String value) async {
    writes++;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await super.write(key, value);
  }
}

class _FailingStore extends InMemoryKeyValueStore {
  _FailingStore(this.failures);

  /// How many reads still fail.
  int failures;

  @override
  Future<String?> read(String key) async {
    if (failures > 0) {
      failures--;
      throw StateError('the disk is busy');
    }
    return values[key];
  }
}

class _SlowStore extends InMemoryKeyValueStore {
  Completer<void>? _gate;

  void hold() => _gate = Completer<void>();
  void release() => _gate?.complete();

  @override
  Future<String?> read(String key) async {
    final value = values[key];
    await _gate?.future;
    return value;
  }
}
