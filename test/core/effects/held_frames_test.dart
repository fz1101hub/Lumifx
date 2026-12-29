import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/engine/held_frames.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/effects/engine/light_output.dart';
import 'package:lumifx/src/core/lamps/lamp.dart';
import 'package:lumifx/src/core/lamps/lamp_session.dart';

class _Lights implements LightOutput {
  _Lights(int latency) : latency = Duration(milliseconds: latency);

  @override
  Duration latency;

  final shown = <double>[];

  @override
  void update(Map<String, LightFrame> frames, Duration tick) =>
      shown.add(frames['a']!.brightness);

  @override
  Future<void> close() async {}
}

/// A lamp that takes [takes] to show what it is told.
class _Link implements LampLink {
  _Link(this.takes, this.told);

  final Duration takes;
  final void Function(bool bright) told;

  @override
  Future<LampState> state() async => const LampState(
      isOn: true, frame: LightFrame(LightColor.white, 0.1), own: {});

  @override
  Future<void> show(List<LightFrame> zones, Duration transition) async {
    await Future<void>.delayed(takes);
    told(zones.first.brightness > 0.5);
  }

  @override
  Future<void> begin() async {}

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late DateTime _start;

void main() {
  const tick = Duration(milliseconds: 40);
  Map<String, LightFrame> frame(int i) =>
      {'a': LightFrame(LightColor.white, i / 100)};

  test('quicker lights wait for the slowest', () {
    final slow = _Lights(170);
    final quick = _Lights(50);
    final outputs = [HeldFrames(slow), HeldFrames(quick)];
    for (var i = 0; i < 8; i++) {
      for (final output in outputs) {
        output.update(frame(i), tick, slow.latency);
      }
    }
    expect(slow.shown, [0, 0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.07]);
    // 120 ms are three ticks.
    expect(quick.shown, [0, 0.01, 0.02, 0.03, 0.04]);
  });

  test('a wait that changes never goes back, nor grows for ever', () {
    final lights = _Lights(50);
    final held = HeldFrames(lights);
    void go(int from, int to, int slowest) {
      for (var i = from; i < to; i++) {
        held.update(frame(i), tick, Duration(milliseconds: slowest));
      }
    }

    go(0, 5, 50);
    expect(lights.shown.last, 0.04);
    go(5, 10, 210);
    expect(lights.shown.last, 0.05);
    go(10, 12, 50);
    expect(lights.shown.last, 0.11);
    go(12, 30, 5000);
    // The longest wait is of 250 ms.
    expect(lights.shown.last, 0.23);
    expect(lights.shown, [...lights.shown]..sort());
    expect(lights.shown, hasLength(30));
  });

  testWidgets('a flash is one, with lamps and Hue lights of every speed',
      (tester) async {
    Lamp lamp(String name) => Lamp(
          brand: LampBrand.hueBluetooth,
          serial: name,
          host: name,
          port: 0,
          name: name,
        );
    const takes = {'slow': 130, 'quick': 10};
    final flashed = <String, Duration>{};
    var now = Duration.zero;
    final session = LampSession(
      lamps: [for (final name in takes.keys) lamp(name)],
      link: (lamp) =>
          _Link(Duration(milliseconds: takes[lamp.name]!), (bright) {
        if (bright) {
          flashed[lamp.name] ??= tester.binding.clock.now().difference(_start);
        }
      }),
      clock: tester.binding.clock.now,
    );
    expect(await session.meet(), 2);
    final hue = _Lights(90);
    final all = JoinedLightOutput(hue, session);
    var hueFlashed = Duration.zero;
    Future<void> play(int ticks, double brightness) async {
      for (var i = 0; i < ticks; i++) {
        // Never the same twice, so that each is told.
        final frame = LightFrame(LightColor.white, brightness + (i % 2) * 0.05);
        all.update({
          'a': frame,
          for (final slot in session.slots) slot: frame,
        }, tick);
        if (hue.shown.last > 0.5 && hueFlashed == Duration.zero) {
          hueFlashed = now + hue.latency;
        }
        await tester.pump(tick);
        now += tick;
      }
    }

    _start = tester.binding.clock.now();
    await play(100, 0.1);
    expect(all.latency.inMilliseconds, closeTo(130 + 15, 8));
    final asked = now;
    await play(12, 0.9);
    // Each when the player meant it to be: as late as the slowest one is.
    final meant = (asked + all.latency).inMilliseconds;
    expect(hueFlashed.inMilliseconds, closeTo(meant, 25));
    for (final MapEntry(:key, :value) in flashed.entries) {
      expect(value.inMilliseconds + 15, closeTo(meant, 25), reason: key);
    }
    expect(flashed, hasLength(2));
    unawaited(all.close());
    await tester.pump(const Duration(seconds: 1));
  });
}
