import '../../../core/effects/effect.dart';
import '../../../core/effects/effect_event.dart';

/// A mischievous forest sprite: dim greens, a golden spark, something
/// running from lamp to lamp, a moment of darkness, then gold everywhere.
const emeraldTrickster = LightingEffect(
  id: 'emerald_trickster',
  name: 'Emerald Trickster',
  kind: EffectKind.story,
  collection: 'Magic & Fantasy',
  description: 'Something small and green is hiding in the room. '
      'Watch for golden sparks.',
  loopDuration: Duration(seconds: 52),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 27),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#063B20', '#0F8F45', '#56E56F'],
        'brightnessMin': 0.20,
        'brightnessMax': 0.55,
        'speed': 0.04,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFD84D',
        'target': 'random_light',
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFD84D',
        'pattern': 'random_walk',
        'stepDuration': 500,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.08},
    ),
    EffectEvent(
      at: Duration(seconds: 23),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FFCE3A', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFCE3A', 'count': 3},
    ),
    EffectEvent(
      at: Duration(seconds: 27),
      duration: Duration(seconds: 14),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B7A3B', '#FFC93A', '#1FCB5C', '#FFE07A'],
        'brightnessMin': 0.45,
        'brightnessMax': 0.95,
        'speed': 0.08,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 30600),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 31200),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFC21A',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#22D763',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(seconds: 11),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#063B20', '#0B5A2C'],
        'brightnessMin': 0.04,
        'brightnessMax': 0.12,
        'speed': 0.015,
      },
    ),
  ],
);

/// A dragon asleep in the corner: slow ember breathing, the occasional
/// snort of fire travelling across the room.
const sleepingDragon = LightingEffect(
  id: 'sleeping_dragon',
  name: 'Sleeping Dragon',
  kind: EffectKind.story,
  collection: 'Magic & Fantasy',
  description: 'Do not wake it. Embers rise and fall with every breath.',
  loopDuration: Duration(seconds: 58),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 50),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#3A0A02', '#8C1C04', '#C2410C'],
        'brightnessMin': 0.10,
        'brightnessMax': 0.50,
        'speed': 0.06,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FF7A1A',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.25},
    ),
    EffectEvent(
      at: Duration(seconds: 31),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB000',
        'target': 'all',
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 7),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#5A1002',
        'toColor': '#FF6A1A',
        'from': 0.15,
        'to': 0.55,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FF6A1A',
        'toColor': '#5A1002',
        'from': 0.55,
        'to': 0.15,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#5A1002',
        'toColor': '#FF6A1A',
        'from': 0.15,
        'to': 0.55,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 16),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FF6A1A',
        'toColor': '#5A1002',
        'from': 0.55,
        'to': 0.15,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 36),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#3FA9F5',
        'pattern': 'sweep',
        'width': 2.2,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#8C1C04',
        'from': 0.35,
        'to': 0.12,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#2A0702', '#4A0F03'],
        'brightnessMin': 0.04,
        'brightnessMax': 0.12,
        'speed': 0.02,
      },
    ),
  ],
);

/// A playful ghost: cold blue-white light, sudden blackouts and a presence
/// that drifts around the room.
const mischievousGhost = LightingEffect(
  id: 'mischievous_ghost',
  name: 'Mischievous Ghost',
  kind: EffectKind.story,
  collection: 'Haunted',
  description: 'It only wants to play. Mostly.',
  loopDuration: Duration(seconds: 50),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 50),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1B2A4A', '#2E4C7A', '#4B3B6E'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.40,
        'speed': 0.03,
        'flicker': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 6),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#CFE8FF',
        'pattern': 'random_walk',
        'stepDuration': 1400,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 18),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.0},
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(milliseconds: 500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#F2F7FF',
        'target': 'random_lights',
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9FB8FF',
        'pattern': 'ping_pong',
        'passes': 5,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 33),
      duration: Duration(milliseconds: 600),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#F2F7FF',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#CFE8FF',
        'count': 6,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 40),
      duration: Duration(milliseconds: 4500),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#CFE8FF',
        'pattern': 'sweep',
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.05,
      },
    ),
  ],
);

