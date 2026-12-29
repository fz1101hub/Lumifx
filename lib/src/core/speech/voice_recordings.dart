import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../problems.dart';
import 'speaker.dart';

/// Lines of a user's story read in their own voice: one sound file per
/// moment, keyed by the story and the second the moment comes at. The
/// calendars of surprises keep a voice for each day here too, and beside it
/// a photo. The files stay on the phone.
abstract class VoiceRecordings extends ChangeNotifier {
  /// The most seconds a line may last.
  static const longest = 30;

  Future<void> load();

  /// The file of the line at [at] seconds into [storyId], if recorded.
  String? pathOf(String storyId, int at);

  bool hasAny(String storyId);

  /// Where to record the line at [at]; [saved] makes it count.
  Future<String> newPath(String storyId, int at);

  void saved(String storyId, int at);

  Future<void> delete(String storyId, int at);

  /// The story was edited: each line recorded at a key of [moves] now comes
  /// at its value. Recordings of lines no longer there are deleted.
  Future<void> rearrange(String storyId, Map<int, int> moves);

  Future<void> deleteStory(String storyId);

  /// The file of the photo kept at [at] in [storyId], if any.
  String? photoOf(String storyId, int at) => null;

  /// Keeps [photo] at [at] in [storyId], in place of the one before.
  Future<void> savePhoto(String storyId, int at, Uint8List photo) =>
      Future.error(UnsupportedError('No photos here'));

  Future<void> deletePhoto(String storyId, int at) async {}

  /// Every recording, its place (`<story>/<second>.m4a`) and its file, and
  /// every photo (`<story>/<second>.jpg`).
  Map<String, String> get files;

  /// An empty folder beside the recordings for [replaceAll]; null where
  /// there are none.
  Future<Directory?> newFolder();

  /// Puts the recordings in [folder] in place of all those here, if [and]
  /// (what goes with them) works too: when it throws, those from before
  /// are back.
  Future<void> replaceAll(Directory folder,
      {required Future<void> Function() and});
}

/// For tests and platforms without files.
class NoVoiceRecordings extends VoiceRecordings {
  @override
  Future<void> load() async {}

  @override
  String? pathOf(String storyId, int at) => null;

  @override
  bool hasAny(String storyId) => false;

  @override
  Future<String> newPath(String storyId, int at) =>
      Future.error(UnsupportedError('No recordings here'));

  @override
  void saved(String storyId, int at) {}

  @override
  Future<void> delete(String storyId, int at) async {}

  @override
  Future<void> rearrange(String storyId, Map<int, int> moves) async {}

  @override
  Future<void> deleteStory(String storyId) async {}

  @override
  Map<String, String> get files => const {};

  @override
  Future<Directory?> newFolder() async => null;

  @override
  Future<void> replaceAll(Directory folder,
          {required Future<void> Function() and}) =>
      and();
}

/// Recordings as files under [root]: `<story>/<second>.m4a`.
class FileVoiceRecordings extends VoiceRecordings {
  FileVoiceRecordings([Future<Directory> Function()? root])
      : _root = root ?? _defaultRoot;

  final Future<Directory> Function() _root;
  Directory? _dir;

  /// Story folder name → seconds recorded.
  final _index = <String, Set<int>>{};

  /// The same for the photos, each with its file: a new photo gets a new
  /// name, or the old one would still be shown from the image cache.
  final _photos = <String, Map<int, String>>{};

  static Future<Directory> _defaultRoot() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/voices');

  /// A file-safe name for a story id.
  static String folderOf(String storyId) =>
      storyId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  Future<Directory> _ready() => _opening ??= () async {
        final dir = await _root();
        await _tidy(dir);
        return _dir = dir;
      }()
          .catchError((Object error) {
        _opening = null; // asked again next time
        throw error;
      });
  Future<Directory>? _opening;

  @override
  Future<void> load() async {
    try {
      final dir = await _ready();
      _index.clear();
      _photos.clear();
      if (!dir.existsSync()) {
        return;
      }
      for (final story in dir.listSync().whereType<Directory>()) {
        final name = story.uri.pathSegments.where((s) => s.isNotEmpty).last;
        for (final file in story.listSync().whereType<File>()) {
          final match = RegExp(r'(\d+)\.m4a$').firstMatch(file.path);
          if (match != null && file.lengthSync() > 0) {
            (_index[name] ??= {}).add(int.parse(match.group(1)!));
          }
          final photo = _photoName.firstMatch(file.path);
          if (photo != null && file.lengthSync() > 0) {
            (_photos[name] ??= {})[int.parse(photo.group(1)!)] = file.path;
          }
        }
      }
      notifyListeners();
    } on Object catch (error) {
      noteProblem('Voices', error);
    }
  }

