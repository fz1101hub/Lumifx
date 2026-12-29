import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../core/effects/effect.dart';
import '../calm/breathing.dart';
import '../common/app_text.dart';
import '../common/light_art.dart';
import '../effects/effect_palette.dart';
import '../fun/light_games.dart';
import '../home/feature_art.dart';
import '../library/effect_library.dart';
import '../listening/listening_story.dart';
import '../paths/path_story.dart';
import '../routines/kid_routine.dart';
import '../tales/tale.dart';
import '../timers/light_timer.dart';

/// The pages of the sticker album.
enum StickerPage {
  stories,
  shows,
  games,
  everyDay;

  String title(AppLocalizations l10n) => switch (this) {
        stories => l10n.stories,
        shows => l10n.lightShows,
        games => l10n.fun,
        everyDay => l10n.stickersEveryDay,
      };

  /// How its stickers are won.
  String how(AppLocalizations l10n) => switch (this) {
        stories => l10n.stickerHowStory,
        shows => l10n.stickerHowShow,
        games => l10n.stickerHowGame,
        everyDay => l10n.stickerHowEveryDay,
      };
}

/// A drawn sticker, won by finishing one story, show, game or routine.
class Sticker {
  const Sticker(this.id, this.page, this.title, this.art,
      {this.effectId, this.featureId});

  final String id;
  final StickerPage page;
  final String Function(AppLocalizations l10n) title;
  final FeatureArt art;

  /// What to play, or the feature to open, to win it.
  final String? effectId;
  final String? featureId;

  /// Won so many times, it turns golden.
  static const golden = 3;

  static String story(String effectId) => 'story:$effectId';
  static String show(String effectId) => 'show:$effectId';
  static String path(String storyId) => 'path:$storyId';
  static String ears(String storyId) => 'ears:$storyId';
  static String routine(KidRoutine routine) => 'routine:${routine.name}';
  static const ownStory = 'ownStory';
  static const teeth = 'teeth';

  /// The sticker for playing [effect] to its end; null for those that have
  /// none.
  static String? ofEffect(LightingEffect effect) {
    if (PathStory.of(effect) case (final story, final part)) {
      return part.isEnding ? path(story.id) : null;
    }
    if (ListeningStory.of(effect) case (final story, final part)) {
      return part.ask == null ? ears(story.id) : null;
    }
    if (Tale.of(effect) != null) {
      return 'storyMaker';
    }
    if (GamePlan.of(effect) case final game?) {
      return game.game.name;
    }
    if (BreathingPattern.of(effect) != null) {
      return 'breathe';
    }
    if (LightTimer.of(effect) == LightTimer.teeth) {
      return teeth;
    }
    if (effect.isGenerated) {
      return null;
    }
    return switch (effect.kind) {
      EffectKind.story =>
        effect.id.startsWith('story:') ? ownStory : story(effect.id),
      EffectKind.show => show(effect.id),
      EffectKind.scene || EffectKind.interactive => null,
    };
  }

  static const _games = [
    'gameSimon',
    'hotCold',
    'hideSeek',
    'treasureHunt',
    'familyQuiz',
    'redLightGreenLight',
    'statues',
    'colourHunt',
    'countLights',
    'colourMixing',
    'colourWords',
    'farm',
    'piano',
    'rhythm',
    'morse',
    'birthday',
    'monsterSpray',
  ];

  /// Every sticker there is, in the order of the album.
  static List<Sticker> all(EffectLibrary library) => [
        for (final (page, kind, id) in [
          (StickerPage.stories, EffectKind.story, story),
          (StickerPage.shows, EffectKind.show, show),
        ]) ...[
          for (final effect in library.ofKind(kind, builtInOnly: true))
            Sticker(
              id(effect.id),
              page,
              (l10n) => l10n.effectName(effect),
              (
                motif: LightMotif.of(effect),
                lights: lightsOf(effectPalette(effect)),
              ),
              effectId: effect.id,
            ),
          if (page == StickerPage.stories) ...[
            for (final path in pathStories)
              Sticker(
                Sticker.path(path.id),
                page,
                path.title,
                switch (path.id) {
                  'dragon_egg' => const (
                      motif: LightMotif.dragon,
                      lights: [
                        Color(0xFFFF8A4D),
                        Color(0xFF57D98A),
                        Color(0xFFFFD36B),
                      ],
                    ),
                  _ => const (
                      motif: LightMotif.space,
                      lights: [Color(0xFFFFE08A), Color(0xFF7FA8FF)],
                    ),
                },
              ),
            for (final story in listeningStories)
              Sticker(
                ears(story.id),
                page,
                story.title,
                (motif: story.cover.motif, lights: story.cover.lights),
                featureId: 'listeningStories',
              ),
            Sticker('storyMaker', page, (l10n) => l10n.storyMaker,
                featureArt['storyMaker']!,
                featureId: 'storyMaker'),
            Sticker(
              ownStory,
              page,
              (l10n) => l10n.myStories,
              const (
                motif: LightMotif.crayons,
                lights: [
                  Color(0xFFFF8FB0),
                  Color(0xFF6FD3FF),
                  Color(0xFFFFD36B),
                ],
              ),
            ),
          ],
        ],
        for (final id in _games)
          Sticker(id, StickerPage.games, _titleOf(id), featureArt[id]!,
              featureId: id),
        for (final routine in KidRoutine.values)
          Sticker(
            Sticker.routine(routine),
            StickerPage.everyDay,
            routine.title,
            switch (routine) {
              KidRoutine.morning => const (
                  motif: LightMotif.sunset,
                  lights: [Color(0xFFFFB45C), Color(0xFFFF8FA8)],
                ),
              KidRoutine.evening => const (
                  motif: LightMotif.window,
                  lights: [Color(0xFF9C8CFF), Color(0xFFFFC98A)],
                ),
            },
            featureId: 'kidRoutines',
          ),
        const Sticker(
          teeth,
          StickerPage.everyDay,
          _teethTitle,
          (
            motif: LightMotif.underwater,
            lights: [Color(0xFF6FF0FF), Color(0xFFB79CFF)],
          ),
          featureId: 'timers',
        ),
        for (final id in const [
          'ritual',
          'breathe',
          'dreamDiary',
          'toothFairy',
          'advent',
        ])
          Sticker(id, StickerPage.everyDay, _titleOf(id), featureArt[id]!,
              featureId: id),
      ];

