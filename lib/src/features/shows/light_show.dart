import 'dart:math' as math;

import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/sound/score.dart';
import '../../core/sound/score_synth.dart';
import '../../core/sound/soundscape.dart';

/// What the lights do on the notes of a passage.
enum Move {
  /// The lamp where each note of the tune falls: low on the left, high on
  /// the right.
  tune,

  /// The whole room, on the strong beats.
  pulse,

  /// Every other lamp in turn, on the beats.
  halves,

  /// One lamp after another, on the beats.
  steps,

  /// A spot of light that goes along with a run of notes.
  follow,

  /// A spot of light across the room and back, a bar each way.
  wave,
}

/// How the room looks during one passage of a show.
class Look {
  const Look(
    this.background,
    this.sparks, {
    this.moves = const [Move.tune],
    this.glow = 0.24,
    this.drift = 0.04,
  });

  /// The colours the lamps drift through between one note and the next.
  final List<String> background;

  /// The colours of the notes, from the lowest to the highest.
  final List<String> sparks;

  /// One after the other, four bars each; then again from the first.
  final List<Move> moves;

  /// How bright the background is when the music is at its loudest.
  final double glow;

  /// How fast the background's colours drift.
  final double drift;

  /// The colour that stands for the passage on the show's card.
  String get mainColor => sparks[sparks.length ~/ 2];
}

/// The fewest seconds between two moments when the whole room lights up,
/// a little more than the flash guard asks for: never over three a second.
const _roomGap = 0.42;

/// And between two notes that hand the light from lamp to lamp.
const _lampGap = 0.21;
const _beatGap = 0.3;

/// Bars a move lasts before the next one takes its place.
const _phrase = 4;

/// A show: [score] with the lights of [looks], one for each passage.
///
/// Everything the lights do is worked out from the notes: when they change
/// (on the strong beats first, never faster than is safe), where (the
/// pitch of the tune), how bright (how loud the music is) and with which
/// colours (a new look at every passage).
class LightShow extends LightingEffect {
  LightShow({
    required this.score,
    required this.looks,
    required super.name,
    required super.description,
    required super.collection,
  })  : assert(looks.length == score.passages.length,
            '${score.id}: ${looks.length} looks'),
        super(
          id: '$showPrefix${score.id}',
          kind: EffectKind.show,
          events: const [],
          loopDuration: score.length + scoreRing,
          isLooping: false,
          prefersStreaming: true,
        );

  final Score score;
  final List<Look> looks;

  /// Worked out the first time they are asked for, not when the app starts.
  late final _lights = _choreography(score, looks);

  @override
  List<EffectEvent> get events => _lights;

  @override
  bool get usesMicrophone => false;
  @override
  bool get usesCamera => false;
  @override
  bool get hasRapidFlashes => false;
}

/// A moment something sounds: when, where in its passage, how much it
/// counts, and the note of the tune that starts there.
class _Moment {
  _Moment(this.at, this.passage, this.beat);

  final double at;
  final int passage;
  final double beat;
  double weight = 0;
  TuneNote? note;
}

double _seconds(Duration d) => d.inMicroseconds / 1e6;
Duration _duration(double seconds) =>
    Duration(microseconds: (seconds * 1e6).round());

