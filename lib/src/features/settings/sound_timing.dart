import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/sound/melodies.dart';
import '../../core/sound/soundscape.dart';

/// Taps along with a steady beat, heard or seen: how far after the beat
/// they come, on the whole.
///
/// A person tapping along is early or late by a habit of their own, the
/// same with the ears and the eyes; the difference between the two is what
/// the speaker adds.
class BeatTaps {
  static final beat = metronome.beat;

  /// Getting into the rhythm: these do not count.
  static const warmUp = 2;
  static const needed = 8;

  /// Taps further than this from the middle one, on the whole, are no
  /// rhythm at all.
  static const _scatter = Duration(milliseconds: 90);

  /// The earliest a tap may be before its beat; later ones are after the
  /// beat before. Speakers are late, never early.
  static const _earliest = Duration(milliseconds: 300);

  final _offsets = <Duration>[];
  int _taps = 0;

  int get counted => _offsets.length;
  bool get isComplete => counted >= needed;

  /// A tap with the effect at [position].
  void add(Duration position) {
    if (++_taps > warmUp && !isComplete) {
      final since = (position + _earliest).inMicroseconds % beat.inMicroseconds;
      _offsets.add(Duration(microseconds: since) - _earliest);
    }
  }

  /// The middle tap after the beat; null when they follow no rhythm.
  Duration? get offset {
    if (!isComplete) {
      return null;
    }
    final middle = _median(_offsets);
    final scatter = _median([for (final o in _offsets) (o - middle).abs()]);
    return scatter > _scatter ? null : middle;
  }

  static Duration _median(List<Duration> values) {
    final sorted = [...values]..sort();
    final half = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[half]
        : (sorted[half - 1] + sorted[half]) ~/ 2;
  }
}

/// How much later than the lights the sound comes, from taps along with
/// each; the lights were already waiting for [current].
Duration soundDelayFrom({
  required Duration heard,
  required Duration seen,
  required Duration current,
}) =>
    // In steps of ten: more would be pretending.
    Duration(
        milliseconds:
            ((heard - seen + current).inMilliseconds / 10).round() * 10);

enum TimingBeat { sound, light, both }

/// The beat to tap along with: ticks with the lamps still, flashes in
/// silence, or both together.
LightingEffect timingEffect(TimingBeat beat, {required String name}) {
  const times = 2;
  final length = metronome.length * times;
  return LightingEffect(
    id: beat == TimingBeat.light
        ? '${LightingEffect.generatedPrefix}beat'
        : '$melodyEffectPrefix${metronome.id}:$times:${beat.name}',
    name: name,
    kind: EffectKind.interactive,
    isLooping: false,
    loopDuration: length,
    events: [
      EffectEvent(
        at: Duration.zero,
        duration: length,
        type: EffectEventTypes.ambientPalette,
        parameters: const {
          'palette': ['#1C2A6B', '#1C2A6B'],
          'brightnessMin': 0.08,
          'brightnessMax': 0.08,
          'speed': 0.01,
        },
      ),
      if (beat != TimingBeat.sound)
        for (final (at, _, _) in metronome.timeline(times: times))
          EffectEvent(
            at: at,
            duration: const Duration(milliseconds: 400),
            type: EffectEventTypes.magicFlash,
            parameters: const {
              'color': '#FFFFFF',
              'target': 'all',
              'brightness': 0.9,
            },
          ),
    ],
  );
}
