import 'dart:math' as math;

import '../../audio/audio_analyzer.dart';
import '../../camera/screen_sampler.dart';
import '../../color/light_color.dart';
import '../effect.dart';
import '../effect_event.dart';
import 'light_frame.dart';

/// User-adjustable playback controls, all in 0..1 except [speed].
class EffectControls {
  const EffectControls({
    this.brightness = 1.0,
    this.intensity = 1.0,
    this.speed = 1.0,
  });

  /// Global brightness multiplier.
  final double brightness;

  /// How strong overlays (flashes, travel) and ambient variation are.
  final double intensity;

  /// Time multiplier; applied by the player, not the renderer, so that
  /// changing it mid-playback does not make the timeline jump.
  final double speed;

  EffectControls copyWith({
    double? brightness,
    double? intensity,
    double? speed,
  }) {
    return EffectControls(
      brightness: brightness ?? this.brightness,
      intensity: intensity ?? this.intensity,
      speed: speed ?? this.speed,
    );
  }
}

/// Turns a [LightingEffect] timeline into per-light frames.
///
/// Rendering is a pure function of `(effect, slotCount, seed, elapsed)`:
/// rendering the same instant twice gives the same frames, which keeps the
/// engine testable and lets the player run at any tick rate. Randomness is
/// re-seeded on every pass of the timeline, so long-running stories vary
/// instead of repeating the exact same loop.
///
/// Slots are abstract positions ordered in space (left to right, or around
/// the room); a separate mapping decides which physical light each slot is.
class EffectRenderer {
  EffectRenderer(
    LightingEffect effect, {
    required this.slotCount,
    this.seed = 0,
    this.controls = const EffectControls(),
  })  : _effect = effect,
        _cycle = _cycleOf(effect),
        _ambientIndices = _ambientIndicesOf(effect) {
    if (slotCount < 1) {
      throw ArgumentError.value(slotCount, 'slotCount', 'needs at least 1');
    }
  }

  static const _minimumCycle = Duration(seconds: 1);

  final int slotCount;
  final int seed;
  EffectControls controls;

  LightingEffect _effect;
  Duration _cycle;
  List<int> _ambientIndices;

  LightingEffect get effect => _effect;

  /// Swaps the effect mid-playback, e.g. for a colour variant: time keeps
  /// running, so the swap is seamless when the timelines match.
  set effect(LightingEffect value) {
    _effect = value;
    _cycle = _cycleOf(value);
    _ambientIndices = _ambientIndicesOf(value);
  }

  static Duration _cycleOf(LightingEffect effect) =>
      effect.cycleLength > _minimumCycle ? effect.cycleLength : _minimumCycle;

  static List<int> _ambientIndicesOf(LightingEffect effect) => [
        for (var i = 0; i < effect.events.length; i++)
          if (effect.events[i].type == EffectEventTypes.ambientPalette) i,
      ]..sort((a, b) => effect.events[a].at.compareTo(effect.events[b].at));

  Duration get cycleLength => _cycle;

