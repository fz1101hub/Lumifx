import 'dart:async';
import 'dart:typed_data';

import 'package:lumifx/src/core/song/lyrics_source.dart';
import 'package:lumifx/src/core/song/now_playing_source.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_ear.dart';
import 'package:lumifx/src/core/song/song_map.dart';

class FakeNowPlaying implements NowPlayingSource {
  FakeNowPlaying({this.access = true});

  bool access;
  int requests = 0;

  /// Whether what [requestAccess] asks is granted.
  bool grants = true;
  final _controller = StreamController<NowPlaying?>.broadcast();
  bool get watched => _controller.hasListener;

  void play(NowPlaying? now) => _controller.add(now);

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> requestAccess() async {
    requests++;
    access = grants;
  }

  @override
  Stream<NowPlaying?> watch() => _controller.stream;
}

class FakeLyrics implements LyricsSource {
  FakeLyrics([this.maps = const {}]);

  /// By title; one that is missing has no timed words.
  Map<String, SongMap> maps;
  LyricsUnavailable? fails;
  final asked = <Song>[];

  @override
  Future<SongMap?> mapOf(Song song) async {
    asked.add(song);
    if (fails case final problem?) {
      throw problem;
    }
    return maps[song.title];
  }
}

class FakeSongRecogniser implements SongRecogniser {
  bool fails = false;
  bool listening = false;
  int begun = 0;
  int heardBytes = 0;
  final _songs = StreamController<HeardSong>.broadcast();

  void recognise(String title,
          {String artist = 'Someone', Duration at = Duration.zero}) =>
      _songs.add((
        song: Song(title: title, artist: artist),
        position: at,
        cover: null,
      ));

  @override
  bool get isSupported => true;

  @override
  Future<void> begin() async {
    begun++;
    if (fails) {
      throw const RecogniserUnavailable('not switched on');
    }
    listening = true;
  }

  @override
  void hear(Uint8List pcm, int sampleRate) => heardBytes += pcm.length;

  @override
  Future<void> end() async => listening = false;

  @override
  Stream<HeardSong> get songs => _songs.stream;
}
