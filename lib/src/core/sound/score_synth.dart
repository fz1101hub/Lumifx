import 'dart:math' as math;
import 'dart:typed_data';

import 'score.dart';
import 'synth.dart';

/// How long the last notes and the hall ring after the music.
const scoreRing = Duration(milliseconds: 2500);

/// A voice held by breath or bow: a wave going round, brighter when loud.
class _Held {
  const _Held({
    required this.bright,
    required this.dark,
    required this.gain,
    this.attack = 0.03,
    this.release = 0.09,
    this.unison = const [0],
    this.vibrato = 0,
    this.octave = 1,
    this.fade = 0,
  });

  /// Level of each harmonic, the lowest first, when loud and when soft.
  final List<double> bright;
  final List<double> dark;
  final double gain;
  final double attack;
  final double release;

  /// Players of the same note, each this many cents off.
  final List<double> unison;

  /// How far the pitch sways, in cents.
  final double vibrato;

  /// The first harmonic is this much of the note's pitch (½ for an organ,
  /// whose deepest pipes sound an octave below).
  final double octave;

  /// How fast a held note loses its brightness and strength, a second
  /// (synthesizers, plucked).
  final double fade;
}

/// A voice that is struck or plucked and dies away: partials that each
/// fade at their own pace.
class _Struck {
  const _Struck({
    required this.partials,
    required this.gain,
    this.damp = true,
    this.attack = 0.002,
  });

  /// Pitch (times the note's), level and how fast it fades, a second.
  final List<(double ratio, double level, double fade)> partials;
  final double gain;

  /// Whether it is stopped when the note ends (a piano key let go) or
  /// rings on (a bell).
  final bool damp;
  final double attack;
}

List<double> _saw(int harmonics, double slope) =>
    [for (var k = 1; k <= harmonics; k++) math.pow(k, -slope).toDouble()];

final _held = <Voice, _Held>{
  Voice.strings: _Held(
    bright: _saw(16, 1.0),
    dark: _saw(10, 1.7),
    gain: 0.20,
    attack: 0.045,
    release: 0.14,
    unison: const [-7, 6],
    vibrato: 7,
  ),
  Voice.brass: const _Held(
    bright: [1, 0.95, 0.85, 0.7, 0.55, 0.42, 0.3, 0.2, 0.14, 0.1, 0.06],
    dark: [1, 0.5, 0.25, 0.12, 0.06],
    gain: 0.22,
    attack: 0.028,
    release: 0.07,
    unison: [-3, 3],
    vibrato: 2,
  ),
  Voice.flute: const _Held(
    bright: [1, 0.42, 0.16, 0.06, 0.02],
    dark: [1, 0.2, 0.05],
    gain: 0.42,
    attack: 0.035,
    vibrato: 9,
  ),
  // A bassoon low down, a clarinet higher up.
  Voice.reed: const _Held(
    bright: [1, 0.35, 0.8, 0.3, 0.5, 0.2, 0.28, 0.12, 0.12, 0.06],
    dark: [1, 0.15, 0.45, 0.1, 0.15],
    gain: 0.30,
    attack: 0.025,
    vibrato: 3,
  ),
  // Pipes an octave below, at pitch and above.
  Voice.organ: const _Held(
    bright: [
      0.5, 1, 0.12, 0.75, 0, 0.4, 0, 0.5, 0, 0.12, 0, 0.3, //
      0, 0, 0, 0.3, 0, 0, 0, 0.1, 0, 0, 0, 0.14,
    ],
    dark: [0.6, 1, 0.1, 0.5, 0, 0.2, 0, 0.2],
    gain: 0.19,
    attack: 0.012,
    release: 0.05,
    unison: [-2, 2],
    octave: 0.5,
  ),
  Voice.choir: const _Held(
    bright: [1, 0.55, 0.5, 0.22, 0.12, 0.05],
    dark: [1, 0.35, 0.18, 0.06],
    gain: 0.20,
    attack: 0.16,
    release: 0.35,
    unison: [-9, 0, 8],
    vibrato: 9,
  ),
  Voice.synth: _Held(
    bright: _saw(18, 0.95),
    dark: _saw(8, 1.8),
    gain: 0.19,
    attack: 0.006,
    release: 0.09,
    unison: const [-9, 8],
    fade: 2.2,
  ),
  Voice.synthBass: _Held(
    bright: _saw(12, 0.9),
    dark: _saw(6, 1.5),
    gain: 0.36,
    attack: 0.005,
    release: 0.04,
    fade: 3.2,
  ),
};

