import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/song/song_map.dart';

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
