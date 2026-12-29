import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Where a photo comes from.
enum PhotoSource { gallery, camera }

/// The photo could not be opened: no permission, no camera, or a file the
/// phone cannot read.
class PhotoUnavailable implements Exception {
  const PhotoUnavailable(this.reason);

  final Object reason;

  @override
  String toString() => 'PhotoUnavailable: $reason';
}

/// Lets the user choose a photo or take one.
abstract interface class PhotoPicker {
  /// The photo's bytes, no larger than [side] (enough, by default, to read
  /// its colours); null when the user changes their mind. Throws
  /// [PhotoUnavailable].
  Future<Uint8List?> pick(PhotoSource source, {double side = 512});
}

/// For platforms and tests without photos.
class NoPhotoPicker implements PhotoPicker {
  const NoPhotoPicker();

  @override
  Future<Uint8List?> pick(PhotoSource source, {double side = 512}) async =>
      null;
}

/// The system's photo picker and camera. The photo stays on the phone;
/// the copies the picker makes in the app's temporary folder (on Android
/// the whole photo, then a small one) are deleted once its colours are
/// read.
class PluginPhotoPicker implements PhotoPicker {
  PluginPhotoPicker();

  final _picker = ImagePicker();

  @override
  Future<Uint8List?> pick(PhotoSource source, {double side = 512}) async {
    try {
      final file = await _picker.pickImage(
        source: switch (source) {
          PhotoSource.gallery => ImageSource.gallery,
          PhotoSource.camera => ImageSource.camera,
        },
        maxWidth: side,
        maxHeight: side,
        imageQuality: side > 512 ? 82 : null,
        requestFullMetadata: false,
      );
      if (file == null) {
        return null;
      }
      try {
        return await file.readAsBytes();
      } finally {
        await _discard(file.path);
      }
    } on Object catch (error) {
      throw PhotoUnavailable(error);
    }
  }

  static Future<void> _discard(String path) async {
    try {
      final temporary = await getTemporaryDirectory();
      await discardPickedCopy(path, temporary);
      await discardPickedOriginal(path, temporary);
    } on Object {
      // No temporary folder to compare with: the copy is left to the
      // system, which clears its cache anyway.
    }
  }
}

/// Deletes the picker's copy at [path] when it lies in the app's own
/// [temporary] folder; a photo anywhere else (the gallery's own file) is
/// never touched.
@visibleForTesting
Future<void> discardPickedCopy(String path, Directory temporary) async {
  try {
    final file = File(path);
    final folder = temporary.resolveSymbolicLinksSync();
    final copy = file.resolveSymbolicLinksSync();
    if (copy.startsWith('$folder${Platform.pathSeparator}')) {
      await file.delete();
    }
  } on Object {
    // Gone already, or never ours: the system clears its cache anyway.
  }
}

/// Deletes the whole photo Android's picker copied to `<temporary>/<uuid>/`
/// before making the small one at [scaledPath] (`scaled_<name>`), which is
/// the only one it hands over.
@visibleForTesting
Future<void> discardPickedOriginal(
    String scaledPath, Directory temporary) async {
  final scaled = scaledPath.split(Platform.pathSeparator).last;
  if (!scaled.startsWith('scaled_')) {
    return;
  }
  final name = scaled.substring('scaled_'.length);
  await for (final entry in temporary.list(followLinks: false)) {
    if (entry is! Directory ||
        !_uuid.hasMatch(entry.path.split(Platform.pathSeparator).last)) {
      continue;
    }
    final original = File('${entry.path}${Platform.pathSeparator}$name');
    if (original.existsSync()) {
      await original.delete();
      if (entry.listSync().isEmpty) {
        await entry.delete();
      }
    }
  }
}

final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false);
