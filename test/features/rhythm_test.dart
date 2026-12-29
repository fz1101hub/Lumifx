import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/sound/soundscape.dart';
import 'package:lumifx/src/features/fun/rhythm.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';

void main() {
  test('the notes to tap are notes of the music, never too close', () {
    for (final show in Rhythm.pieces) {
      final score = show.score;
      final sounds = {
        for (var i = 0; i < score.passages.length; i++)
          for (final beat in score.onsets(i))
            score.timeOf(i, beat).inMilliseconds,
      };
      var last = 0;
      for (final level in RhythmLevel.values) {
        final notes = Rhythm.notesOf(score, level);
        final reason = '${score.id} ${level.name}';
        expect(notes.length, greaterThanOrEqualTo(24), reason: reason);
        expect(notes.length, greaterThan(last), reason: reason);
        last = notes.length;
        expect(notes.first.at.inMilliseconds, greaterThan(2300));
        for (final (i, note) in notes.indexed) {
          expect(note.place, inInclusiveRange(0, 1));
          expect(sounds, contains(note.at.inMilliseconds), reason: reason);
          if (i > 0) {
            expect((note.at - notes[i - 1].at).inMicroseconds / 1e6,
                greaterThan(level.gap - 0.001),
                reason: reason);
          }
        }
      }
    }
  });

  test('the game plays the music of the show, with its lights low', () {
    final show = Rhythm.pieces.first;
    final effect = Rhythm.effect(show, 'x');
    expect(Rhythm.of(effect), show);
    expect(Rhythm.of(show), isNull);
    expect(soundscapeOf(effect).melody, show.score);
    expect(followsTune(effect), isTrue);
    expect(effect.loopDuration, show.loopDuration);
  });

  RhythmGame game(RhythmLevel level) =>
      RhythmGame(Rhythm.notesOf(Rhythm.pieces.first.score, level), level);

  test('taps in time win, taps that are missing do not', () {
    final all = game(RhythmLevel.rhythm);
    for (final note in all.notes) {
      expect(all.tap(note.at + const Duration(milliseconds: 40)),
          RhythmHit.perfect);
    }
    expect(all.isOver, isTrue);
    expect(all.percent, 100);
    expect(all.stars, 3);
    expect(all.bestStreak, all.notes.length);

    final half = game(RhythmLevel.rhythm);
    for (final (i, note) in half.notes.indexed) {
      if (i.isEven) {
        half.tap(note.at);
      }
    }
    half.advance(const Duration(minutes: 5));
    expect(half.isOver, isTrue);
    expect(half.percent, closeTo(50, 2));
    expect(half.bestStreak, 1);
    expect(half.stars, 1);
  });

  test('tapping away at random is not playing', () {
    final wild = game(RhythmLevel.rhythm);
    var hits = 0;
    for (var at = 0; at < 80000; at += 130) {
      if (wild.tap(Duration(milliseconds: at)) != null) {
        hits++;
      }
    }
    wild.advance(const Duration(minutes: 5));
    expect(hits, greaterThan(0));
    expect(wild.bestStreak, lessThan(4));
    expect(wild.stars, lessThan(3));
  });

  test('a slow speaker is learnt while playing', () {
    final random = math.Random(4);
    final slow = game(RhythmLevel.beat);
    final late = <RhythmHit?>[];
    for (final note in slow.notes) {
      late.add(slow.tap(
          note.at + Duration(milliseconds: 210 + random.nextInt(50) - 25)));
    }
    expect(slow.late, closeTo(0.21, 0.04));
    expect(late.skip(late.length ~/ 2).where((h) => h == RhythmHit.perfect),
        hasLength(greaterThan(late.length ~/ 2 - 3)));
    expect(slow.stars, 3);
  });

  test('the best of each piece is kept', () async {
    final store = InMemoryKeyValueStore();
    final preferences = PreferencesController(store: store);
    await preferences.load();
    expect(preferences.recordRhythm('beat:can_can', 0), isFalse);
    expect(preferences.recordRhythm('beat:can_can', 70), isTrue);
    expect(preferences.recordRhythm('beat:can_can', 60), isFalse);
    await preferences.setRhythmLevel('melody');
    await pumpEventQueue();
    final again = PreferencesController(store: store);
    await again.load();
    expect(again.rhythmBest('beat:can_can'), 70);
    expect(again.rhythmBest('melody:can_can'), 0);
    expect(again.rhythmLevel, 'melody');
  });
}
