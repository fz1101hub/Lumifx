import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../app_version.dart';
import 'song.dart';
import 'song_map.dart';
import 'song_title.dart';
import 'timed_lyrics.dart';

/// The words could not be looked for now: no network, or the service is
/// busy. Worth trying again after [wait].
class LyricsUnavailable implements Exception {
  const LyricsUnavailable(this.reason, {this.wait});

  final Object reason;
  final Duration? wait;

  @override
  String toString() => 'LyricsUnavailable: $reason';
}

/// Finds what the lights need of a song's words.
abstract interface class LyricsSource {
  /// Null when no one has written down when its words are sung. Throws
  /// [LyricsUnavailable].
  Future<SongMap?> mapOf(Song song);
}

/// For tests and platforms that know no songs.
class NoLyrics implements LyricsSource {
  const NoLyrics();

  @override
  Future<SongMap?> mapOf(Song song) async => null;
}

/// LRCLIB (lrclib.net): free, no key, no account. Only the title, the
/// artist and the length of the song are sent. Its words are read once,
/// for what the lights can show; none are shown or kept.
class LrclibLyrics implements LyricsSource {
  LrclibLyrics({http.Client? client}) : _client = client;

  static const host = 'lrclib.net';
  static const _timeout = Duration(seconds: 15);

  final http.Client? _client;

  @override
  Future<SongMap?> mapOf(Song song) async {
    final wanted = tidySong(song);
    if (wanted.title.isEmpty || wanted.artist.isEmpty) {
      return null;
    }
    final seconds = wanted.duration?.inSeconds;
    if (seconds != null && seconds >= 1 && seconds <= 3600) {
      final body = await _get('/api/get', {
        'track_name': wanted.title,
        'artist_name': wanted.artist,
        'duration': '$seconds',
      });
      if (body != null) {
        final map = await compute(_read, (body, wanted));
        if (map != null) {
          return map;
        }
      }
    }
    // Spelt otherwise, with other guests, or no length to go by.
    final body = await _get('/api/search', {
      'track_name': wanted.title,
      'artist_name': firstArtist(wanted.artist),
    });
    return body == null ? null : compute(_read, (body, wanted));
  }

  /// The body of the answer; null for "nothing found".
  Future<Uint8List?> _get(String path, Map<String, String> query) async {
    final client = _client ?? http.Client();
    try {
      final response = await client.get(
        Uri.https(host, path, query),
        // They ask apps to say who they are.
        headers: const {'User-Agent': 'LumiFX/$appVersion'},
      ).timeout(_timeout);
      switch (response.statusCode) {
        case 200:
          return response.bodyBytes;
        case 404 || 400:
          return null;
        default:
          final wait = int.tryParse(
              response.headers[HttpHeaders.retryAfterHeader] ?? '');
          throw LyricsUnavailable('HTTP ${response.statusCode}',
              wait: wait == null ? null : Duration(seconds: wait));
      }
    } on LyricsUnavailable {
      rethrow;
    } on Object catch (error) {
      throw LyricsUnavailable(error);
    } finally {
      if (_client == null) {
        client.close();
      }
    }
  }

  /// In another isolate: a song's file is long, and the lights move
  /// meanwhile.
  static SongMap? _read((Uint8List, Song) asked) {
    final (body, wanted) = asked;
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(body, allowMalformed: true));
    } on FormatException {
      return null;
    }
    final records = [
      for (final record in json is List ? json : [json])
        if (record is Map) record,
    ];
    final best = bestRecord(records, wanted);
    if (best == null) {
      return null;
    }
    var lyrics = TimedLyrics.none;
    if (best['hasWordSync'] == true && best['lyricsfile'] is String) {
      lyrics = parseLyricsfile(best['lyricsfile'] as String);
    }
    if (lyrics.isEmpty && best['syncedLyrics'] is String) {
      lyrics = parseLrc(best['syncedLyrics'] as String);
    }
    return lyrics.isEmpty
        ? null
        : SongMap.of(lyrics, duration: wanted.duration ?? _lengthOf(best));
  }

  static Duration? _lengthOf(Map<Object?, Object?> record) =>
      switch (record['duration']) {
        final num seconds when seconds.isFinite && seconds > 0 =>
          Duration(milliseconds: (seconds * 1000).round()),
        _ => null,
      };

  /// Another version (live, a remix) is sung at other times.
  static const _alike = Duration(seconds: 3);

  /// The record to follow [wanted] by: timed, of the same song and, when
  /// its length is known, of the same version; word by word if there is
  /// one. Null for none.
  @visibleForTesting
  static Map<Object?, Object?>? bestRecord(
      List<Map<Object?, Object?>> records, Song wanted) {
    var timed = [
      for (final record in records)
        if (record['syncedLyrics'] is String &&
            '${record['syncedLyrics']}'.trim().isNotEmpty &&
            sameName(
                tidySong(Song(
                  title: '${record['trackName'] ?? record['name'] ?? ''}',
                  artist: '${record['artistName'] ?? ''}',
                )).title,
                wanted.title) &&
            sameName('${record['artistName'] ?? ''}', wanted.artist))
          record,
    ];
    if (timed.isEmpty) {
      return null;
    }
    var length = wanted.duration;
    if (length == null) {
      // Not known: the version most people have.
      final votes = <int, int>{};
      for (final record in timed) {
        if (_lengthOf(record) case final its?) {
          final near = (its.inMilliseconds / _alike.inMilliseconds).round();
          votes[near] = (votes[near] ?? 0) + 1;
        }
      }
      if (votes.isEmpty) {
        return timed.first;
      }
      final most = votes.entries.reduce((a, b) => b.value > a.value ? b : a);
      length = _alike * most.key;
    }
    final by = length;
    Duration off(Map<Object?, Object?> record) =>
        (_lengthOf(record)! - by).abs();
    timed = [
      for (final record in timed)
        if (_lengthOf(record) != null && off(record) <= _alike) record,
    ]..sort((a, b) {
        final byWord = (b['hasWordSync'] == true ? 1 : 0) -
            (a['hasWordSync'] == true ? 1 : 0);
        return byWord != 0 ? byWord : off(a).compareTo(off(b));
      });
    return timed.firstOrNull;
  }
}
