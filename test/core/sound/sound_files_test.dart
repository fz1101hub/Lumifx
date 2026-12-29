import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/sound/sound_files.dart';

Uint8List _one() => Uint8List.fromList([1]);
Uint8List _two() => Uint8List.fromList([2]);
Uint8List _none() => throw StateError('no room');

void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('lumifx_sound_files');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('a sound is made once, and again by the next version of the app',
      () async {
    final sounds = Directory('${folder.path}/sounds');
    final before = SoundFiles(sounds, version: '41');
    final path = await before.of('show_neon_x1', _one);
    expect(File(path).readAsBytesSync(), [1]);
    expect(await before.of('show_neon_x1', _two), path);
    expect(
        await SoundFiles(sounds, version: '41').of('show_neon_x1', _two), path);
    expect(File(path).readAsBytesSync(), [1]);

    final after = SoundFiles(sounds, version: '42');
    expect(File(await after.of('show_neon_x1', _two)).readAsBytesSync(), [2]);
    expect(sounds.listSync(), hasLength(1), reason: 'the old one made room');
  });

  test('one that could not be made is tried again', () async {
    final files = SoundFiles(folder, version: '1');
    await expectLater(files.of('rain', _none), throwsStateError);
    expect(folder.listSync(), isEmpty);
    expect(File(await files.of('rain', _one)).existsSync(), isTrue);
  });

  test('one the phone has cleared away is made again', () async {
    final files = SoundFiles(folder, version: '1');
    File(await files.of('rain', _one)).deleteSync();
    expect(File(await files.of('rain', _two)).readAsBytesSync(), [2]);
  });
}
