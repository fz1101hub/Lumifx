import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/color/photo_palette.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/core/effects/engine/effect_player.dart';
import 'package:lumifx/src/core/effects/engine/light_output.dart';
import 'package:lumifx/src/core/song/lyrics_source.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_map.dart';
import 'package:lumifx/src/core/song/song_words.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_interactive.dart';
import 'package:lumifx/src/features/song/song_follower.dart';
import 'package:lumifx/src/features/song/song_looks.dart';
import 'package:lumifx/src/features/song/word_lights.dart';

import '../support/fake_songs.dart';

Duration s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

SongMoment moment(num at, SongThing thing, [num length = 3]) =>
    SongMoment(s(at), s(length), thing);

const fire =
    Song(title: 'Fire', artist: 'Someone', duration: Duration(minutes: 3));
const rain =
    Song(title: 'Rain', artist: 'Someone', duration: Duration(minutes: 3));

/// What a cover of one colour and one in black and white give.
const blue = ['#1040FF', '#4DA0FF'];
const whites = ['#FFD7A8', '#FFF4E5'];

class _Stage {
  _Stage(this.time, {bool access = true, this.lead = Duration.zero})
      : phone = FakeNowPlaying(access: access),
        lyrics = FakeLyrics({
          'Fire': SongMap(moments: [
            moment(10, SongThing.fire),
            moment(20, SongThing.rain),
            moment(21, SongThing.storm),
          ], parts: [
            (Duration.zero, SongPart.verse),
            (s(15), SongPart.chorus),
          ], feelings: [
            (Duration.zero, null),
            (s(17), SongFeeling.sorrow),
          ]),
        }) {
    follower = SongFollower(
      source: phone,
      lyrics: lyrics,
      recogniser: recogniser,
      clock: now,
      paletteOf: (cover) async => switch (cover.length) {
        1 => blue,
        2 => whites,
        _ => ['#0000FF', '#00FF00'],
      },
    )..allow(words: true, listening: false);
  }

  final FakeAsync time;
  final FakeNowPlaying phone;
  final FakeLyrics lyrics;
  final recogniser = FakeSongRecogniser();
  final Duration lead;
  late final SongFollower follower;
  bool hears = true;
  final player = EffectPlayer(
    effect: followSong,
    lightIds: const ['a', 'b', 'c'],
    output: const NullLightOutput(),
  );

  DateTime now() => DateTime(2026).add(time.elapsed);

  void start() {
    follower.start(player, lead: (_) => lead, hears: () => hears);
    time.flushMicrotasks();
  }

  void play(Song song, {num at = 0, bool playing = true, Uint8List? cover}) {
    phone.play(NowPlaying(
      song: song,
      position: s(at),
      at: now(),
      playing: playing,
      cover: cover,
    ));
    time.flushMicrotasks();
  }

  /// The player goes by a stopwatch, which no test can hurry: moved by
  /// hand.
  void wait(num seconds) {
    const step = Duration(milliseconds: 50);
    for (var left = s(seconds); left > Duration.zero; left -= step) {
      time.elapse(step);
      player.advance(step);
    }
  }

  String get look => player.effect.id;
  String? get over => player.over?.id;
}

