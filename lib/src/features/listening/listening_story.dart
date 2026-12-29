import 'package:flutter/painting.dart';

import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../common/app_text.dart';
import '../common/light_art.dart';
import '../paths/part_events.dart';
import 'room_ears.dart';

/// One part of a story that listens: its lights and words for [seconds],
/// then what the child is asked to do for the story to go on.
class ListeningPart {
  const ListeningPart({
    required this.id,
    required this.seconds,
    required this.lines,
    required this.events,
    required this.motif,
    required this.lights,
    this.beats = const {},
    this.ask,
    this.answer = '#FFE3A0',
    this.gloom = 0,
  });

  final String id;

  /// When the asking ends and the listening starts.
  final int seconds;
  final List<(int, String Function(AppLocalizations))> lines;
  final List<EffectEvent> events;

  /// See `storyBeats`.
  final Map<int, List<int>> beats;

  /// The picture of the part, and its lights.
  final LightMotif motif;
  final List<Color> lights;

  /// Null for the ending.
  final Ask? ask;

  /// The colour the lamps answer with.
  final String answer;

  /// How dark its picture is until what is asked is done, 0 to 1.
  final double gloom;
}

/// A story that stops and listens: the child blows, claps, keeps quiet,
/// roars, sings or whispers, and the story and the lights answer.
class ListeningStory {
  const ListeningStory({
    required this.id,
    required this.title,
    required this.description,
    required this.parts,
    required int cover,
  }) : _cover = cover;

  final int _cover;
  final String id;
  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations) description;

  /// One after the other; only the last asks for nothing.
  final List<ListeningPart> parts;

  /// The picture that stands for it.
  ListeningPart get cover => parts[_cover];

  static const _prefix = '${LightingEffect.generatedPrefix}ears:';

  /// How long a part may wait at most; the story goes on by itself long
  /// before (see `ListeningStoryScreen`).
  static const _wait = Duration(minutes: 5);
  static const _tail = Duration(seconds: 5);

  LightingEffect effectOf(ListeningPart part, AppLocalizations l10n) =>
      LightingEffect(
        id: '$_prefix$id:${part.id}',
        name: title(l10n),
        kind: EffectKind.story,
        isLooping: false,
        loopDuration: Duration(seconds: part.seconds) +
            (part.ask == null ? _tail : _wait),
        events: part.events,
      );

  /// The part after [part]; null after the ending.
  ListeningPart? after(ListeningPart part) =>
      parts.elementAtOrNull(parts.indexOf(part) + 1);

  static (ListeningStory, ListeningPart)? of(LightingEffect effect) {
    if (!effect.id.startsWith(_prefix)) {
      return null;
    }
    final words = effect.id.substring(_prefix.length).split(':');
    for (final story in listeningStories) {
      if (story.id == words.first) {
        for (final part in story.parts) {
          if (part.id == words.elementAtOrNull(1)) {
            return (story, part);
          }
        }
      }
    }
    return null;
  }

  /// The words of [part]; an empty line when they are over, which waits for
  /// the voice to finish them.
  static List<(int, String)> narrationOf(
          ListeningPart part, AppLocalizations l10n) =>
      [
        for (final (at, text) in part.lines) (at, text(l10n)),
        if (part.ask != null) (part.seconds, ''),
      ];
}

