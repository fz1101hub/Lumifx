import 'dart:math' as math;
import 'dart:typed_data';

import 'score_synth.dart';
import 'tune.dart';

/// Who plays a [Line] of a [Score]; how each sounds is in `score_synth`.
enum Voice {
  strings,
  pizzicato,
  brass,
  flute,
  reed,
  organ,
  piano,
  harp,
  celesta,
  chimes,
  choir,
  bass,
  synth,
  synthBass,
  timpani,
}

/// What a [Beat] strikes.
enum Drum { kick, snare, hat, clap, cymbal, tambourine }

/// One voice of a [Passage], written out as text:
///
/// * a note is its name and octave, `c4` the middle C, with `#` or `b`
///   (`f#5`, `bb3`); notes together are joined by `+`; `r` is a rest;
/// * `:` and a number of beats say how long, `:.5` or `:1/3`; without, a
///   note lasts as long as the one before it;
/// * `|` marks the end of a bar (and is checked: see [events]).
///
/// A line shorter than its passage starts again, as often as it fits.
class Line {
  const Line(
    this.voice,
    this.text, {
    this.volume = 1,
    this.shift = 0,
    this.short = false,
  });

  final Voice voice;
  final String text;

  /// Next to the other lines.
  final double volume;

  /// Semitones up (or down).
  final int shift;

  /// Staccato: each note is let go halfway.
  final bool short;

  static final _note = RegExp(r'^([a-g])(#|b)?(\d)$');
  static const _names = {
    'c': 0, 'd': 2, 'e': 4, 'f': 5, 'g': 7, 'a': 9, 'b': 11, //
  };

  static double _beats(String text) => switch (text.split('/')) {
        [final a, final b] => double.parse(a) / double.parse(b),
        _ => double.parse(text),
      };

  int _midi(String text) {
    final match = _note.firstMatch(text);
    if (match == null) {
      throw FormatException('Not a note', text);
    }
    return 12 * (int.parse(match[3]!) + 1) +
        _names[match[1]]! +
        switch (match[2]) { '#' => 1, 'b' => -1, _ => 0 } +
        shift;
  }

  /// Once through: where each note starts, how long it lasts, and what it
  /// is (nothing for a rest), in beats; and where it ends. A bar line
  /// that is not where [meter] puts one is a mistake in the text.
  (List<(double at, double beats, List<int> midis)>, double) events(int meter) {
    final out = <(double, double, List<int>)>[];
    var at = 0.0;
    var beats = 1.0;
    for (final word in text.trim().split(RegExp(r'\s+'))) {
      if (word == '|') {
        final bars = at / meter;
        if ((bars - bars.round()).abs() > 1e-6) {
          throw FormatException('Bar line after $at beats', text);
        }
        continue;
      }
      final [name, ...length] = word.split(':');
      if (length.isNotEmpty) {
        beats = _beats(length.single);
      }
      out.add((
        at,
        beats,
        name == 'r' ? const [] : [for (final n in name.split('+')) _midi(n)],
      ));
      at += beats;
    }
    return (out, at);
  }
}

/// A rhythm on [drum]: one character a step (`X` hard, `x` as written, `o`
/// soft, `.` nothing; spaces are only for reading), spread evenly over
/// [bars] bars and repeated through the passage.
class Beat {
  const Beat(this.drum, this.steps, {this.bars = 1, this.volume = 1});

  final Drum drum;
  final String steps;
  final int bars;
  final double volume;
}

/// A stretch of a [Score] with one mood: its tempo and loudness (each may
/// change evenly to another), who plays the tune and who accompanies. The
/// lights change scene from one passage to the next.
class Passage {
  const Passage({
    required this.bars,
    required this.bpm,
    required this.tune,
    this.bpmTo,
    this.loud = 0.7,
    this.loudTo,
    this.others = const [],
    this.drums = const [],
  });

  final int bars;
  final double bpm;
  final double? bpmTo;

  /// 0 barely heard, 1 as loud as it gets: the lights follow it too.
  final double loud;
  final double? loudTo;

  /// The voice the lights follow note by note.
  final Line tune;
  final List<Line> others;
  final List<Beat> drums;
}

/// One note of a [Score], in seconds from its start.
class ScoreNote {
  const ScoreNote({
    required this.voice,
    required this.midi,
    required this.at,
    required this.length,
    required this.level,
    this.lead = false,
  });

  final Voice voice;
  final int midi;
  final double at;
  final double length;

  /// How loud, 0..1.
  final double level;

  /// Whether it is part of the tune.
  final bool lead;
}

/// One stroke of a [Drum], in seconds from the start.
class ScoreHit {
  const ScoreHit({required this.drum, required this.at, required this.level});

  final Drum drum;
  final double at;
  final double level;
}

/// A note of the tune, for the lights: when, how long, its pitch, where it
/// falls in the music (its [beat] from the start of its [passage]) and how
/// loud the music is there.
class TuneNote {
  const TuneNote({
    required this.at,
    required this.length,
    required this.midi,
    required this.passage,
    required this.beat,
    required this.loud,
  });

  final Duration at;
  final Duration length;
  final int midi;
  final int passage;
  final double beat;
  final double loud;
}