  /// Renders the instant [elapsed]. [audio] feeds `music` events and
  /// [screen] `screen` events; without them those render nothing and only
  /// the background shows. [idle] is time spent waiting at one instant
  /// (for the voice, say): the background drifts on through it.
  List<LightFrame> render(
    Duration elapsed, {
    Duration idle = Duration.zero,
    AudioFeatures? audio,
    ScreenColors? screen,
  }) {
    final total = elapsed.isNegative ? Duration.zero : elapsed;
    final int cycleIndex;
    final Duration local;
    if (effect.isLooping) {
      cycleIndex = total.inMicroseconds ~/ _cycle.inMicroseconds;
      local =
          Duration(microseconds: total.inMicroseconds % _cycle.inMicroseconds);
    } else {
      // A finished one-shot effect holds its last instant.
      cycleIndex = 0;
      local = total < _cycle ? total : _cycle - const Duration(microseconds: 1);
    }

    final frames = List<LightFrame>.filled(slotCount, LightFrame.off);
    final seconds =
        (total + idle).inMicroseconds / Duration.microsecondsPerSecond;

    final background = _backgroundAt(local);
    if (background != null) {
      _renderAmbient(background, frames, seconds, local);
    }

    for (var i = 0; i < effect.events.length; i++) {
      final event = effect.events[i];
      if (event.type == EffectEventTypes.ambientPalette ||
          !event.isActiveAt(local)) {
        continue;
      }
      // Optional events fire on some passes only, so loops feel less
      // predictable. Drawn from its own stream to leave targets unchanged.
      final chance = event.parameters['chance'];
      if (chance is num &&
          math.Random(_mix(seed ^ 0x2545F491, cycleIndex, i)).nextDouble() >=
              chance) {
        continue;
      }
      final context = _EventContext(
        event: event,
        local: local - event.at,
        random: math.Random(_mix(seed, cycleIndex, i)),
      );
      switch (event.type) {
        case EffectEventTypes.magicFlash:
          _renderFlash(context, frames);
        case EffectEventTypes.travel:
          _renderTravel(context, frames);
        case EffectEventTypes.surprise:
          _renderSurprise(context, frames);
        case EffectEventTypes.dim:
          _renderDim(context, frames);
        case EffectEventTypes.lightning:
          _renderLightning(context, frames);
        case EffectEventTypes.beat:
          _renderBeat(context, frames);
        case EffectEventTypes.footsteps:
          _renderFootsteps(context, frames);
        case EffectEventTypes.music:
          if (audio != null) {
            _renderMusic(context, frames, audio, seconds);
          }
        case EffectEventTypes.countdown:
          _renderCountdown(context, frames);
        case EffectEventTypes.ramp:
          _renderRamp(context, frames);
        case EffectEventTypes.progress:
          _renderProgress(context, frames);
        case EffectEventTypes.notes:
          _renderNotes(context, frames);
        case EffectEventTypes.follow:
          _renderFollow(context, frames);
        case EffectEventTypes.screen:
          if (screen != null && screen.zones > 0) {
            _renderScreen(context, frames, screen);
          }
        default:
          // Unknown events are skipped so that newer effect definitions
          // still play on older engines.
          break;
      }
    }

    final globalBrightness = controls.brightness.clamp(0.0, 1.0);
    return [
      for (final frame in frames)
        frame.withBrightness(frame.brightness * globalBrightness),
    ];
  }

  /// The ambient event that sets the background at [local]: the latest one
  /// that has started, or, when looping, the last one of the previous pass.
  EffectEvent? _backgroundAt(Duration local) {
    if (_ambientIndices.isEmpty) {
      return null;
    }
    EffectEvent? current;
    for (final index in _ambientIndices) {
      final event = effect.events[index];
      if (event.at <= local) {
        current = event;
      }
    }
    // When looping, the last ambient of the previous pass is still showing.
    return current ??
        (effect.isLooping ? effect.events[_ambientIndices.last] : null);
  }

  void _renderAmbient(
    EffectEvent event,
    List<LightFrame> frames,
    double seconds,
    Duration local,
  ) {
    final p = event.parameters;
    final palette = _palette(p);
    // `swell`: how much brighter (or, below 1, darker) it is at the end of
    // the event than at its start.
    final swell = _number(p, 'swell', 1);
    final risen = swell == 1 || event.duration <= Duration.zero
        ? 1.0
        : 1 +
            (swell - 1) *
                ((local - event.at).inMicroseconds /
                        event.duration.inMicroseconds)
                    .clamp(0.0, 1.0);
    final minBrightness = _number(p, 'brightnessMin', 0.3);
    final maxBrightness = _number(p, 'brightnessMax', 0.8);
    final speed = _number(p, 'speed', 0.05);
    final flicker = _number(p, 'flicker', 0);
    final intensity = controls.intensity.clamp(0.0, 1.0);

    final middle = (minBrightness + maxBrightness) / 2;
    final amplitude = (maxBrightness - minBrightness) / 2 * intensity;

    for (var slot = 0; slot < slotCount; slot++) {
      final phase = _unit(slot, 1);
      final position = (seconds * speed + phase) * palette.length;
      final index = position.floor() % palette.length;
      final color = LightColor.lerp(
        palette[index],
        palette[(index + 1) % palette.length],
        _smoothstep(position - position.floor()),
      );

      final wave =
          math.sin(2 * math.pi * (seconds * speed * 1.7 + _unit(slot, 2)));
      var brightness = middle + amplitude * wave;
      if (flicker > 0) {
        brightness += flicker * amplitude * _noise(slot, seconds * 6);
      }
      frames[slot] = LightFrame(color, (brightness * risen).clamp(0.0, 1.0));
    }
  }