const _struck = <Voice, _Struck>{
  Voice.pizzicato: _Struck(
    partials: [(1, 1, 7), (2, 0.55, 9), (3, 0.3, 13), (4, 0.16, 18)],
    gain: 0.55,
    attack: 0.003,
  ),
  // Double basses, plucked: enough above the lowest pitch for a phone.
  Voice.bass: _Struck(
    partials: [
      (1, 1, 3.2), (2, 0.85, 4), (3, 0.5, 6), (4, 0.3, 8), (5, 0.16, 11), //
    ],
    gain: 0.42,
    attack: 0.004,
  ),
  Voice.piano: _Struck(
    partials: [
      (1, 1, 1.3), (2.001, 0.6, 1.7), (3.004, 0.32, 2.3), //
      (4.01, 0.22, 3), (5.02, 0.12, 4), (6.03, 0.07, 5),
    ],
    gain: 0.40,
  ),
  Voice.harp: _Struck(
    partials: [(1, 1, 2.2), (2, 0.42, 3.2), (3, 0.16, 5), (4, 0.08, 7)],
    gain: 0.46,
    damp: false,
  ),
  Voice.celesta: _Struck(
    partials: [(1, 1, 2.6), (2, 0.12, 4), (4, 0.3, 7), (6.7, 0.08, 14)],
    gain: 0.50,
    damp: false,
  ),
  Voice.chimes: _Struck(
    partials: [
      (0.5, 0.25, 0.9), (1, 1, 1.4), (1.19, 0.18, 2), (2, 0.55, 2), //
      (2.74, 0.35, 3), (4.07, 0.2, 5),
    ],
    gain: 0.36,
    damp: false,
  ),
  Voice.timpani: _Struck(
    partials: [
      (1, 1, 2.6), (1.5, 0.6, 3.4), (1.98, 0.45, 4.4), (2.9, 0.25, 7), //
    ],
    gain: 0.75,
    damp: false,
    attack: 0.004,
  ),
};

const _table = 2048;

/// One turn of the wave with [harmonics], leaving out those too high for
/// the sample rate at pitch [frequency].
Float32List _wave(List<double> harmonics, double frequency) {
  final out = Float32List(_table);
  var total = 0.0;
  for (var k = 0; k < harmonics.length; k++) {
    if (harmonics[k] == 0 || frequency * (k + 1) > sampleRate * 0.45) {
      continue;
    }
    total += harmonics[k];
    // Not all from the same zero: a wave less spiky, as loud.
    final phase = k * k * 0.7;
    for (var i = 0; i < _table; i++) {
      out[i] +=
          harmonics[k] * math.sin(2 * math.pi * (k + 1) * i / _table + phase);
    }
  }
  if (total > 0) {
    for (var i = 0; i < _table; i++) {
      out[i] /= math.sqrt(total);
    }
  }
  return out;
}

