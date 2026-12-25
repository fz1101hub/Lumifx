import '../../../core/effects/effect.dart';
import '../../../core/effects/effect_event.dart';

/// Classic tales, stories to fall asleep to, and two journeys that need no
/// ticket. None of them flashes quickly.

/// The ball, the twelve strokes and the glass slipper.
const cinderella = LightingEffect(
  id: 'cinderella',
  name: 'Cinderella at Midnight',
  kind: EffectKind.story,
  collection: 'Classic Tales',
  description:
      'A fairy godmother, a golden carriage and twelve strokes of the clock.',
  loopDuration: Duration(seconds: 76),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 22),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#C2410C', '#7A2A0A', '#FF8A2A'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.3,
        'speed': 0.04,
        'flicker': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 9),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#BFE6FF',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#D9F2FF',
        'count': 8,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#8FD3FF',
        'target': 'all',
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 19),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'sweep',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFC21A', '#FF9A2E', '#FFE08A'],
        'brightnessMin': 0.35,
        'brightnessMax': 0.65,
        'speed': 0.05,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 21),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFE9A8', '#FFC2E8', '#FFD54A', '#FFF6DA'],
        'brightnessMin': 0.55,
        'brightnessMax': 0.85,
        'speed': 0.06,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'ping_pong',
        'passes': 5,
        'width': 1.4,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(milliseconds: 1600),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5C8DFF',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(milliseconds: 1600),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5C8DFF',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(milliseconds: 1600),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5C8DFF',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.25,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(seconds: 13),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0F1F4A', '#1B2F6B'],
        'brightnessMin': 0.1,
        'brightnessMax': 0.22,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(milliseconds: 3600),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFE0F0',
        'pattern': 'approach',
        'steps': 12,
        'interval': 300,
        'thump': 150,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 55),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#CFF4FF',
        'target': 'position',
        'position': 0.5,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 60),
      duration: Duration(milliseconds: 3500),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFD9A0',
        'pattern': 'ping_pong',
        'passes': 3,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 64),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#CFF4FF',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 64),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFC2E8', '#FFE9A8'],
        'brightnessMin': 0.4,
        'brightnessMax': 0.65,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 70),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFD54A', '#FFC2E8', '#FFE9A8'],
        'brightnessMin': 0.5,
        'brightnessMax': 0.8,
        'speed': 0.04,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 70),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 7,
        'brightness': 0.95,
      },
    ),
  ],
);

/// Straw, wood and bricks against one wolf.
const threeLittlePigs = LightingEffect(
  id: 'three_little_pigs',
  name: 'The Three Little Pigs',
  kind: EffectKind.story,
  collection: 'Classic Tales',
  description: 'Straw, wood and bricks, and a wolf who huffs and puffs.',
  loopDuration: Duration(seconds: 80),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 15),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#7FC97A', '#BFE6A0', '#8FD3FF'],
        'brightnessMin': 0.3,
        'brightnessMax': 0.5,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 4),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFE14A',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 6),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#C6783C',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF3B1E',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'random_walk',
        'steps': 2,
        'interval': 600,
        'thump': 300,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(seconds: 28),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#26324F', '#3B4A6B'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.3,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#8FA3C8',
        'target': 'all',
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 21),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#DDEBFF',
        'pattern': 'ping_pong',
        'passes': 4,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFE14A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 24500),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFE14A',
        'count': 9,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#DDEBFF',
        'pattern': 'ping_pong',
        'passes': 4,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 33),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#C6783C',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 33500),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#C6783C',
        'count': 8,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 39),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'ping_pong',
        'passes': 6,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF3B1E',
        'target': 'all',
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(seconds: 11),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#B3321E', '#8C2A1A'],
        'brightnessMin': 0.35,
        'brightnessMax': 0.5,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#B3321E',
        'toColor': '#3A1A10',
        'from': 0.4,
        'to': 0.15,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 54),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF6A1A', '#FFB060'],
        'brightnessMin': 0.4,
        'brightnessMax': 0.7,
        'speed': 0.08,
        'flicker': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 54),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF4A1A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 56),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFC27A',
        'count': 7,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 61),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#143A22', '#1E5A33'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.28,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 61),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#DDEBFF',
        'pattern': 'approach',
        'steps': 16,
        'interval': 280,
        'thump': 150,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 69),
      duration: Duration(seconds: 11),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF8A2A', '#C2410C', '#FFB060'],
        'brightnessMin': 0.35,
        'brightnessMax': 0.65,
        'speed': 0.06,
        'flicker': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 69),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFB3C7',
        'pattern': 'ping_pong',
        'passes': 6,
        'brightness': 0.8,
      },
    ),
  ],
);

