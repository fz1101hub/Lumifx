import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';
import 'package:lumifx/src/features/backup/backup_file.dart';
import 'package:lumifx/src/features/bedtime/dream_diary.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_scene.dart';

/// The phone's storage, which may not answer.
class _Store extends InMemoryKeyValueStore {
  bool reads = true;
  bool writes = true;

  @override
  Future<String?> read(String key) =>
      reads ? super.read(key) : Future.error(StateError('no answer'));

  @override
  Future<void> write(String key, String value) =>
      writes ? super.write(key, value) : Future.error(StateError('full'));
}

void main() {
  late Directory temp;
  final made = DateTime(2026, 12, 26, 10, 30);

  setUp(() => temp = Directory.systemTemp.createTempSync('lumifx_backup'));
  tearDown(() => temp.deleteSync(recursive: true));

  Matcher fails(BackupProblem problem) => throwsA(
      isA<BackupException>().having((e) => e.problem, 'problem', problem));

  Future<String> write({
    String? password,
    Map<String, Object?> preferences = const {
      'favorites': ['aurora'],
    },
    Map<String, List<int>> recordings = const {},
  }) async {
    final path = '${temp.path}/b.lumifx';
    await BackupFile.write(
      path,
      preferences: preferences,
      recordings: {
        for (final (i, MapEntry(:key, :value)) in recordings.entries.indexed)
          key: (File('${temp.path}/$i')..writeAsBytesSync(value)).path,
      },
      password: password,
      made: made,
      iterations: 10,
    );
    return path;
  }

  test('a backup brings back what was saved, recordings too', () async {
    final path = await write(recordings: {
      'user_1/5.m4a': [1, 2, 3],
      'dream_a/0.m4a': List.filled(100000, 7),
    });
    expect(await BackupFile.isSealed(path), isFalse);
    final to = '${temp.path}/out';
    final back = await BackupFile.read(path, folder: to);
    expect(back.made, made);
    expect(back.preferences, {
      'favorites': ['aurora'],
    });
    expect(back.recordings, 2);
    expect(File('$to/user_1/5.m4a').readAsBytesSync(), [1, 2, 3]);
    expect(File('$to/dream_a/0.m4a').lengthSync(), 100000);
  });

  test('with a password only those who know it read the file', () async {
    final path = await write(
      password: 'correct horse',
      preferences: {'name': 'Mia'},
      recordings: {'user_1/5.m4a': utf8.encode('my voice, my voice')},
    );
    expect(await BackupFile.isSealed(path), isTrue);
    expect(latin1.decode(File(path).readAsBytesSync()),
        isNot(contains('my voice')));
    await expectLater(
        BackupFile.read(path), fails(BackupProblem.wrongPassword));
    await expectLater(BackupFile.read(path, password: 'wrong horse'),
        fails(BackupProblem.wrongPassword));
    final back = await BackupFile.read(path, password: 'correct horse');
    expect(back.preferences, {'name': 'Mia'});
    expect(back.recordings, 1);
  });

  test('the password becomes a key as the standard says', () {
    // PBKDF2-HMAC-SHA256: RFC 7914, section 11 (first 32 bytes).
    String hex(List<int> bytes) =>
        [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
    expect(
        hex(BackupFile.keyOf(
            'passwd', Uint8List.fromList(utf8.encode('salt')), 1)),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc');
    expect(
        hex(BackupFile.keyOf(
            'Password', Uint8List.fromList(utf8.encode('NaCl')), 80000)),
        '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56');
  });

  test('a file cut short, changed or of another kind is refused', () async {
    for (final password in [null, 'correct horse']) {
      final path = await write(password: password, recordings: {
        'user_1/5.m4a': [1, 2, 3],
      });
      final bytes = File(path).readAsBytesSync();
      Future<BackupContents> read(List<int> content) {
        File(path).writeAsBytesSync(content);
        return BackupFile.read(path, password: password);
      }

      await read(bytes);
      // Without its end, and in the middle of an entry.
      for (final cut in [bytes.length - 1, bytes.length - 40]) {
        await expectLater(
            read(bytes.sublist(0, cut)), fails(BackupProblem.damaged));
      }
      await expectLater(
          read([...latin1.encode('LUMIFX-BACKUP/2\n'), ...bytes.skip(16)]),
          fails(BackupProblem.newer));
      await expectLater(read(utf8.encode('A shopping list, not a backup')),
          fails(BackupProblem.notABackup));
      await expectLater(read(const []), fails(BackupProblem.notABackup));
      if (password != null) {
        final changed = Uint8List.fromList(bytes)..[bytes.length - 60] ^= 1;
        await expectLater(read(changed), fails(BackupProblem.damaged));
      }
    }
  });

  test('a recording cannot be written outside its folder', () async {
    // As only someone else's program would write it.
    final path = '${temp.path}/evil.lumifx';
    List<int> entry(String name, List<int> content) {
      final label = utf8.encode(name);
      Uint8List number(int n) =>
          Uint8List(4)..buffer.asByteData().setUint32(0, n);
      return [
        ...number(4 + label.length + content.length),
        ...number(label.length),
        ...label,
        ...content,
      ];
    }

    File(path).writeAsBytesSync([
      ...latin1.encode('LUMIFX-BACKUP/1\n'),
      0,
      ...entry(
          'lumifx.json',
          zlib.encode(utf8.encode(jsonEncode({
            'made': made.toIso8601String(),
            'preferences': <String, Object?>{},
          })))),
      ...entry('voice/../../escaped/1.m4a', [1]),
      ...entry('voice//1.m4a', [1]),
      ...entry('end', utf8.encode('3')),
    ]);
    final back = await BackupFile.read(path, folder: '${temp.path}/a/b/c');
    expect(back.recordings, 0);
    expect(Directory('${temp.path}/a').existsSync(), isFalse);
    expect(Directory('${temp.path}/escaped').existsSync(), isFalse);
  });

  test('preferences come back whole, but for what is this phone\'s', () async {
    final old = PreferencesController(store: InMemoryKeyValueStore());
    await old.load();
    await old.addChild('Mia');
    final leo = await old.addChild('Leo');
    old.earnStar('2026-12-24:evening');
    await old.toggleFavorite('aurora');
    await old.setSoundDelay(const Duration(milliseconds: 180));
    await old.setBedtime(story: 'counting_sheep', storyMinutes: 15);
    await old.setPinned('cinema', true);
    await old.saveUserScene(const UserScene(
        id: 'user:1', name: 'Corner', colors: ['#FFAA00', '#FFFFFF']));
    await old.saveDream(Dream.told(
        id: 'd1',
        child: leo,
        date: DateTime(2026, 12, 24, 7),
        words: 'A blue whale'));
    await old.setKidsLocked(true);
    final backup = old.exportAll();
    expect(backup.keys, isNot(contains('phoneId')));
    expect(backup.keys, isNot(contains('homeAway')));
    expect(backup.keys, isNot(contains('kidsLocked')));

    final store = InMemoryKeyValueStore();
    final phone = PreferencesController(store: store);
    await phone.load();
    final mark = phone.phoneId;
    await phone.toggleFavorite('fireplace');
    await phone.addChild('Someone');
    await phone.restoreAll(backup);
    expect(phone.exportAll(), backup);
    expect(phone.favorites, ['aurora']);
    expect([for (final c in phone.children) c.name], ['Mia', 'Leo']);
    expect(phone.starsOf(leo), {'2026-12-24:evening'});
    expect(phone.dreamsOf(leo).single.words, 'A blue whale');
    expect(phone.kidsLocked, isFalse);
    expect(phone.phoneId, mark);

    // And it is saved.
    final again = PreferencesController(store: store);
    await again.load();
    expect(again.exportAll(), backup);
  });

  test('a backup that makes no sense changes nothing', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.load();
    await preferences.toggleFavorite('fireplace');
    final before = preferences.exportAll();
    await expectLater(
        preferences.restoreAll({'favorites': Object()}), throwsA(anything));
    expect(preferences.exportAll(), before);
  });

  test('a backup the phone cannot keep changes nothing, and says so', () async {
    final store = _Store();
    final preferences = PreferencesController(store: store);
    await preferences.load();
    await preferences.toggleFavorite('fireplace');
    final before = preferences.exportAll();
    final kept = store.values[PreferencesController.storageKey];
    store.writes = false;
    await expectLater(
        preferences.restoreAll(const {
          'favorites': ['aurora'],
        }),
        throwsStateError);
    expect(preferences.exportAll(), before);
    expect(store.values[PreferencesController.storageKey], kept);

    // And what is kept later is kept.
    store.writes = true;
    await preferences.toggleFavorite('ocean');
    expect(store.values[PreferencesController.storageKey],
        allOf(contains('fireplace'), contains('ocean')));
  });

  test('restored after a launch that could read nothing, it is there to stay',
      () async {
    final store = _Store()..reads = false;
    final preferences = PreferencesController(store: store);
    await preferences.load();
    await preferences.toggleFavorite('fireplace');
    expect(store.values, isEmpty, reason: 'nothing over what was not read');
    await preferences.restoreAll(const {
      'favorites': ['aurora'],
    });
    store.reads = true;
    final next = PreferencesController(store: store);
    await next.load();
    expect(next.favorites, ['aurora']);
  });

  test('the recordings of a backup take the place of those here', () async {
    final voices =
        FileVoiceRecordings(() async => Directory('${temp.path}/voices'));
    File(await voices.newPath('user:1', 3)).writeAsBytesSync([1]);
    voices.saved('user:1', 3);
    expect(voices.files.keys, ['user_1/3.m4a']);
    expect(File(voices.files.values.single).existsSync(), isTrue);

    final folder = (await voices.newFolder())!;
    File('${folder.path}/user_2/9.m4a')
      ..createSync(recursive: true)
      ..writeAsBytesSync([2]);
    expect((await voices.newFolder())!.path, isNot(folder.path));
    await expectLater(
        voices.replaceAll(folder, and: () async => throw StateError('full')),
        throwsStateError);
    expect(File(voices.pathOf('user:1', 3)!).readAsBytesSync(), [1]);
    var rest = false;
    await voices.replaceAll(folder, and: () async => rest = true);
    expect(rest, isTrue);
    expect(voices.pathOf('user:1', 3), isNull);
    expect(File(voices.pathOf('user:2', 9)!).readAsBytesSync(), [2]);
    expect([for (final f in temp.listSync()) f.uri.pathSegments.last],
        isNot(contains('voices.old')));
    expect(Directory('${temp.path}/voices.old').existsSync(), isFalse);
    expect(folder.existsSync(), isFalse);

    // Closed halfway, the app finds those from before at its next launch,
    // and leaves nothing behind.
    Directory('${temp.path}/voices').renameSync('${temp.path}/voices.old');
    Directory('${temp.path}/voices.new123').createSync();
    final next =
        FileVoiceRecordings(() async => Directory('${temp.path}/voices'));
    await next.load();
    expect(next.files.keys, ['user_2/9.m4a']);
    expect(
        temp.listSync().whereType<Directory>().where(
            (d) => d.path.contains('voices.') || d.path.contains('voices.new')),
        isEmpty);
  });
}
