import 'dart:math' as math;

import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/sound/score.dart';
import '../../core/sound/score_synth.dart';
import '../../core/sound/soundscape.dart';
import '../shows/light_show.dart';
import '../shows/show_catalog.dart';

/// How much of the music there is to tap.
enum RhythmLevel {
  /// The strong beats, far apart: for the little ones.
  beat(gap: 0.86, perfect: 0.11, good: 0.24, lead: 2.6),

  /// Beat by beat.
  rhythm(gap: 0.48, perfect: 0.08, good: 0.18, lead: 2.1),

  /// The notes of the tune.
  melody(gap: 0.30, perfect: 0.06, good: 0.13, lead: 1.7);

  const RhythmLevel({
    required this.gap,
    required this.perfect,
    required this.good,
    required this.lead,
  });

  /// The fewest seconds between two taps.
  final double gap;

  /// How far from the note, in seconds, a tap may be.
  final double perfect;
  final double good;

  /// How many seconds ahead a note comes into sight.
  final double lead;
}

/// A moment of the music to tap on.
class RhythmNote {
  const RhythmNote(this.at, this.place);

  final Duration at;

  /// How high the music is there, 0 to 1: on which side the note comes
  /// from, and which lamp it lights.
  final double place;
}

enum RhythmHit { perfect, good, missed }

/// The music of the game, its lights and its notes.
abstract final class Rhythm {
  /// From the easiest to follow to the wildest.
  static const _pieces = [
    'ode_to_joy',
    'blue_danube',
    'radetzky_march',
    'neon',
    'can_can',
    'spring',
    'russian_dance',
    'william_tell',
    'carol_of_the_bells',
    'mountain_king',
  ];

  static final List<LightShow> pieces = [
    for (final id in _pieces)
      builtinShows
          .whereType<LightShow>()
          .firstWhere((show) => show.score.id == id),
  ];

  /// Nothing to tap before this: time to see the first note come.
  static const start = 2.4;

  /// The lights of the game on [show]: its colours, low, for the taps to
  /// light up.
  static LightingEffect effect(LightShow show, String name) => LightingEffect(
        id: '$rhythmPrefix${show.score.id}',
        name: name,
        kind: EffectKind.interactive,
        isLooping: false,
        prefersStreaming: true,
        loopDuration: show.score.length + scoreRing,
        events: [
          for (final (i, look) in show.looks.indexed)
            EffectEvent(
              at: show.score.startOf(i),
              duration: (i + 1 < show.looks.length
                      ? show.score.startOf(i + 1)
                      : show.score.length + scoreRing) -
                  show.score.startOf(i),
              type: EffectEventTypes.ambientPalette,
              parameters: {
                'palette': look.background,
                'brightnessMin': look.glow * 0.45,
                'brightnessMax': look.glow * 0.65,
                'speed': look.drift,
              },
            ),
        ],
      );

  /// The piece [effect] plays the game on; null for any other effect.
  static LightShow? of(LightingEffect effect) {
    if (!effect.id.startsWith(rhythmPrefix)) {
      return null;
    }
    final id = effect.id.substring(rhythmPrefix.length);
    return pieces.where((show) => show.score.id == id).firstOrNull;
  }

  /// After a game well played: gold all round the room, three times.
  static LightingEffect bravo(String name) => LightingEffect(
        id: '${LightingEffect.generatedPrefix}bravo',
        name: name,
        kind: EffectKind.interactive,
        isLooping: false,
        loopDuration: const Duration(seconds: 6),
        events: [
          const EffectEvent(
            at: Duration.zero,
            duration: Duration(seconds: 6),
            type: EffectEventTypes.ambientPalette,
            parameters: {
              'palette': ['#FFB347', '#FF6FA8', '#8F7BFF', '#5BD9C0'],
              'brightnessMin': 0.35,
              'brightnessMax': 0.7,
              'speed': 0.3,
            },
          ),
          for (final at in const [0, 700, 1400])
            EffectEvent(
              at: Duration(milliseconds: at),
              duration: const Duration(milliseconds: 650),
              type: EffectEventTypes.magicFlash,
              parameters: const {
                'color': '#FFE3A0',
                'target': 'all',
                'brightness': 1.0,
              },
            ),
        ],
      );

