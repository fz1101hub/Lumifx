import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/song/song_words.dart';

const _long = Duration(minutes: 10);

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

/// Something that crosses the room, [atMs] after the word.
EffectEvent _sweep(
  int atMs,
  int ms,
  String color, {
  double brightness = 1,
  double width = 1,
}) =>
    EffectEvent(
      at: Duration(milliseconds: atMs),
      duration: Duration(milliseconds: ms),
      type: EffectEventTypes.travel,
      parameters: {'color': color, 'brightness': brightness, 'width': width},
    );

/// Something that goes from lamp to lamp as it likes.
EffectEvent _wander(String color, int stepMs, {double brightness = 1}) =>
    EffectEvent(
      at: Duration.zero,
      duration: const Duration(seconds: 7),
      type: EffectEventTypes.travel,
      parameters: {
        'color': color,
        'brightness': brightness,
        'pattern': 'random_walk',
        'stepDuration': stepMs,
      },
    );

EffectEvent _flash(
  int atMs,
  int ms,
  String color, {
  double brightness = 1,
  String target = 'all',
}) =>
    EffectEvent(
      at: Duration(milliseconds: atMs),
      duration: Duration(milliseconds: ms),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': color, 'brightness': brightness, 'target': target},
    );

/// All the lamps from one light to another.
EffectEvent _ramp(
  int atMs,
  int ms,
  double from,
  double to,
  String color, [
  String? toColor,
]) =>
    EffectEvent(
      at: Duration(milliseconds: atMs),
      duration: Duration(milliseconds: ms),
      type: EffectEventTypes.ramp,
      parameters: {
        'from': from,
        'to': to,
        'color': color,
        'toColor': toColor ?? color,
      },
    );

EffectEvent _beat(
  double bpm,
  List<String> palette, {
  String pattern = 'all',
  double decay = 0.5,
  double min = 0.1,
}) =>
    EffectEvent(
      at: Duration.zero,
      duration: const Duration(seconds: 7),
      type: EffectEventTypes.beat,
      parameters: {
        'bpm': bpm,
        'palette': palette,
        'pattern': pattern,
        'decay': decay,
        'brightnessMin': min,
      },
    );

/// Steps, each on the next lamp.
EffectEvent _steps(String color, int everyMs, {int thumpMs = 260}) =>
    EffectEvent(
      at: Duration.zero,
      duration: const Duration(seconds: 7),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': color,
        'interval': everyMs,
        'thump': thumpMs,
        'brightness': 0.95,
        'steps': 7000 ~/ everyMs,
        'pattern': 'random_walk',
      },
    );

/// One colour, with just enough movement to look alive.
List<EffectEvent> _colour(List<String> shades) =>
    [_ground(shades, min: 0.75, max: 1, speed: 0.08)];

/// Whether the light of [thing] is there in an instant; the others come in
/// softly.
bool isSudden(SongThing thing) => switch (thing) {
      SongThing.storm ||
      SongThing.explosion ||
      SongThing.photo ||
      SongThing.clap ||
      SongThing.jump ||
      SongThing.fight ||
      SongThing.heartbeat ||
      SongThing.bell =>
        true,
      _ => false,
    };

