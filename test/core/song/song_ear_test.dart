import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/song/now_playing_source.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_ear.dart';

import '../../support/fake_songs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the ear', () {
    test('listens until it knows, rests, then listens again', () {
      fakeAsync((time) {
        final recogniser = FakeSongRecogniser();
        final ear = SongEar(recogniser);
        final heard = <NowPlaying?>[];
        ear.songs.listen(heard.add);
        ear.start();
        time.flushMicrotasks();
        expect(recogniser.listening, isTrue);
        ear.hear(Uint8List(4), 44100);
        expect(recogniser.heardBytes, 4);

        recogniser.recognise('Fire', at: const Duration(seconds: 30));
        time.flushMicrotasks();
        expect(heard.single!.song.title, 'Fire');
        expect(heard.single!.heard, isTrue);
        expect(recogniser.listening, isFalse, reason: 'it knows');
        ear.hear(Uint8List(4), 44100);
        expect(recogniser.heardBytes, 4, reason: 'nothing more is given');

        time.elapse(const Duration(seconds: 21));
        expect(recogniser.listening, isTrue);
        unawaited(ear.stop());
        time.flushMicrotasks();
        expect(recogniser.listening, isFalse);
        time.elapse(const Duration(minutes: 5));
        expect(recogniser.begun, 2);
      });
    });

    test('forgets a song it no longer hears', () {
      fakeAsync((time) {
        final recogniser = FakeSongRecogniser();
        final ear = SongEar(recogniser);
        final heard = <NowPlaying?>[];
        ear.songs.listen(heard.add);
        ear.start();
        time.flushMicrotasks();
        recogniser.recognise('Fire');
        time.elapse(const Duration(minutes: 1));
        expect(heard, hasLength(2));
        expect(heard.last, isNull);
        unawaited(ear.stop());
        time.flushMicrotasks();
      });
    });

    test('says when it cannot work here, and does not insist', () {
      fakeAsync((time) {
        final recogniser = FakeSongRecogniser()..fails = true;
        final ear = SongEar(recogniser);
        var told = 0;
        ear.songs.listen((_) => told++);
        ear.start();
        time.elapse(const Duration(minutes: 1));
        expect(ear.isUnavailable, isTrue);
        expect(told, 1);
        expect(recogniser.begun, 2);
        unawaited(ear.stop());
        time.flushMicrotasks();
      });
    });
  });

  group('what the phone says', () {
    const events = EventChannel('com.lumifx/now_playing/events');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    test('becomes a song, its cover kept until the next', () async {
      final cover = Uint8List.fromList([1, 2, 3]);
      messenger.setMockStreamHandler(events,
          MockStreamHandler.inline(onListen: (_, sink) {
        sink
          ..success({
            'title': ' Fire ',
            'artist': 'Someone',
            'durationMs': 180000,
            'positionMs': 5000,
            'playing': true,
            'speed': 1.0,
            'cover': cover,
          })
          ..success({
            'title': 'Fire',
            'artist': 'Someone',
            // Some apps get to know the length a moment later.
            'durationMs': 181000,
            'positionMs': 9000,
            'playing': false,
          })
          ..success({'title': '', 'playing': true})
          ..success({'title': 'Rain', 'playing': true, 'positionMs': -4})
          ..success(null)
          ..endOfStream();
      }));
      addTearDown(() => messenger.setMockStreamHandler(events, null));
      final all = await ChannelNowPlaying(supported: true).watch().toList();
      expect(all, hasLength(5));
      expect(
          all[0]!.song,
          const Song(
              title: 'Fire',
              artist: 'Someone',
              duration: Duration(minutes: 3)));
      expect(all[0]!.cover, cover);
      expect(all[1]!.cover, cover);
      expect(all[1]!.playing, isFalse);
      expect(all[2], isNull, reason: 'an advert');
      expect(all[3]!.cover, isNull);
      expect(all[3]!.position, Duration.zero);
      expect(all[4], isNull);
    });

    test('goes on by itself between two messages', () {
      final at = DateTime(2026);
      final playing = NowPlaying(
        song: const Song(title: 'Fire', artist: ''),
        position: const Duration(seconds: 10),
        at: at,
        speed: 1.5,
      );
      expect(playing.positionAt(at.add(const Duration(seconds: 2))),
          const Duration(seconds: 13));
      expect(playing.positionAt(at.subtract(const Duration(seconds: 2))),
          const Duration(seconds: 10));
    });

    test('nothing where no phone tells', () async {
      final none = ChannelNowPlaying(supported: false);
      expect(await none.hasAccess(), isFalse);
      expect(await none.watch().isEmpty, isTrue);
      expect(await ChannelNowPlaying(supported: true).hasAccess(), isFalse,
          reason: 'the native side is missing');
    });
  });
}
