import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../problems.dart';
import 'song.dart';

/// A song recognised by its sound, and where in it that sound is.
typedef HeardSong = ({Song song, Duration position, Uint8List? cover});

/// The recogniser cannot work here: the service is not switched on for
/// this app, or cannot be reached.
class RecogniserUnavailable implements Exception {
  const RecogniserUnavailable(this.reason);

  final Object reason;

  @override
  String toString() => 'RecogniserUnavailable: $reason';
}

/// Recognises the music in the room (ShazamKit on an iPhone). What leaves
/// the phone is a fingerprint of the sound, from which it cannot be made
/// again; never the sound.
abstract interface class SongRecogniser {
  bool get isSupported;

  /// Starts a new try, to be given sound with [hear].
  Future<void> begin();

  /// Mono 16-bit PCM at [sampleRate].
  void hear(Uint8List pcm, int sampleRate);
  Future<void> end();

  /// What it recognises; errors are [RecogniserUnavailable].
  Stream<HeardSong> get songs;
}

class NoSongRecogniser implements SongRecogniser {
  const NoSongRecogniser();

  @override
  bool get isSupported => false;

  @override
  Future<void> begin() async {}

  @override
  void hear(Uint8List pcm, int sampleRate) {}

  @override
  Future<void> end() async {}

  @override
  Stream<HeardSong> get songs => const Stream.empty();
}

/// `SongEarBridge` in Songs.swift. The sound comes from Music Sync, which
/// is listening anyway: the microphone is opened once.
class ChannelSongRecogniser implements SongRecogniser {
  ChannelSongRecogniser({@visibleForTesting bool? supported})
      : isSupported = supported ?? Platform.isIOS;

  static const _methods = MethodChannel('com.lumifx/song_ear');
  static const _events = EventChannel('com.lumifx/song_ear/events');

  @override
  final bool isSupported;

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _methods.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // An older build of the native side.
    }
  }

  @override
  Future<void> begin() async {
    try {
      await _invoke('begin');
    } on PlatformException catch (error) {
      throw RecogniserUnavailable(error);
    }
  }

  @override
  void hear(Uint8List pcm, int sampleRate) =>
      unawaited(_invoke('hear', {'pcm': pcm, 'rate': sampleRate})
          .catchError((Object _) {}));

  @override
  Future<void> end() async {
    try {
      await _invoke('end');
    } on PlatformException {
      // It was not listening.
    }
  }

  @override
  Stream<HeardSong> get songs => _events
          .receiveBroadcastStream()
          .handleError((Object error) => throw RecogniserUnavailable(error),
              test: (error) => error is PlatformException)
          .where((event) => event is Map && event['title'] is String)
          .map((event) {
        final map = event as Map<Object?, Object?>;
        return (
          song: Song(
            title: map['title']! as String,
            artist: map['artist'] is String ? map['artist']! as String : '',
          ),
          position: Duration(
              milliseconds: ((map['positionMs'] as num?) ?? 0).round()),
          cover: map['cover'] is Uint8List ? map['cover']! as Uint8List : null,
        );
      });
}

/// Asks the [SongRecogniser] now and then, not all the time: until it
/// knows the song, then again after a while, for the next one and to stay
/// in time.
class SongEar {
  SongEar(this._recogniser, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final SongRecogniser _recogniser;
  final DateTime Function() _clock;

  /// How long to listen before giving up for now.
  static const _try = Duration(seconds: 12);

  /// Before asking again, once a song is known.
  static const _rest = Duration(seconds: 20);

  /// And when nothing was recognised: longer and longer, someone may just
  /// be talking.
  static const _waits = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  final _heard = StreamController<NowPlaying?>.broadcast();
  StreamSubscription<HeardSong>? _songs;
  Timer? _timer;
  bool _on = false;
  bool _listening = false;
  int _misses = 0;
  int _failures = 0;
  bool _known = false;

  bool get isSupported => _recogniser.isSupported;

  /// It tried more than once and could not: no service, no network.
  bool get isUnavailable => _failures >= 2;

  /// What it hears; null once the song it knew is no longer heard.
  Stream<NowPlaying?> get songs => _heard.stream;

  void start() {
    if (_on || !_recogniser.isSupported) {
      return;
    }
    _on = true;
    _misses = 0;
    _failures = 0;
    _songs = _recogniser.songs.listen(_found, onError: _failed);
    unawaited(_listen());
  }

  Future<void> stop() async {
    if (!_on) {
      return;
    }
    _on = false;
    _known = false;
    _timer?.cancel();
    _timer = null;
    final songs = _songs;
    _songs = null;
    if (_listening) {
      _listening = false;
      await _recogniser.end();
    }
    await songs?.cancel();
  }

  /// Sound from the microphone; most of the time nobody needs it.
  void hear(Uint8List pcm, int sampleRate) {
    if (_listening) {
      _recogniser.hear(pcm, sampleRate);
    }
  }

  Future<void> _listen() async {
    if (!_on || _listening) {
      return;
    }
    _listening = true;
    _timer?.cancel();
    _timer = Timer(_try, _missed);
    try {
      await _recogniser.begin();
    } on Object catch (error) {
      _failed(error);
    }
  }

  void _pause(Duration time) {
    _timer?.cancel();
    if (_listening) {
      _listening = false;
      unawaited(_recogniser.end());
    }
    _timer = Timer(time, () => unawaited(_listen()));
  }

  void _found(HeardSong heard) {
    if (!_listening) {
      return;
    }
    _misses = 0;
    _failures = 0;
    _known = true;
    _heard.add(NowPlaying(
      song: heard.song,
      position: heard.position,
      at: _clock(),
      cover: heard.cover,
      heard: true,
    ));
    _pause(_rest);
  }

  void _missed() {
    _misses++;
    if (_misses >= 2 && _known) {
      _known = false;
      _heard.add(null);
    }
    _pause(_waits[(_misses - 1).clamp(0, _waits.length - 1)]);
  }

  void _failed(Object error) {
    if (!_listening) {
      return;
    }
    if (_failures == 0) {
      noteProblem('Song recognition', error);
    }
    _failures++;
    if (_failures == 2) {
      // Told once, for whoever shows it.
      _heard.add(null);
    }
    _pause(_failures >= 2 ? const Duration(minutes: 2) : _waits[1]);
  }

  Future<void> dispose() async {
    await stop();
    await _heard.close();
  }
}