/// What the lights show when a song says [thing], from the instant it is
/// sung.
LightingEffect thingLook(SongThing thing) => LightingEffect(
      id: '${LightingEffect.generatedPrefix}word:${thing.name}',
      name: 'Word',
      kind: EffectKind.interactive,
      prefersStreaming: true,
      loopDuration: _long,
      events: switch (thing) {
        // Fire, weather and sky.
        SongThing.fire => [
            _ground(const ['#FF6A00', '#FF9A2E', '#D93A00', '#FF3000'],
                min: 0.35, max: 1, speed: 0.2, flicker: 1),
          ],
        SongThing.candle => [
            _ground(const ['#FF9A3C', '#FFB35C', '#FF8420'],
                min: 0.12, max: 0.5, speed: 0.08, flicker: 0.8),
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
        SongThing.sunrise => [
            _ground(const ['#FFB45C', '#FFD08A', '#FF9A6B'],
                min: 0.75, max: 1, speed: 0.05),
            _ramp(0, 4000, 0.12, 0.9, '#FF4A2A', '#FFC57A'),
          ],
        SongThing.sun => [
            _ground(const ['#FFC44D', '#FF9A2E', '#FFE08A'],
                min: 0.85, max: 1, speed: 0.05),
          ],
        SongThing.sunset => [
            _ground(const ['#FF5A1F', '#FF2E63', '#7A2BBF', '#FF8A3D'],
                min: 0.3, max: 0.65, speed: 0.06),
          ],
        SongThing.moon => [
            _ground(const ['#0E1B4D', '#16245C'], min: 0.12, max: 0.25),
            _sweep(0, 6000, '#DCE8FF', brightness: 0.8),
          ],
        SongThing.stars => [
            _ground(const ['#0A0F3C', '#141A5A'], min: 0.06, max: 0.16),
            _sparks('#FFF6D8', count: 40),
          ],
        SongThing.space => [
            _ground(const ['#1A0F5C', '#3A1078', '#0A1E6E'],
                min: 0.1, max: 0.3, speed: 0.06),
            _sparks('#FFFFFF', count: 16, brightness: 0.8),
            _sweep(0, 1300, '#7CF5FF', width: 1.4),
            _sweep(2800, 1300, '#FF9AF0', width: 1.4),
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
        SongThing.cloud => [
            _ground(const ['#8FA3B8', '#B4C2D0', '#74889E'],
                min: 0.2, max: 0.5, speed: 0.04),
            _sweep(0, 5000, '#E8EFF5', brightness: 0.6, width: 2),
          ],
        SongThing.smoke => [
            _ground(const ['#8A8FA3', '#5C6278', '#A59FB0'],
                min: 0.1, max: 0.35, speed: 0.09, flicker: 0.3),
          ],
        SongThing.wind => [
            _ground(const ['#5FD3C4', '#A5E8D8', '#4FA8C9'],
                min: 0.2, max: 0.5, speed: 0.2),
            _sweep(0, 1400, '#E8FFF9', brightness: 0.8),
            _sweep(1700, 1400, '#E8FFF9', brightness: 0.7),
            _sweep(3400, 1400, '#E8FFF9', brightness: 0.6),
          ],
        SongThing.sky => [
            _ground(const ['#3FA9FF', '#7CC8FF', '#BFE4FF'],
                min: 0.6, max: 0.95, speed: 0.05),
          ],
        SongThing.heaven => [
            _ground(const ['#FFF4D6', '#FFE2A0', '#E6F0FF'],
                min: 0.65, max: 0.95, speed: 0.04),
            _sparks('#FFFFFF', count: 12),
          ],
        SongThing.hell => [
            _ground(const ['#C20000', '#FF1E00', '#5A0000'],
                min: 0.1, max: 0.85, speed: 0.25, flicker: 0.9),
          ],
        // Places and seasons.
        SongThing.sea => [
            _ground(const ['#003F7D', '#0077B6', '#00B4D8', '#48CAE4'],
                min: 0.25, max: 0.75, speed: 0.12),
            _sweep(0, 2600, '#A8F0FF', brightness: 0.9),
            _sweep(3000, 2600, '#A8F0FF', brightness: 0.8),
          ],
        SongThing.water => [
            _ground(const ['#0096C7', '#00C2D1', '#5CE0E6'],
                min: 0.3, max: 0.7, speed: 0.22, flicker: 0.3),
            _sparks('#D6FBFF', count: 14, brightness: 0.8),
          ],
        SongThing.forest => [
            _ground(const ['#1E8A3C', '#4CB944', '#0F5C2E', '#A4D65E'],
                min: 0.3, max: 0.7, speed: 0.08, flicker: 0.2),
          ],
        SongThing.flowers => [
            _ground(const ['#FF6FAE', '#FF9AD1', '#FFD166', '#7BE07B'],
                min: 0.6, max: 0.95, speed: 0.1),
          ],
        SongThing.autumn => [
            _ground(const ['#D9541E', '#B5371B', '#E89B2A', '#8A3B12'],
                min: 0.3, max: 0.65, speed: 0.08),
            _wander('#FFB23F', 900, brightness: 0.8),
          ],
        SongThing.desert => [
            _ground(const ['#E8A34A', '#F5C97A', '#D9822B'],
                min: 0.6, max: 0.95, speed: 0.05, flicker: 0.2),
          ],
        SongThing.summer => [
            _ground(const ['#FFD23F', '#FF7A3D', '#2BD9D0', '#FFB03D'],
                min: 0.75, max: 1, speed: 0.12),
          ],
        SongThing.night => [
            _ground(const ['#0B1040', '#1A0F4A', '#081A3C'],
                min: 0.06, max: 0.18, speed: 0.05),
          ],
        SongThing.light => [
            _ground(const ['#FFF1D0', '#FFFFFF', '#FFE2A8'],
                min: 0.9, max: 1, speed: 0.05),
          ],
        SongThing.city => [
            _ground(const ['#FFB347', '#FF4FA3', '#35C9FF', '#FFE08A'],
                min: 0.25, max: 0.7, speed: 0.15),
            _sparks('#FFE9B8', count: 20, brightness: 0.8),
          ],
        SongThing.road => [
            _ground(const ['#1B2340', '#2A2F55'], min: 0.1, max: 0.2),
            // Headlights that pass, and a tail light that goes.
            _sweep(0, 1100, '#FFF3D0', width: 1.3),
            _sweep(1500, 1100, '#FF3A2A', brightness: 0.8),
            _sweep(3000, 1100, '#FFF3D0', width: 1.3),
            _sweep(4500, 1100, '#FF3A2A', brightness: 0.8),
          ],
        SongThing.home => [
            _ground(const ['#FFB066', '#FFC68A', '#FF9A4D'],
                min: 0.5, max: 0.75, speed: 0.04),
          ],
        SongThing.world => [
            _ground(const ['#1E78FF', '#17B26A', '#3FA9FF', '#7BD66B'],
                min: 0.45, max: 0.8, speed: 0.12),
            _sweep(0, 4500, '#EAF7FF', brightness: 0.7, width: 1.5),
          ],
        // Feasts, frights and riches.
        SongThing.fireworks => [
            _ground(const ['#0A0F2C', '#120A28'], min: 0.05, max: 0.12),
            _sparks('#FF4D6D', count: 14),
            _sparks('#FFD23F', count: 14),
            _sparks('#4DD2FF', count: 14),
          ],
        SongThing.explosion => [
            _ground(const ['#FF5A00', '#C22A00', '#7A1500'],
                min: 0.1, max: 0.5, speed: 0.2, flicker: 1),
            _flash(0, 1400, '#FFE9C0'),
          ],
        SongThing.electric => [
            _ground(const ['#1240FF', '#00C8FF', '#4A1EFF'],
                min: 0.15, max: 0.6, speed: 0.4, flicker: 1),
            _sparks('#E0FFFF', count: 18),
          ],
        SongThing.siren => [
            _beat(80, const ['#FF1010', '#1030FF'],
                pattern: 'alternate', decay: 0.9, min: 0.05),
            _ground(const ['#200008', '#080820'], min: 0.05, max: 0.1),
          ],
        SongThing.photo => [
            _ground(const ['#FFE8C8', '#FFD9A8'],
                min: 0.3, max: 0.45, speed: 0.04),
            _flash(0, 700, '#FFFFFF'),
          ],
        SongThing.diamond => [
            _ground(const ['#BFE3FF', '#E6F2FF', '#D9CCFF'],
                min: 0.4, max: 0.65),
            _sparks('#FFFFFF', count: 45),
          ],
        SongThing.crown => [
            _ground(const ['#FFC21A', '#8A1FBF', '#C2143C'],
                min: 0.5, max: 0.9, speed: 0.08),
            _sparks('#FFF3C4', count: 10),
          ],
        SongThing.money => [
            _ground(const ['#1FA34A', '#0F7A35'], min: 0.3, max: 0.55),
            _sparks('#FFD75E', count: 28),
          ],
        SongThing.magic => [
            _ground(const ['#7A2BE2', '#E04DFF', '#3D5CFF'],
                min: 0.3, max: 0.7, speed: 0.2),
            _sparks('#FFE6FF', count: 28),
            _sweep(0, 1500, '#FFD1FF'),
          ],
        SongThing.ghost => [
            _ground(const ['#1F4D3A', '#2E1F4D', '#143028'],
                min: 0.05, max: 0.2, speed: 0.08, flicker: 0.5),
            _wander('#B8FFD9', 800, brightness: 0.7),
          ],
        SongThing.poison => [
            _ground(const ['#5CFF1F', '#A8E600', '#6A1FBF'],
                min: 0.2, max: 0.8, speed: 0.18, flicker: 0.5),
          ],
        SongThing.christmas => [
            _ground(const ['#E01020', '#0FA33A', '#FFC95C'],
                min: 0.55, max: 0.9, speed: 0.15),
            _sparks('#FFFFFF', count: 22),
          ],
        SongThing.bell => [
            _ground(const ['#D99A2B', '#B87A1A'], min: 0.2, max: 0.35),
            _flash(0, 1500, '#FFE3A0'),
            _flash(1600, 1500, '#FFE3A0', brightness: 0.85),
            _flash(3200, 1500, '#FFE3A0', brightness: 0.7),
          ],
        SongThing.clock => [
            _ground(const ['#3A2F1F', '#4D3D28'], min: 0.1, max: 0.18),
            // Tick on one side, tock on the other, once a second.
            _beat(60, const ['#FFE0A8', '#FFC26B'],
                pattern: 'alternate', decay: 0.35, min: 0.08),
          ],
        SongThing.wine => [
            _ground(const ['#8A0F2E', '#B3203F', '#D98A2B'],
                min: 0.35, max: 0.7, speed: 0.08),
          ],
        SongThing.sweet => [
            _ground(const ['#FF9AC9', '#FFD9A0', '#B8F0E0', '#FFB3D9'],
                min: 0.6, max: 0.9, speed: 0.1),
          ],
        // What one does.
        SongThing.music => [
            _ground(const ['#FF5CA8', '#5C7CFF', '#FFC83D', '#3DE0C0'],
                min: 0.3, max: 0.6, speed: 0.15),
            _steps('#FFFFFF', 400, thumpMs: 380),
          ],
        SongThing.dance => [
            _ground(const ['#FF2BD6', '#2BF5FF', '#FFF02B', '#7CFF4D'],
                min: 0.6, max: 1, speed: 0.6),
            _sweep(0, 900, '#FFFFFF'),
            _sweep(1000, 900, '#FFFFFF'),
            _sweep(2000, 900, '#FFFFFF'),
          ],
        SongThing.jump => [
            _ground(const ['#FF8A1F', '#FFD23F'], min: 0.25, max: 0.4),
            _flash(0, 550, '#FFF6C8'),
            _flash(700, 550, '#7CFF4D'),
            _flash(1400, 550, '#4DD2FF'),
          ],
        SongThing.clap => [
            _ground(const ['#FFB03D', '#FF6FAE'], min: 0.25, max: 0.45),
            _flash(0, 300, '#FFFFFF'),
            _flash(500, 300, '#FFFFFF'),
            _flash(1500, 300, '#FFFFFF'),
            _flash(2000, 300, '#FFFFFF'),
          ],
        SongThing.walk => [
            _ground(const ['#24405C', '#2F5570'], min: 0.12, max: 0.22),
            _steps('#FFE2B0', 600),
          ],
        SongThing.run => [
            _ground(const ['#1F3DFF', '#FF6A1F'], min: 0.15, max: 0.3),
            _sweep(0, 650, '#FFF3B0'),
            _sweep(750, 650, '#FFF3B0'),
            _sweep(1500, 650, '#FFF3B0'),
            _sweep(2250, 650, '#FFF3B0'),
          ],
        SongThing.fly => [
            _ground(const ['#7CC8FF', '#D9F1FF', '#A8B8FF'],
                min: 0.4, max: 0.7, speed: 0.08),
            _wander('#FFFFFF', 700),
          ],
        SongThing.fall => [
            _ground(const ['#2A2A6E', '#1A3A7A'], min: 0.12, max: 0.25),
            _ramp(0, 1800, 0.95, 0.12, '#A8C8FF', '#2A2A6E'),
          ],
        SongThing.rise => [
            _ground(const ['#FFE29A', '#FFC86B'],
                min: 0.8, max: 1, speed: 0.05),
            _ramp(0, 2600, 0.1, 0.95, '#3D4DFF', '#FFE29A'),
          ],
        SongThing.spin => [
            _ground(const ['#FF4D8A', '#FFC83D', '#3DC8FF'],
                min: 0.2, max: 0.4, speed: 0.3),
            _beat(300, const ['#FFFFFF', '#FFE28A', '#8AE6FF'],
                pattern: 'chase', decay: 1, min: 0.15),
          ],
        SongThing.shiver => [
            _ground(const ['#A8D8FF', '#7CA8FF', '#D0C8FF'],
                min: 0.15, max: 0.75, speed: 0.25, flicker: 1),
          ],
        SongThing.breath => [
            _ground(const ['#7CD0C8', '#A8E0F0'], min: 0.1, max: 0.2),
            // In, and out.
            _ramp(0, 2200, 0.15, 0.8, '#7CD0C8', '#C8F0FF'),
            _ramp(2200, 2800, 0.8, 0.12, '#C8F0FF', '#7CD0C8'),
          ],
        SongThing.phone => [
            _ground(const ['#1F6BFF', '#2AA8FF'], min: 0.15, max: 0.3),
            for (final at in const [0, 450, 2000, 2450])
              _flash(at, 380, '#D8F4FF'),
          ],
        SongThing.beast => [
            _ground(const ['#E07A00', '#8A3B00', '#FFB000'],
                min: 0.1, max: 0.4, speed: 0.12, flicker: 0.6),
            _flash(0, 1800, '#FFC21A'),
          ],
        SongThing.fight => [
            _ground(const ['#C21414', '#FF5A1F', '#5A0A0A'],
                min: 0.2, max: 0.6, speed: 0.2, flicker: 0.6),
            _flash(0, 450, '#FFF0D8'),
            _flash(900, 450, '#FFD0A0', target: 'random_light'),
            _flash(1600, 450, '#FFF0D8', target: 'random_light'),
          ],
        // What one feels.
        SongThing.eyes => [
            _ground(const ['#2E8FBF', '#3FBF9A', '#8A6A3D'],
                min: 0.4, max: 0.7, speed: 0.06),
            _sparks('#F0FFFF', count: 8),
          ],
        SongThing.heart => [
            _ground(const ['#FF2A4D', '#FF5C8A', '#D9103A'],
                min: 0.5, max: 0.9, speed: 0.15),
          ],
        SongThing.heartbeat => [
            _ground(const ['#5A0014', '#7A0A20'], min: 0.12, max: 0.2),
            // Two beats and a rest.
            for (final at in const [0, 1100, 2200, 3300, 4400]) ...[
              _flash(at, 260, '#FF2A4D'),
              _flash(at + 280, 500, '#FF2A4D', brightness: 0.8),
            ],
          ],
        SongThing.kiss => [
            _ground(const ['#FF3D7F', '#FF7AA8', '#E0245E'],
                min: 0.45, max: 0.75, speed: 0.08),
            _flash(0, 1600, '#FFB3CC'),
          ],
        SongThing.tears => [
            _ground(const ['#1A3A8A', '#2A5AA8', '#3D6FC2'],
                min: 0.12, max: 0.3, speed: 0.05),
            // One after the other, slowly.
            for (final at in const [0, 1500, 3000, 4500])
              _flash(at, 1300, '#A8D0FF',
                  brightness: 0.75, target: 'random_light'),
          ],
        SongThing.smile => [
            _ground(const ['#FFD23F', '#FFB347', '#FFE88A'],
                min: 0.7, max: 1, speed: 0.12),
            _sweep(0, 1300, '#FFFBE0', width: 1.5),
          ],
        SongThing.dream => [
            _ground(const ['#6A4DBF', '#3D5CC2', '#B08AE6', '#4DA8C8'],
                min: 0.2, max: 0.5, speed: 0.06),
          ],
        SongThing.silence => [
            _ground(const ['#2A3560', '#34406E'],
                min: 0.06, max: 0.12, speed: 0.03),
          ],
        // Colours.
        SongThing.red => _colour(const ['#FF1414', '#FF3A2A']),
        SongThing.yellow => _colour(const ['#FFE100', '#FFD000']),
        SongThing.orange => _colour(const ['#FF7A00', '#FF9420']),
        SongThing.green => _colour(const ['#12D83A', '#3CF060']),
        SongThing.blue => _colour(const ['#0A46FF', '#1E78FF']),
        SongThing.pink => _colour(const ['#FF5CB4', '#FF8CCB']),
        SongThing.purple => _colour(const ['#8A2BE2', '#A855F7']),
        SongThing.white => _colour(const ['#FFFFFF', '#F2F6FF']),
        SongThing.silver => [
            _ground(const ['#C8D4E0', '#E6EEF5', '#A8B8C8'],
                min: 0.5, max: 0.85, speed: 0.12),
            _sparks('#FFFFFF', count: 12),
          ],
        SongThing.gold => [
            _ground(const ['#FFC21A', '#FFD75E', '#E89A00'],
                min: 0.65, max: 1, speed: 0.1),
            _sparks('#FFF3C4', count: 16),
          ],
      },
    );