double _pitch(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

int _samples(double seconds) => (seconds * sampleRate).round();

/// The sound of [score]: every voice made of waves and every drum of noise
/// and thumps, in a hall of its size. The tune is kept above the rest, and
/// soft passages loud enough, for the loudspeaker of a phone.
Float32List synthesizeScore(Score score) {
  final length = score.length + scoreRing;
  final out = Float32List(_samples(length.inMicroseconds / 1e6));
  final lead = Float32List(out.length);
  final waves = <(Voice, int), (Float32List, Float32List)>{};
  for (final note in score.notes) {
    final into = note.lead ? lead : out;
    if (_held[note.voice] case final voice?) {
      final (bright, dark) = waves[(note.voice, note.midi)] ??= () {
        final f = _pitch(note.midi) * voice.octave;
        return (_wave(voice.bright, f), _wave(voice.dark, f));
      }();
      _hold(into, note, voice, bright, dark);
    } else {
      _strike(into, note, _struck[note.voice]!);
    }
  }
  final drums = {for (final drum in Drum.values) drum: null as Float32List?};
  for (final hit in score.hits) {
    final sound = drums[hit.drum] ??= _drum(hit.drum);
    final at = _samples(hit.at);
    for (var i = 0; i < sound.length && at + i < out.length; i++) {
      out[at + i] += sound[i] * hit.level;
    }
  }
  _join(out, lead, [
    for (var i = 0; i <= score.passages.length; i++)
      _samples(score.startOf(i).inMicroseconds / 1e6),
  ]);
  _hall(out, score.room);
  _even(out);
  return out;
}

void _hold(Float32List out, ScoreNote note, _Held voice, Float32List bright,
    Float32List dark) {
  final start = _samples(note.at);
  // A short note is all attack: let it be quick.
  final attack = _samples(math.min(voice.attack, note.length * 0.35));
  final held = math.max(attack, _samples(note.length));
  final release = _samples(voice.release);
  final total = math.min(held + release, out.length - start);
  final level = voice.gain * note.level / math.sqrt(voice.unison.length);
  final step = _pitch(note.midi) * voice.octave * _table / sampleRate;
  for (final (player, cents) in voice.unison.indexed) {
    final own = step * math.pow(2, cents / 1200);
    var phase = (note.midi * 37 + player * 911) % _table + 0.0;
    var sway = 1.0;
    var shine = 0.0;
    var faded = 1.0;
    for (var i = 0; i < total; i++) {
      if (i & 31 == 0) {
        // Slow things: 700 times a second is plenty.
        final t = i / sampleRate;
        if (voice.vibrato > 0) {
          // It comes in once the note is there.
          final depth = voice.vibrato * math.min(1.0, t / 0.35);
          sway = 1 +
              depth *
                  0.000578 *
                  math.sin(2 * math.pi * (5.3 + player * 0.4) * t + player);
        }
        faded = voice.fade > 0 ? math.exp(-t * voice.fade) : 1.0;
        shine = (0.25 + 0.75 * note.level) * (voice.fade > 0 ? faded : 1.0);
      }
      final double envelope;
      if (i < attack) {
        envelope = i / attack;
      } else if (i < held) {
        envelope = 1;
      } else {
        final left = 1 - (i - held) / release;
        envelope = left * left;
      }
      final whole = phase.floor();
      final part = phase - whole;
      final a = whole & (_table - 1);
      final b = (a + 1) & (_table - 1);
      final soft = dark[a] + (dark[b] - dark[a]) * part;
      final loud = bright[a] + (bright[b] - bright[a]) * part;
      out[start + i] += (soft + (loud - soft) * shine) *
          envelope *
          (0.35 + 0.65 * faded) *
          level;
      phase += own * sway;
      if (phase >= _table) {
        phase -= _table;
      }
    }
  }
}

void _strike(Float32List out, ScoreNote note, _Struck voice) {
  final start = _samples(note.at);
  final f = _pitch(note.midi);
  // High notes fade sooner than low ones.
  final pace = math.pow(f / 262, 0.45).toDouble();
  final held = _samples(note.length);
  final attack = math.max(1, _samples(voice.attack));
  final release = _samples(0.12);
  for (final (ratio, level, fade) in voice.partials) {
    final frequency = f * ratio;
    if (frequency > sampleRate * 0.45) {
      continue;
    }
    // Until it can no longer be heard, or the key is let go.
    var total = _samples(6.5 / (fade * pace));
    if (voice.damp) {
      total = math.min(total, held + release);
    }
    total = math.min(total, out.length - start);
    // A point going round and in: cheaper than a sine for every sample.
    final turn = 2 * math.pi * frequency / sampleRate;
    final shrink = math.exp(-fade * pace / sampleRate);
    final c = math.cos(turn) * shrink;
    final s = math.sin(turn) * shrink;
    var x = voice.gain * note.level * level;
    var y = 0.0;
    for (var i = 0; i < total; i++) {
      var sample = y;
      if (i < attack) {
        sample *= i / attack;
      }
      if (voice.damp && i > held) {
        sample *= math.max(0, 1 - (i - held) / release);
      }
      out[start + i] += sample;
      final turned = x * c - y * s;
      y = x * s + y * c;
      x = turned;
    }
  }
}

Float32List _drum(Drum drum) {
  final random = math.Random(drum.index + 1);
  double noise() => random.nextDouble() * 2 - 1;
  Float32List made(double seconds, double Function(double t, int i) sample) {
    final out = Float32List(_samples(seconds));
    for (var i = 0; i < out.length; i++) {
      out[i] = sample(i / sampleRate, i);
    }
    return out;
  }

  var before = 0.0;
  var phase = 0.0;
  // Noise with its low part taken out: air, metal.
  double hiss() {
    final now = noise();
    final high = now - before;
    before = now;
    return high * 0.5;
  }

  return switch (drum) {
    Drum.kick => made(0.32, (t, _) {
        phase += 2 * math.pi * (48 + 130 * math.exp(-t * 32)) / sampleRate;
        return math.sin(phase) * math.exp(-t * 11) * 1.1 +
            noise() * math.exp(-t * 300) * 0.3;
      }),
    Drum.snare => made(
        0.22,
        (t, _) =>
            (hiss() * 0.9 + noise() * 0.25) * math.exp(-t * 20) * 0.75 +
            math.sin(2 * math.pi * 190 * t) * math.exp(-t * 28) * 0.4),
    Drum.hat => made(0.07, (t, _) => hiss() * math.exp(-t * 70) * 0.55),
    Drum.clap => made(0.2, (t, _) {
        // A few hands, not quite together.
        final hands = t < 0.028 ? math.exp(-(t % 0.0095) * 260) : 0.0;
        final rest = t < 0.02 ? 0.0 : math.exp(-(t - 0.02) * 26);
        return (noise() * 0.5 + hiss() * 0.6) * math.max(hands, rest) * 0.7;
      }),
    Drum.cymbal => made(
        1.6,
        (t, _) =>
            hiss() * math.min(1, t * 400) * math.exp(-t * 3.2) * 0.7 +
            hiss() * math.exp(-t * 14) * 0.3),
    Drum.tambourine => made(0.16, (t, i) {
        final jingle =
            math.sin(2 * math.pi * 6100 * t) + math.sin(2 * math.pi * 7450 * t);
        return (hiss() * 0.7 + jingle * 0.12) * math.exp(-t * 26) * 0.6;
      }),
  };
}

/// A hall around the sound: echoes that feed back on themselves and lose
/// their edge, then spread out.
void _hall(Float32List out, double amount) {
  if (amount <= 0) {
    return;
  }
  final n = out.length;
  final wet = Float32List(n);
  final feedback = 0.72 + 0.16 * amount;
  for (final size in const [557, 593, 641, 677, 719, 773]) {
    final line = Float32List(size);
    var at = 0;
    var dull = 0.0;
    for (var i = 0; i < n; i++) {
      final echo = line[at];
      dull = echo * 0.65 + dull * 0.35;
      line[at] = out[i] + dull * feedback;
      wet[i] += echo;
      if (++at == size) {
        at = 0;
      }
    }
  }
  for (final size in const [277, 221, 113]) {
    final line = Float32List(size);
    var at = 0;
    for (var i = 0; i < n; i++) {
      final echo = line[at];
      final value = wet[i] + echo * 0.5;
      line[at] = value;
      wet[i] = echo - value * 0.5;
      if (++at == size) {
        at = 0;
      }
    }
  }
  final mix = 0.22 * amount;
  for (var i = 0; i < n; i++) {
    out[i] += wet[i] * mix;
  }
}

/// The strength of [sound] a tenth of a second at a time, as it comes out
/// of a small loudspeaker, which hardly gives the lowest notes.
Float32List _strength(Float32List sound) {
  final window = _samples(0.1);
  final out = Float32List((sound.length / window).ceil());
  // Two filters in a row that let through what is above 250 Hz.
  final keep = math.exp(-2 * math.pi * 250 / sampleRate);
  var low1 = 0.0;
  var low2 = 0.0;
  for (var w = 0; w < out.length; w++) {
    final from = w * window;
    final to = math.min(from + window, sound.length);
    var sum = 0.0;
    for (var i = from; i < to; i++) {
      low1 = sound[i] + (low1 - sound[i]) * keep;
      final once = sound[i] - low1;
      low2 = once + (low2 - once) * keep;
      final twice = once - low2;
      // The lows count for something on better loudspeakers.
      sum += twice * twice + sound[i] * sound[i] * 0.06;
    }
    out[w] = sum / math.max(1, to - from);
  }
  return out;
}

/// Adds the tune to the rest, in each passage (they start at [starts], the
/// last is the end) at least about as strong as everything around it.
void _join(Float32List out, Float32List lead, List<int> starts) {
  final window = _samples(0.1);
  final tune = _strength(lead);
  final rest = _strength(out);
  double sum(Float32List of, int from, int to) {
    var total = 0.0;
    for (var w = from ~/ window; w < math.min(of.length, to ~/ window); w++) {
      total += of[w];
    }
    return total;
  }

  final gains = <(double lead, double rest)>[];
  for (var p = 0; p + 1 < starts.length; p++) {
    final own = sum(tune, starts[p], starts[p + 1]);
    final others = sum(rest, starts[p], starts[p + 1]);
    // How much the tune lacks, shared between the two.
    final lacks = own == 0 ? 1.0 : math.sqrt(1.6 * others / own);
    final up = math.sqrt(lacks.clamp(1.0, 4.0));
    gains.add((up, 1 / up));
  }
  // From one passage's balance to the next within a twentieth of a second.
  final step = 1 / _samples(0.05);
  var p = 0;
  var (up, down) = gains.first;
  for (var i = 0; i < out.length; i++) {
    if (p + 1 < gains.length && i >= starts[p + 1]) {
      p++;
    }
    final (toUp, toDown) = gains[p];
    up += (toUp - up).clamp(-step, step);
    down += (toDown - down).clamp(-step, step);
    out[i] = out[i] * down + lead[i] * up;
  }
}

/// Brings every piece to the same strength, soft passages nearer to the
/// loud ones than in a concert hall (a phone in a room full of people),
/// and rounds off the peaks that stick out.
void _even(Float32List out) {
  final window = _samples(0.1);
  final strength = _strength(out);
  // How strong it is around each moment, about two seconds.
  final around = Float32List(strength.length);
  for (var w = 0; w < strength.length; w++) {
    var sum = 0.0;
    var count = 0;
    for (var i = math.max(0, w - 10);
        i <= math.min(strength.length - 1, w + 10);
        i++) {
      sum += strength[i];
      count++;
    }
    around[w] = math.sqrt(sum / count);
  }
  final sorted = [...around]..sort();
  final strong = sorted[(sorted.length * 0.9).floor()];
  if (strong == 0) {
    return;
  }
  double gainOf(int w) {
    final level = (around[w] / strong).clamp(0.02, 4.0);
    return 0.125 / strong * math.pow(level, -0.42);
  }

  var gain = gainOf(0);
  for (var w = 0; w < strength.length; w++) {
    final next = gainOf(math.min(w + 1, strength.length - 1));
    final to = math.min((w + 1) * window, out.length);
    final step = (next - gain) / window;
    for (var i = w * window; i < to; i++) {
      final x = out[i] * gain;
      gain += step;
      final size = x.abs();
      // Straight up to 0.55, then bending towards 0.95.
      out[i] =
          size < 0.55 ? x : x.sign * (0.55 + 0.4 * _tanh((size - 0.55) / 0.4));
    }
    gain = next;
  }
}

double _tanh(double x) {
  final e = math.exp(-2 * x);
  return (1 - e) / (1 + e);
}