  void _renderFlash(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final overlay = LightFrame(
      _color(p, 'color', LightColor.white),
      _number(p, 'brightness', 1),
    );
    final alpha = _flashEnvelope(context.progress, context.event.duration) *
        controls.intensity;
    for (final slot in _targets(p, context.random)) {
      frames[slot] = frames[slot].blend(overlay, alpha);
    }
  }

  void _renderTravel(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final overlay = LightFrame(
      _color(p, 'color', LightColor.white),
      _number(p, 'brightness', 0.9),
    );
    final pattern = p['pattern'] as String? ?? 'sweep';
    final edge =
        _edgeFade(context.progress, 0.1, attack: _soon(context, 0.1, 300)) *
            controls.intensity;

    if (pattern == 'random_walk') {
      final step = _millis(p, 'stepDuration', 900);
      final stepCount =
          (context.event.duration.inMicroseconds / step.inMicroseconds).ceil() +
              1;
      final path = _randomWalk(context.random, stepCount);
      final position = context.local.inMicroseconds / step.inMicroseconds;
      final k = position.floor().clamp(0, stepCount - 2);
      final f = _smoothstep(position - k);
      final from = path[k];
      final to = path[k + 1];
      for (var slot = 0; slot < slotCount; slot++) {
        final weight = (slot == from ? 1 - f : 0) + (slot == to ? f : 0);
        if (weight > 0) {
          frames[slot] = frames[slot].blend(overlay, weight * edge);
        }
      }
      return;
    }

    final double position;
    if (pattern == 'ping_pong') {
      final passes = _number(p, 'passes', 2);
      final phase = (context.progress * passes) % 2;
      position = (phase <= 1 ? phase : 2 - phase) * (slotCount - 1);
    } else {
      position = context.progress * (slotCount - 1);
    }
    final width = _number(p, 'width', 1);
    for (var slot = 0; slot < slotCount; slot++) {
      final weight = 1 - (slot - position).abs() / width;
      if (weight > 0) {
        frames[slot] = frames[slot].blend(overlay, weight * edge);
      }
    }
  }

  void _renderSurprise(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final overlay = LightFrame(
      _color(p, 'color', LightColor.white),
      _number(p, 'brightness', 1),
    );
    final count = _number(p, 'count', 3).round().clamp(1, 64);
    final slice = context.event.duration.inMicroseconds / count;
    final now = context.local.inMicroseconds;

    // Draw every random value up front so the sequence does not depend on
    // which flash is currently active.
    for (var k = 0; k < count; k++) {
      // The first comes at once: it is what the words are about.
      final wait = context.random.nextDouble() * 0.4;
      final start = k == 0 ? 0.0 : slice * (k + wait);
      final length = slice * 0.55;
      final slot = context.random.nextInt(slotCount);
      if (now >= start && now < start + length) {
        final alpha = _flashEnvelope(
            (now - start) / length, Duration(microseconds: length.round()));
        frames[slot] = frames[slot].blend(overlay, alpha * controls.intensity);
      }
    }
  }

  void _renderDim(_EventContext context, List<LightFrame> frames) {
    final level = _number(context.event.parameters, 'level', 0.1);
    final amount =
        _edgeFade(context.progress, 0.15, attack: _soon(context, 0.15, 450));
    final factor = 1 + (level - 1) * amount;
    for (var slot = 0; slot < slotCount; slot++) {
      frames[slot] =
          frames[slot].withBrightness(frames[slot].brightness * factor);
    }
  }

