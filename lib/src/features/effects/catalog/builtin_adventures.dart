import '../../../core/effects/effect.dart';
import '../../../core/effects/effect_event.dart';

/// A torch-lit cave, a glint that will not stay still, darkness, and gold.
const hiddenTreasure = LightingEffect(
  id: 'hidden_treasure',
  name: 'Hidden Treasure',
  kind: EffectKind.story,
  collection: 'Adventure',
  description: 'Follow the glint. The torch will not last forever.',
  loopDuration: Duration(seconds: 58),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 29),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#4A2A10', '#6B3D14', '#3A200C'],
        'brightnessMin': 0.15,
        'brightnessMax': 0.40,
        'speed': 0.09,
        'flicker': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 4),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFD86B',
        'pattern': 'random_walk',
        'stepDuration': 600,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#8FD3FF',
        'count': 5,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 19),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.05},
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.travel,
      parameters: {'color': '#FF9A3A', 'pattern': 'sweep', 'width': 1.3},
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(milliseconds: 1800),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FFD23A', 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 29),
      duration: Duration(seconds: 21),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#FFB800', '#FFD86B', '#E09000', '#FFF0B8'],
        'brightnessMin': 0.50,
        'brightnessMax': 0.95,
        'speed': 0.08,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 36),
      duration: Duration(seconds: 7),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFF0B8',
        'count': 12,
        'brightness': 0.95,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 46),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#FFE0A0',
        'pattern': 'approach',
        'steps': 10,
        'interval': 380,
        'thump': 160,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFF6DA',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#BFE6FF', '#FFF6DA', '#D9F2FF'],
        'brightnessMin': 0.6,
        'brightnessMax': 0.9,
        'speed': 0.04,
      },
    ),
  ],
);

/// A pirate ship at night: lanterns on deck, cannon fire, and something
/// enormous passing beneath.
const krakensCove = LightingEffect(
  id: 'krakens_cove',
  name: "Kraken's Cove",
  kind: EffectKind.story,
  collection: 'Pirates',
  description: 'Lanterns on deck, cannons in the dark, and something below.',
  prefersStreaming: true,
  loopDuration: Duration(seconds: 60),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 51),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#06243A', '#0B3D4F', '#123247', '#3A2A12'],
        'brightnessMin': 0.10,
        'brightnessMax': 0.35,
        'speed': 0.04,
        'flicker': 0.3,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 6),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FF8A2A', 'strikes': 1, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 7),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FF8A2A', 'strikes': 1, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 8),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.lightning,
      parameters: {'color': '#FF8A2A', 'strikes': 3, 'target': 'random_light'},
    ),
    EffectEvent(
      at: Duration(seconds: 16),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#2A0B3A',
        'pattern': 'sweep',
        'width': 2.0,
        'brightness': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 19),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#3AFFD0',
        'steps': 4,
        'interval': 1000,
        'thump': 500,
        'brightness': 0.25,
        'shake': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#3AFFD0', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 32),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.lightning,
      parameters: {
        'color': '#FF8A2A',
        'strikes': 3,
        'target': 'random_lights',
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 34),
      duration: Duration(milliseconds: 1400),
      type: EffectEventTypes.lightning,
      parameters: {
        'color': '#FF8A2A',
        'strikes': 3,
        'target': 'random_lights',
        'count': 2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 38),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#12604F',
        'pattern': 'sweep',
        'width': 1.8,
        'brightness': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#3AFFD0',
        'pattern': 'ping_pong',
        'passes': 4,
        'brightness': 0.55,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 48),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#9FE8FF',
        'target': 'all',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B3D5F', '#9FB8D8', '#123A5A'],
        'brightnessMin': 0.12,
        'brightnessMax': 0.35,
        'speed': 0.02,
      },
    ),
  ],
);

/// Lying under the stars: meteors streak across the room, then a ship
/// jumps to light speed.
final meteorShower = LightingEffect(
  id: 'meteor_shower',
  name: 'Meteor Shower',
  kind: EffectKind.story,
  collection: 'Space Adventures',
  description: 'Make a wish on every streak, then hold on tight.',
  prefersStreaming: true,
  loopDuration: Duration(seconds: 62),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 47),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#05051A', '#0B0B2E', '#1A0B3D'],
        'brightnessMin': 0.04,
        'brightnessMax': 0.15,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 2),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#CFE0FF', 'count': 6, 'brightness': 0.4},
    ),
    // Two, then three to count.
    for (final second in [5, 7, 15, 17, 19])
      EffectEvent(
        at: Duration(seconds: second),
        duration: const Duration(milliseconds: 1100),
        type: EffectEventTypes.travel,
        parameters: {
          'color': '#E8F0FF',
          'pattern': 'sweep',
          'width': 0.8,
          'brightness': 1.0,
        },
      ),
    EffectEvent(
      at: Duration(seconds: 23),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.beat,
      parameters: {
        'bpm': 300,
        'palette': <String>['#3AE0FF', '#8A6BFF'],
        'pattern': 'chase',
        'decay': 0.9,
        'brightnessMin': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 26),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.beat,
      parameters: {
        'bpm': 600,
        'palette': <String>['#FFFFFF', '#9BE7FF'],
        'pattern': 'chase',
        'decay': 0.9,
        'brightnessMin': 0.1,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FFFFFF', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 37),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.surprise,
      parameters: {
        'color': '#FFD86B',
        'count': 10,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 47),
      duration: Duration(seconds: 15),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#0B1033', '#1A1F5C'],
        'brightnessMin': 0.06,
        'brightnessMax': 0.18,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 51),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#FFE7A3',
        'pattern': 'sweep',
        'width': 1.2,
        'brightness': 0.9,
      },
    ),
  ],
);