List<EffectEvent> _choreography(Score score, List<Look> looks) {
  final events = <EffectEvent>[];
  final end = score.length + scoreRing;

  for (final (i, look) in looks.indexed) {
    final p = score.passages[i];
    final from = score.startOf(i);
    final to = i + 1 < looks.length ? score.startOf(i + 1) : end;
    final light = look.glow * (0.5 + 0.5 * p.loud);
    final then = look.glow * (0.5 + 0.5 * (p.loudTo ?? p.loud));
    events.add(EffectEvent(
      at: from,
      duration: to - from,
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': look.background,
        'brightnessMin': light * 0.8,
        'brightnessMax': light * 1.2,
        'speed': look.drift,
        'swell': then / light,
      },
    ));
  }

  final accents = _accents(score);
  final moments = _moments(score);
  for (final (i, look) in looks.indexed) {
    final p = score.passages[i];
    final phrases = (p.bars / _phrase).ceil();
    // A leftover bar or two go with the phrase before.
    final count = p.bars % _phrase != 0 && phrases > 1 && p.bars % _phrase <= 2
        ? phrases - 1
        : phrases;
    for (var phrase = 0; phrase < count; phrase++) {
      final first = phrase * _phrase * score.meter.toDouble();
      final last = phrase == count - 1
          ? (p.bars * score.meter).toDouble()
          : first + _phrase * score.meter;
      events.addAll(_move(
        score,
        look,
        look.moves[phrase % look.moves.length],
        [
          for (final m in moments)
            if (m.passage == i &&
                m.beat >= first - 1e-6 &&
                m.beat < last - 1e-6)
              m,
        ],
        passage: i,
        first: first,
        last: last,
      ));
    }
  }

  // Cymbals: the whole room in white gold, dying away with them.
  for (final (k, at) in accents.indexed) {
    final next = k + 1 < accents.length ? accents[k + 1] : double.infinity;
    events.add(EffectEvent(
      at: _duration(at),
      duration: _duration((next - at).clamp(_roomGap, 1.1)),
      type: EffectEventTypes.magicFlash,
      parameters: const {
        'color': '#FFF1CF',
        'target': 'all',
        'brightness': 1.0,
      },
    ));
  }

  // The last note rings out with the light.
  if (score.tune.isNotEmpty) {
    final last = score.tune.last;
    events.add(EffectEvent(
      at: last.at,
      duration: end - last.at,
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': last.loud > 0.75 ? '#FFF1CF' : looks.last.sparks.last,
        'target': 'all',
        'brightness': 0.35 + 0.65 * last.loud,
      },
    ));
  }
  return events..sort((a, b) => a.at.compareTo(b.at));
}

/// When the cymbals crash, the closest ones left out.
List<double> _accents(Score score) {
  final out = <double>[];
  for (final hit in [...score.hits]..sort((a, b) => a.at.compareTo(b.at))) {
    if (hit.drum == Drum.cymbal &&
        hit.level > 0.35 &&
        (out.isEmpty || hit.at - out.last >= _roomGap)) {
      out.add(hit.at);
    }
  }
  return out;
}

/// Every moment a note or a drum starts, in order, with how much it counts:
/// the first beat of the bar most, then the middle one, the other beats and
/// what falls between them; more if the tune moves there.
List<_Moment> _moments(Score score) {
  final byTime = <int, _Moment>{};
  for (var i = 0; i < score.passages.length; i++) {
    for (final beat in score.onsets(i)) {
      final at = _seconds(score.timeOf(i, beat));
      final inBar = beat % score.meter;
      final onBeat = (inBar - inBar.round()).abs() < 1e-6;
      byTime[(at * 1000).round()] ??= _Moment(at, i, beat)
        ..weight = inBar < 1e-6
            ? 4
            : onBeat && score.meter == 4 && inBar.round() == 2
                ? 3
                : onBeat
                    ? 2
                    : (inBar * 2 - (inBar * 2).round()).abs() < 1e-6
                        ? 1
                        : 0;
    }
  }
  for (final note in score.tune) {
    if (byTime[(_seconds(note.at) * 1000).round()] case final moment?) {
      moment
        ..note = note
        ..weight += 1.5 + math.min(1, _seconds(note.length));
    }
  }
  return byTime.values.toList()..sort((a, b) => a.at.compareTo(b.at));
}

/// The strongest of [moments] at least [gap] seconds from one another.
List<_Moment> _strongest(Iterable<_Moment> moments, double gap) {
  final out = <_Moment>[];
  for (final m in [...moments]..sort((a, b) {
      final by = b.weight.compareTo(a.weight);
      return by != 0 ? by : a.at.compareTo(b.at);
    })) {
    if (out.every((o) => (o.at - m.at).abs() >= gap - 1e-4)) {
      out.add(m);
    }
  }
  return out..sort((a, b) => a.at.compareTo(b.at));
}

