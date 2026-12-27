import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/sound/score.dart';
import 'package:lumifx/src/core/sound/score_synth.dart';
import 'package:lumifx/src/core/sound/synth.dart';

double _rms(Float32List s) =>
    math.sqrt(s.fold<double>(0, (a, x) => a + x * x) / s.length);

Float32List _between(Float32List s, double from, double to) =>
    Float32List.sublistView(
        s, (from * sampleRate).round(), (to * sampleRate).round());

/// How much of [s] is at [frequency] (Goertzel).
double _at(Float32List s, double frequency) {
  final c = 2 * math.cos(2 * math.pi * frequency / sampleRate);
  var a = 0.0;
  var b = 0.0;
  for (final x in s) {
    final next = x + c * a - b;
    b = a;
    a = next;
  }
  return math.sqrt(math.max(0, a * a + b * b - c * a * b)) / s.length;
}

void main() {
  test('a line reads as notes, chords, rests and lengths', () {
    final (events, beats) =
        const Line(Voice.flute, 'c4 d4:.5 e4 | r:1 c4+e4+g4:1/3 bb3 f#5 |')
            .events(2);
    expect(events.map((e) => (e.$1, e.$2)).take(4),
        [(0.0, 1.0), (1.0, 0.5), (1.5, 0.5), (2.0, 1.0)]);
    expect([
      for (final (_, _, midis) in events) midis
    ], [
      [60],
      [62],
      [64],
      <int>[],
      [60, 64, 67],
      [58],
      [78],
    ]);
    expect(beats, closeTo(4, 1e-9));
    final (up, _) = const Line(Voice.flute, 'c4', shift: 12).events(4);
    expect(up.single.$3, [72]);
  });

  test('a mistake in a line is found', () {
    expect(() => const Line(Voice.flute, 'c4 d4 e4 |').events(4),
        throwsFormatException);
    expect(
        () => const Line(Voice.flute, 'h4').events(4), throwsFormatException);
  });

  final score = Score(
    id: 'test',
    meter: 4,
    room: 0,
    passages: const [
      Passage(
        bars: 2,
        bpm: 120,
        loud: 0.5,
        tune: Line(Voice.flute, 'a4 b4 c5 r |'),
        others: [Line(Voice.bass, 'a2:2 e2 |', short: true)],
      ),
      Passage(
        bars: 1,
        bpm: 60,
        bpmTo: 120,
        loud: 0.5,
        loudTo: 1,
        tune: Line(Voice.brass, 'a4+c5:4 |'),
        drums: [Beat(Drum.snare, 'X.o. x...')],
      ),
    ],
  );

  test('a short line goes round until its passage is full', () {
    expect(score.tune.take(6).map((n) => (n.at.inMilliseconds, n.midi)), [
      (0, 69), (500, 71), (1000, 72), (2000, 69), (2500, 71), (3000, 72), //
    ]);
    expect(score.tune.last.midi, 72, reason: 'the highest of the chord');
    expect(score.notes.where((n) => n.voice == Voice.bass), hasLength(4));
    expect(score.notes.firstWhere((n) => n.voice == Voice.bass).length,
        closeTo(0.5, 1e-9),
        reason: 'staccato');
  });

  test('the tempo and the loudness change evenly', () {
    expect(score.startOf(1), const Duration(seconds: 4));
    // Four beats from 60 to 120: ln 2 × 4 seconds.
    expect(score.length.inMilliseconds, closeTo(4000 + 2773, 2));
    final beats = [for (var b = 0; b <= 4; b++) score.timeOf(1, b.toDouble())];
    for (var b = 0; b + 2 < beats.length; b++) {
      expect(beats[b + 2] - beats[b + 1], lessThan(beats[b + 1] - beats[b]));
    }
    expect(score.loudAt(1, 2), closeTo(0.75, 1e-9));
  });

  test('drums strike where they are written', () {
    final hits = score.hits;
    expect(hits, hasLength(3));
    expect(hits.first.at, closeTo(4, 1e-9));
    expect(hits[1].level, lessThan(hits.first.level));
    expect(hits[2].at, closeTo(score.timeOf(1, 2).inMicroseconds / 1e6, 1e-5));
    expect(score.onsets(1), {0.0, 1.0, 2.0});
  });

  test('it sounds: every note at its pitch, never breaking up', () {
    final sound = score.synthesize();
    expect(
        sound.length,
        closeTo(
            (score.length + scoreRing).inMicroseconds * sampleRate / 1e6, 2));
    expect(sound.every((s) => s.abs() <= 0.96), isTrue);
    final first = _between(sound, 0.05, 0.45);
    final second = _between(sound, 0.55, 0.95);
    expect(_at(first, 440), greaterThan(_at(first, 493.9) * 4));
    expect(_at(second, 493.9), greaterThan(_at(second, 440) * 4));
    // The rest is a rest (the bass stops after half its length).
    expect(_rms(_between(sound, 1.75, 1.95)), lessThan(_rms(first) / 4));
    // And the end dies away.
    expect(_rms(_between(sound, 8.9, 9.2)), lessThan(0.002));
  });

  test('every voice and every drum makes a sound', () {
    for (final voice in Voice.values) {
      final sound = Score(id: 'v', meter: 4, passages: [
        Passage(bars: 1, bpm: 120, tune: Line(voice, 'a3:2 e4 |')),
      ]).synthesize();
      expect(_rms(_between(sound, 0, 2)), greaterThan(0.02),
          reason: voice.name);
    }
    for (final drum in Drum.values) {
      final sound = Score(id: 'd', meter: 4, passages: [
        Passage(
          bars: 1,
          bpm: 120,
          tune: const Line(Voice.flute, 'r:4 |'),
          drums: [Beat(drum, 'X...')],
        ),
      ]).synthesize();
      expect(_rms(_between(sound, 0, 0.1)), greaterThan(0.02),
          reason: drum.name);
    }
  });
}