  /// A few very short, uneven strikes, the first at once. Built for streaming: on the REST
  /// API the strikes blur into a single flash.
  void _renderLightning(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final color = _color(p, 'color', const LightColor(0.91, 0.94, 1));
    final strikes = _number(p, 'strikes', 3).round().clamp(1, 12);
    final duration = context.event.duration.inMicroseconds;
    final now = context.local.inMicroseconds;

    // All randomness up front, in a fixed order.
    final plan = [
      for (var k = 0; k < strikes; k++)
        (
          start:
              duration * 0.7 * context.random.nextDouble() * (k == 0 ? 0 : 1),
          length: (40 + context.random.nextInt(90)) * 1000.0,
          peak: 0.6 + 0.4 * context.random.nextDouble(),
          targets: _targets(p, context.random).toList(),
        ),
    ];
    for (final strike in plan) {
      final t = (now - strike.start) / strike.length;
      if (t < 0 || t >= 1) {
        continue;
      }
      // Near-instant attack, quick decay.
      final envelope = t < 0.1 ? t / 0.1 : math.pow(1 - (t - 0.1) / 0.9, 3);
      final overlay = LightFrame(color, strike.peak);
      for (final slot in strike.targets) {
        frames[slot] =
            frames[slot].blend(overlay, envelope * controls.intensity);
      }
    }
  }

  /// Steps every `interval` ms. `pattern: approach` crosses the room from a
  /// random end; `random_walk` wanders. `crescendo` (-1..1) makes steps
  /// louder (coming closer) or softer (going away); `shake` briefly dims
  /// every other light on each step.
  void _renderFootsteps(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final color = _color(p, 'color', const LightColor(1, 0.85, 0.6));
    final interval = _millis(p, 'interval', 700).inMicroseconds;
    final thump = _millis(p, 'thump', 220).inMicroseconds;
    final peak = _number(p, 'brightness', 0.8);
    final crescendo = _number(p, 'crescendo', 0).clamp(-1.0, 1.0);
    final shake = _number(p, 'shake', 0).clamp(0.0, 1.0);
    final duration = context.event.duration.inMicroseconds;
    final steps = math.max(
      1,
      math.min(_number(p, 'steps', 8).round(), (duration / interval).ceil()),
    );

    final List<int> path;
    if (p['pattern'] == 'random_walk') {
      path = _randomWalk(context.random, steps);
    } else {
      final forward = context.random.nextBool();
      path = [
        for (var k = 0; k < steps; k++)
          () {
            final along =
                steps == 1 ? 0 : (k * (slotCount - 1) / (steps - 1)).round();
            return forward ? along : slotCount - 1 - along;
          }(),
      ];
    }

    final now = context.local.inMicroseconds;
    final k = now ~/ interval;
    if (k >= steps) {
      return;
    }
    final t = (now - k * interval) / thump;
    if (t >= 1) {
      return;
    }
    final envelope = t < 0.1 ? t / 0.1 : math.pow(1 - (t - 0.1) / 0.9, 2);
    final progress = steps == 1 ? 1.0 : k / (steps - 1);
    final loudness = crescendo >= 0
        ? 1 - crescendo * (1 - progress) * 0.75
        : 1 + crescendo * progress * 0.75;
    final slot = path[k];
    final alpha = envelope * controls.intensity;
    for (var i = 0; i < slotCount; i++) {
      if (i == slot) {
        frames[i] = frames[i].blend(LightFrame(color, peak * loudness), alpha);
      } else if (shake > 0) {
        frames[i] = frames[i].withBrightness(
            frames[i].brightness * (1 - shake * loudness * alpha));
      }
    }
  }

  /// A timer seen from across the room: each light turns from `from` to
  /// `to` in turn (a single light fades the whole way), with a slow breath.
  void _renderCountdown(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final from = _color(p, 'from', const LightColor(0.2, 0.9, 0.4));
    final to = _color(p, 'to', const LightColor(1, 0.3, 0.3));
    final brightness = _number(p, 'brightness', 0.8);
    final done = context.progress;
    final seconds = context.local.inMicroseconds / 1e6;
    final breath = 1 + 0.08 * math.sin(2 * math.pi * seconds / 4);
    for (var slot = 0; slot < slotCount; slot++) {
      final turned =
          slotCount == 1 ? done : (done * slotCount - slot).clamp(0.0, 1.0);
      frames[slot] = LightFrame(
        LightColor.lerp(from, to, turned),
        (brightness * breath).clamp(0.0, 1.0),
      );
    }
  }

