import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/song/lyrics_source.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_words.dart';

Map<String, Object?> record({
  String title = 'Fire',
  String artist = 'Someone',
  num? duration = 180,
  String? synced = '[00:10.00] fire\n[00:12.00] the and you',
  bool words = false,
  String? file,
}) =>
    {
      'id': 1,
      'trackName': title,
      'artistName': artist,
      'duration': duration,
      'hasWordSync': words,
      'syncedLyrics': synced,
      'lyricsfile': file,
    };

http.Response answer(Object? json, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(json)), status);

const song = Song(
  title: 'Fire (Official Video)',
  artist: 'Someone, Another',
  duration: Duration(seconds: 180),
);

void main() {
  test('asks by title, artist and length, and says nothing else', () async {
    final asked = <http.BaseRequest>[];
    final source = LrclibLyrics(client: MockClient((request) async {
      asked.add(request);
      return answer(record());
    }));
    final map = await source.mapOf(song);
    expect(map!.moments.single.thing, SongThing.fire);
    expect(asked.single.url.host, 'lrclib.net');
    expect(asked.single.url.queryParameters, {
      'track_name': 'Fire',
      'artist_name': 'Someone, Another',
      'duration': '180',
    });
    expect(asked.single.headers['User-Agent'], startsWith('LumiFX/'));
  });

  test('then searches by the first artist', () async {
    final asked = <Uri>[];
    final source = LrclibLyrics(client: MockClient((request) async {
      asked.add(request.url);
      return request.url.path == '/api/get'
          ? answer({'code': 404}, 404)
          : answer([
              record(title: 'Another song'),
              record(duration: null),
              record(duration: 240),
              record(duration: 181),
            ]);
    }));
    expect((await source.mapOf(song))!.moments, hasLength(1));
    expect(asked.last.path, '/api/search');
    expect(asked.last.queryParameters['artist_name'], 'Someone');
  });

  test('no one wrote its times down: nothing, not a failure', () async {
    for (final body in <Object?>[
      <Object>[],
      [record(synced: null)],
      [record(synced: '')],
      'nonsense',
      null,
    ]) {
      final source =
          LrclibLyrics(client: MockClient((_) async => answer(body)));
      expect(await source.mapOf(song), isNull, reason: '$body');
    }
    var asked = false;
    final source = LrclibLyrics(client: MockClient((_) async {
      asked = true;
      return answer(record());
    }));
    expect(await source.mapOf(const Song(title: 'Fire', artist: '')), isNull);
    expect(asked, isFalse, reason: 'a title alone is any song');
  });

  test('busy, it says how long to wait', () async {
    final source = LrclibLyrics(
        client: MockClient((_) async =>
            http.Response('', 429, headers: {'retry-after': '40'})));
    await expectLater(
      source.mapOf(song),
      throwsA(isA<LyricsUnavailable>()
          .having((e) => e.wait, 'wait', const Duration(seconds: 40))),
    );
    final offline = LrclibLyrics(
        client: MockClient((_) async => throw http.ClientException('no')));
    await expectLater(offline.mapOf(song), throwsA(isA<LyricsUnavailable>()));
  });

  group('the best of what is found', () {
    test('is timed word by word, of the same version', () {
      final best = LrclibLyrics.bestRecord(
          [
            record(duration: 180),
            record(duration: 182, words: true, file: 'x'),
            record(duration: 300, words: true, file: 'x'),
          ],
          const Song(
              title: 'Fire',
              artist: 'Someone',
              duration: Duration(seconds: 180)));
      expect(best!['duration'], 182);
    });

    test('is what most have when the length is not known', () {
      final best = LrclibLyrics.bestRecord([
        record(duration: 300),
        record(duration: 180),
        record(duration: 181),
        record(duration: null),
      ], const Song(title: 'Fire', artist: 'Someone'));
      expect(best!['duration'], anyOf(180, 181));
    });

    test('is never another version', () {
      expect(LrclibLyrics.bestRecord([record(duration: 240)], song), isNull);
      expect(
          LrclibLyrics.bestRecord([
            record(artist: 'Nobody'),
            record(title: 'Fire (Live)'),
          ], song),
          isNull);
    });
  });

  test('a Lyricsfile that cannot be read leaves the lines', () async {
    final source = LrclibLyrics(
        client: MockClient(
            (_) async => answer(record(words: true, file: '- a: ['))));
    expect((await source.mapOf(song))!.moments, hasLength(1));
  });
}