/// A piece for several voices, made of [passages] played one after the
/// other: the music of a light show. The app plays it itself, so there is
/// no recording to license; the pieces are old enough to be everybody's,
/// or our own.
class Score implements Tune {
  Score({
    required this.id,
    required this.meter,
    required this.passages,
    this.room = 0.25,
  });

  @override
  final String id;

  /// Beats in a bar.
  final int meter;
  final List<Passage> passages;

  /// How much the hall rings, 0..1: an organ in a church, a dry pop beat.
  final double room;

  /// When each passage starts, in seconds, and when the last ends.
  late final List<double> _starts = () {
    final out = [0.0];
    for (final p in passages) {
      out.add(out.last + _within(p, (p.bars * meter).toDouble()));
    }
    return out;
  }();

  /// How many seconds into [p] its beat [beat] comes. The tempo changes
  /// evenly from beat to beat.
  double _within(Passage p, double beat) {
    final from = p.bpm;
    final change = (p.bpmTo ?? from) - from;
    if (change.abs() < 1e-9) {
      return beat * 60 / from;
    }
    final beats = p.bars * meter;
    return 60 * beats / change * math.log(1 + change * beat / (beats * from));
  }

  double _loudAt(Passage p, double beat) =>
      p.loud + ((p.loudTo ?? p.loud) - p.loud) * beat / (p.bars * meter);

  /// Loudness as the ear takes it: from half to full is twice as loud.
  static double _gain(double loud) =>
      math.pow(10, (loud.clamp(0.0, 1.0) - 1) * 0.9).toDouble();

  static Duration _duration(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());

  @override
  Duration get length => _duration(_starts.last);

  /// When passage [index] starts; one past the last is the end.
  Duration startOf(int index) => _duration(_starts[index]);

  /// When [beat] of passage [index] comes.
  Duration timeOf(int index, double beat) =>
      _duration(_starts[index] + _within(passages[index], beat));

  /// How loud the music is at [beat] of passage [index].
  double loudAt(int index, double beat) => _loudAt(passages[index], beat);

  /// Every note of [line] in passage [index], the line repeated to fill it.
  Iterable<(double at, double beats, List<int> midis)> _played(
      int index, Line line) sync* {
    final beats = passages[index].bars * meter;
    final (events, once) = line.events(meter);
    for (var from = 0.0; from < beats - 1e-6; from += once) {
      for (final (at, length, midis) in events) {
        if (midis.isNotEmpty) {
          yield (from + at, length, midis);
        }
      }
    }
  }

  /// The notes of every voice.
  List<ScoreNote> get notes => [
        for (final (index, p) in passages.indexed)
          for (final line in [p.tune, ...p.others])
            for (final (at, beats, midis) in _played(index, line))
              for (final midi in midis)
                ScoreNote(
                  lead: identical(line, p.tune),
                  voice: line.voice,
                  midi: midi,
                  at: _starts[index] + _within(p, at),
                  length: (_within(p, at + beats) - _within(p, at)) *
                      (line.short ? 0.5 : 1),
                  // The first beat of a bar leans in a little.
                  level: line.volume *
                      _gain(_loudAt(p, at)) *
                      (at % meter < 1e-6 ? 1 : 0.88),
                ),
      ];

  /// The beats of passage [index] where something starts to sound.
  Set<double> onsets(int index) {
    final p = passages[index];
    double tidy(double beat) => (beat * 1e6).round() / 1e6;
    return {
      for (final line in [p.tune, ...p.others])
        for (final (at, _, _) in _played(index, line)) tidy(at),
      for (final beat in p.drums)
        for (final (at, _) in _struck(p, beat)) tidy(at),
    };
  }

  /// The strokes of every drum.
  List<ScoreHit> get hits => [
        for (final (index, p) in passages.indexed)
          for (final beat in p.drums)
            for (final (at, level) in _struck(p, beat))
              ScoreHit(
                drum: beat.drum,
                at: _starts[index] + _within(p, at),
                level: level * beat.volume * _gain(_loudAt(p, at)),
              ),
      ];

  Iterable<(double at, double level)> _struck(Passage p, Beat beat) sync* {
    final steps = beat.steps.replaceAll(' ', '');
    final step = beat.bars * meter / steps.length;
    final all = p.bars * meter;
    for (var i = 0; i * step < all - 1e-6; i++) {
      final level = switch (steps[i % steps.length]) {
        'X' => 1.0,
        'x' => 0.7,
        'o' => 0.35,
        '.' => 0.0,
        final other => throw FormatException('Not a drum step', other),
      };
      if (level > 0) {
        yield (i * step, level);
      }
    }
  }

  /// The tune alone, the highest note where it has several: what the
  /// lights follow.
  late final List<TuneNote> tune = [
    for (final (index, p) in passages.indexed)
      for (final (at, beats, midis) in _played(index, p.tune))
        TuneNote(
          at: timeOf(index, at),
          length: timeOf(index, at + beats) - timeOf(index, at),
          midi: midis.reduce(math.max),
          passage: index,
          beat: at,
          loud: _loudAt(p, at),
        ),
  ];

  @override
  Float32List synthesize({int times = 1}) => synthesizeScore(this);
}