  void _renderProgress(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final value = _number(p, 'value', 0).clamp(0.0, 1.0);
    final from = _color(p, 'from', const LightColor(0.2, 0.2, 0.4));
    final to = _color(p, 'to', const LightColor(1, 0.8, 0.3));
    final brightness = _number(p, 'brightness', 0.85);
    // `fromEnd`: filled from the last light (the right of the room).
    final fromEnd = p['fromEnd'] == true;
    final seconds = context.local.inMicroseconds / 1e6;
    final breath = 1 + 0.06 * math.sin(2 * math.pi * seconds / 3);
    for (var slot = 0; slot < slotCount; slot++) {
      final index = fromEnd ? slotCount - 1 - slot : slot;
      final lit =
          slotCount == 1 ? value : (value * slotCount - index).clamp(0.0, 1.0);
      frames[slot] = LightFrame(
        LightColor.lerp(from, to, lit),
        ((0.15 + (brightness - 0.15) * lit) * breath).clamp(0.0, 1.0),
      );
    }
  }

  void _renderRamp(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final from = _number(p, 'from', 0.2);
    final to = _number(p, 'to', 0.8);
    final color = _color(p, 'color', LightColor.white);
    final toColor = _color(p, 'toColor', color);
    final t = _smoothstep(context.progress);
    final frame = LightFrame(
      LightColor.lerp(color, toColor, t),
      (from + (to - from) * t).clamp(0.0, 1.0),
    );
    for (var slot = 0; slot < slotCount; slot++) {
      frames[slot] = frame;
    }
  }

  /// Follows the colours the camera sees on the TV: the lights share the
  /// zones out left to right (each light the average of its share, or one
  /// zone shared by several lights when there are more lights than
  /// zones). `minBrightness` keeps the room from going fully dark.
  void _renderScreen(
    _EventContext context,
    List<LightFrame> frames,
    ScreenColors screen,
  ) {
    final floor =
        _number(context.event.parameters, 'minBrightness', 0).clamp(0.0, 1.0);
    final zones = screen.zones;
    for (var slot = 0; slot < slotCount; slot++) {
      final start = slot * zones ~/ slotCount;
      final end = math.max(start + 1, (slot + 1) * zones ~/ slotCount);
      final (color, level) = screen.average(start, math.min(end, zones));
      final brightness = floor + (1 - floor) * _finite(level).clamp(0.0, 1.0);
      frames[slot] = LightFrame(
        level <= 0 ? frames[slot].color : color,
        brightness,
      );
    }
  }

  /// Reacts to live audio. Modes:
  /// - `pulse`: every light flashes on each beat, next palette color each time
  /// - `chase`: each beat moves the light one slot along, leaving a tail
  /// - `spectrum`: bass on the left, treble on the right, brightness = energy
  /// - `energy`: brightness follows loudness, color drifts with the mix
  void _renderMusic(
    _EventContext context,
    List<LightFrame> frames,
    AudioFeatures audio,
    double seconds,
  ) {
    final p = context.event.parameters;
    final palette = _palette(p);
    final floor = _number(p, 'brightnessMin', 0.04);
    final peak = _number(p, 'brightness', 1);
    final decay = _number(p, 'decay', 0.25).clamp(0.05, 2.0);
    final intensity = controls.intensity.clamp(0.0, 1.0);
    final beat = audio.beatCount;
    final kick = audio.secondsSinceBeat.isFinite
        ? math.exp(-audio.secondsSinceBeat / decay)
        : 0.0;
    // A NaN level would clamp to full brightness; treat it as silence.
    final level = _finite(audio.level);
    final bass = _finite(audio.bass);
    final mid = _finite(audio.mid);
    final treble = _finite(audio.treble);
    LightColor colorAt(int index) => palette[index % palette.length];

    for (var slot = 0; slot < slotCount; slot++) {
      final position = slotCount == 1 ? 0.5 : slot / (slotCount - 1);
      final LightFrame frame;
      switch (p['mode']) {
        case 'chase':
          final head = beat % slotCount;
          final distance = (slot - head) % slotCount;
          final tail =
              distance == 0 ? 1.0 : math.pow(0.35, distance).toDouble();
          frame = LightFrame(
            colorAt(beat - distance),
            floor +
                (peak - floor) *
                    tail *
                    math.max(kick, 0.35) *
                    (0.4 + 0.6 * level),
          );
        case 'spectrum':
          final energy = position < 0.5
              ? bass + (mid - bass) * position * 2
              : mid + (treble - mid) * (position - 0.5) * 2;
          final shade = position * (palette.length - 1);
          final index = shade.floor();
          frame = LightFrame(
            LightColor.lerp(colorAt(index), colorAt(index + 1), shade - index),
            floor + (peak - floor) * (0.75 * energy + 0.25 * kick),
          );
        case 'energy':
          // Bright, airy mixes shift towards the end of the palette.
          final balance = (mid * 0.5 + treble) / (bass + mid + treble + 1e-6);
          final drift = balance + 0.08 * math.sin(seconds * 0.7 + slot * 1.3);
          final shade = drift.clamp(0.0, 1.0) * (palette.length - 1);
          final index = shade.floor();
          frame = LightFrame(
            LightColor.lerp(colorAt(index), colorAt(index + 1), shade - index),
            floor + (peak - floor) * (0.8 * level + 0.2 * kick),
          );
        case 'pulse':
        default:
          frame = LightFrame(
            colorAt(beat + (slot.isEven ? 0 : 1) * (slotCount > 2 ? 1 : 0)),
            floor + (peak - floor) * math.max(kick, 0.3 * bass),
          );
      }
      frames[slot] = frames[slot].blend(frame, intensity);
    }
  }