void main() {
  void stage(String name, void Function(_Stage stage) body,
          {bool access = true, Duration lead = Duration.zero}) =>
      test(
          name,
          () => fakeAsync((time) {
                final stage = _Stage(time, access: access, lead: lead)..start();
                body(stage);
                stage.follower.stop();
                time.flushMicrotasks();
              }));

  stage('a word lights up as it is sung', (it) {
    it.play(fire, at: 5);
    expect(it.follower.words, SongWords.looking);
    it.wait(1.5);
    expect(it.lyrics.asked, [fire]);
    expect(it.follower.words, SongWords.found);
    expect(it.look, 'gen:song:verse');
    it.wait(3.2); // 9.7
    expect(it.over, isNull);
    it.wait(0.4); // 10.1
    expect(it.over, 'gen:word:fire');
    expect(it.follower.thing, SongThing.fire);
    it.wait(4); // 14.1
    expect(it.over, isNull);
    expect(it.follower.thing, isNull);
    it.wait(1.2);
    expect(it.look, 'gen:song:chorus');
  });

  stage('the lights feel as the words do', (it) {
    double speed() =>
        it.player.effect.events.first.parameters['speed']! as double;
    it.play(fire, at: 14);
    it.wait(2.5); // 16.5
    expect(it.look, 'gen:song:chorus');
    expect(it.follower.feeling, isNull);
    final before = speed();
    var told = 0;
    it.follower.addListener(() => told++);
    it.wait(1); // 17.5
    expect(it.look, 'gen:song:chorus:sorrow');
    expect(it.follower.feeling, SongFeeling.sorrow);
    expect(told, greaterThan(0), reason: 'the card shows it');
    expect(speed(), lessThan(before));
    // Its cover's colours are still there.
    expect(it.player.effect.events.first.parameters['palette'],
        containsAll(it.follower.palette));
    it.play(fire, at: 18, playing: false);
    it.wait(0.2);
    expect(it.follower.feeling, isNull);
    expect(it.look, 'gen:song:calm');
  });

  stage('ahead of the word by what the lamps take', (it) {
    it.play(fire, at: 5);
    it.wait(4); // 9
    expect(it.over, isNull);
    it.wait(0.5); // 9.5, seen half a second later
    expect(it.over, 'gen:word:fire');
  }, lead: const Duration(milliseconds: 500));

  stage('moved to another point, nothing sung before it lights up', (it) {
    it.play(fire, at: 1);
    it.wait(1.5);
    it.play(fire, at: 30);
    it.wait(1);
    expect(it.over, isNull);
    // And back: the fire again.
    it.play(fire, at: 9.5);
    it.wait(1);
    expect(it.over, 'gen:word:fire');
    it.play(fire, at: 5);
    it.wait(2);
    expect(it.over, isNull);
  });

  stage('paused, the lights rest where they are', (it) {
    it.play(fire, at: 5);
    it.wait(2);
    it.play(fire, at: 9.9, playing: false);
    it.wait(10);
    expect(it.over, isNull);
    expect(it.look, 'gen:song:calm');
    it.play(fire, at: 9.7);
    it.wait(1);
    expect(it.over, 'gen:word:fire');
    expect(it.look, 'gen:song:verse');
  });

  stage('one light at a time, the last word sung', (it) {
    it.play(fire, at: 15);
    it.wait(5.5);
    expect(it.over, 'gen:word:rain');
    it.wait(1);
    expect(it.over, 'gen:word:storm');
  });

  stage('the next song starts afresh', (it) {
    it.play(fire, at: 5);
    it.wait(5.5);
    expect(it.over, 'gen:word:fire');
    it.play(rain);
    it.wait(1.7);
    expect(it.over, isNull);
    expect(it.follower.words, SongWords.none);
    expect(it.look, 'gen:song:plain');
    // Known by now: not asked again.
    it.play(fire);
    expect(it.follower.words, SongWords.found);
    it.wait(2);
    expect(it.lyrics.asked, [fire, rain]);
  });

  stage('songs skipped past are not looked for', (it) {
    for (var i = 0; i < 5; i++) {
      it.play(Song(title: 'Song $i', artist: 'Someone'));
      it.wait(0.3);
    }
    it.wait(2);
    expect(it.lyrics.asked, [const Song(title: 'Song 4', artist: 'Someone')]);
  });

  stage('not allowed, nothing is asked', (it) {
    it.follower.allow(words: false, listening: false);
    it.play(fire, at: 5);
    it.wait(6);
    expect(it.lyrics.asked, isEmpty);
    expect(it.follower.words, SongWords.off);
    expect(it.over, isNull);
    expect(it.look, 'gen:song:plain');
    it.follower.allow(words: true, listening: false);
    it.wait(2);
    expect(it.lyrics.asked, [fire]);
  });

  stage('a busy service is asked again later, not for ever', (it) {
    it.lyrics.fails =
        const LyricsUnavailable('busy', wait: Duration(seconds: 30));
    it.play(fire, at: 5);
    it.wait(2);
    expect(it.follower.words, SongWords.unavailable);
    it.wait(20);
    expect(it.lyrics.asked, hasLength(1));
    it.wait(200);
    expect(it.lyrics.asked, hasLength(3));
  });

  stage('takes the colours of the cover, or some of its own', (it) {
    it.play(fire);
    final own = it.follower.palette;
    expect(own, paletteOfSong(fire));
    expect(own, isNot(paletteOfSong(rain)));
    it.play(fire, cover: Uint8List(3));
    it.wait(0.2);
    expect(it.follower.palette, ['#0000FF', '#00FF00']);
    expect(it.player.effect.events.first.parameters['palette'],
        ['#0000FF', '#00FF00']);
    it.play(rain);
    expect(it.follower.palette, paletteOfSong(rain));
  });

  stage('a cover of one colour opens to all of them as the song goes on', (it) {
    List<Object?> shown() =>
        it.player.effect.events.first.parameters['palette']! as List;
    // A song with no words to tell its chorus.
    it.play(rain, cover: Uint8List(1));
    it.wait(19);
    expect(it.follower.palette, blue);
    it.wait(2); // 21
    final beside = it.follower.palette;
    expect(beside, containsAll(blue));
    expect(beside.length, greaterThan(blue.length));
    expect(isOneColour(beside), isFalse);
    expect(shown(), beside);
    it.wait(25); // 46
    final opposite = it.follower.palette;
    expect(opposite, containsAll(beside));
    expect(opposite.length, greaterThan(beside.length));
    it.wait(30); // 76
    final all = it.follower.palette;
    expect(all, containsAll(opposite));
    expect(all.length, greaterThanOrEqualTo(6));
    expect(shown(), all);
    // The phone tells the time a little late: nothing closes again.
    it.play(rain, at: 74.2, cover: Uint8List(1));
    it.wait(0.1);
    expect(it.follower.palette, all);
    // From the start again, as it began.
    it.play(rain, at: 0, cover: Uint8List(1));
    it.wait(0.2);
    expect(it.follower.palette, blue);
    it.wait(80);
    it.play(fire, cover: Uint8List(1));
    it.wait(0.2);
    expect(it.follower.palette, blue, reason: 'each song starts as its cover');
  });

  stage('the first chorus brings all the colours at once', (it) {
    it.play(fire, cover: Uint8List(1));
    it.wait(14.5);
    expect(it.look, 'gen:song:verse');
    expect(it.follower.palette, blue);
    it.wait(1); // 15.5
    expect(it.look, 'gen:song:chorus');
    expect(it.follower.palette.length, greaterThanOrEqualTo(6));
  });

  stage('a song found halfway starts from its cover too', (it) {
    it.play(fire, at: 100, cover: Uint8List(1));
    it.wait(11);
    expect(it.look, 'gen:song:chorus:sorrow');
    expect(it.follower.palette, blue);
    it.wait(1.5);
    expect(it.follower.palette.length, greaterThanOrEqualTo(6));
  });

  stage('a cover in black and white finds its colours too', (it) {
    it.play(rain, cover: Uint8List(2));
    it.wait(5);
    expect(it.follower.palette, whites);
    it.wait(75);
    expect(it.follower.palette, containsAll(whites));
    expect(it.follower.palette.length, greaterThanOrEqualTo(7));
  });

  stage('a cover of many colours stays as it is', (it) {
    it.play(rain, cover: Uint8List(3));
    it.wait(100);
    expect(it.follower.palette, ['#0000FF', '#00FF00']);
    // So does a song without a cover, which has colours of its own.
    it.play(fire);
    it.wait(100);
    expect(it.follower.palette, paletteOfSong(fire));
  });

  stage('new colours slide in, slower than a chorus', (it) {
    it.play(rain, cover: Uint8List(1));
    it.wait(20);
    final before = [for (final f in it.player.currentFrames) f.color.toHex()];
    it.wait(0.1);
    final after = it.player.currentFrames;
    for (final (i, frame) in after.indexed) {
      final was = LightColor.fromHex(before[i]);
      expect((frame.color.r - was.r).abs(), lessThan(0.15));
      expect((frame.color.g - was.g).abs(), lessThan(0.15));
      expect((frame.color.b - was.b).abs(), lessThan(0.15));
    }
  });

  stage('without the rhythm the colours fill the room', (it) {
    bool rhythm() => it.player.effect.events
        .any((event) => event.type == EffectEventTypes.music);
    it.play(rain);
    it.wait(0.2);
    expect(rhythm(), isTrue);
    it.hears = false;
    it.wait(0.2);
    expect(rhythm(), isFalse);
  });

  stage('words timed on another version can be moved', (it) {
    it.play(fire, at: 5);
    it.wait(1.5);
    it.follower.setNudge(const Duration(seconds: 2));
    it.wait(4); // 10.5
    expect(it.over, isNull);
    it.wait(1.6); // 12.1
    expect(it.over, 'gen:word:fire');
    it.play(rain);
    expect(it.follower.nudge, Duration.zero);
    it.play(fire);
    expect(it.follower.nudge, const Duration(seconds: 2));
  });

  stage('waits for access, then goes by itself', (it) {
    expect(it.follower.hasAccess, isFalse);
    expect(it.phone.watched, isFalse);
    it.follower.askAccess();
    it.wait(2.5);
    expect(it.follower.hasAccess, isTrue);
    it.play(fire);
    expect(it.follower.song, fire);
  }, access: false);

  stage('hears the songs the phone does not know of', (it) {
    it.follower.allow(words: true, listening: true);
    it.time.flushMicrotasks();
    expect(it.recogniser.listening, isTrue);
    it.recogniser.recognise('Fire', at: s(8));
    it.time.flushMicrotasks();
    expect(it.follower.song!.title, 'Fire');
    it.wait(2.4);
    expect(it.over, 'gen:word:fire');
    // The phone itself plays: that is the one.
    it.play(rain);
    expect(it.follower.song, rain);
    it.play(rain, playing: false);
    expect(it.follower.song!.title, 'Fire');
  });

  stage('stopped, it lets go of everything', (it) {
    it.play(fire, at: 5);
    it.wait(1.5);
    it.follower.stop();
    expect(it.phone.watched, isFalse);
    expect(it.follower.song, isNull);
    final look = it.look;
    it.wait(20);
    expect(it.look, look);
    expect(it.over, isNull);
  });

  test('with more colours each lasts as long', () {
    double coloursASecond(List<String> palette) {
      final look = songLook(SongMood.chorus, palette, heard: false);
      final speed = look.events.first.parameters['speed']! as double;
      return speed * palette.length;
    }

    final all = openPalette(blue, openPaletteSteps, plainHue: 0);
    expect(all.length, greaterThan(5));
    expect(
        coloursASecond(all),
        closeTo(coloursASecond(['#FF0000', '#00FF00', '#0000FF', '#FFFF00']),
            0.001));
  });

  test('sad is darker and slower than cheerful, on the rhythm too', () {
    Map<String, Object> of(SongFeeling feeling, String type) =>
        songLook(SongMood.verse, const ['#808080'],
                heard: true, feeling: feeling)
            .events
            .singleWhere((event) => event.type == type)
            .parameters;
    double value(SongFeeling feeling, String type, String name) =>
        of(feeling, type)[name]! as double;
    for (final (type, name) in [
      (EffectEventTypes.ambientPalette, 'speed'),
      (EffectEventTypes.ambientPalette, 'brightnessMax'),
      (EffectEventTypes.music, 'brightness'),
    ]) {
      expect(value(SongFeeling.sorrow, type, name),
          lessThan(value(SongFeeling.joy, type, name)));
    }
    expect(
        value(SongFeeling.sorrow, EffectEventTypes.music, 'decay'),
        greaterThan(
            value(SongFeeling.energy, EffectEventTypes.music, 'decay')));
    for (final feeling in SongFeeling.values) {
      for (final mood in SongMood.values) {
        for (final heard in [true, false]) {
          for (final event in songLook(mood, const ['#808080'],
                  heard: heard, feeling: feeling)
              .events) {
            for (final name in [
              'brightnessMin',
              'brightnessMax',
              'brightness'
            ]) {
              final value = event.parameters[name];
              if (value is double) {
                expect(value, inInclusiveRange(0, 1));
              }
            }
          }
        }
      }
    }
  });

  test('every word has a light that is seen at once', () {
    for (final thing in SongThing.values) {
      final player = EffectPlayer(
        effect: songLook(SongMood.plain, const ['#808080'], heard: false),
        lightIds: const ['a', 'b', 'c', 'd', 'e'],
        output: const NullLightOutput(),
      )..advance(s(1));
      final before = player.currentFrames;
      player.showOver(thingLook(thing), length: s(6));
      var change = 0.0;
      for (var i = 0; i < 20; i++) {
        player.advance(s(0.04));
        for (final (k, frame) in player.currentFrames.indexed) {
          final now = frame.color, then = before[k].color;
          final moved = (now.r * frame.brightness -
                      then.r * before[k].brightness)
                  .abs() +
              (now.g * frame.brightness - then.g * before[k].brightness).abs() +
              (now.b * frame.brightness - then.b * before[k].brightness).abs();
          change = moved > change ? moved : change;
        }
      }
      expect(change, greaterThan(0.15), reason: thing.name);
    }
  });
}
