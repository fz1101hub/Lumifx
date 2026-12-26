import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/core/sound/soundscape.dart';
import 'package:lumifx/src/features/settings/sound_timing.dart';

void main() {
  /// Taps along [late] after each beat, a little unevenly.
  BeatTaps taps(int late, {List<int> uneven = const [0, 12, -9, 20, -15, 4]}) {
    final taps = BeatTaps();
    for (var i = 0; !taps.isComplete; i++) {
      taps.add(BeatTaps.beat * (i + 1) +
          Duration(milliseconds: late + uneven[i % uneven.length]));
    }
    return taps;
  }

  test('the middle of the taps is what counts', () {
    for (final late in [-60, 0, 180, 420, 700]) {
      expect(taps(late).offset!.inMilliseconds, closeTo(late, 15),
          reason: '$late ms');
    }
    // One missed beat, or a sneeze, does not move it.
    final sneeze = BeatTaps();
    for (var i = 0; i < 10; i++) {
      sneeze.add(BeatTaps.beat * i + Duration(milliseconds: i == 5 ? 600 : 90));
    }
    expect(sneeze.offset, const Duration(milliseconds: 90));
  });

  test('the first taps get into the rhythm, and too few say nothing', () {
    final taps = BeatTaps()
      ..add(const Duration(milliseconds: 600))
      ..add(const Duration(milliseconds: 500));
    expect(taps.counted, 0);
    taps.add(BeatTaps.beat);
    expect(taps.counted, 1);
    expect(taps.offset, isNull);
  });

  test('taps with no rhythm are asked for again', () {
    expect(taps(0, uneven: [0, 300, 600, 150, 450, 750]).offset, isNull);
  });

  test('the delay is what the ears are later than the eyes by', () {
    Duration delay(int heard, int seen, [int current = 0]) => soundDelayFrom(
          heard: Duration(milliseconds: heard),
          seen: Duration(milliseconds: seen),
          current: Duration(milliseconds: current),
        );
    // A habit of tapping early is in both, and goes.
    expect(delay(200, 0), const Duration(milliseconds: 200));
    expect(delay(160, -40), const Duration(milliseconds: 200));
    // The lamps were waiting 100 ms already, and so were seen later.
    expect(delay(200, 100, 100), const Duration(milliseconds: 200));
    expect(delay(203, 0), const Duration(milliseconds: 200));
  });

  test('ticks without flashes, flashes without ticks, then both', () {
    int flashes(TimingBeat beat) => timingEffect(beat, name: 'x')
        .events
        .where((e) => e.type == EffectEventTypes.magicFlash)
        .length;
    bool ticks(TimingBeat beat) =>
        soundscapeOf(timingEffect(beat, name: 'x')).melody != null;
    expect((flashes(TimingBeat.sound), ticks(TimingBeat.sound)), (0, true));
    expect((flashes(TimingBeat.light), ticks(TimingBeat.light)), (48, false));
    expect((flashes(TimingBeat.both), ticks(TimingBeat.both)), (48, true));
  });
}