  /// Notes closer than this hand the light over instead of flashing.
  static const _dieAway = 0.42;

  /// How long the light takes to pass from one note's lamps to the next's.
  static const _handOver = 0.07;

  void _renderNotes(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final at = _numbers(p, 'at');
    final now = context.local.inMicroseconds / 1e6;
    var k = -1;
    while (k + 1 < at.length && at[k + 1] / 1000 <= now) {
      k++;
    }
    if (k < 0) {
      return;
    }
    final palette = _palette(p);
    final positions = _numbers(p, 'positions');
    final where = p['where'];
    final reverse = p['reverse'] == true;
    final peak = _number(p, 'brightness', 0.9);
    // Its last lamps go out while the next event's come on.
    final length = context.event.duration.inMicroseconds / 1e6;
    final end = length - _handOver;
    final leaving = _smoothstep((length - now) / _handOver);

    // The light of note [i] on [slot], and how much of it is there [since]
    // it began.
    (LightFrame, double) lit(int i, int slot, double since) {
      if (i < 0) {
        return (LightFrame.off, 0);
      }
      final LightColor color;
      final bool on;
      switch (where) {
        case 'halves':
          on = slot % 2 == i % 2;
          color = palette[(i ~/ 2) % palette.length];
        case 'steps':
          on =
              slot == (reverse ? slotCount - 1 - i % slotCount : i % slotCount);
          color = palette[slot % palette.length];
        case 'tune':
          final place =
              i < positions.length ? positions[i].clamp(0.0, 1.0) : 0.5;
          on = slot == (place * (slotCount - 1)).round();
          color = _shade(palette, place);
        default:
          on = true;
          color = palette[i % palette.length];
      }
      if (!on) {
        return (LightFrame.off, 0);
      }
      final gap = (i + 1 < at.length ? at[i + 1] / 1000 : end) - at[i] / 1000;
      var left = 1.0;
      if (gap >= _dieAway) {
        final gone = (since / math.max(gap, 0.6)).clamp(0.0, 1.0);
        left = 0.2 + 0.8 * (1 - gone) * (1 - gone);
      }
      return (LightFrame(color, peak), left);
    }

    final start = at[k] / 1000;
    final x = _smoothstep((now - start) / _handOver);
    for (var slot = 0; slot < slotCount; slot++) {
      final (before, had) =
          lit(k - 1, slot, k > 0 ? start - at[k - 1] / 1000 : 0);
      final (after, has) = lit(k, slot, now - start);
      final alpha = (had + (has - had) * x) * leaving;
      if (alpha <= 0) {
        continue;
      }
      final LightFrame overlay;
      if (had == 0) {
        overlay = after;
      } else if (has == 0) {
        overlay = before;
      } else {
        overlay = before.blend(after, x);
      }
      frames[slot] = frames[slot].blend(overlay, alpha * controls.intensity);
    }
  }

