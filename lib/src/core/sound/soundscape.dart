import '../effects/effect.dart';
import '../effects/effect_event.dart';
import 'melodies.dart';
import 'show_music.dart';
import 'synth.dart';
import 'tune.dart';

/// What an effect sounds like: ambiences played in a loop under it, and
/// whether its lightning brings thunder.
class Soundscape {
  const Soundscape(
    this.ambiences, {
    this.thunder = false,
    this.melody,
    this.melodyTimes = 1,
    this.volume = 1,
  });

  final List<Ambience> ambiences;
  final bool thunder;

  /// A tune played once, [melodyTimes] times through, in time with the
  /// lights (music box and light shows).
  final Tune? melody;
  final int melodyTimes;

  /// How loud, of the volume the user chose.
  final double volume;

  static const silent = Soundscape([]);

  /// A sea far away, for the night.
  static const hush = Soundscape([Ambience.waves], volume: 0.3);

  bool get isSilent => ambiences.isEmpty && !thunder && melody == null;
}

/// The id prefix of the effects that play a melody.
const melodyEffectPrefix = '${LightingEffect.generatedPrefix}melody:';

/// The id prefix of the light shows: the rest is the id of their music.
const showPrefix = 'show_';

/// The id prefix of the rhythm game on the music of a show: the rest is the
/// id of that music.
const rhythmPrefix = '${LightingEffect.generatedPrefix}rhythm:';

/// Whether the lights of [effect] keep to the sound of its tune, note by
/// note (a timer's tune only keeps it company).
bool followsTune(LightingEffect effect) =>
    effect.kind == EffectKind.show ||
    effect.id.startsWith(rhythmPrefix) ||
    effect.id.startsWith(melodyEffectPrefix);

/// Ends the id of a light timer that plays a tune while it counts down.
const timerTuneSuffix = ':tune';

const _timerPrefix = '${LightingEffect.generatedPrefix}timer:';

const _byEffect = <String, Soundscape>{
  'fireplace': Soundscape([Ambience.fire]),
  'ocean': Soundscape([Ambience.waves]),
  'aurora': Soundscape([Ambience.wind]),
  'sunset': Soundscape([Ambience.waves]),
  'thunderstorm': Soundscape([Ambience.rain], thunder: true),
  'sleeping_dragon': Soundscape([Ambience.fire, Ambience.cave]),
  'mischievous_ghost': Soundscape([Ambience.wind]),
  'haunted_manor': Soundscape([Ambience.rain, Ambience.wind], thunder: true),
  'enchanted_fairy': Soundscape([Ambience.forest]),
  'goblin_mine': Soundscape([Ambience.cave]),
  'emerald_trickster': Soundscape([Ambience.forest]),
  'christmas_elves': Soundscape([Ambience.fire]),
  'hidden_treasure': Soundscape([Ambience.cave]),
  'krakens_cove': Soundscape([Ambience.waves], thunder: true),
  'dinosaur_valley': Soundscape([Ambience.forest]),
  'deep_sea_glow': Soundscape([Ambience.underwater]),
  'pumpkin_patch': Soundscape([Ambience.wind]),
  'witches_cauldron': Soundscape([Ambience.bubbling, Ambience.fire]),
  'vampires_castle': Soundscape([Ambience.wind, Ambience.rain], thunder: true),
  'santas_workshop': Soundscape([Ambience.fire]),
  'silent_snowfall': Soundscape([Ambience.wind]),
  'candlelight_carol': Soundscape([Ambience.fire]),
  'meteor_shower': Soundscape([Ambience.wind]),
  'world_aurora': Soundscape([Ambience.wind]),
  'world_cherry': Soundscape([Ambience.forest]),
  'world_sahara': Soundscape([Ambience.wind]),
  'world_amazon': Soundscape([Ambience.forest, Ambience.rain]),
  'world_savanna': Soundscape([Ambience.wind]),
  'world_stromboli': Soundscape([Ambience.waves, Ambience.fire]),
  'cinderella': Soundscape([Ambience.fire]),
  'three_little_pigs': Soundscape([Ambience.wind]),
  'jack_and_the_beanstalk': Soundscape([Ambience.forest]),
  'lighthouse_keeper': Soundscape([Ambience.waves, Ambience.wind]),
  'counting_sheep': Soundscape([Ambience.wind]),
};

final _scores = {
  for (final score in showScores) '$showPrefix${score.id}': score
};

/// The sounds of [effect]. Music Sync effects stay silent: the microphone
/// would hear them. Effects not listed get thunder if they have lightning.
Soundscape soundscapeOf(LightingEffect effect) {
  if (effect.usesMicrophone) {
    return Soundscape.silent;
  }
  if (effect.kind == EffectKind.show) {
    final score = _scores[effect.id];
    return score == null
        ? Soundscape.silent
        : Soundscape(const [], melody: score);
  }
  if (effect.id.startsWith(rhythmPrefix)) {
    final id = effect.id.substring(rhythmPrefix.length);
    return Soundscape(const [], melody: _scores['$showPrefix$id']);
  }
  if (effect.id.startsWith(melodyEffectPrefix)) {
    final [id, times, ...] = [
      ...effect.id.substring(melodyEffectPrefix.length).split(':'),
      '',
      '',
    ];
    final melody = melodyById(id);
    return melody == null
        ? Soundscape.silent
        : Soundscape(const [],
            melody: melody,
            melodyTimes: (int.tryParse(times) ?? 1).clamp(1, 20));
  }
  if (effect.id.startsWith(_timerPrefix) &&
      effect.id.endsWith(timerTuneSuffix)) {
    // Twinkle Twinkle on the music box, round and round until the time
    // is up.
    final countdown = effect.events
        .where((e) => e.type == EffectEventTypes.countdown)
        .firstOrNull;
    if (countdown != null) {
      final times =
          (countdown.duration.inMilliseconds / twinkle.length.inMilliseconds)
              .ceil();
      return Soundscape(const [],
          melody: twinkle, melodyTimes: times.clamp(1, 20));
    }
  }
  final known = _byEffect[effect.id];
  if (known != null) {
    return known;
  }
  final lightning =
      effect.events.any((e) => e.type == EffectEventTypes.lightning);
  return lightning ? const Soundscape([], thunder: true) : Soundscape.silent;
}
