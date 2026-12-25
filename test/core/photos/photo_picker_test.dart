import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/photos/photo_picker.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('lumifx_photos'));
  tearDown(() => root.deleteSync(recursive: true));

  test('the picker\'s copy in the temporary folder is deleted', () async {
    final temporary = Directory('${root.path}/cache')..createSync();
    final copy = File('${temporary.path}/image_picker_1.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    await discardPickedCopy(copy.path, temporary);
    expect(copy.existsSync(), isFalse);
  });

  test('a photo outside the temporary folder is left alone', () async {
    final temporary = Directory('${root.path}/cache')..createSync();
    // A folder whose name only starts like the temporary one's.
    final gallery = Directory('${root.path}/cache-gallery')..createSync();
    final photo = File('${gallery.path}/holiday.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    await discardPickedCopy(photo.path, temporary);
    expect(photo.existsSync(), isTrue);

    // Already gone: nothing to do, and nothing thrown.
    await discardPickedCopy('${temporary.path}/missing.jpg', temporary);
  });

  test('the whole photo the picker copied goes with the small one', () async {
    final temporary = Directory('${root.path}/cache')..createSync();
    final folder =
        Directory('${temporary.path}/0b0e7a66-2c1d-4a64-9c58-6f7a0c7f1a11')
          ..createSync();
    final whole = File('${folder.path}/holiday.jpg')..writeAsBytesSync([1]);
    final another = Directory('${temporary.path}/other')..createSync();
    final kept = File('${another.path}/holiday.jpg')..writeAsBytesSync([1]);
    await discardPickedOriginal(
        '${temporary.path}/scaled_holiday.jpg', temporary);
    expect(whole.existsSync(), isFalse);
    expect(folder.existsSync(), isFalse);
    expect(kept.existsSync(), isTrue, reason: 'not one of the picker\'s');
  });
}