/// Candlelight in an old house on a stormy night. Something walks the
/// corridor; the candles go out; lightning shows who is standing there.
const hauntedManor = LightingEffect(
  id: 'haunted_manor',
  name: 'Haunted Manor',
  kind: EffectKind.story,
  collection: 'Haunted',
  description: 'A storm outside, candles inside, and footsteps upstairs.',
  prefersStreaming: true,
  loopDuration: Duration(seconds: 62),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 29),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF8A2A', '#E06A10', '#FFB060'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.45,
        'speed': 0.1,
        'flicker': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 5),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.lightning,
      parameters: {'strikes': 2, 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 10),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFC98A',
        'pattern': 'approach',
        'steps': 9,
        'interval': 1000,
        'thump': 350,
        'brightness': 0.55,
        'shake': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 29),
      duration: Duration(seconds: 22),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#120A1E', '#1B1030'],
        'brightnessMin': 0.02,
        'brightnessMax': 0.08,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.lightning,
      parameters: {'strikes': 5, 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 26),
      duration: Duration(milliseconds: 600),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.15},
    ),
    EffectEvent(
      at: Duration(milliseconds: 26900),
      duration: Duration(milliseconds: 500),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.3},
    ),
    EffectEvent(
      at: Duration(milliseconds: 27700),
      duration: Duration(milliseconds: 1300),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.05},
    ),
    EffectEvent(
      at: Duration(milliseconds: 30500),
      duration: Duration(milliseconds: 600),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#B8FFE0',
        'target': 'random_light',
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 32),
      duration: Duration(seconds: 11),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9FFFD6',
        'pattern': 'random_walk',
        'stepDuration': 1600,
        'brightness': 0.35,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 44),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#D4FF5C',
        'target': 'random_lights',
        'brightness': 0.8,
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(seconds: 11),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF8A2A', '#E06A10', '#FFB060'],
        'brightnessMin': 0.2,
        'brightnessMax': 0.5,
        'speed': 0.1,
        'flicker': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF9A3A',
        'target': 'all',
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 55),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#8FA8D8',
        'pattern': 'sweep',
        'width': 1.6,
        'brightness': 0.35,
      },
    ),
  ],
);

/// A fairy flits around the room leaving pastel sparkles, then casts a
/// spell that turns every lamp pink.
const enchantedFairy = LightingEffect(
  id: 'enchanted_fairy',
  name: 'Enchanted Fairy',
  kind: EffectKind.story,
  collection: 'Magic & Fantasy',
  description: 'Tiny wings, a trail of sparkles and one big spell.',
  loopDuration: Duration(seconds: 54),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 24),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#3B2A5C', '#5A3D7A', '#2E4A5C'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.40,
        'speed': 0.05,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 3),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFD6F5',
        'pattern': 'random_walk',
        'stepDuration': 380,
        'brightness': 0.85,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(milliseconds: 900),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#D9FFF5', 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#D9FFF5', 'count': 3, 'brightness': 0.8},
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF2B3',
        'pattern': 'ping_pong',
        'passes': 6,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 23),
      duration: Duration(milliseconds: 1600),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FF9BE0', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(seconds: 21),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FF8AD8', '#C69BFF', '#FFC2E8', '#9BE7FF'],
        'brightnessMin': 0.45,
        'brightnessMax': 0.85,
        'speed': 0.07,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9BE7FF',
        'pattern': 'ping_pong',
        'passes': 5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFF2B3',
        'count': 8,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 39),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FFC2E8',
        'toColor': '#5A3D7A',
        'from': 0.65,
        'to': 0.12,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#3B2A5C', '#5A3D7A'],
        'brightnessMin': 0.05,
        'brightnessMax': 0.14,
        'speed': 0.015,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF9BE0',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.35,
      },
    ),
  ],
);

