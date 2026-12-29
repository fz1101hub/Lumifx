import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../common/app_text.dart';
import 'part_events.dart';

/// A choice at the end of a part: two ways on, each to another part.
class PathChoice {
  const PathChoice(
      {required this.label, required this.next, required this.icon});

  final String Function(AppLocalizations) label;
  final String next;

  /// Shown on the choice's button.
  final IconData icon;
}

/// One part of a choose-your-path story: lights and words for [seconds],
/// then either two choices or the end.
class PathPart {
  const PathPart({
    required this.id,
    required this.seconds,
    required this.lines,
    required this.events,
    this.beats = const {},
    this.choices,
  });

  final String id;
  final int seconds;
  final List<(int, String Function(AppLocalizations))> lines;
  final List<EffectEvent> events;

  /// When the sentences after a line's first are said, by the second the
  /// line starts at (see `storyBeats`).
  final Map<int, List<int>> beats;

  /// Null for an ending.
  final (PathChoice, PathChoice)? choices;

  bool get isEnding => choices == null;
}

/// A story where the listener chooses the way at its turns.
class PathStory {
  const PathStory({
    required this.id,
    required this.title,
    required this.description,
    required this.parts,
  });

  final String id;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) description;

  /// The first part is where the story starts.
  final List<PathPart> parts;

  static const _prefix = '${LightingEffect.generatedPrefix}path:';

  /// How long a part waits for a choice before it gives up.
  static const waitForChoice = Duration(minutes: 10);

  /// How long the light lingers after an ending.
  static const endingTail = Duration(seconds: 4);

  PathPart get start => parts.first;

  PathPart part(String id) => parts.firstWhere((p) => p.id == id);

  /// The lights of [part]. A part with choices then keeps its last
  /// background while the listener decides; an ending plays once.
  LightingEffect effectOf(PathPart part, AppLocalizations l10n) =>
      LightingEffect(
        id: '$_prefix$id:${part.id}',
        name: title(l10n),
        kind: EffectKind.story,
        isLooping: false,
        loopDuration: Duration(seconds: part.seconds) +
            (part.isEnding ? endingTail : waitForChoice),
        events: part.events,
      );

  /// The story and part of a path effect, or null for any other effect.
  static (PathStory, PathPart)? of(LightingEffect effect) {
    if (!effect.id.startsWith(_prefix)) {
      return null;
    }
    final [storyId, partId, ...] = [
      ...effect.id.substring(_prefix.length).split(':'),
      '',
      '',
    ];
    for (final story in pathStories) {
      if (story.id == storyId) {
        for (final part in story.parts) {
          if (part.id == partId) {
            return (story, part);
          }
        }
      }
    }
    return null;
  }

  /// The words of [part], read along and read aloud.
  static List<(int, String)> narrationOf(
          PathPart part, AppLocalizations l10n) =>
      [for (final (at, text) in part.lines) (at, text(l10n))];
}

const _night = ['#0B1033', '#1C2A6B', '#2E3F8F'];
const _starlit = ['#0B1033', '#1C2A6B', '#FFE7A3'];
const _forest = ['#0E3B1E', '#1F6B3A', '#3A8F4F'];
const _lake = ['#0B3C5D', '#1E6F9F', '#C9E4F2'];
const _cave = ['#2A1405', '#5A2A0A', '#8A4A12'];
const _fire = ['#FF7A1A', '#FFB347', '#FFD27F'];