  /// Once per launch: finishes, or undoes, what [replaceAll] was at when
  /// the app was closed.
  static Future<void> _tidy(Directory dir) async {
    try {
      final old = Directory('${dir.path}.old');
      if (old.existsSync() && !dir.existsSync()) {
        await old.rename(dir.path);
      }
      if (!dir.parent.existsSync()) {
        return;
      }
      for (final left in dir.parent.listSync().whereType<Directory>()) {
        if (left.path == old.path || left.path.startsWith('${dir.path}.new')) {
          await left.delete(recursive: true);
        }
      }
    } on FileSystemException catch (error) {
      noteProblem('Voices', error);
    }
  }

  String _path(Directory dir, String storyId, int at) =>
      '${dir.path}/${folderOf(storyId)}/$at.m4a';

  @override
  String? pathOf(String storyId, int at) {
    final dir = _dir;
    if (dir == null || !(_index[folderOf(storyId)]?.contains(at) ?? false)) {
      return null;
    }
    return _path(dir, storyId, at);
  }

  @override
  bool hasAny(String storyId) => _index[folderOf(storyId)]?.isNotEmpty ?? false;

  @override
  Future<String> newPath(String storyId, int at) async {
    final dir = await _ready();
    final folder = Directory('${dir.path}/${folderOf(storyId)}');
    await folder.create(recursive: true);
    return _path(dir, storyId, at);
  }

  @override
  void saved(String storyId, int at) {
    (_index[folderOf(storyId)] ??= {}).add(at);
    notifyListeners();
  }

  @override
  Future<void> delete(String storyId, int at) async {
    final dir = await _ready();
    final file = File(_path(dir, storyId, at));
    if (file.existsSync()) {
      await file.delete();
    }
    _index[folderOf(storyId)]?.remove(at);
    notifyListeners();
  }

  @override
  Future<void> rearrange(String storyId, Map<int, int> moves) async {
    final recorded = _index[folderOf(storyId)];
    if (recorded == null ||
        recorded.every((at) => moves[at] == at && moves.containsKey(at))) {
      return;
    }
    final dir = await _ready();
    // Aside first: two lines may trade places.
    final aside = <int, File>{};
    for (final at in recorded) {
      final file = File(_path(dir, storyId, at));
      final to = moves[at];
      if (!file.existsSync()) {
        continue;
      }
      if (to == null || aside.containsKey(to)) {
        await file.delete();
      } else {
        aside[to] = await file.rename('${file.path}.moving');
      }
    }
    for (final MapEntry(key: to, value: file) in aside.entries) {
      await file.rename(_path(dir, storyId, to));
    }
    _index[folderOf(storyId)] = aside.keys.toSet();
    notifyListeners();
  }

  @override
  Future<void> deleteStory(String storyId) async {
    final dir = await _ready();
    final folder = Directory('${dir.path}/${folderOf(storyId)}');
    if (folder.existsSync()) {
      await folder.delete(recursive: true);
    }
    _index.remove(folderOf(storyId));
    _photos.remove(folderOf(storyId));
    notifyListeners();
  }

  /// `3.jpg` as a backup puts it back, `3-1719999999999.jpg` as it is kept.
  static final _photoName = RegExp(r'(\d+)(?:-\d+)?\.jpg$');

  @override
  String? photoOf(String storyId, int at) => _photos[folderOf(storyId)]?[at];

  @override
  Future<void> savePhoto(String storyId, int at, Uint8List photo) async {
    final dir = await _ready();
    final folder = Directory('${dir.path}/${folderOf(storyId)}');
    await folder.create(recursive: true);
    final before = photoOf(storyId, at);
    final file =
        File('${folder.path}/$at-${DateTime.now().microsecondsSinceEpoch}.jpg');
    await file.writeAsBytes(photo, flush: true);
    (_photos[folderOf(storyId)] ??= {})[at] = file.path;
    if (before != null) {
      await _deleteFile(before);
    }
    notifyListeners();
  }

  @override
  Future<void> deletePhoto(String storyId, int at) async {
    final path = _photos[folderOf(storyId)]?.remove(at);
    if (path != null) {
      await _deleteFile(path);
      notifyListeners();
    }
  }