/// The little dragon who sneezed his fire out.
final sneezyDragon = ListeningStory(
  id: 'dragon',
  title: (l) => l.earsDragon,
  description: (l) => l.earsDragonDescription,
  cover: 3,
  parts: [
    ListeningPart(
      id: '1',
      seconds: 16,
      lines: [(0, (l) => l.earsDragon1), (11, (l) => l.earsDragon1Ask)],
      motif: LightMotif.cave,
      lights: const [Color(0xFFFF5A3C), Color(0xFF6B7BD6)],
      beats: const {
        0: [6]
      },
      events: [
        ambientPart(0, 6, const ['#1C2748', '#2A2F55', '#5A2A14'],
            low: 0.12, high: 0.26),
        ambientPart(6, 10, const ['#10162C', '#1A1E3A', '#1A0E0E'],
            low: 0.04, high: 0.1),
        flashPart(6, '#FF4A1F', target: 'random_light', ms: 2600),
      ],
      ask: Ask.blow,
      answer: '#FF7A24',
      gloom: 0.62,
    ),
    ListeningPart(
      id: '2',
      seconds: 14,
      lines: [(0, (l) => l.earsDragon2), (9, (l) => l.earsDragon2Ask)],
      motif: LightMotif.hearth,
      lights: const [Color(0xFFFF8A2E), Color(0xFFFFC24A)],
      beats: const {
        0: [5]
      },
      events: [
        flashPart(0, '#FF7A1A', ms: 2200),
        ambientPart(0, 5, const ['#FF6A14', '#FF8A2E', '#FFB04A'],
            low: 0.3, high: 0.6, speed: 0.15),
        ambientPart(5, 9, const ['#C23A08', '#7A2A10', '#3A1A1A'],
            low: 0.12, high: 0.28, speed: 0.1),
      ],
      ask: Ask.clap,
      answer: '#FFC861',
    ),
    ListeningPart(
      id: '3',
      seconds: 14,
      lines: [(0, (l) => l.earsDragon3), (9, (l) => l.earsDragon3Ask)],
      motif: LightMotif.cave,
      lights: const [Color(0xFFFFB347), Color(0xFFB48CFF), Color(0xFFFF7A3D)],
      beats: const {
        0: [3, 5]
      },
      events: [
        ambientPart(0, 3, const ['#FFA03C', '#FFC46B', '#FF8A2E'],
            low: 0.35, high: 0.6, speed: 0.08),
        ambientPart(3, 2, const ['#FFC46B', '#FFE0A0', '#FFA03C'],
            low: 0.6, high: 0.85, speed: 0.08),
        ambientPart(5, 9, const ['#6B3FA8', '#8A4A1A', '#4A2A7A'],
            low: 0.2, high: 0.4),
      ],
      ask: Ask.hush,
      answer: '#8C5BD6',
    ),
    ListeningPart(
      id: '4',
      seconds: 15,
      lines: [(0, (l) => l.earsDragon4), (10, (l) => l.earsDragon4Ask)],
      motif: LightMotif.dragon,
      lights: const [Color(0xFF6FD68A), Color(0xFFFF8A3D), Color(0xFFFFD36B)],
      beats: const {
        0: [3]
      },
      events: [
        ambientPart(0, 3, const ['#2A1A4D', '#3A1F6B', '#241A3A'],
            low: 0.08, high: 0.16),
        ambientPart(3, 12, const ['#2F7A4A', '#8A5A1A', '#5AA86B'],
            low: 0.18, high: 0.4),
      ],
      ask: Ask.roar,
      answer: '#FF6A14',
      gloom: 0.25,
    ),
    ListeningPart(
      id: '5',
      seconds: 18,
      lines: [(0, (l) => l.earsDragon5), (8, (l) => l.earsDragon5End)],
      motif: LightMotif.dragon,
      lights: const [Color(0xFFFFC24A), Color(0xFFFF7A3D), Color(0xFF6FD68A)],
      beats: const {
        0: [2],
        8: [14]
      },
      events: [
        flashPart(0, '#FFC23C', ms: 2000),
        ambientPart(0, 2, const ['#FF7A1A', '#FFB02E'],
            low: 0.5, high: 0.8, speed: 0.15),
        ambientPart(2, 6, const ['#FFB02E', '#FFCF6B', '#FFD98A'],
            low: 0.7, high: 1, speed: 0.12),
        ambientPart(8, 6, const ['#B4541A', '#7A2E10', '#C9743A'],
            low: 0.16, high: 0.32),
        ambientPart(14, 9, const ['#7A2E10', '#4A1F1A', '#3A1F3A'],
            low: 0.05, high: 0.12, speed: 0.02),
      ],
    ),
  ],
);