/// Deep in a mine a goblin runs with its lantern, strikes sparks off the
/// rock, finds gems, and blows the lantern out.
const goblinMine = LightingEffect(
  id: 'goblin_mine',
  name: 'Goblin Mine',
  kind: EffectKind.story,
  collection: 'Magic & Fantasy',
  description: 'Pickaxes, lantern light and something that glitters.',
  prefersStreaming: true,
  loopDuration: Duration(seconds: 55),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 46),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#3A2410', '#5A3816', '#24180E'],
        'brightnessMin': 0.08,
        'brightnessMax': 0.30,
        'speed': 0.08,
        'flicker': 0.9,
      },
    ),
    EffectEvent(
      at: Duration.zero,
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB050',
        'target': 'position',
        'position': 0.0,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 900),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB050',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 1800),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB050',
        'target': 'position',
        'position': 1.0,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 3),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFA040',
        'pattern': 'random_walk',
        'steps': 14,
        'interval': 480,
        'brightness': 0.6,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 12),
      duration: Duration(milliseconds: 500),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FFC46B', 'strikes': 1, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(milliseconds: 500),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FFC46B', 'strikes': 1, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 14),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FFC46B', 'strikes': 4, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(milliseconds: 16500),
      duration: Duration(milliseconds: 1200),
      type: EffectEventTypes.lightning,
      parameters: {
        'color': '#FFC46B',
        'strikes': 3,
        'target': 'random_light',
        'chance': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 19),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFD77A', 'count': 3, 'brightness': 0.5},
    ),
    EffectEvent(
      at: Duration(seconds: 21),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FFC21A', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 24),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FF3A4A',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 25),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#5CFF8A',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 26),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#B45CFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 27),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFE7C0',
        'count': 5,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 32),
      duration: Duration(milliseconds: 10800),
      type: EffectEventTypes.dim,
      parameters: {
        'level': 0.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 36),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#9CFF3A',
        'target': 'random_lights',
        'brightness': 0.35,
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 39500),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#9CFF3A',
        'target': 'random_lights',
        'brightness': 0.35,
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFB050',
        'target': 'random_light',
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFB050', '#E0802A', '#FFD28A'],
        'brightnessMin': 0.3,
        'brightnessMax': 0.6,
        'speed': 0.06,
        'flicker': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFE0A0',
        'pattern': 'random_walk',
        'steps': 20,
        'interval': 300,
        'thump': 150,
        'brightness': 0.9,
      },
    ),
  ],
);

/// The night before Christmas: elves dash about, the tree lights twinkle
/// and a sleigh crosses the room.
const christmasElves = LightingEffect(
  id: 'christmas_elves',
  name: 'Christmas Elves',
  kind: EffectKind.story,
  collection: 'Christmas Stories',
  description: 'Busy little helpers, twinkling lights and a sleigh overhead.',
  loopDuration: Duration(seconds: 56),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 50),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#B3121F', '#0F6B2F', '#E0A030', '#7A0F18'],
        'brightnessMin': 0.25,
        'brightnessMax': 0.55,
        'speed': 0.05,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 4),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFE7A0',
        'pattern': 'random_walk',
        'stepDuration': 420,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFD54A', 'count': 5},
    ),
    EffectEvent(
      at: Duration(seconds: 18),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.beat,
      parameters: {
        'bpm': 90,
        'palette': <String>['#FF2A2A', '#2AFF6A', '#FFD54A'],
        'pattern': 'alternate',
        'decay': 0.9,
        'brightnessMin': 0.25,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFF6DE',
        'pattern': 'sweep',
        'width': 1.5,
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'all',
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 36),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFFFFF',
        'count': 11,
        'brightness': 0.8,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFD54A',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(milliseconds: 2500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFE9A8',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFD54A', '#B3121F', '#FFE9A8', '#0F6B2F'],
        'brightnessMin': 0.45,
        'brightnessMax': 0.8,
        'speed': 0.06,
      },
    ),
  ],
);

const builtinStories = <LightingEffect>[
  emeraldTrickster,
  enchantedFairy,
  goblinMine,
  sleepingDragon,
  mischievousGhost,
  hauntedManor,
  christmasElves,
];
