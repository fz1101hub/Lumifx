import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/song/song_map.dart';
import '../../core/song/song_words.dart';

const _long = Duration(minutes: 10);

/// Which look the lights of a song wear under its moments.
enum SongMood {
  /// Paused, or no song known yet.
  calm,

  /// A song whose parts are not known.
  plain,
  verse,
  chorus,
  instrumental;

  static SongMood of(SongPart part) => switch (part) {
        SongPart.verse => verse,
        SongPart.chorus => chorus,
        SongPart.instrumental => instrumental,
      };
}

/// The lights of a song in the colours of its cover: each part its own way
/// of moving, on the rhythm when it can be [heard].
LightingEffect songLook(
  SongMood mood,
  List<String> palette, {
  required bool heard,
}) {
  // Without the rhythm the colours alone have to fill the room.
  final (low, high, speed) = switch (mood) {
    SongMood.calm => (0.08, 0.25, 0.02),
    _ when heard => (0.05, 0.16, 0.03),
    SongMood.verse => (0.25, 0.6, 0.05),
    SongMood.chorus => (0.55, 1.0, 0.14),
    SongMood.instrumental => (0.15, 0.7, 0.09),
    SongMood.plain => (0.3, 0.8, 0.07),
  };
  final (mode, decay, floor) = switch (mood) {
    SongMood.verse => ('energy', 0.5, 0.12),
    SongMood.chorus => ('pulse', 0.3, 0.2),
    SongMood.instrumental => ('chase', 0.35, 0.05),
    _ => ('pulse', 0.35, 0.1),
  };
  return LightingEffect(
    id: '${LightingEffect.generatedPrefix}song:${mood.name}',
    name: 'Song',
    kind: EffectKind.interactive,
    prefersStreaming: true,
    loopDuration: _long,
    events: [
      EffectEvent(
        at: Duration.zero,
        duration: _long,
        type: EffectEventTypes.ambientPalette,
        parameters: {
          'palette': palette,
          'brightnessMin': low,
          'brightnessMax': high,
          'speed': speed,
        },
      ),
      if (heard && mood != SongMood.calm)
        EffectEvent(
          at: Duration.zero,
          duration: _long,
          type: EffectEventTypes.music,
          parameters: {
            'mode': mode,
            'palette': palette,
            'decay': decay,
            'brightnessMin': floor,
          },
        ),
    ],
  );
}

EffectEvent _ground(
  List<String> palette, {
  double min = 0.3,
  double max = 0.9,
  double speed = 0.1,
  double flicker = 0,
}) =>
    EffectEvent(
      at: Duration.zero,
      duration: _long,
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': palette,
        'brightnessMin': min,
        'brightnessMax': max,
        'speed': speed,
        'flicker': flicker,
      },
    );

EffectEvent _sparks(String color, {int count = 24, double brightness = 1}) =>
    EffectEvent(
      at: Duration.zero,
      duration: const Duration(seconds: 7),
      type: EffectEventTypes.surprise,
      parameters: {'color': color, 'count': count, 'brightness': brightness},
    );

EffectEvent _sweep(int atMs, int ms, String color, {double brightness = 1}) =>
    EffectEvent(
      at: Duration(milliseconds: atMs),
      duration: Duration(milliseconds: ms),
      type: EffectEventTypes.travel,
      parameters: {'color': color, 'brightness': brightness},
    );

/// One colour, with just enough movement to look alive.
List<EffectEvent> _colour(List<String> shades) =>
    [_ground(shades, min: 0.75, max: 1, speed: 0.08)];

