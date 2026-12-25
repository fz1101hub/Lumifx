import '../../../core/effects/effect.dart';
import '../../../core/effects/effect_event.dart';

/// Around the world in light: short stories of places, each ending with a
/// fact read aloud.

/// The northern lights over Norway.
const auroraNorway = LightingEffect(
  id: 'world_aurora',
  name: 'Northern lights in Norway',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'Green and purple ribbons dance across a long winter night.',
  loopDuration: Duration(seconds: 62),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 12),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#061233', '#0B1D4D'],
        'brightnessMin': 0.08,
        'brightnessMax': 0.15,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 6),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.travel,
      parameters: {'color': '#3DFF9A', 'brightness': 0.8},
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 50),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1BE38A', '#7A3DFF', '#18B4A0', '#B266FF'],
        'brightnessMin': 0.3,
        'brightnessMax': 0.75,
        'speed': 0.05,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#CFFFE5',
        'count': 6,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#B266FF',
        'pattern': 'ping_pong',
        'passes': 3,
        'width': 1.6,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 35),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#9DFFD0',
        'target': 'all',
        'brightness': 0.95,
      },
    ),
  ],
);

/// Cherry blossom in Japan.
const cherryBlossomJapan = LightingEffect(
  id: 'world_cherry',
  name: 'Cherry blossom in Japan',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'Pink petals float down on a spring morning.',
  loopDuration: Duration(seconds: 58),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 37),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFC1DC', '#FFE3EE', '#FF9EC8'],
        'brightnessMin': 0.4,
        'brightnessMax': 0.7,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFFFFF', 'count': 6, 'brightness': 0.8},
    ),
    EffectEvent(
      at: Duration(seconds: 16),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {'color': '#FFF0F6', 'brightness': 0.9},
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFA040',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 24500),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFA040',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 27),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFA040',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 32),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FFC1DC',
        'toColor': '#B06AA0',
        'from': 0.6,
        'to': 0.25,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 21),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#8A4A86', '#FF9EC8', '#5A3A7A'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.35,
        'speed': 0.03,
      },
    ),
  ],
);

/// The Sahara desert, from noon to the first stars.
const saharaDesert = LightingEffect(
  id: 'world_sahara',
  name: 'The Sahara desert',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'Golden sand, a warm wind and a red sunset over the dunes.',
  loopDuration: Duration(seconds: 66),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 30),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFC44D', '#FFB02E', '#FFD98A'],
        'brightnessMin': 0.6,
        'brightnessMax': 0.85,
        'speed': 0.04,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.travel,
      parameters: {'color': '#FF8C1A', 'brightness': 1},
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FF8C1A',
        'toColor': '#C2185B',
        'from': 0.75,
        'to': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 36),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0A1033', '#141B4D'],
        'brightnessMin': 0.08,
        'brightnessMax': 0.14,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFFFFF', 'count': 5, 'brightness': 0.5},
    ),
    EffectEvent(
      at: Duration(seconds: 40),
      duration: Duration(milliseconds: 9500),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#D9C7A0',
        'pattern': 'approach',
        'steps': 10,
        'interval': 950,
        'thump': 450,
        'brightness': 0.4,
      },
    ),
  ],
);

/// The Amazon rainforest: rain, a macaw, then fireflies.
const amazonRainforest = LightingEffect(
  id: 'world_amazon',
  name: 'The Amazon rainforest',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'Deep greens, warm rain, a red macaw and fireflies at dusk.',
  loopDuration: Duration(seconds: 60),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 25),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B5D2A', '#1E8C3A', '#0F4D24', '#3DBA55'],
        'brightnessMin': 0.3,
        'brightnessMax': 0.6,
        'speed': 0.04,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#7FC8FF', 'count': 8, 'brightness': 0.6},
    ),
    EffectEvent(
      at: Duration(seconds: 16),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.travel,
      parameters: {'color': '#FF2020', 'brightness': 1},
    ),
    EffectEvent(
      at: Duration(seconds: 25),
      duration: Duration(seconds: 35),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#062B14', '#0A3D1D'],
        'brightnessMin': 0.08,
        'brightnessMax': 0.15,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#E8FF4D', 'count': 5, 'brightness': 0.6},
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'random_lights',
        'brightness': 0.8,
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#E0A030',
        'pattern': 'sweep',
        'brightness': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(seconds: 14),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#E8FF4D',
        'count': 6,
        'brightness': 0.5,
      },
    ),
  ],
);

/// A day on the grass of Kenya.
const worldSavanna = LightingEffect(
  id: 'world_savanna',
  name: 'The savanna in Kenya',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'A red sunrise, zebras on the run and the roar of a lion.',
  loopDuration: Duration(seconds: 70),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#5A0F0A',
        'toColor': '#FF7A2A',
        'from': 0.08,
        'to': 0.65,
      },
    ),
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 53),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#D9A441', '#FFC27A'],
        'brightnessMin': 0.4,
        'brightnessMax': 0.6,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 11),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFF0D0',
        'pattern': 'random_walk',
        'steps': 18,
        'interval': 430,
        'thump': 190,
        'brightness': 0.9,
        'shake': 0.2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 21),
      duration: Duration(milliseconds: 3500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#4AA8E0',
        'target': 'all',
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 25),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#8FD8FF',
        'count': 9,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB020',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 36),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FF8A2A',
        'toColor': '#7A3FA0',
        'from': 0.6,
        'to': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 53),
      duration: Duration(seconds: 17),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#5A2A7A', '#3A1F5C'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.3,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFB060',
        'pattern': 'approach',
        'steps': 6,
        'interval': 1300,
        'thump': 700,
        'brightness': 0.45,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 57),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 5,
        'brightness': 0.5,
      },
    ),
  ],
);

/// The island that lights the way for boats.
const worldStromboli = LightingEffect(
  id: 'world_stromboli',
  name: 'The volcano of Stromboli',
  kind: EffectKind.story,
  collection: 'Around the world',
  description: 'An island in the sea of Italy, red sparks and a river of lava.',
  loopDuration: Duration(seconds: 72),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 22),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0A1F3F', '#14305A', '#2A1A2A'],
        'brightnessMin': 0.1,
        'brightnessMax': 0.22,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#3A0A05',
        'toColor': '#B3260A',
        'from': 0.08,
        'to': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A1A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FF3B1A',
        'count': 14,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 24),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#7A1A08', '#C2410C', '#14305A'],
        'brightnessMin': 0.2,
        'brightnessMax': 0.4,
        'speed': 0.05,
        'flicker': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 32),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FF4A0A',
        'pattern': 'sweep',
        'width': 2.0,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#E6F2F5',
        'target': 'all',
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 26),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0A1F3F', '#5A1A10'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.25,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF6A2A',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFE0A0',
        'pattern': 'sweep',
        'brightness': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 57),
      duration: Duration(seconds: 12),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FF5A1A',
        'count': 6,
        'brightness': 0.6,
      },
    ),
  ],
);

final builtinWorld = <LightingEffect>[
  auroraNorway,
  cherryBlossomJapan,
  saharaDesert,
  amazonRainforest,
  worldSavanna,
  worldStromboli,
];