  static Future<void> _deleteFile(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  @override
  Map<String, String> get files => {
        if (_dir case final dir?)
          for (final MapEntry(key: story, value: lines) in _index.entries)
            for (final at in lines)
              '$story/$at.m4a': '${dir.path}/$story/$at.m4a',
        for (final MapEntry(key: story, value: photos) in _photos.entries)
          for (final MapEntry(key: at, value: path) in photos.entries)
            '$story/$at.jpg': path,
      };

  @override
  Future<Directory?> newFolder() async {
    final dir = await _ready();
    await dir.parent.create(recursive: true);
    return dir.parent.createTemp('${dir.path.split('/').last}.new');
  }

  @override
  Future<void> replaceAll(Directory folder,
      {required Future<void> Function() and}) async {
    final dir = await _ready();
    final old = Directory('${dir.path}.old');
    if (old.existsSync()) {
      await old.delete(recursive: true);
    }
    final had = dir.existsSync();
    if (had) {
      await dir.rename(old.path);
    }
    var there = false;
    try {
      await folder.rename(dir.path);
      there = true;
      await and();
    } on Object {
      if (there) {
        await dir.rename(folder.path);
      }
      if (had) {
        await old.rename(dir.path);
      }
      rethrow;
    }
    await load();
    try {
      if (had) {
        await old.delete(recursive: true);
      }
    } on FileSystemException {
      // The next launch deletes them.
    }
  }
}

/// Records a line from the microphone.
abstract interface class VoiceRecorder {
  /// Asks for the microphone if needed; false if refused.
  Future<bool> requestPermission();

  Future<void> start(String path);

  Future<void> stop();
}

class NoVoiceRecorder implements VoiceRecorder {
  const NoVoiceRecorder();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> start(String path) async {}

  @override
  Future<void> stop() async {}
}

/// AAC in an .m4a file, mono, as clear as a voice needs.
class PluginVoiceRecorder implements VoiceRecorder {
  PluginVoiceRecorder();

  AudioRecorder? _recorder;

  @override
  Future<bool> requestPermission() =>
      (_recorder ??= AudioRecorder()).hasPermission();

  @override
  Future<void> start(String path) => (_recorder ??= AudioRecorder()).start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          numChannels: 1,
          sampleRate: 44100,
          bitRate: 96000,
        ),
        path: path,
      );

  @override
  Future<void> stop() async {
    await _recorder?.stop();
  }
}

/// Plays a recorded line.
abstract interface class VoicePlayer {
  /// Plays [path] instead of what played. [onStart] is called as it
  /// starts and [onDone] at its end; both when it cannot be played, and
  /// neither once stopped or replaced.
  Future<void> play(
    String path, {
    VoidCallback? onStart,
    VoidCallback? onDone,
  });

  /// How long a recording takes to begin, as learned so far.
  Duration get startDelay;

  Future<void> stop();
}

class NoVoicePlayer implements VoicePlayer {
  const NoVoicePlayer();

  @override
  Future<void> play(
    String path, {
    VoidCallback? onStart,
    VoidCallback? onDone,
  }) async {
    onStart?.call();
    onDone?.call();
  }

  @override
  Duration get startDelay => Duration.zero;

  @override
  Future<void> stop() async {}
}

class AudioplayersVoicePlayer implements VoicePlayer {
  AudioplayersVoicePlayer();

  final _player = AudioPlayer();
  StreamSubscription<void>? _end;
  final _startDelay = LearnedDelay(const Duration(milliseconds: 120));

  /// Moves on at each [play] and [stop].
  var _generation = 0;

  @override
  Duration get startDelay => _startDelay.value;

  @override
  Future<void> play(
    String path, {
    VoidCallback? onStart,
    VoidCallback? onDone,
  }) async {
    final generation = ++_generation;
    final asked = Stopwatch()..start();
    var ended = false;
    void done() {
      if (generation == _generation && !ended) {
        ended = true;
        onDone?.call();
      }
    }

    try {
      await _end?.cancel();
      _end = null;
      await _player.stop();
      if (generation != _generation) {
        return;
      }
      _end = _player.onPlayerComplete.listen((_) => done());
      await _player.play(DeviceFileSource(path));
      if (generation == _generation) {
        _startDelay.add(asked.elapsed);
        onStart?.call();
      }
    } on Object catch (error) {
      noteProblem('Voice', error);
      if (generation == _generation) {
        onStart?.call();
      }
      done();
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _player.stop();
    } on Object {
      // Nothing was playing.
    }
  }
}
