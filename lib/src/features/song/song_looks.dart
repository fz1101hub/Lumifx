import 'dart:math' as math;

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

/// What a feeling does to the lights: two colours of its own among those of
/// the cover, how fast they move, how bright they get, and how long each
/// beat stays.
typedef _Tone = ({
  List<String> colours,
  double speed,
  double brightness,
  double decay,
});

_Tone _toneOf(SongFeeling feeling) => switch (feeling) {
      SongFeeling.joy => (
          colours: const ['#FFC23D', '#FF8A3D'],
          speed: 1.4,
          brightness: 1.15,
          decay: 0.9,
        ),
      SongFeeling.sorrow => (
          colours: const ['#1F4FD0', '#5A7BD8'],
          speed: 0.5,
          brightness: 0.6,
          decay: 1.9,
        ),
      SongFeeling.love => (
          colours: const ['#FF2F62', '#FF8FA8'],
          speed: 0.7,
          brightness: 0.85,
          decay: 1.4,
        ),
      SongFeeling.energy => (
          colours: const ['#FF2A1A', '#8A2BFF'],
          speed: 1.8,
          brightness: 1.2,
          decay: 0.7,
        ),
    };

/// One colour of the cover, one of the feeling, and so on: the song is
/// still told by its cover.
List<String> _among(List<String> palette, List<String> colours) => [
      for (var i = 0; i < math.max(palette.length, colours.length); i++) ...[
        if (i < palette.length) palette[i],
        if (i < colours.length) colours[i],
      ],
    ];

/// The lights of a song in the colours of its cover: each part its own way
/// of moving, on the rhythm when it can be [heard], and slower or faster,
/// colder or warmer as its words feel.
LightingEffect songLook(
  SongMood mood,
  List<String> palette, {
  required bool heard,
  SongFeeling? feeling,
}) {
  final tone = feeling == null ? null : _toneOf(feeling);
  final colours = tone == null ? palette : _among(palette, tone.colours);
  final bright = tone?.brightness ?? 1;
  // Speed is so many times through the palette: with more colours each one
  // would last less, and a chorus would flicker through them.
  final pace = math.min(1.0, 4 / math.max(1, colours.length));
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
    id: '${LightingEffect.generatedPrefix}song:${mood.name}'
        '${feeling == null ? '' : ':${feeling.name}'}',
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
          'palette': colours,
          'brightnessMin': low * bright,
          'brightnessMax': math.min(1.0, high * bright),
          'speed': speed * pace * (tone?.speed ?? 1),
        },
      ),
      if (heard && mood != SongMood.calm)
        EffectEvent(
          at: Duration.zero,
          duration: _long,
          type: EffectEventTypes.music,
          parameters: {
            'mode': mode,
            'palette': colours,
            'decay': decay * (tone?.decay ?? 1),
            'brightnessMin': floor * bright,
            'brightness': math.min(1.0, bright),
          },
        ),
    ],
  );
}
