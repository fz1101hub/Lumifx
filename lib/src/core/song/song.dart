import 'dart:typed_data';

/// A song as the app playing it calls it.
class Song {
  const Song({
    required this.title,
    required this.artist,
    this.album = '',
    this.duration,
  });

  final String title;
  final String artist;
  final String album;

  /// Its length, when known: it tells a live version from the one of the
  /// record.
  final Duration? duration;

  @override
  bool operator ==(Object other) =>
      other is Song &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.duration?.inSeconds == duration?.inSeconds;

  @override
  int get hashCode => Object.hash(title, artist, album, duration?.inSeconds);

  @override
  String toString() => 'Song($title, $artist, $duration)';
}

/// What plays, and where in it, at the moment [at].
class NowPlaying {
  const NowPlaying({
    required this.song,
    required this.position,
    required this.at,
    this.playing = true,
    this.speed = 1,
    this.cover,
    this.heard = false,
  });

  final Song song;
  final Duration position;
  final DateTime at;
  final bool playing;

  /// How fast it goes, 1 for as it was recorded.
  final double speed;

  /// A small picture of its cover, as a file (PNG or JPEG).
  final Uint8List? cover;

  /// Recognised by its sound in the room, rather than told by the app
  /// playing it: a slow speaker is already in its [position].
  final bool heard;

  /// Where the song is at [now].
  Duration positionAt(DateTime now) {
    if (!playing) {
      return position;
    }
    final since = now.difference(at);
    return since.isNegative ? position : position + since * speed;
  }
}