/// The paper boat that dreamt of the open sea.
final paperBoat = ListeningStory(
  id: 'boat',
  title: (l) => l.earsBoat,
  description: (l) => l.earsBoatDescription,
  cover: 1,
  parts: [
    ListeningPart(
      id: '1',
      seconds: 14,
      lines: [(0, (l) => l.earsBoat1), (10, (l) => l.earsBoat1Ask)],
      motif: LightMotif.sea,
      lights: const [Color(0xFFFFC98A), Color(0xFF7FB8FF)],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 5, const ['#2E6FA8', '#3F8FC0', '#C98A4A'],
            low: 0.24, high: 0.42, speed: 0.06),
        ambientPart(5, 9, const ['#1B3C6B', '#22497A', '#4A3A3A'],
            low: 0.1, high: 0.18, speed: 0.01),
      ],
      ask: Ask.blow,
      answer: '#BFE8FF',
    ),
    ListeningPart(
      id: '2',
      seconds: 14,
      lines: [(0, (l) => l.earsBoat2), (9, (l) => l.earsBoat2Ask)],
      motif: LightMotif.ship,
      lights: const [Color(0xFF7FD0FF), Color(0xFFE8F6FF)],
      beats: const {
        0: [5]
      },
      events: [
        travelPart(0, 5, '#D8F2FF', pattern: 'sweep'),
        ambientPart(0, 5, const ['#1E6F9F', '#2E8FBF', '#14507A'],
            low: 0.25, high: 0.5, speed: 0.12),
        ambientPart(5, 9, const ['#0B2A4D', '#0E1F3F', '#12406B'],
            low: 0.07, high: 0.18, speed: 0.05),
      ],
      ask: Ask.clap,
      answer: '#FFE9B0',
      gloom: 0.25,
    ),
    ListeningPart(
      id: '3',
      seconds: 15,
      lines: [(0, (l) => l.earsBoat3), (11, (l) => l.earsBoat3Ask)],
      motif: LightMotif.lighthouse,
      lights: const [Color(0xFFFFE9B0), Color(0xFF7FA8FF)],
      beats: const {
        0: [6]
      },
      events: [
        travelPart(0, 6, '#FFE9B0', pattern: 'sweep'),
        ambientPart(0, 6, const ['#12406B', '#2A4A6B', '#1E5A7A'],
            low: 0.12, high: 0.28, speed: 0.05),
        ambientPart(6, 9, const ['#0E5A6B', '#12406B', '#2A7A8A'],
            low: 0.16, high: 0.34, speed: 0.03),
      ],
      ask: Ask.hush,
      answer: '#2E6FA8',
    ),
    ListeningPart(
      id: '4',
      seconds: 15,
      lines: [(0, (l) => l.earsBoat4), (11, (l) => l.earsBoat4Ask)],
      motif: LightMotif.underwater,
      lights: const [Color(0xFF6FC3FF), Color(0xFF8C9CFF)],
      beats: const {
        0: [4]
      },
      events: [
        ambientPart(0, 4, const ['#12406B', '#1E5A7A'],
            low: 0.14, high: 0.26, speed: 0.03),
        ambientPart(4, 11, const ['#0A1430', '#10183A', '#1A1F33'],
            low: 0.04, high: 0.1, speed: 0.02),
      ],
      ask: Ask.sing,
      answer: '#FFF1C4',
      gloom: 0.5,
    ),
    ListeningPart(
      id: '5',
      seconds: 18,
      lines: [(0, (l) => l.earsBoat5), (8, (l) => l.earsBoat5End)],
      motif: LightMotif.space,
      lights: const [Color(0xFFFFF1C4), Color(0xFF9CC4FF)],
      beats: const {
        8: [13]
      },
      events: [
        surprisePart(0, 6, '#FFF1C4', count: 7),
        ambientPart(0, 8, const ['#14306B', '#2E4F9F', '#FFE7A3'],
            low: 0.25, high: 0.5),
        ambientPart(8, 5, const ['#2E4F9F', '#C98A4A', '#14306B'],
            low: 0.2, high: 0.36),
        ambientPart(13, 10, const ['#14264D', '#0B1A3A', '#3A2E2A'],
            low: 0.05, high: 0.13, speed: 0.02),
      ],
    ),
  ],
);