  /// The notes of [score] to tap at [level]: the strongest moments of the
  /// music, never closer than the level allows.
  static List<RhythmNote> notesOf(Score score, RhythmLevel level) {
    double seconds(Duration d) => d.inMicroseconds / 1e6;
    final tune = {
      for (final note in score.tune) (seconds(note.at) * 1000).round(): note,
    };
    final moments = <({double at, double weight})>[];
    for (var i = 0; i < score.passages.length; i++) {
      for (final beat in score.onsets(i)) {
        final at = seconds(score.timeOf(i, beat));
        final inBar = beat % score.meter;
        final onBeat = (inBar - inBar.round()).abs() < 1e-6;
        final weight = inBar < 1e-6
            ? 4.0
            : onBeat && score.meter == 4 && inBar.round() == 2
                ? 3.0
                : onBeat
                    ? 2.0
                    : (inBar * 2 - (inBar * 2).round()).abs() < 1e-6
                        ? 1.0
                        : 0.0;
        // Only what can be counted along, until the tune itself is asked.
        if (level != RhythmLevel.melody && weight < 2) {
          continue;
        }
        // A waltz is counted by the bar: for the little ones, every other.
        if (level == RhythmLevel.beat &&
            score.meter == 3 &&
            (beat / 3).floor().isOdd) {
          continue;
        }
        final sung = tune.containsKey((at * 1000).round());
        moments.add((
          at: at,
          weight:
              weight + (sung ? (level == RhythmLevel.melody ? 2.6 : 0.5) : 0),
        ));
      }
    }
    moments.sort((a, b) {
      final by = b.weight.compareTo(a.weight);
      return by != 0 ? by : a.at.compareTo(b.at);
    });
    final chosen = <double>[];
    for (final m in moments) {
      if (m.at >= start &&
          chosen.every((c) => (c - m.at).abs() >= level.gap - 1e-4)) {
        chosen.add(m.at);
      }
    }
    chosen.sort();
    final pitches = {for (final n in score.tune) n.midi}.toList()..sort();
    final sung = score.tune;
    var next = 0;
    return [
      for (final at in chosen)
        RhythmNote(
          Duration(microseconds: (at * 1e6).round()),
          () {
            while (next + 1 < sung.length &&
                seconds(sung[next + 1].at) <= at + 0.001) {
              next++;
            }
            return pitches.length < 2
                ? 0.5
                : pitches.indexOf(sung[next].midi) / (pitches.length - 1);
          }(),
        ),
    ];
  }
}

/// A game being played: which notes were tapped, and how well.
class RhythmGame {
  RhythmGame(this.notes, this.level, {Duration late = Duration.zero})
      : results = List.filled(notes.length, null),
        _late = (_habit + late.inMicroseconds / 1e6).clamp(_soonest, _latest);

  final List<RhythmNote> notes;
  final RhythmLevel level;

  /// How each note went; null for those still to come.
  final List<RhythmHit?> results;

  /// How much later than the music plays the taps come, on the whole: the
  /// speaker's delay and the player's own. Learnt as they play.
  double get late => _late;
  double _late;
  static const _habit = 0.03;
  static const _soonest = -0.10;
  static const _latest = 0.34;
  final _errors = <double>[];

  int _next = 0;

  /// Notes tapped in a row, now and at best.
  int get streak => _streak;
  int _streak = 0;
  int get bestStreak => _bestStreak;
  int _bestStreak = 0;

  /// The note last tapped, or missed.
  int? get lastNote => _last;
  int? _last;

  int get perfect => _count(RhythmHit.perfect);
  int get good => _count(RhythmHit.good);
  int _count(RhythmHit hit) => results.where((r) => r == hit).length;

  bool get isOver => _next >= notes.length;

  /// How well it went, 0 to 100.
  int get percent =>
      notes.isEmpty ? 0 : ((perfect + good * 0.7) / notes.length * 100).round();

  /// Stars for it: one for keeping up, three for hardly missing any.
  int get stars => percent >= 85
      ? 3
      : percent >= 60
          ? 2
          : percent >= 30
              ? 1
              : 0;

  double _at(int i) => notes[i].at.inMicroseconds / 1e6;

  /// A tap with the music at [position]; null when no note is near.
  RhythmHit? tap(Duration position) {
    final now = position.inMicroseconds / 1e6;
    advance(position);
    if (isOver) {
      return null;
    }
    // The nearest of the notes still to come.
    var i = _next;
    double off(int i) => now - _at(i) - _late;
    if (i + 1 < notes.length && off(i + 1).abs() < off(i).abs()) {
      i++;
    }
    final error = off(i);
    if (error.abs() > level.good) {
      _learn(error);
      // Tapping at random keeps no streak.
      _streak = 0;
      return null;
    }
    for (; _next < i; _next++) {
      results[_next] = RhythmHit.missed;
      _streak = 0;
    }
    final hit =
        error.abs() <= level.perfect ? RhythmHit.perfect : RhythmHit.good;
    results[i] = hit;
    _last = i;
    _next = i + 1;
    _streak++;
    _bestStreak = math.max(_bestStreak, _streak);
    _learn(error);
    return hit;
  }

  /// Lets go of the notes the music has passed; true if one was missed.
  bool advance(Duration position) {
    final now = position.inMicroseconds / 1e6;
    var missed = false;
    while (_next < notes.length && now - _at(_next) - _late > level.good) {
      results[_next] = RhythmHit.missed;
      _last = _next;
      _next++;
      _streak = 0;
      missed = true;
    }
    return missed;
  }

  /// Taps that are all late (a Bluetooth speaker) or all early are in time
  /// with what is heard: the middle of the last ones moves the mark.
  void _learn(double error) {
    if (error.abs() > level.gap / 2) {
      return;
    }
    _errors.add(error);
    if (_errors.length < 5) {
      return;
    }
    final sorted = [..._errors]..sort();
    final middle = sorted[sorted.length ~/ 2];
    _late = (_late + middle * 0.6).clamp(_soonest, _latest);
    _errors.clear();
  }
}
