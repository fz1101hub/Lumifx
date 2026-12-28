import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_map.dart';
import 'package:lumifx/src/core/song/song_words.dart';

import '../support/fake_songs.dart';
import '../support/pump_app.dart';

const _song = Song(title: 'Volare', artist: 'Domenico Modugno');

void main() {
  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(500, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactive').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow the Song'));
    await tester.pumpAndSettle();
  }

  Future<void> play(WidgetTester tester) async {
    await tester.tap(find.text('Play'));
    await tester.pump();
    // The first effect that flashes asks once.
    for (final answer in ['Continue', 'Play anyway', 'Got it']) {
      if (find.text(answer).evaluate().isNotEmpty) {
        await tester.tap(find.text(answer));
      }
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('asks for access, then shows the song and what it says',
      (tester) async {
    final phone = FakeNowPlaying(access: false);
    final lyrics = FakeLyrics(const {
      'Volare': SongMap(moments: [
        SongMoment(Duration(minutes: 1), Duration(seconds: 3), SongThing.blue),
        SongMoment(Duration(minutes: 2), Duration(seconds: 3), SongThing.sky),
      ], parts: [
        (Duration.zero, SongPart.verse),
      ], feelings: [
        (Duration.zero, SongFeeling.joy),
      ]),
    });
    final preferences =
        await pumpLumiFx(tester, nowPlaying: phone, lyrics: lyrics);
    await open(tester);
    expect(find.textContaining('Play music in any app'), findsOneWidget);
    expect(find.text('Recognise songs by ear'), findsNothing);
    expect(preferences.songWords, isFalse);

    await play(tester);
    expect(find.textContaining('never your notifications'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    // DateTime.now does not move with the test's clock.
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('Waiting for a song…'), findsOneWidget);

    phone.play(
        NowPlaying(song: _song, position: Duration.zero, at: DateTime.now()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Volare'), findsOneWidget);
    expect(find.text('Domenico Modugno'), findsOneWidget);
    expect(lyrics.asked, isEmpty, reason: 'no one said yes');

    await tester.tap(find.text('Light up the words'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(preferences.songWords, isTrue);
    expect(lyrics.asked, [_song]);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('2 words to light up · Sounds cheerful'), findsOneWidget);

    await tester.tap(find.text('Later').last);
    await tester.pump();
    expect(find.text('+250 ms'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Volare'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('on an iPhone offers to recognise songs by ear', (tester) async {
    final recogniser = FakeSongRecogniser();
    final preferences = await pumpLumiFx(tester,
        nowPlaying: FakeNowPlaying(), songRecogniser: recogniser);
    await open(tester);
    expect(find.textContaining('in the Music app'), findsOneWidget);
    await play(tester);
    expect(recogniser.begun, 0);
    await tester.tap(find.text('Recognise songs by ear'));
    await tester.pump();
    expect(preferences.songListen, isTrue);
    expect(recogniser.listening, isTrue);
    recogniser.recognise('Volare', artist: 'Domenico Modugno');
    await tester.pump();
    await tester.pump();
    expect(find.text('Volare'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