/// A little star fell from the sky: two turns, four endings.
final lostStar = PathStory(
  id: 'lost_star',
  title: (l) => l.pathLostStar,
  description: (l) => l.pathLostStarDescription,
  parts: [
    PathPart(
      id: 'start',
      seconds: 18,
      lines: [(0, (l) => l.pathLostStar1), (9, (l) => l.pathLostStar2)],
      events: [
        ambientPart(0, 18, _night, low: 0.12, high: 0.3),
        travelPart(1, 3, '#FFE7A3', pattern: 'sweep'),
        flashPart(4, '#FFE7A3', target: 'random_light'),
      ],
      choices: (
        PathChoice(
            label: (l) => l.pathChoiceForest,
            next: 'forest',
            icon: Icons.park_outlined),
        PathChoice(
            label: (l) => l.pathChoiceLake,
            next: 'lake',
            icon: Icons.water_outlined),
      ),
    ),
    PathPart(
      id: 'forest',
      seconds: 18,
      lines: [
        (0, (l) => l.pathLostStarForest1),
        (9, (l) => l.pathLostStarForest2)
      ],
      beats: const {
        0: [2]
      },
      events: [
        ambientPart(0, 18, _forest, low: 0.15, high: 0.35),
        surprisePart(2, 8, '#D4FF5C', count: 6),
      ],
      choices: (
        PathChoice(
            label: (l) => l.pathChoiceGlowingPath,
            next: 'glow',
            icon: Icons.auto_awesome_outlined),
        PathChoice(
            label: (l) => l.pathChoiceDarkPath,
            next: 'owl',
            icon: Icons.dark_mode_outlined),
      ),
    ),
    PathPart(
      id: 'glow',
      seconds: 16,
      lines: [(0, (l) => l.pathLostStarGlow1), (8, (l) => l.pathLostStarGlow2)],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 8, _forest, low: 0.2, high: 0.45),
        surprisePart(0, 5, '#D4FF5C', count: 6),
        flashPart(5, '#FFE7A3'),
        ambientPart(8, 8, _starlit, low: 0.15, high: 0.45),
        travelPart(9, 5, '#FFE7A3', pattern: 'sweep'),
      ],
    ),
    PathPart(
      id: 'owl',
      seconds: 16,
      lines: [(0, (l) => l.pathLostStarOwl1), (8, (l) => l.pathLostStarOwl2)],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 8, const ['#06140B', '#0E3B1E'], low: 0.06, high: 0.15),
        // Two eyes, open and blinking.
        flashPart(1, '#FFD54F', target: 'random_lights', ms: 1500),
        flashPart(3, '#FFD54F', target: 'random_lights', ms: 1500),
        flashPart(5, '#FFE7A3', ms: 2500),
        ambientPart(8, 8, _starlit, low: 0.15, high: 0.45),
        travelPart(9, 5, '#FFE7A3', pattern: 'sweep'),
      ],
    ),
    PathPart(
      id: 'lake',
      seconds: 18,
      lines: [(0, (l) => l.pathLostStarLake1), (9, (l) => l.pathLostStarLake2)],
      events: [
        ambientPart(0, 18, _lake, low: 0.2, high: 0.45, speed: 0.02),
        flashPart(9, '#FFE7A3', target: 'random_light'),
      ],
      choices: (
        PathChoice(
            label: (l) => l.pathChoiceDive,
            next: 'dive',
            icon: Icons.pool_outlined),
        PathChoice(
            label: (l) => l.pathChoiceFrog,
            next: 'frog',
            icon: Icons.emoji_nature_outlined),
      ),
    ),
    PathPart(
      id: 'dive',
      seconds: 16,
      lines: [(0, (l) => l.pathLostStarDive1), (8, (l) => l.pathLostStarDive2)],
      beats: const {
        0: [2, 4]
      },
      events: [
        ambientPart(0, 8, const ['#04223A', '#0B3C5D', '#1E6F9F'],
            low: 0.1, high: 0.3),
        flashPart(0, '#C9E4F2', ms: 900),
        surprisePart(2, 2, '#C9E4F2', count: 3),
        flashPart(4, '#FFE7A3', ms: 3000),
        ambientPart(8, 8, _starlit, low: 0.15, high: 0.45),
        surprisePart(9, 5, '#FFE7A3', count: 5),
      ],
    ),
    PathPart(
      id: 'frog',
      seconds: 16,
      lines: [(0, (l) => l.pathLostStarFrog1), (8, (l) => l.pathLostStarFrog2)],
      beats: const {
        0: [4]
      },
      events: [
        ambientPart(0, 8, _lake, low: 0.2, high: 0.45),
        travelPart(0, 4, '#7CFF6B', pattern: 'ping_pong'),
        travelPart(4, 2, '#FFE7A3', pattern: 'sweep'),
        flashPart(6, '#FFE7A3'),
        ambientPart(8, 8, _starlit, low: 0.15, high: 0.45),
        surprisePart(8, 7, '#FFE7A3', count: 6),
      ],
    ),
  ],
);

/// A dragon's egg about to hatch: one turn, two endings.
final dragonEgg = PathStory(
  id: 'dragon_egg',
  title: (l) => l.pathDragonEgg,
  description: (l) => l.pathDragonEggDescription,
  parts: [
    PathPart(
      id: 'start',
      seconds: 18,
      lines: [(0, (l) => l.pathDragonEgg1), (9, (l) => l.pathDragonEgg2)],
      events: [
        ambientPart(0, 18, _cave, low: 0.1, high: 0.3),
        flashPart(2, '#FFB347', target: 'random_light'),
        flashPart(9, '#FFB347', target: 'random_light'),
      ],
      choices: (
        PathChoice(
            label: (l) => l.pathChoiceWarm,
            next: 'warm',
            icon: Icons.local_fire_department_outlined),
        PathChoice(
            label: (l) => l.pathChoiceSing,
            next: 'sing',
            icon: Icons.music_note_outlined),
      ),
    ),
    PathPart(
      id: 'warm',
      seconds: 16,
      lines: [
        (0, (l) => l.pathDragonEggWarm1),
        (8, (l) => l.pathDragonEggWarm2)
      ],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 16, _fire, low: 0.3, high: 0.7, speed: 0.06),
        flashPart(5, '#FFFFFF', ms: 800),
        flashPart(6, '#FFFFFF'),
        surprisePart(8, 6, '#FF7A1A', count: 6),
      ],
    ),
    PathPart(
      id: 'sing',
      seconds: 16,
      lines: [
        (0, (l) => l.pathDragonEggSing1),
        (8, (l) => l.pathDragonEggSing2)
      ],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 8, _cave, low: 0.2, high: 0.45, speed: 0.08),
        flashPart(5, '#FFD27F'),
        ambientPart(8, 8, const ['#3A1D0A', '#5A2A0A'],
            low: 0.08, high: 0.15, speed: 0.01),
      ],
    ),
  ],
);

final pathStories = [lostStar, dragonEgg];