/// A night in the wood, from the first firefly to the last.
final nightWood = ListeningStory(
  id: 'wood',
  title: (l) => l.earsWood,
  description: (l) => l.earsWoodDescription,
  cover: 1,
  parts: [
    ListeningPart(
      id: '1',
      seconds: 13,
      lines: [(0, (l) => l.earsWood1), (9, (l) => l.earsWood1Ask)],
      motif: LightMotif.forest,
      lights: const [Color(0xFF5F9C7A), Color(0xFF5A78B8)],
      beats: const {
        0: [5]
      },
      events: [
        ambientPart(0, 13, const ['#0A2416', '#0E1F33', '#123A24'],
            low: 0.05, high: 0.12),
        surprisePart(5, 3, '#6B8A3A', count: 2),
      ],
      ask: Ask.clap,
      answer: '#D8FF7A',
      gloom: 0.45,
    ),
    ListeningPart(
      id: '2',
      seconds: 14,
      lines: [(0, (l) => l.earsWood2), (9, (l) => l.earsWood2Ask)],
      motif: LightMotif.forest,
      lights: const [Color(0xFFD8FF7A), Color(0xFFFFE28A)],
      beats: const {
        0: [2, 7]
      },
      events: [
        flashPart(0, '#D8FF7A', ms: 1500),
        ambientPart(0, 7, const ['#1F5A2E', '#8FA83A', '#C9A83A'],
            low: 0.2, high: 0.45, speed: 0.12),
        surprisePart(2, 5, '#E8FF9A', count: 7),
        ambientPart(7, 7, const ['#14401F', '#101F33', '#1F3A2E'],
            low: 0.1, high: 0.2),
      ],
      ask: Ask.sing,
      answer: '#DCE6FF',
      gloom: 0.2,
    ),
    ListeningPart(
      id: '3',
      seconds: 14,
      lines: [(0, (l) => l.earsWood3), (10, (l) => l.earsWood3Ask)],
      motif: LightMotif.blossom,
      lights: const [Color(0xFFE6EDFF), Color(0xFFFFB86B)],
      beats: const {
        0: [4]
      },
      events: [
        flashPart(0, '#DCE6FF', ms: 3000),
        ambientPart(0, 4, const ['#8FA0C8', '#B9C8E8'], low: 0.35, high: 0.55),
        ambientPart(4, 10, const ['#5A6FA0', '#8A5A2E', '#8FA0C8'],
            low: 0.2, high: 0.4),
      ],
      ask: Ask.blow,
      answer: '#FFA94D',
    ),
    ListeningPart(
      id: '4',
      seconds: 16,
      lines: [(0, (l) => l.earsWood4), (12, (l) => l.earsWood4Ask)],
      motif: LightMotif.hills,
      lights: const [Color(0xFFFFB86B), Color(0xFFB9C8FF)],
      beats: const {
        0: [6]
      },
      events: [
        travelPart(0, 5, '#FFA94D'),
        ambientPart(0, 6, const ['#8A5A2E', '#6B4A2E', '#C98A4A'],
            low: 0.18, high: 0.38, speed: 0.08),
        ambientPart(6, 10, const ['#4A3A6B', '#3A2E5A', '#2E4A3A'],
            low: 0.1, high: 0.22, speed: 0.02),
      ],
      ask: Ask.whisper,
      answer: '#C9A8FF',
    ),
    ListeningPart(
      id: '5',
      seconds: 18,
      lines: [(0, (l) => l.earsWood5), (9, (l) => l.earsWood5End)],
      motif: LightMotif.window,
      lights: const [Color(0xFFB9A8FF), Color(0xFFFFD9A0)],
      beats: const {
        0: [4],
        9: [13]
      },
      events: [
        ambientPart(0, 4, const ['#4A3A7A', '#3A2E6B'],
            low: 0.12, high: 0.24, speed: 0.03),
        surprisePart(4, 5, '#A8BF5A', count: 5),
        ambientPart(4, 5, const ['#2E3A6B', '#2A2E4A', '#3A3A1F'],
            low: 0.07, high: 0.15, speed: 0.02),
        ambientPart(9, 4, const ['#1F1A3F', '#1A2038'],
            low: 0.05, high: 0.1, speed: 0.02),
        ambientPart(13, 10, const ['#1A1638', '#141A30', '#2A1F18'],
            low: 0.02, high: 0.06, speed: 0.01),
      ],
    ),
  ],
);

final listeningStories = [sneezyDragon, paperBoat, nightWood];
