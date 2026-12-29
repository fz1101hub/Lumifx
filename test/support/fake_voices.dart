import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';

/// Recordings kept in memory.
class MemoryVoices extends VoiceRecordings {
  final recorded = <(String, int)>{};

  /// The photos kept, as the test gave their files.
  final photos = <(String, int), String>{};
  final photoBytes = <Uint8List>[];

  @override
  String? photoOf(String storyId, int at) => photos[(storyId, at)];

  @override
  Future<void> savePhoto(String storyId, int at, Uint8List photo) async {
    photoBytes.add(photo);
    photos[(storyId, at)] = '/voices/$storyId/$at.jpg';
    notifyListeners();
  }

  @override
  Future<void> deletePhoto(String storyId, int at) async {
    photos.remove((storyId, at));
    notifyListeners();
  }

  @override
  Future<void> load() async {}

  @override
  Map<String, String> get files => const {};

  @override
  Future<Directory?> newFolder() async => null;

  @override
  Future<void> replaceAll(Directory folder,
          {required Future<void> Function() and}) =>
      and();

  @override
  String? pathOf(String storyId, int at) =>
      recorded.contains((storyId, at)) ? '/voices/$storyId/$at.m4a' : null;

  @override
  bool hasAny(String storyId) => recorded.any((r) => r.$1 == storyId);

  @override
  Future<String> newPath(String storyId, int at) async =>
      '/voices/$storyId/$at.m4a';

  @override
  void saved(String storyId, int at) {
    recorded.add((storyId, at));
    notifyListeners();
  }

  @override
  Future<void> delete(String storyId, int at) async {
    recorded.remove((storyId, at));
    notifyListeners();
  }

  @override
  Future<void> rearrange(String storyId, Map<int, int> moves) async {
    final before = {...recorded.where((r) => r.$1 == storyId)};
    recorded
      ..removeAll(before)
      ..addAll([
        for (final (_, at) in before)
          if (moves[at] case final to?) (storyId, to),
      ]);
    notifyListeners();
  }

  @override
  Future<void> deleteStory(String storyId) async {
    recorded.removeWhere((r) => r.$1 == storyId);
    photos.removeWhere((key, _) => key.$1 == storyId);
    notifyListeners();
  }
}

class FakeVoiceRecorder implements VoiceRecorder {
  FakeVoiceRecorder({this.granted = true});

  final bool granted;
  final started = <String>[];
  int stops = 0;

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<void> start(String path) async => started.add(path);

  @override
  Future<void> stop() async => stops++;
}

class FakeVoicePlayer implements VoicePlayer {
  final played = <String>[];

  @override
  Future<void> play(String path,
      {VoidCallback? onStart, VoidCallback? onDone}) async {
    played.add(path);
    onStart?.call();
    onDone?.call();
  }

  @override
  Duration get startDelay => const Duration(milliseconds: 100);

  @override
  Future<void> stop() async {}
}