Iterable<EffectEvent> _move(
  Score score,
  Look look,
  Move move,
  List<_Moment> moments, {
  required int passage,
  required double first,
  required double last,
}) sync* {
  final from = score.timeOf(passage, first);
  final to = score.timeOf(passage, last);
  final loud = score.loudAt(passage, (first + last) / 2);
  final brightness = 0.45 + 0.55 * loud;
  int since(double at) => ((at - _seconds(from)) * 1000).round();

  final place = _places([
    for (final n in score.tune)
      if (n.passage == passage) n.midi,
  ]);

  if (move == Move.wave || move == Move.follow) {
    final points = <num>[];
    if (move == Move.wave) {
      for (var bar = 0; first + bar * score.meter <= last + 1e-6; bar++) {
        final at = score.timeOf(passage, first + bar * score.meter);
        points.addAll([
          since(_seconds(at)),
          (first / score.meter + bar).round().isEven ? 0 : 1,
        ]);
      }
    } else {
      final notes = [
        for (final m in moments)
          if (m.note case final note?) (m.at, place(note.midi)),
      ];
      for (final (k, (at, _)) in notes.indexed) {
        // The run as a whole, not each of its steps.
        var sum = 0.0;
        var weights = 0.0;
        for (var j = math.max(0, k - 2);
            j <= math.min(notes.length - 1, k + 2);
            j++) {
          final weight = 3.0 - (j - k).abs();
          sum += notes[j].$2 * weight;
          weights += weight;
        }
        points.addAll([since(at), _round(sum / weights)]);
      }
    }
    if (points.length >= 4) {
      yield EffectEvent(
        at: from,
        duration: to - from,
        type: EffectEventTypes.follow,
        parameters: {
          'points': points,
          'palette': look.sparks,
          'brightness': brightness,
        },
      );
    }
    return;
  }

  final chosen = _strongest(
    move == Move.tune
        ? moments.where((m) => m.note != null)
        : moments.where((m) => m.weight >= 1),
    switch (move) {
      Move.pulse => _roomGap,
      Move.tune => _lampGap,
      _ => _beatGap,
    },
  );
  // A breath before the next move: its first note lights up in time.
  if (chosen.length > 1) {
    chosen.removeWhere((m) => _seconds(to) - m.at < _roomGap - 1e-4);
  }
  if (move == Move.tune) {
    // The same note again so soon would leave its lamp simply on: one of
    // the two is let go, and the other seen to start.
    var last = double.negativeInfinity;
    var where = -1.0;
    chosen.removeWhere((m) {
      final here = place(m.note!.midi);
      if (m.at - last < _roomGap && (here - where).abs() < 0.12) {
        return true;
      }
      last = m.at;
      where = here;
      return false;
    });
  }
  if (chosen.isEmpty) {
    return;
  }
  yield EffectEvent(
    at: from,
    duration: to - from + const Duration(milliseconds: 70),
    type: EffectEventTypes.notes,
    parameters: {
      'where': switch (move) {
        Move.pulse => 'all',
        Move.halves => 'halves',
        Move.steps => 'steps',
        _ => 'tune',
      },
      'at': [for (final m in chosen) since(m.at)],
      if (move == Move.tune)
        'positions': [for (final m in chosen) _round(place(m.note!.midi))],
      if (move == Move.steps && (first / score.meter / _phrase).round().isOdd)
        'reverse': true,
      'palette': look.sparks,
      'brightness': brightness,
    },
  );
}

/// Where each of [pitches] falls along the room, from the lowest (0) to the
/// highest (1): partly by how high it is, mostly by its turn among those
/// that are played, so that one far note does not crowd all the others on
/// the same lamp.
double Function(int midi) _places(List<int> pitches) {
  final played = pitches.toSet().toList()..sort();
  if (played.length < 2) {
    return (_) => 0.5;
  }
  final low = played.first;
  final range = played.last - low;
  return (midi) =>
      0.35 * (midi - low) / range +
      0.65 * played.indexOf(midi) / (played.length - 1);
}

double _round(double value) => (value * 1000).round() / 1000;