  void _renderFollow(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final points = _numbers(p, 'points');
    if (points.length < 2) {
      return;
    }
    final now = context.local.inMicroseconds / 1000;
    var place = points[1];
    for (var i = 0; i + 1 < points.length; i += 2) {
      if (points[i] > now) {
        if (i > 0) {
          final part = (now - points[i - 2]) / (points[i] - points[i - 2]);
          place = points[i - 1] + (points[i + 1] - points[i - 1]) * part;
        }
        break;
      }
      place = points[i + 1];
    }
    place = place.clamp(0.0, 1.0);
    final overlay = LightFrame(
      _shade(_palette(p), place),
      // A single lamp has nowhere to go: it brightens instead.
      _number(p, 'brightness', 0.9) * (slotCount == 1 ? 0.4 + 0.6 * place : 1),
    );
    final edge = _edgeFade(context.progress, _soon(context, 0.5, 150)) *
        controls.intensity;
    // Among many lamps the spot is wider, so that none of them flickers.
    final width = math.max(1.0, (slotCount - 1) / 3);
    for (var slot = 0; slot < slotCount; slot++) {
      final weight = 1 - (slot - place * (slotCount - 1)).abs() / width;
      if (weight > 0) {
        frames[slot] = frames[slot].blend(overlay, weight * edge);
      }
    }
  }

  /// The colour at [place] (0..1) of [palette] laid out as a rainbow.
  static LightColor _shade(List<LightColor> palette, double place) {
    final at = place * (palette.length - 1);
    final index = at.floor().clamp(0, palette.length - 1);
    return LightColor.lerp(palette[index],
        palette[math.min(index + 1, palette.length - 1)], at - index);
  }

  /// Pulses on a tempo: every light, alternating halves, or a chase.
  void _renderBeat(_EventContext context, List<LightFrame> frames) {
    final p = context.event.parameters;
    final palette = _palette(p);
    final bpm = _number(p, 'bpm', 120).clamp(20, 600);
    final decay = _number(p, 'decay', 0.5).clamp(0.05, 1.0);
    final floor = _number(p, 'brightnessMin', 0.05);
    final peak = _number(p, 'brightness', 1);
    final pattern = p['pattern'] as String? ?? 'all';

    final beats = context.local.inMicroseconds / 1e6 * bpm / 60;
    final beat = beats.floor();
    final phase = beats - beat;
    final pulse = phase < decay ? math.pow(1 - phase / decay, 2).toDouble() : 0;
    // A fixed 100 ms ramp in, and out only when nothing takes over at the
    // end, so consecutive beat sections join without a dip.
    final ramp = context.event.duration == Duration.zero
        ? 0.5
        : (100000 / context.event.duration.inMicroseconds).clamp(0.0, 0.5);
    final continues = effect.events.any((other) =>
        other != context.event &&
        other.type == EffectEventTypes.beat &&
        other.at == context.event.end);
    final edge = (continues
            ? _smoothstep(context.progress / ramp)
            : _edgeFade(context.progress, ramp)) *
        controls.intensity;

    for (var slot = 0; slot < slotCount; slot++) {
      final lit = switch (pattern) {
        'alternate' => (slot + beat).isEven,
        'chase' => slot == beat % slotCount,
        _ => true,
      };
      final color =
          palette[(beat + (pattern == 'all' ? 0 : slot)) % palette.length];
      final brightness = floor + (peak - floor) * (lit ? pulse : 0);
      frames[slot] = frames[slot].blend(LightFrame(color, brightness), edge);
    }
  }

  Iterable<int> _targets(Map<String, Object> p, math.Random random) {
    switch (p['target']) {
      case 'all':
        return Iterable<int>.generate(slotCount);
      case 'random_lights':
        final count = _number(p, 'count', 2).round().clamp(1, slotCount);
        return (List<int>.generate(slotCount, (i) => i)..shuffle(random))
            .take(count);
      case 'position':
        // One light along the room, 0 the first and 1 the last.
        final at = _number(p, 'position', 0.5).clamp(0.0, 1.0);
        return [(at * (slotCount - 1)).round()];
      case 'random_light':
      default:
        return [random.nextInt(slotCount)];
    }
  }

  /// A walk that mostly moves to a neighbouring light, sometimes jumps.
  List<int> _randomWalk(math.Random random, int length) {
    final path = <int>[random.nextInt(slotCount)];
    while (path.length < length) {
      final current = path.last;
      if (slotCount == 1) {
        path.add(current);
      } else if (random.nextDouble() < 0.7) {
        final direction = random.nextBool() ? 1 : -1;
        path.add((current + direction) % slotCount);
      } else {
        final jump = 1 + random.nextInt(slotCount - 1);
        path.add((current + jump) % slotCount);
      }
    }
    return path;
  }

