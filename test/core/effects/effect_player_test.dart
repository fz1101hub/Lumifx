import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/core/effects/engine/effect_player.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/effects/engine/light_output.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_scenes.dart';

class _RecordingOutput implements LightOutput {
  @override
  Duration latency = Duration.zero;

  final updates = <Map<String, LightFrame>>[];

  @override
  void update(Map<String, LightFrame> frames, Duration tick) =>
      updates.add(frames);

  @override
  Future<void> close() async {}
}

const _sweep = LightingEffect(
  id: 'sweep',
  name: 'Sweep',
  kind: EffectKind.story,
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {'pattern': 'sweep'},
    ),
  ],
);

void main() {
  group('EffectPlayer', () {
    test('another effect laid over comes, stays and goes', () {
      LightingEffect still(String color) => LightingEffect(
            id: color,
            name: color,
            kind: EffectKind.scene,
            events: [
              EffectEvent(
                at: Duration.zero,
                duration: const Duration(minutes: 1),
                type: EffectEventTypes.ambientPalette,
                parameters: {
                  'palette': [color],
                  'brightnessMin': 1.0,
                  'brightnessMax': 1.0,
                },
              ),
            ],
          );
      final player = EffectPlayer(
        effect: still('#0000FF'),
        lightIds: const ['a', 'b'],
        output: _RecordingOutput(),
      );
      LightColor after(int ms) {
        player.advance(Duration(milliseconds: ms));
        return player.currentFrames.first.color;
      }

      expect(after(100).b, 1);
      player.showOver(still('#FF0000'),
          length: const Duration(seconds: 3),
          attack: const Duration(milliseconds: 200),
          release: const Duration(seconds: 1));
      expect(after(100).r, closeTo(0.5, 0.01));
      expect(after(200).r, 1);
      expect(after(1000).b, 0);

      // Red to green, without the blue underneath showing between them.
      player.showOver(still('#00FF00'),
          length: const Duration(seconds: 3),
          attack: const Duration(milliseconds: 200),
          release: const Duration(seconds: 1));
      final between = after(100);
      expect(between.r, closeTo(0.5, 0.01));
      expect(between.g, closeTo(0.5, 0.01));
      expect(between.b, 0);
      expect(after(1000).g, 1);
      expect(player.over, isNotNull);
      expect(after(1400).b, closeTo(0.5, 0.01), reason: 'going');
      expect(after(600).b, 1);
      expect(player.over, isNull);

      player
        ..showOver(still('#FF0000'),
            length: const Duration(seconds: 30),
            release: const Duration(seconds: 1))
        ..advance(const Duration(seconds: 2))
        ..clearOver();
      expect(after(500).b, closeTo(0.5, 0.01));
      expect(after(600).b, 1);
    });

    test('a flash shows at once over the effect, then fades away', () {
      final output = _RecordingOutput();
      final player = EffectPlayer(
        effect: ocean,
        lightIds: const ['a', 'b'],
        output: output,
      );
      player.advance(const Duration(seconds: 1));
      const red = LightColor(1, 0, 0);
      player.flashNow(red, length: const Duration(milliseconds: 600));
      // Not playing: shown with the next frame, not on its own.
      player.advance(const Duration(milliseconds: 100));
      for (final frame in player.currentFrames) {
        expect(frame.color, red);
        expect(frame.brightness, 1);
      }
      // Fading over the last third, then gone.
      player.advance(const Duration(milliseconds: 400));
      for (final frame in player.currentFrames) {
        expect(frame.color.r, greaterThan(frame.color.b));
        expect(frame.color, isNot(red));
      }
      player.advance(const Duration(milliseconds: 200));
      final ocean0 = EffectPlayer(
        effect: ocean,
        lightIds: const ['a', 'b'],
        output: _RecordingOutput(),
      )..advance(const Duration(milliseconds: 1700));
      expect(player.currentFrames, ocean0.currentFrames);
    });

    test('a flash can light just one lamp along the room', () {
      final player = EffectPlayer(
        effect: ocean,
        lightIds: const ['a', 'b', 'c'],
        output: _RecordingOutput(),
      );
      player.advance(const Duration(seconds: 1));
      const red = LightColor(1, 0, 0);
      player.flashNow(red, at: 1);
      player.advance(const Duration(milliseconds: 100));
      expect(player.currentFrames[2].color, red);
      expect(player.currentFrames[0].color, isNot(red));
      expect(player.currentFrames[1].color, isNot(red));
      player.flashNow(red, at: 0.5);
      player.advance(const Duration(milliseconds: 100));
      expect(player.currentFrames[1].color, red);
      expect(player.currentFrames[2].color, isNot(red));
    });

    test('maps frames to light ids in order', () {
      final output = _RecordingOutput();
      final player = EffectPlayer(
        effect: _sweep,
        lightIds: const ['a', 'b', 'c'],
        output: output,
      );
      player.advance(const Duration(seconds: 1));
      expect(output.updates.single.keys, ['a', 'b', 'c']);
      expect(output.updates.single['a']!.brightness,
          greaterThan(output.updates.single['c']!.brightness));
    });

    test('crossfading to another effect restarts it without a jump', () {
      final output = _RecordingOutput();
      final player = EffectPlayer(
        effect: fireplace,
        lightIds: const ['a', 'b'],
        output: output,
      );
      player.advance(const Duration(seconds: 3));
      final before = player.currentFrames;
      player.crossfadeTo(ocean, over: const Duration(seconds: 2));
      expect(player.effect.id, 'ocean');
      expect(player.position, Duration.zero);
      // A tenth of the way in, the lights are still close to the fire.
      player.advance(const Duration(milliseconds: 200));
      final early = player.currentFrames;
      for (var i = 0; i < 2; i++) {
        expect(
            (early[i].brightness - before[i].brightness).abs(), lessThan(0.15));
      }
      // Past the fade, the new effect renders on its own.
      player.advance(const Duration(seconds: 2));
      final reference =
          EffectRenderer(ocean, slotCount: 2, seed: 1).render(player.position);
      expect(player.currentFrames.first.brightness,
          closeTo(reference.first.brightness, 1e-9));
    });

    test('blendFrames goes from one frame to the other', () {
      const a = LightFrame(LightColor(1, 0, 0), 0);
      const b = LightFrame(LightColor(0, 0, 1), 1);
      final mid = blendFrames(a, b, 0.5);
      expect(mid.brightness, 0.5);
      expect(mid.color.r, 0.5);
      expect(mid.color.b, 0.5);
    });

    test('speed scales effect time', () {
      final player = EffectPlayer(
        effect: _sweep,
        lightIds: const ['a'],
        output: const NullLightOutput(),
        controls: const EffectControls(speed: 2),
      );
      player.advance(const Duration(seconds: 1));
      expect(player.position, const Duration(seconds: 2));
      player.controls = player.controls.copyWith(speed: 0.5);
      player.advance(const Duration(seconds: 2));
      expect(player.position, const Duration(seconds: 3));
    });
  });

  test('play after stop is a no-op (no leaked timer)', () async {
    final output = _RecordingOutput();
    final player = EffectPlayer(
      effect: _sweep,
      lightIds: const ['a'],
      output: output,
      tick: const Duration(milliseconds: 10),
    );
    await player.stop();
    player.play();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(output.updates, isEmpty);
    expect(player.state, PlaybackState.stopped);
  });

  test('masterLevel scales every frame (used by the sleep-timer fade)', () {
    _RecordingOutput run(double level) {
      final output = _RecordingOutput();
      EffectPlayer(
        effect: _sweep,
        lightIds: const ['a', 'b', 'c'],
        output: output,
        seed: 3,
      )
        ..masterLevel = level
        ..advance(const Duration(seconds: 1));
      return output;
    }

    final full = run(1).updates.single;
    final half = run(0.5).updates.single;
    for (final id in ['a', 'b', 'c']) {
      expect(half[id]!.brightness, closeTo(full[id]!.brightness / 2, 1e-9));
      expect(half[id]!.color, full[id]!.color);
    }
  });

  group('soft flashes', () {
    test('softenFrames limits the brightness step and eases the colour', () {
      const dark = LightFrame(LightColor(0, 0, 0.2), 0.1);
      const strike = LightFrame(LightColor.white, 1);
      final eased = softenFrames([dark], [strike], 0.02).single;
      // A twentieth of the way from dark blue to white.
      expect(eased.brightness, closeTo(0.145, 1e-9));
      expect(eased.color.r, closeTo(0.05, 1e-9));
      expect(eased.color.b, closeTo(0.24, 1e-9));
      // Small changes pass through untouched.
      const almost = LightFrame(LightColor(0, 0, 0.3), 0.12);
      expect(softenFrames([dark], [almost], 0.02).single, almost);
      // A jump of colour alone is eased too: blue to white, as bright.
      const blue = LightFrame(LightColor(0, 0, 1), 0.8);
      const white = LightFrame(LightColor.white, 0.8);
      expect(softenFrames([blue], [white], 0.02).single.color.r,
          closeTo(0.0625, 1e-9));
      // No previous frame: nothing to ease from.
      expect(softenFrames(null, [strike], 0.02).single, strike);
    });

    test('a thunderstorm never jumps when flashes are softened', () {
      double largestStep({required bool soft, bool unwarned = false}) {
        final output = _RecordingOutput();
        final player = EffectPlayer(
          effect: thunderstorm,
          lightIds: const ['a', 'b', 'c', 'd'],
          output: output,
          seed: 7,
          tick: const Duration(milliseconds: 20),
        )
          ..softFlashes = soft
          ..softRapidFlashes = unwarned;
        player.advance(Duration.zero);
        for (var i = 0; i < 45 * 50; i++) {
          player.advance(const Duration(milliseconds: 20));
        }
        var largest = 0.0;
        for (var i = 1; i < output.updates.length; i++) {
          for (final id in ['a', 'b', 'c', 'd']) {
            final step = (output.updates[i][id]!.brightness -
                    output.updates[i - 1][id]!.brightness)
                .abs();
            if (step > largest) {
              largest = step;
            }
          }
        }
        return largest;
      }

      expect(largestStep(soft: false), greaterThan(0.3),
          reason: 'lightning should strike within one 20 ms tick');
      expect(largestStep(soft: true),
          lessThanOrEqualTo(EffectPlayer.softFlashRate * 0.02 + 1e-9));
      expect(largestStep(soft: false, unwarned: true),
          lessThanOrEqualTo(EffectPlayer.softFlashRate * 0.02 + 1e-9),
          reason: 'nobody has read the warning yet');
    });
  });

  group('RateLimitedLightOutput', () {
    test('a failed command is tried again, then ever more rarely', () async {
      var now = DateTime(2026);
      var fail = true;
      final sent = <DateTime>[];
      final trouble = <bool>[];
      final output = RateLimitedLightOutput(
        send: (id, frame, transition) async {
          sent.add(now);
          if (fail) {
            throw StateError('429');
          }
        },
        onTrouble: trouble.add,
        clock: () => now,
      );
      const frame = LightFrame(LightColor.white, 0.5);
      Future<void> run(int seconds) async {
        for (var i = 0; i < seconds * 10; i++) {
          output.update({'a': frame}, const Duration(milliseconds: 100));
          await Future<void>.delayed(Duration.zero);
          now = now.add(const Duration(milliseconds: 100));
        }
      }

      await run(3);
      expect(sent[1].difference(sent[0]).inMilliseconds, 300);
      expect(trouble, isEmpty, reason: 'a hiccup is nobody\'s business');
      await run(27);
      // 0.3 s, 0.5, 1, 2, 4, then every five.
      expect(sent.length, inInclusiveRange(8, 11));
      expect(trouble, [true], reason: 'told once, not at every try');

      fail = false;
      await run(6);
      expect(trouble, [true, false]);
      final landed = sent.length;
      await run(3);
      expect(sent, hasLength(landed), reason: 'nothing left to send');
    });

    test('never exceeds the command budget', () async {
      final sent = <String>[];
      var now = DateTime(2026);
      final output = RateLimitedLightOutput(
        send: (id, frame, transition) async => sent.add(id),
        commandsPerSecond: 10,
        clock: () => now,
      );
      var color = 0.0;
      for (var i = 0; i < 50; i++) {
        now = now.add(const Duration(milliseconds: 100));
        color = 1 - color;
        output.update({
          for (final id in ['a', 'b', 'c', 'd', 'e'])
            id: LightFrame(LightColor(color, 0, 0), 0.8),
        }, const Duration(milliseconds: 100));
        await Future<void>.delayed(Duration.zero);
      }
      // 5 seconds at 10 commands per second, plus the initial burst.
      expect(sent.length, lessThanOrEqualTo(54));
      expect(sent.toSet(), {'a', 'b', 'c', 'd', 'e'});
    });

    test('closing waits for a slow command, so a restore lands after it', () {
      fakeAsync((async) {
        final output = RateLimitedLightOutput(
          send: (id, frame, transition) =>
              Future<void>.delayed(const Duration(seconds: 4)),
          closeTimeout: const Duration(seconds: 7),
        );
        output.update({'a': const LightFrame(LightColor.white, 0.5)},
            const Duration(milliseconds: 200));
        var closed = false;
        output.close().then((_) => closed = true);
        async.elapse(const Duration(milliseconds: 3500));
        expect(closed, isFalse, reason: 'the command has not landed yet');
        async.elapse(const Duration(milliseconds: 600));
        expect(closed, isTrue);
      });
    });

    test('a sudden change goes first and lands at once', () async {
      final sent = <(String, Duration)>[];
      var now = DateTime(2026);
      final output = RateLimitedLightOutput(
        send: (id, frame, transition) async => sent.add((id, transition)),
        clock: () => now,
      );
      const dim = LightFrame(LightColor(1, 0.5, 0.2), 0.3);
      output.update({'a': dim, 'b': dim}, Duration.zero);
      expect(sent, hasLength(2), reason: 'the first frame goes out at once');
      // A second later, 'a' drifts a little and 'b' flashes white.
      now = now.add(const Duration(seconds: 1));
      sent.clear();
      output.update({
        'a': const LightFrame(LightColor(1, 0.45, 0.2), 0.35),
        'b': const LightFrame(LightColor.white, 1),
      }, const Duration(milliseconds: 100));
      expect(sent.first, ('b', Duration.zero));
      // A gentle drift still glides.
      now = now.add(const Duration(milliseconds: 500));
      output.update({
        'a': const LightFrame(LightColor(1, 0.4, 0.2), 0.4),
        'b': const LightFrame(LightColor.white, 1),
      }, const Duration(milliseconds: 500));
      expect(sent.last.$1, 'a');
      expect(sent.last.$2, greaterThan(Duration.zero));
    });

    test('does not resend unchanged frames', () async {
      final sent = <String>[];
      final output = RateLimitedLightOutput(
        send: (id, frame, transition) async => sent.add(id),
      );
      const frame = LightFrame(LightColor.white, 0.5);
      for (var i = 0; i < 20; i++) {
        output.update({'a': frame}, const Duration(milliseconds: 100));
        await Future<void>.delayed(Duration.zero);
      }
      expect(sent, ['a']);
    });
  });

  group('in time with a sound', () {
    const flash = LightingEffect(
      id: 'flash',
      name: 'Flash',
      kind: EffectKind.story,
      events: [
        EffectEvent(
          at: Duration.zero,
          duration: Duration(seconds: 10),
          type: EffectEventTypes.ambientPalette,
          parameters: {
            'palette': ['#000020', '#200000'],
            'brightnessMin': 0.1,
            'brightnessMax': 0.3,
            'speed': 0.5,
          },
        ),
        EffectEvent(
          at: Duration(seconds: 2),
          duration: Duration(seconds: 1),
          type: EffectEventTypes.magicFlash,
          parameters: {'color': '#FFFFFF', 'target': 'all'},
        ),
      ],
    );
    const step = Duration(milliseconds: 20);

    /// When (by the effect's own time) the lamps are told to flash.
    Duration flashesAt(EffectPlayer player) {
      while (player.currentFrames.isEmpty ||
          player.currentFrames.first.brightness < 0.6) {
        player.advance(step);
      }
      return player.position;
    }

    EffectPlayer playerWith(Duration latency) => EffectPlayer(
          effect: flash,
          lightIds: const ['a'],
          output: _RecordingOutput()..latency = latency,
        );

    test('frames leave ahead by what the lamps take', () {
      final prompt = flashesAt(playerWith(Duration.zero));
      final slow = flashesAt(playerWith(const Duration(milliseconds: 200)));
      expect(prompt - slow, const Duration(milliseconds: 200));
      // However long the flash, it is there within a tenth of a second.
      expect(prompt, lessThan(const Duration(milliseconds: 2120)));
    });

    test('and wait for a speaker that is late', () {
      final player = playerWith(const Duration(milliseconds: 100))
        ..soundDelay = const Duration(milliseconds: 300);
      final prompt = flashesAt(playerWith(Duration.zero));
      expect(flashesAt(player) - prompt, const Duration(milliseconds: 200));
    });

    test('held, the story waits while the background moves on', () {
      final player = playerWith(const Duration(milliseconds: 100));
      const hold = Duration(milliseconds: 1999);
      player.holdAt = hold;
      final shown = <LightFrame>{};
      for (var i = 0; i < 200; i++) {
        player.advance(step);
        expect(player.currentFrames.first.brightness, lessThan(0.4),
            reason: 'the flash is not given away');
        if (i > 150) {
          shown.add(player.currentFrames.first);
        }
      }
      expect(player.position, hold);
      expect(shown.length, greaterThan(20), reason: 'not frozen');
      // Let go, the flash comes at once.
      player.holdAt = null;
      final waited = flashesAt(player) - hold;
      expect(waited, lessThan(const Duration(milliseconds: 100)));
    });

    test('syncTo moves it to where the sound is', () {
      final player = playerWith(Duration.zero)..advance(step);
      player.syncTo(const Duration(seconds: 5));
      player.advance(step);
      expect(player.position, const Duration(milliseconds: 5020));
    });
  });

  test('slow drifts leave room for four lamps to flash together', () async {
    final sent = <(String, Duration)>[];
    var now = DateTime(2026);
    final output = RateLimitedLightOutput(
      send: (id, frame, transition) async => sent.add((id, transition)),
      clock: () => now,
    );
    const tick = Duration(milliseconds: 40);
    const ids = ['a', 'b', 'c', 'd'];
    // Ten seconds of a drift that would take every command there is.
    for (var i = 0; i < 250; i++) {
      now = now.add(tick);
      output.update({
        for (final id in ids)
          id: LightFrame(LightColor(0.5 + 0.1 * (i % 10) / 10, 0, 0), 0.3),
      }, tick);
      await Future<void>.delayed(Duration.zero);
    }
    expect(sent.length, greaterThan(80), reason: 'the drift keeps its pace');
    sent.clear();
    // The worst moment: right after a drift was sent.
    for (var i = 0; i < 3; i++) {
      now = now.add(tick);
      output.update(
          {for (final id in ids) id: const LightFrame(LightColor.white, 1)},
          tick);
      await Future<void>.delayed(Duration.zero);
    }
    final flashed = {
      for (final (id, transition) in sent)
        if (transition == Duration.zero) id
    };
    expect(flashed.length, greaterThanOrEqualTo(3),
        reason: 'within a tenth of a second');
  });

  test('learns how long the bridge takes to answer', () async {
    var now = DateTime(2026);
    var takes = const Duration(milliseconds: 20);
    final output = RateLimitedLightOutput(
      send: (id, frame, transition) async => now = now.add(takes),
      clock: () => now,
    );
    Future<Duration> settled() async {
      for (var i = 0; i < 40; i++) {
        output.update({
          'a': LightFrame(LightColor.white, i.isEven ? 1 : 0.2),
        }, const Duration(milliseconds: 500));
        await Future<void>.delayed(Duration.zero);
      }
      return output.latency;
    }

    final quick = await settled();
    takes = const Duration(milliseconds: 150);
    final slow = await settled();
    expect((slow - quick).inMilliseconds, closeTo(130, 5));
    // A bridge in trouble does not throw the lights seconds ahead.
    takes = const Duration(seconds: 4);
    expect(await settled(), lessThan(const Duration(milliseconds: 350)));
  });

  test('an effect that comes back in a playlist does not repeat itself', () {
    final player = EffectPlayer(
        effect: effectById('fireplace')!,
        lightIds: const ['a', 'b', 'c'],
        output: const NullLightOutput(),
        seed: 5);
    List<double> play() => [
          for (var i = 0; i < 200; i++)
            (player..advance(const Duration(milliseconds: 100)))
                .currentFrames
                .first
                .brightness,
        ];
    final rounds = [
      for (var i = 0; i < 2; i++)
        () {
          player.crossfadeTo(effectById('aurora')!);
          play();
          player.crossfadeTo(effectById('fireplace')!, over: Duration.zero);
          return play();
        }(),
    ];
    expect(rounds[1], isNot(rounds[0]));
  });
}
