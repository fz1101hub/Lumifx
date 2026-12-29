import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';
import 'package:lumifx/src/features/backup/backup_file.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/surprises.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';

void main() {
  test('surprises are kept, and go with their countdown', () async {
    final store = InMemoryKeyValueStore();
    final preferences = PreferencesController(store: store);
    await preferences.load();
    await preferences.saveCountdown(
        Countdown(id: 'c1', name: 'The sea', date: DateTime(2026, 8)));
    await preferences.setSurpriseDays('c1', 10);
    await preferences.setSurpriseNote('c1', 3, 'Pack your bucket!');
    await preferences.setSurpriseNote('c1', 2, '');
    await preferences.setSurpriseNote('c1', 1, 'x' * 1000);
    await preferences.openSurprise('c1', 9);
    await preferences.setSurpriseNote(SurpriseCalendar.adventId, 24, 'Ho ho!');

    final next = PreferencesController(store: store);
    await next.load();
    final sea = next.surprisesOf('c1')!;
    expect(sea.days, 10);
    expect(sea.opened, {9});
    expect(sea.notes[3], 'Pack your bucket!');
    expect(sea.notes[2], '');
    expect(sea.notes[1], hasLength(SurpriseCalendar.maxText));
    await next.setSurpriseNote('c1', 2, null);
    expect(next.surprisesOf('c1')!.notes.keys, unorderedEquals([3, 1]));

    await next.deleteCountdown('c1');
    expect(next.surprisesOf('c1'), isNull);
    expect(next.surpriseCalendars, [SurpriseCalendar.adventId]);
    await next.deleteSurprises(SurpriseCalendar.adventId);
    expect(next.surpriseCalendars, isEmpty);
  });

  test('a stored calendar with nonsense in it is made sane', () {
    final calendar = SurpriseCalendar.fromJson(const {
      'days': 400,
      'opened': [1, 'x', -3, 25, 24],
      'notes': {'2': 'two', 'x': 'no', '99': 'no', '3': 4},
    })!;
    expect(calendar.days, 7);
    expect(calendar.opened, {1, 24});
    expect(calendar.notes, {2: 'two'});
    expect(SurpriseCalendar.fromJson('no'), isNull);
    // Never half an emoji.
    expect(SurpriseCalendar.cut('🎁' * 300).runes,
        hasLength(SurpriseCalendar.maxText));
  });

  group('photos', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('lumifx_photos'));
    tearDown(() => temp.deleteSync(recursive: true));

    FileVoiceRecordings files(String name) =>
        FileVoiceRecordings(() async => Directory('${temp.path}/$name'));

    test('are kept beside the voices, one a day, and go with them', () async {
      final voices = files('voices');
      const id = 'surprise_c1';
      expect(voices.photoOf(id, 3), isNull);
      await voices.savePhoto(id, 3, Uint8List.fromList([1, 2]));
      final first = voices.photoOf(id, 3)!;
      await voices.savePhoto(id, 3, Uint8List.fromList([3]));
      final second = voices.photoOf(id, 3)!;
      // A new name, so that no cached picture is shown for it.
      expect(second, isNot(first));
      expect(File(first).existsSync(), isFalse);
      File(await voices.newPath(id, 3)).writeAsBytesSync([9]);
      voices.saved(id, 3);

      // Found again at the next launch.
      final next = files('voices');
      await next.load();
      expect(File(next.photoOf(id, 3)!).readAsBytesSync(), [3]);
      expect(next.pathOf(id, 3), isNotNull);
      expect(next.files.keys,
          unorderedEquals(['surprise_c1/3.m4a', 'surprise_c1/3.jpg']));

      await next.deletePhoto(id, 3);
      expect(next.photoOf(id, 3), isNull);
      expect(File(second).existsSync(), isFalse);
      await next.savePhoto(id, 1, Uint8List.fromList([4]));
      await next.deleteStory(id);
      expect(next.photoOf(id, 1), isNull);
      expect(next.files, isEmpty);
    });

    test('are in the backup and come back from it', () async {
      final voices = files('voices');
      await voices.savePhoto('surprise_advent', 24, Uint8List.fromList([7, 8]));
      final path = '${temp.path}/b.lumifx';
      await BackupFile.write(path,
          preferences: const {},
          recordings: voices.files,
          made: DateTime(2026, 12),
          iterations: 10);
      final other = files('other');
      final folder = (await other.newFolder())!;
      final back = await BackupFile.read(path, folder: folder.path);
      expect(back.photos, 1);
      expect(back.recordings, 0);
      await other.replaceAll(folder, and: () async {});
      expect(File(other.photoOf('surprise_advent', 24)!).readAsBytesSync(),
          [7, 8]);
    });
  });
}