/// What the lights show when a song says [thing], from the instant it is
/// sung.
LightingEffect thingLook(SongThing thing) => LightingEffect(
      id: '${LightingEffect.generatedPrefix}word:${thing.name}',
      name: 'Word',
      kind: EffectKind.interactive,
      prefersStreaming: true,
      loopDuration: _long,
      events: switch (thing) {
        SongThing.fire => [
            _ground(const ['#FF6A00', '#FF9A2E', '#D93A00', '#FF3000'],
                min: 0.35, max: 1, speed: 0.2, flicker: 1),
          ],
        SongThing.storm => [
            _ground(const ['#0B1426', '#1C2B45', '#2A3550'],
                min: 0.05, max: 0.18, flicker: 0.4),
            // The strike falls on the word.
            const EffectEvent(
              at: Duration.zero,
              duration: Duration(milliseconds: 900),
              type: EffectEventTypes.lightning,
              parameters: {'strikes': 3, 'target': 'all'},
            ),
            const EffectEvent(
              at: Duration(milliseconds: 2600),
              duration: Duration(milliseconds: 700),
              type: EffectEventTypes.lightning,
              parameters: {'strikes': 2, 'target': 'random_light'},
            ),
          ],
        SongThing.rain => [
            _ground(const ['#12305A', '#1D4E89', '#2A6F97'],
                min: 0.15, max: 0.4, flicker: 0.5),
            _sparks('#9FD8FF', count: 40, brightness: 0.7),
          ],
        SongThing.snow => [
            _ground(const ['#CFE8FF', '#8FC1FF', '#EAF5FF'],
                min: 0.35, max: 0.7, speed: 0.05),
            _sparks('#FFFFFF', count: 20),
          ],
        SongThing.sun => [
            _ground(const ['#FFC44D', '#FF9A2E', '#FFE08A'],
                min: 0.85, max: 1, speed: 0.05),
          ],
        SongThing.moon => [
            _ground(const ['#0E1B4D', '#16245C'], min: 0.12, max: 0.25),
            _sweep(0, 6000, '#DCE8FF', brightness: 0.8),
          ],
        SongThing.stars => [
            _ground(const ['#0A0F3C', '#141A5A'], min: 0.06, max: 0.16),
            _sparks('#FFF6D8', count: 40),
          ],
        SongThing.rainbow => [
            _ground(const [
              '#FF1E1E',
              '#FF8C00',
              '#FFE600',
              '#1EDC3C',
              '#1E78FF',
              '#8C28E6',
            ], min: 0.85, max: 1, speed: 0.25),
          ],
        SongThing.fireworks => [
            _ground(const ['#0A0F2C', '#120A28'], min: 0.05, max: 0.12),
            _sparks('#FF4D6D', count: 14),
            _sparks('#FFD23F', count: 14),
            _sparks('#4DD2FF', count: 14),
          ],
        SongThing.diamond => [
            _ground(const ['#BFE3FF', '#E6F2FF', '#D9CCFF'],
                min: 0.4, max: 0.65),
            _sparks('#FFFFFF', count: 45),
          ],
        SongThing.sea => [
            _ground(const ['#003F7D', '#0077B6', '#00B4D8', '#48CAE4'],
                min: 0.25, max: 0.75, speed: 0.12),
            _sweep(0, 2600, '#A8F0FF', brightness: 0.9),
            _sweep(3000, 2600, '#A8F0FF', brightness: 0.8),
          ],
        SongThing.sky => [
            _ground(const ['#3FA9FF', '#7CC8FF', '#BFE4FF'],
                min: 0.6, max: 0.95, speed: 0.05),
          ],
        SongThing.wind => [
            _ground(const ['#5FD3C4', '#A5E8D8', '#4FA8C9'],
                min: 0.2, max: 0.5, speed: 0.2),
            _sweep(0, 1400, '#E8FFF9', brightness: 0.8),
            _sweep(1700, 1400, '#E8FFF9', brightness: 0.7),
            _sweep(3400, 1400, '#E8FFF9', brightness: 0.6),
          ],
        SongThing.flowers => [
            _ground(const ['#FF6FAE', '#FF9AD1', '#FFD166', '#7BE07B'],
                min: 0.6, max: 0.95, speed: 0.1),
          ],
        SongThing.night => [
            _ground(const ['#0B1040', '#1A0F4A', '#081A3C'],
                min: 0.06, max: 0.18, speed: 0.05),
          ],
        SongThing.light => [
            _ground(const ['#FFF1D0', '#FFFFFF', '#FFE2A8'],
                min: 0.9, max: 1, speed: 0.05),
          ],
        SongThing.dance => [
            _ground(const ['#FF2BD6', '#2BF5FF', '#FFF02B', '#7CFF4D'],
                min: 0.6, max: 1, speed: 0.6),
            _sweep(0, 900, '#FFFFFF'),
            _sweep(1000, 900, '#FFFFFF'),
            _sweep(2000, 900, '#FFFFFF'),
          ],
        SongThing.heart => [
            _ground(const ['#FF2A4D', '#FF5C8A', '#D9103A'],
                min: 0.5, max: 0.9, speed: 0.15),
          ],
        SongThing.red => _colour(const ['#FF1414', '#FF3A2A']),
        SongThing.yellow => _colour(const ['#FFE100', '#FFD000']),
        SongThing.green => _colour(const ['#12D83A', '#3CF060']),
        SongThing.blue => _colour(const ['#0A46FF', '#1E78FF']),
        SongThing.pink => _colour(const ['#FF5CB4', '#FF8CCB']),
        SongThing.purple => _colour(const ['#8A2BE2', '#A855F7']),
        SongThing.white => _colour(const ['#FFFFFF', '#F2F6FF']),
        SongThing.gold => [
            _ground(const ['#FFC21A', '#FFD75E', '#E89A00'],
                min: 0.65, max: 1, speed: 0.1),
            _sparks('#FFF3C4', count: 16),
          ],
      },
    );
