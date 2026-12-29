import '../../core/effects/effect_event.dart';

// The lights of the stories told part by part, in seconds from the start of
// the part.

EffectEvent ambientPart(
  int at,
  int seconds,
  List<String> palette, {
  double low = 0.25,
  double high = 0.6,
  double speed = 0.04,
}) =>
    EffectEvent(
      at: Duration(seconds: at),
      duration: Duration(seconds: seconds),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': palette,
        'brightnessMin': low,
        'brightnessMax': high,
        'speed': speed,
      },
    );

EffectEvent flashPart(int at, String color,
        {String target = 'all', int ms = 1500}) =>
    EffectEvent(
      at: Duration(seconds: at),
      duration: Duration(milliseconds: ms),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': color, 'target': target, 'brightness': 0.9},
    );

EffectEvent surprisePart(int at, int seconds, String color, {int count = 4}) =>
    EffectEvent(
      at: Duration(seconds: at),
      duration: Duration(seconds: seconds),
      type: EffectEventTypes.surprise,
      parameters: {'color': color, 'count': count, 'brightness': 0.8},
    );

EffectEvent travelPart(int at, int seconds, String color,
        {String pattern = 'random_walk'}) =>
    EffectEvent(
      at: Duration(seconds: at),
      duration: Duration(seconds: seconds),
      type: EffectEventTypes.travel,
      parameters: {
        'color': color,
        'pattern': pattern,
        'stepDuration': 900,
        'brightness': 0.9,
      },
    );
