import 'dart:math' as math;

import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';

/// The colours a child learns to name, as the lamps show them.
enum LearnColour {
  red('#FF2020'),
  orange('#FF8C1A'),
  yellow('#FFD60A'),
  green('#2BD94F'),
  blue('#1F6BFF'),
  purple('#9B3BFF'),
  pink('#FF6FB5'),
  white('#FFF4E0');

  const LearnColour(this.hex);

  final String hex;

  /// The colour's name in [languageCode] (English for any other).
  String word(String languageCode) =>
      (colourWords[languageCode] ?? colourWords['en']!)[index];

  static const _prefix = '${LightingEffect.generatedPrefix}colourword:';

  /// The whole room in this colour.
  LightingEffect effect(String name) => LightingEffect(
        id: '$_prefix${this.name}',
        name: name,
        kind: EffectKind.scene,
        loopDuration: const Duration(minutes: 1),
        events: [
          EffectEvent(
            at: Duration.zero,
            duration: const Duration(minutes: 1),
            type: EffectEventTypes.ambientPalette,
            parameters: {
              'palette': [hex, hex],
              'brightnessMin': 0.7,
              'brightnessMax': 0.8,
              'speed': 0.02,
            },
          ),
        ],
      );

  /// The colour an effect shows, or null for any other effect.
  static LearnColour? of(LightingEffect effect) => effect.id.startsWith(_prefix)
      ? values.asNameMap()[effect.id.substring(_prefix.length)]
      : null;
}

/// The name of any colour, for who listens to the screen: one of the
/// colours a child learns, or brown or grey.
String colourNameOf(String hex, String languageCode) {
  final color = LightColor.fromHex(hex);
  final high = math.max(color.r, math.max(color.g, color.b));
  final low = math.min(color.r, math.min(color.g, color.b));
  final range = high - low;
  final others = _otherWords[languageCode] ?? _otherWords['en']!;
  if (range < 0.12 * high || high == 0) {
    return high < 0.85 ? others.$2 : LearnColour.white.word(languageCode);
  }
  final sixth = high == color.r
      ? (color.g - color.b) / range % 6
      : high == color.g
          ? (color.b - color.r) / range + 2
          : (color.r - color.g) / range + 4;
  final hue = sixth * 60;
  final pale = range / high < 0.25;
  final colour = switch (hue) {
    < 45 when hue >= 15 && high < 0.7 => null,
    < 70 when hue >= 15 && pale => LearnColour.white,
    < 15 || >= 345 => range / high < 0.6 ? LearnColour.pink : LearnColour.red,
    < 43 => LearnColour.orange,
    < 70 => LearnColour.yellow,
    < 180 => LearnColour.green,
    < 245 => LearnColour.blue,
    < 300 => LearnColour.purple,
    _ => LearnColour.pink,
  };
  return colour?.word(languageCode) ?? others.$1;
}

/// Brown and grey, by language.
const _otherWords = {
  'en': ('brown', 'grey'),
  'it': ('marrone', 'grigio'),
  'de': ('Braun', 'Grau'),
  'fr': ('marron', 'gris'),
  'es': ('marrón', 'gris'),
  'nl': ('bruin', 'grijs'),
  'pt': ('marrom', 'cinza'),
  'ja': ('ちゃいろ', 'はいいろ'),
};

/// The languages to learn the colours in, each by its own name.
const learnLanguages = {
  'en': 'English',
  'it': 'Italiano',
  'de': 'Deutsch',
  'fr': 'Français',
  'es': 'Español',
  'nl': 'Nederlands',
  'pt': 'Português',
  'ja': '日本語',
};

/// The colours' names, in the order of [LearnColour].
const colourWords = {
  'en': [
    'red', 'orange', 'yellow', 'green', 'blue', 'purple', 'pink', 'white', //
  ],
  'it': [
    'rosso', 'arancione', 'giallo', 'verde', 'blu', 'viola', 'rosa', //
    'bianco',
  ],
  'de': ['Rot', 'Orange', 'Gelb', 'Grün', 'Blau', 'Lila', 'Rosa', 'Weiß'],
  'fr': [
    'rouge', 'orange', 'jaune', 'vert', 'bleu', 'violet', 'rose', 'blanc', //
  ],
  'es': [
    'rojo', 'naranja', 'amarillo', 'verde', 'azul', 'morado', 'rosa', //
    'blanco',
  ],
  'nl': ['rood', 'oranje', 'geel', 'groen', 'blauw', 'paars', 'roze', 'wit'],
  'pt': [
    'vermelho', 'laranja', 'amarelo', 'verde', 'azul', 'roxo', 'rosa', //
    'branco',
  ],
  'ja': ['あか', 'オレンジ', 'きいろ', 'みどり', 'あお', 'むらさき', 'ピンク', 'しろ'],
};

/// Hear a colour's name, tap the colour: four to choose from.
class ColourQuiz {
  ColourQuiz([math.Random? random]) : _random = random ?? math.Random();

  final math.Random _random;
  LearnColour? _target;
  var _choices = const <LearnColour>[];
  var _score = 0;

  LearnColour get target => _target!;
  List<LearnColour> get choices => _choices;
  int get score => _score;

  /// A new colour to find, never the same twice in a row, among three
  /// others in any order.
  void next() {
    final others = [...LearnColour.values]..remove(_target);
    final target = others[_random.nextInt(others.length)];
    final choices = [...LearnColour.values]
      ..remove(target)
      ..shuffle(_random);
    _target = target;
    _choices = [target, ...choices.take(3)]..shuffle(_random);
  }

  bool answer(LearnColour colour) {
    final right = colour == _target;
    if (right) {
      _score++;
    }
    return right;
  }
}