  /// Deterministic pseudo-random value in 0..1 for a slot and channel.
  double _unit(int slot, int channel) => _mix(seed, slot, channel) / 0x7FFFFFFF;

  /// Smooth value noise in -1..1.
  double _noise(int slot, double t) {
    final i = t.floor();
    final a = _mix(seed, slot * 7919 + i, 3) / 0x7FFFFFFF;
    final b = _mix(seed, slot * 7919 + i + 1, 3) / 0x7FFFFFFF;
    return (a + (b - a) * _smoothstep(t - i)) * 2 - 1;
  }
}

class _EventContext {
  _EventContext({
    required this.event,
    required this.local,
    required this.random,
  });

  final EffectEvent event;

  /// Time since the event started.
  final Duration local;
  final math.Random random;

  double get progress => event.duration == Duration.zero
      ? 1
      : (local.inMicroseconds / event.duration.inMicroseconds).clamp(0.0, 1.0);
}

/// Integer hash of three values, always in 0..0x7FFFFFFF.
int _mix(int a, int b, int c) {
  var h = (a * 0x27d4eb2d) ^ (b * 0x165667b1) ^ (c * 0x5bd1e995);
  h &= 0x7FFFFFFF;
  h = ((h ^ (h >> 15)) * 0x2c1b3c6d) & 0x7FFFFFFF;
  h = ((h ^ (h >> 12)) * 0x297a2d39) & 0x7FFFFFFF;
  return (h ^ (h >> 15)) & 0x7FFFFFFF;
}

double _smoothstep(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// Fast attack (15%), smooth decay.
double _flashEnvelope(double progress, Duration length) {
  if (progress <= 0 || progress >= 1) {
    return 0;
  }
  // However long the flash, it is there with the word that names it.
  final attack = math.min(0.15, 120000 / math.max(1, length.inMicroseconds));
  if (progress < attack) {
    return _smoothstep(progress / attack);
  }
  final decay = 1 - (progress - attack) / (1 - attack);
  return decay * decay;
}

/// The part of the event an attack may take: [ramp] of it, and never more
/// than [ms], so a long event is seen as soon as it is named.
double _soon(_EventContext context, double ramp, int ms) => math.min(
    ramp, ms * 1000 / math.max(1, context.event.duration.inMicroseconds));

/// 0 at the edges, 1 in the middle, with smooth ramps of [ramp] each side;
/// the first takes [attack] when given.
double _edgeFade(double progress, double ramp, {double? attack}) {
  final rise = attack ?? ramp;
  if (progress < rise) {
    return _smoothstep(progress / rise);
  }
  if (progress > 1 - ramp) {
    return _smoothstep((1 - progress) / ramp);
  }
  return 1;
}

double _number(Map<String, Object> p, String key, double fallback) {
  final value = p[key];
  return value is num ? value.toDouble() : fallback;
}

List<double> _numbers(Map<String, Object> p, String key) {
  final value = p[key];
  return value is List
      ? [
          for (final entry in value)
            if (entry is num) entry.toDouble(),
        ]
      : const [];
}

Duration _millis(Map<String, Object> p, String key, int fallback) {
  final value = p[key];
  final millis = value is num ? value.round() : fallback;
  return Duration(milliseconds: millis < 50 ? 50 : millis);
}

double _finite(double value) => value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

/// A colour from `#RRGGBB`, or null for anything else; effects may one day
/// come from files, and a bad entry must not crash playback.
LightColor? _parseColor(Object? value) {
  if (value is! String) {
    return null;
  }
  try {
    return LightColor.fromHex(value);
  } on FormatException {
    return null;
  }
}

LightColor _color(Map<String, Object> p, String key, LightColor fallback) =>
    _parseColor(p[key]) ?? fallback;

List<LightColor> _palette(Map<String, Object> p) {
  final value = p['palette'];
  if (value is List) {
    final colors = [
      for (final entry in value)
        if (_parseColor(entry) case final color?) color,
    ];
    if (colors.isNotEmpty) {
      return colors;
    }
  }
  return const [LightColor.white];
}