/// Up the beanstalk to the hen that lays golden eggs.
const jackAndTheBeanstalk = LightingEffect(
  id: 'jack_and_the_beanstalk',
  name: 'Jack and the Beanstalk',
  kind: EffectKind.story,
  collection: 'Classic Tales',
  description:
      'Magic beans, a castle in the clouds and a giant with a big appetite.',
  loopDuration: Duration(seconds: 84),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 20),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#8FBF5A', '#D9C27A'],
        'brightnessMin': 0.3,
        'brightnessMax': 0.45,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 5),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5CFF5A',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 6),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5CFF5A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 7),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5CFF5A',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#063B20',
        'toColor': '#2EDB4A',
        'from': 0.05,
        'to': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(seconds: 14),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#2EDB4A', '#1B8C3A', '#A8F0A0'],
        'brightnessMin': 0.35,
        'brightnessMax': 0.55,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#E8FFD0',
        'pattern': 'approach',
        'steps': 9,
        'interval': 850,
        'thump': 400,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 31),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFB347',
        'pattern': 'approach',
        'steps': 7,
        'interval': 950,
        'thump': 500,
        'brightness': 0.95,
        'crescendo': 0.1,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 33),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#4A5A7A', '#6B7A9A'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.3,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.08,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'position',
        'position': 0.5,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 48500),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFC21A',
        'count': 6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 54),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 56),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#A8F0A0',
        'pattern': 'random_walk',
        'stepDuration': 280,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 64),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 65),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 66),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 67),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#2EDB4A',
        'pattern': 'sweep',
        'width': 2.0,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 67),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#5A7A3A', '#8FBF5A'],
        'brightnessMin': 0.25,
        'brightnessMax': 0.4,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 74),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFC21A', '#FFE08A', '#FFB060'],
        'brightnessMin': 0.45,
        'brightnessMax': 0.75,
        'speed': 0.03,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 74),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFF0B8',
        'count': 9,
        'brightness': 0.95,
      },
    ),
  ],
);

/// A great lamp, thick fog and one little boat.
const lighthouseKeeper = LightingEffect(
  id: 'lighthouse_keeper',
  name: 'The Lighthouse Keeper',
  kind: EffectKind.story,
  collection: 'Sweet Dreams',
  description:
      'A beam of light over the waves, and a little boat looking for home.',
  loopDuration: Duration(seconds: 78),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 33),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0A2A4A', '#123A5A', '#0E4A5F'],
        'brightnessMin': 0.1,
        'brightnessMax': 0.22,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 9),
      duration: Duration(milliseconds: 5600),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFD9A0',
        'pattern': 'approach',
        'steps': 7,
        'interval': 800,
        'thump': 350,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(milliseconds: 3500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFF0C0',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 23),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 26),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 29),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 33),
      duration: Duration(seconds: 23),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#6B7A85', '#8A98A3'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.22,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 38),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF8A2A',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 44),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFF0C0',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 49),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 52),
      duration: Duration(milliseconds: 2600),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 56),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0A2A4A', '#FFB060'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.3,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 56),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFD9A0',
        'target': 'all',
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 59),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFC27A',
        'count': 9,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 66),
      duration: Duration(seconds: 12),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#061A30', '#0A2A4A'],
        'brightnessMin': 0.05,
        'brightnessMax': 0.14,
        'speed': 0.015,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 66),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.8,
        'brightness': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 71),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF0C0',
        'pattern': 'sweep',
        'width': 1.8,
        'brightness': 0.25,
      },
    ),
  ],
);

/// Past the city and through the tunnel, to bed.
const sleepyTrain = LightingEffect(
  id: 'sleepy_train',
  name: 'The Sleepy Train',
  kind: EffectKind.story,
  collection: 'Sweet Dreams',
  description:
      'All aboard: past the city, through the tunnel, all the way to bed.',
  loopDuration: Duration(seconds: 78),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 22),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#5A3A1A', '#8C5A2A'],
        'brightnessMin': 0.25,
        'brightnessMax': 0.4,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 4),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#3DFF7A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 4,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFD9A0',
        'pattern': 'ping_pong',
        'passes': 3,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 17),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1A2447', '#2A1F4A'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.22,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 23500),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.25,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 25),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 26500),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.75,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 33),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 39),
      duration: Duration(seconds: 30),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B1233', '#1A1F5C'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.25,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 39),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 12,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 49),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#8FA3FF',
        'pattern': 'ping_pong',
        'passes': 5,
        'width': 1.8,
        'brightness': 0.45,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 60),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#5A4AA0',
        'toColor': '#2A1F4A',
        'from': 0.3,
        'to': 0.1,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 69),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#2A1F4A', '#3A2440'],
        'brightnessMin': 0.05,
        'brightnessMax': 0.12,
        'speed': 0.015,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 72),
      duration: Duration(milliseconds: 5500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB060',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.3,
      },
    ),
  ],
);

