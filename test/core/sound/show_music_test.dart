import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/sound/show_music.dart';
import 'package:lumifx/src/core/sound/synth.dart';

/// The start of each tune as everybody knows it: the notes, from the first
/// one of the melody (MIDI numbers).
const _starts = {
  'mountain_king': (1, [47, 49, 50, 52, 54, 50, 54, 53, 49, 53]),
  'can_can': (1, [79, 81, 84, 83, 81, 86, 86, 86, 88, 83, 84, 81, 81]),
  'william_tell': (1, [71, 71, 71, 71, 71, 71, 76, 78, 80]),
  'spring': (1, [80, 80, 80, 78, 76, 83, 83, 81, 80]),
  'ode_to_joy': (1, [66, 66, 67, 69, 69, 67, 66, 64, 62, 62, 64, 66]),
  'blue_danube': (1, [62, 66, 69, 69, 62, 62, 66, 69, 69, 61, 61, 64, 71]),
  'bumblebee': (0, [88, 87, 86, 85, 86, 85, 84, 83, 84, 83, 82, 81]),
  'toccata': (0, [81, 79, 81, 79, 77, 76, 74, 73, 74]),
  'canon_in_d': (1, [78, 76, 74, 73, 71, 69, 71, 73]),
  'gymnopedie': (1, [78, 81, 79, 78, 73, 71, 73, 74, 69]),
  'happy_birthday': (0, [74, 74, 76, 74, 79, 78, 74, 74, 76, 74, 81, 79]),
  'radetzky_march': (1, [78, 78, 77, 78, 78, 77, 78, 76, 74, 78, 77]),
  'carol_of_the_bells': (0, [82, 81, 82, 79, 82, 81, 82, 79]),
  'sugar_plum_fairy': (1, [91, 88, 91, 90, 87, 88, 86, 86, 86]),
  'russian_dance': (0, [79, 79, 78, 79, 79, 76, 74, 72, 76]),
};

void main() {
  test('sixteen pieces, each with its own name and a watchable length', () {
    expect({for (final s in showScores) s.id}, hasLength(16));
    for (final score in showScores) {
      expect(score.length, greaterThan(const Duration(seconds: 40)),
          reason: score.id);
      expect(score.length, lessThan(const Duration(seconds: 100)),
          reason: score.id);
    }
  });

  test('every line fills its passage, bar by bar', () {
    for (final score in showScores) {
      for (final (i, p) in score.passages.indexed) {
        for (final line in [p.tune, ...p.others]) {
          // Reading it checks the bar lines.
          final (_, beats) = line.events(score.meter);
          final times = p.bars * score.meter / beats;
          expect(times, closeTo(times.roundToDouble(), 1e-6),
              reason: '${score.id}, passage $i: ${line.text}');
          expect(times, greaterThan(0.99),
              reason: '${score.id}, passage $i: ${line.text}');
        }
        for (final beat in p.drums) {
          expect(p.bars % beat.bars, 0,
              reason: '${score.id}, passage $i: ${beat.drum}');
        }
      }
    }
  });

  test('the tunes start as everybody knows them', () {
    for (final score in showScores) {
      if (score.id == 'neon') {
        continue; // Our own.
      }
      final (passage, notes) = _starts[score.id]!;
      expect(
        [
          for (final n in score.tune.where((n) => n.passage >= passage)) n.midi,
        ].take(notes.length),
        notes,
        reason: score.id,
      );
    }
  });

  test('every note is one a loudspeaker can play', () {
    for (final score in showScores) {
      for (final note in score.notes) {
        expect(note.midi, inInclusiveRange(28, 103), reason: score.id);
        expect(note.length, greaterThan(0.015), reason: score.id);
        expect(note.level, inInclusiveRange(0.0, 1.0), reason: score.id);
      }
    }
  });

  test('all about as loud, and never breaking up', () {
    final levels = <double>[];
    for (final score in showScores) {
      final sound = score.synthesize();
      var peak = 0.0;
      var sum = 0.0;
      for (final s in sound) {
        peak = math.max(peak, s.abs());
        sum += s * s;
      }
      expect(peak, inInclusiveRange(0.4, 0.96), reason: score.id);
      levels.add(math.sqrt(sum / sound.length));
      // Nothing to wait for: it is heard within a bar.
      final start = sound.take(2 * sampleRate).map((s) => s.abs());
      expect(start.reduce(math.max), greaterThan(0.05), reason: score.id);
    }
    expect(levels.reduce(math.max) / levels.reduce(math.min), lessThan(1.8));
  });
}