/// A jungle morning, until the ground starts to shake. Something huge walks
/// up to the house, roars, and wanders off.
const dinosaurValley = LightingEffect(
  id: 'dinosaur_valley',
  name: 'Dinosaur Valley',
  kind: EffectKind.story,
  collection: 'Dinosaurs',
  description: 'Birdsong, ferns, and footsteps that keep getting closer.',
  loopDuration: Duration(seconds: 64),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 56),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1F5C1A', '#3D7A1F', '#6B8F1A', '#145218'],
        'brightnessMin': 0.30,
        'brightnessMax': 0.60,
        'speed': 0.04,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 2),
      duration: Duration(seconds: 5),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#FFE24A', 'count': 4, 'brightness': 0.6},
    ),
    EffectEvent(
      at: Duration(seconds: 9),
      duration: Duration(seconds: 10),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#8A6A3A',
        'pattern': 'approach',
        'steps': 8,
        'interval': 1200,
        'thump': 350,
        'brightness': 0.5,
        'crescendo': 1.0,
        'shake': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 20),
      duration: Duration(milliseconds: 2200),
      type: EffectEventTypes.magicFlash,
      parameters: {'color': '#FF3A1A', 'target': 'all'},
    ),
    EffectEvent(
      at: Duration(seconds: 22),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.dim,
      parameters: {'level': 0.2},
    ),
    EffectEvent(
      at: Duration(seconds: 26),
      duration: Duration(seconds: 4),
      type: EffectEventTypes.footsteps,
      parameters: {
        'color': '#8A6A3A',
        'pattern': 'approach',
        'steps': 4,
        'interval': 1000,
        'thump': 350,
        'brightness': 0.7,
        'crescendo': 1.0,
        'shake': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 30),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#B7E04A',
        'pattern': 'sweep',
        'width': 2.2,
        'brightness': 0.75,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 41),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 42),
      duration: Duration(milliseconds: 700),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFFFFF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 44),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#FFE9A0',
        'target': 'position',
        'position': 0.5,
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 50),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#FF8A2A',
        'toColor': '#5A2A6B',
        'from': 0.6,
        'to': 0.2,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 56),
      duration: Duration(seconds: 8),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#1A1538', '#241A4A'],
        'brightnessMin': 0.06,
        'brightnessMax': 0.16,
        'speed': 0.02,
      },
    ),
  ],
);

/// The deep ocean at night: jellyfish pulse, an anglerfish's lure blinks,
/// and a whale glides past.
const deepSeaGlow = LightingEffect(
  id: 'deep_sea_glow',
  name: 'Deep Sea Glow',
  kind: EffectKind.story,
  collection: 'Underwater',
  description: 'Bioluminescent life in the dark, and a whale passing by.',
  loopDuration: Duration(seconds: 68),
  events: [
    EffectEvent(
      at: Duration.zero,
      duration: Duration(seconds: 59),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#020B24', '#04163A', '#061F4A'],
        'brightnessMin': 0.06,
        'brightnessMax': 0.18,
        'speed': 0.02,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 2),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.surprise,
      parameters: {'color': '#3AF0FF', 'count': 5, 'brightness': 0.55},
    ),
    EffectEvent(
      at: Duration(seconds: 23),
      duration: Duration(seconds: 3),
      type: EffectEventTypes.beat,
      parameters: {
        'bpm': 70,
        'palette': <String>['#E8FF4A'],
        'pattern': 'chase',
        'decay': 0.4,
        'brightnessMin': 0.1,
        'brightness': 0.7,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 28),
      duration: Duration(seconds: 14),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#2A7FBF',
        'pattern': 'sweep',
        'width': 2.2,
        'brightness': 0.45,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 11),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#C46BFF',
        'from': 0.06,
        'to': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 13),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#C46BFF',
        'from': 0.4,
        'to': 0.06,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 15),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#C46BFF',
        'from': 0.06,
        'to': 0.4,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 17),
      duration: Duration(seconds: 2),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#C46BFF',
        'from': 0.4,
        'to': 0.06,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 43),
      duration: Duration(milliseconds: 1500),
      type: EffectEventTypes.magicFlash,
      parameters: {
        'color': '#9FE8FF',
        'target': 'random_light',
        'brightness': 0.9,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 45),
      duration: Duration(milliseconds: 1200),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9FE8FF',
        'pattern': 'sweep',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 46200),
      duration: Duration(milliseconds: 1200),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9FE8FF',
        'pattern': 'sweep',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(milliseconds: 47400),
      duration: Duration(milliseconds: 1200),
      type: EffectEventTypes.travel,
      parameters: {
        'color': '#9FE8FF',
        'pattern': 'sweep',
        'brightness': 1.0,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 53),
      duration: Duration(seconds: 6),
      type: EffectEventTypes.ramp,
      parameters: {
        'color': '#061F4A',
        'toColor': '#BFD4FF',
        'from': 0.12,
        'to': 0.5,
      },
    ),
    EffectEvent(
      at: Duration(seconds: 59),
      duration: Duration(seconds: 9),
      type: EffectEventTypes.ambientPalette,
      parameters: {
        'palette': <String>['#8FA8D8', '#1E3A7A', '#DCE6FF'],
        'brightnessMin': 0.2,
        'brightnessMax': 0.45,
        'speed': 0.02,
      },
    ),
  ],
);

final builtinAdventures = <LightingEffect>[
  hiddenTreasure,
  krakensCove,
  meteorShower,
  dinosaurValley,
  deepSeaGlow,
];