/// Six sheep, one fence and a yawn.
const countingSheep = LightingEffect(
  id: 'counting_sheep',
  name: 'Counting Sheep',
  kind: EffectKind.story,
  collection: 'Sweet Dreams',
  description:
      'Six woolly sheep hop over the fence, and the last one falls asleep.',
  loopDuration: Duration(seconds: 74),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 60),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#123A5A', '#1B4A7A', '#163A6B'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.28,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 9),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#DDEBFF',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'sweep',
        'width': 1.3,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 16),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 19),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'sweep',
        'width': 1.3,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(milliseconds: 3500),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#DDEBFF',
        'pattern': 'approach',
        'steps': 9,
        'interval': 370,
        'thump': 180,
        'brightness': 0.45,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'sweep',
        'width': 1.3,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5CD97A',
        'target': 'all',
        'brightness': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#DDEBFF',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'sweep',
        'width': 0.8,
        'brightness': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 53),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#4A6BA8',
        'toColor': '#16244F',
        'from': 0.25,
        'to': 0.07,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 60),
      duration: Duration(seconds: 14),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0E1A3A', '#16244F'],
        'brightnessMin': 0.03,
        'brightnessMax': 0.09,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 60),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#8FA3FF',
        'target': 'all',
        'brightness': 0.18,
      },
    ),
  ],
);

/// From the countdown to the first step on the Moon.
const rocketToTheMoon = LightingEffect(
  id: 'rocket_to_the_moon',
  name: 'Rocket to the Moon',
  kind: EffectKind.story,
  collection: 'Space Adventures',
  description:
      'Five, four, three, two, one: lift-off, stars and a walk on the Moon.',
  loopDuration: Duration(seconds: 80),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 15),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1A2A4A', '#2A3A5A'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.25,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 3),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#5CFFB0',
        'count': 8,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 9),
      duration: Duration(milliseconds: 800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(milliseconds: 800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 11),
      duration: Duration(milliseconds: 800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(milliseconds: 800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(milliseconds: 800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF5A2A',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF6A1A', '#FFB347', '#FFE08A'],
        'brightnessMin': 0.6,
        'brightnessMax': 1.0,
        'speed': 0.2,
        'flicker': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 25),
      duration: Duration(seconds: 21),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#05070F', '#0B1033'],
        'brightnessMin': 0.03,
        'brightnessMax': 0.08,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 12,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#2A3350',
        'toColor': '#E6ECFF',
        'from': 0.08,
        'to': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 15),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#C9D3E8', '#E6ECFF'],
        'brightnessMin': 0.4,
        'brightnessMax': 0.55,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 48600),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 50200),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 52),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFFFFF',
        'pattern': 'ping_pong',
        'passes': 3,
        'brightness': 0.85,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 58),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 61),
      duration: Duration(seconds: 15),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B1033', '#05070F'],
        'brightnessMin': 0.04,
        'brightnessMax': 0.1,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 61),
      duration: Duration(milliseconds: 7500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#3FA9F5',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 69),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#3FA9F5',
        'toColor': '#1A2A5C',
        'from': 0.4,
        'to': 0.15,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 76),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1A2A5C', '#2A2440'],
        'brightnessMin': 0.08,
        'brightnessMax': 0.15,
        'speed': 0.015,
      },
    ),
  ],
);

/// What the toys do while everyone is asleep.
const toyBox = LightingEffect(
  id: 'toy_box',
  name: 'The Toy Box at Midnight',
  kind: EffectKind.story,
  collection: 'Magic & Fantasy',
  description: 'When everyone is asleep, the toys come out to play.',
  loopDuration: Duration(seconds: 80),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 11),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B1233', '#141A3A'],
        'brightnessMin': 0.04,
        'brightnessMax': 0.1,
        'speed': 0.015,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 11),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFD54A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 11),
      duration: Duration(seconds: 44),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFB347', '#FF8FAB', '#8FD3FF'],
        'brightnessMin': 0.35,
        'brightnessMax': 0.6,
        'speed': 0.05,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 18),
      duration: Duration(milliseconds: 8500),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FF3B3B',
        'pattern': 'approach',
        'steps': 14,
        'interval': 600,
        'thump': 300,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFC2E8',
        'pattern': 'ping_pong',
        'passes': 4,
        'width': 1.4,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 38),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(seconds: 1),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#3DFF7A',
        'target': 'all',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 42),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FF5A2A',
        'pattern': 'ping_pong',
        'passes': 9,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(milliseconds: 3800),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFD9A0',
        'pattern': 'approach',
        'steps': 5,
        'interval': 750,
        'thump': 350,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 55),
      duration: Duration(seconds: 23),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B1233', '#141A3A'],
        'brightnessMin': 0.02,
        'brightnessMax': 0.05,
        'speed': 0.01,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 55),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 63),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 66),
      duration: Duration(milliseconds: 1200),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC27A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 72),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#5A3A6B',
        'toColor': '#FFD9A0',
        'from': 0.08,
        'to': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 78),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFD9A0', '#FFE9C2'],
        'brightnessMin': 0.5,
        'brightnessMax': 0.65,
        'speed': 0.02,
      },
    ),
  ],
);

const List<LightingEffect> builtinTales = [
  cinderella,
  threeLittlePigs,
  jackAndTheBeanstalk,
  lighthouseKeeper,
  sleepyTrain,
  countingSheep,
  rocketToTheMoon,
  toyBox,
];