  static String _teethTitle(AppLocalizations l10n) => l10n.timerTeeth;

  static String Function(AppLocalizations) _titleOf(String id) =>
      (l10n) => switch (id) {
            'gameSimon' => l10n.gameSimon,
            'hotCold' => l10n.hotCold,
            'hideSeek' => l10n.hideSeek,
            'treasureHunt' => l10n.treasureHunt,
            'familyQuiz' => l10n.familyQuiz,
            'redLightGreenLight' => l10n.gameRedLight,
            'statues' => l10n.gameStatues,
            'colourHunt' => l10n.gameColourHunt,
            'countLights' => l10n.countLights,
            'colourMixing' => l10n.colourMixing,
            'colourWords' => l10n.colourWords,
            'farm' => l10n.farm,
            'piano' => l10n.piano,
            'rhythm' => l10n.rhythm,
            'morse' => l10n.morse,
            'birthday' => l10n.birthday,
            'monsterSpray' => l10n.monsterSpray,
            'ritual' => l10n.ritual,
            'breathe' => l10n.breathe,
            'dreamDiary' => l10n.dreamDiary,
            'toothFairy' => l10n.toothFairy,
            'advent' => l10n.advent,
            _ => id,
          };
}

/// The cut of a sticker.
enum StickerShape { circle, square, scallop, hexagon, shield, flower }

/// What makes the sticker of one child unlike that of another: its cut, the
/// colour of its border and the way it was painted.
({StickerShape shape, Color border, int seed}) stickerLook(
    String child, String id) {
  // The same on every phone and in every version, unlike a hashCode.
  int hash(String text) {
    var h = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0xffffffff;
    }
    return h ^ (h >> 15);
  }

  const borders = [
    Color(0xFFFFFBF2),
    Color(0xFFE9F3FF),
    Color(0xFFFFEAF1),
    Color(0xFFE9FBEF),
    Color(0xFFF3ECFF),
  ];
  final own = hash('$child|$id');
  return (
    shape: StickerShape.values[own % StickerShape.values.length],
    border: borders[hash('border|$child') % borders.length],
    seed: own % 997,
  );
}

/// The outline of a sticker of [shape] in [rect].
Path stickerPath(StickerShape shape, Rect rect) {
  final centre = rect.center;
  final r = rect.shortestSide / 2;
  Offset at(double angle, double radius) =>
      centre + Offset(math.cos(angle), math.sin(angle)) * radius;
  Path wavy(int waves, double depth) {
    const steps = 144;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / steps;
      final p = at(
          angle,
          r *
              (1 -
                  depth +
                  depth * math.cos(waves * (angle + math.pi / 2)).abs()));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  switch (shape) {
    case StickerShape.circle:
      return Path()..addOval(Rect.fromCircle(center: centre, radius: r));
    case StickerShape.square:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCircle(center: centre, radius: r * 0.92),
            Radius.circular(r * 0.38)));
    case StickerShape.scallop:
      return wavy(8, 0.09);
    case StickerShape.flower:
      return wavy(3, 0.13);
    case StickerShape.hexagon:
      // Its corners rounded: each side stops short, a curve joins them.
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final corner = at(-math.pi / 2 + i * math.pi / 3, r * 1.02);
        final before = at(-math.pi / 2 + (i - 1) * math.pi / 3, r * 1.02);
        final after = at(-math.pi / 2 + (i + 1) * math.pi / 3, r * 1.02);
        final from = Offset.lerp(corner, before, 0.22)!;
        final to = Offset.lerp(corner, after, 0.22)!;
        i == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
        path.quadraticBezierTo(corner.dx, corner.dy, to.dx, to.dy);
      }
      return path..close();
    case StickerShape.shield:
      final left = centre.dx - r * 0.86;
      final right = centre.dx + r * 0.86;
      final top = centre.dy - r * 0.90;
      return Path()
        ..moveTo(left + r * 0.24, top)
        ..lineTo(right - r * 0.24, top)
        ..quadraticBezierTo(right, top, right, top + r * 0.24)
        ..lineTo(right, centre.dy + r * 0.10)
        ..cubicTo(right, centre.dy + r * 0.66, centre.dx + r * 0.42,
            centre.dy + r * 0.88, centre.dx, centre.dy + r)
        ..cubicTo(centre.dx - r * 0.42, centre.dy + r * 0.88, left,
            centre.dy + r * 0.66, left, centre.dy + r * 0.10)
        ..lineTo(left, top + r * 0.24)
        ..quadraticBezierTo(left, top, left + r * 0.24, top)
        ..close();
  }
}
