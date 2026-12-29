import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// The WAV files of the sounds, each made once and kept in [folder] for as
/// long as the app is of the same [version]: another one may make the same
/// piece differently.
class SoundFiles {
  SoundFiles(this.folder, {required this.version});

  final Directory folder;
  final String version;

  final _files = <String, Future<String>>{};
  late final Future<void> _tidied = _tidy();

  /// The file of [name], made by [render] (in an isolate) the first time.
  /// Written under another name and renamed, so an app killed mid-write
  /// never leaves half a file; a failure is not remembered, so the next
  /// play tries again, nor is a file the phone has cleared away since.
  Future<String> of(String name, Uint8List Function() render) async {
    if (_files[name] case final made?) {
      final path = await made;
      if (File(path).existsSync()) {
        return path;
      }
      if (identical(_files[name], made)) {
        unawaited(_files.remove(name));
      }
    }
    return _made(name, render);
  }

  Future<String> _made(String name, Uint8List Function() render) =>
      _files[name] ??= () async {
        await _tidied;
        final file = File('${folder.path}/${version}_$name.wav');
        if (!file.existsSync()) {
          folder.createSync(recursive: true);
          final bytes = await _rendered(render);
          final partial = File('${file.path}.part');
          await partial.writeAsBytes(bytes, flush: true);
          await partial.rename(file.path);
        }
        return file.path;
      }()
          .catchError((Object error) {
        _files.remove(name);
        throw error;
      });

  // Apart from [of]: an isolate takes along all that is around what it runs.
  static Future<Uint8List> _rendered(Uint8List Function() render) =>
      compute((_) => render(), null);

  /// Another version's sounds make room.
  Future<void> _tidy() async {
    try {
      await for (final file in folder.list()) {
        if (!file.uri.pathSegments.last.startsWith('${version}_')) {
          await file.delete();
        }
      }
    } on FileSystemException {
      // No folder yet, or one the phone is clearing itself.
    }
  }
}
