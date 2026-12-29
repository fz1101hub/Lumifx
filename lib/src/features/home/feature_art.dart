import 'package:flutter/material.dart';

import '../common/cover.dart';
import '../common/light_art.dart';

/// The picture of a feature: what it shows, and with which lights.
typedef FeatureArt = ({LightMotif motif, List<Color> lights});

/// The picture of a feature at the top of its page.
class FeatureBanner extends StatelessWidget {
  const FeatureBanner(this.id, {this.tall = false, super.key});

  final String id;

  /// See [PageBanner.tall].
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final (:motif, :lights) = featureArt[id]!;
    return PageBanner(motif, lights, tall: tall);
  }
}

/// A small picture beside the name of what it stands for.
class PictureThumb extends StatelessWidget {
  const PictureThumb(this.art, {this.size = 56, super.key});

  final FeatureArt art;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              size: Size.square(size),
              painter: LightArtPainter(
                  motif: art.motif, lights: art.lights, seed: 3),
            ),
          ),
        ),
      );
}

/// The pictures of the parties and games, by the id of their feature.
const Map<String, FeatureArt> featureArt = {
  'birthday': (
    motif: LightMotif.cake,
    lights: [Color(0xFFFF9A5C), Color(0xFFFF6FA8), Color(0xFF8F7BFF)],
  ),
  'goal': (
    motif: LightMotif.stadium,
    lights: [Color(0xFF3D7BFF), Color(0xFFF4F7FF), Color(0xFF3D7BFF)],
  ),
  'boardGame': (
    motif: LightMotif.tokens,
    lights: [
      Color(0xFFFFC26B),
      Color(0xFFFF5A5A),
      Color(0xFF4DA3FF),
      Color(0xFF5BD98A),
    ],
  ),
  'hideSeek': (
    motif: LightMotif.eyes,
    lights: [Color(0xFFFFE08A), Color(0xFF6A5CFF)],
  ),
  'familyQuiz': (
    motif: LightMotif.questions,
    lights: [
      Color(0xFFFF7A8A),
      Color(0xFF6FB6FF),
      Color(0xFFFFD166),
      Color(0xFF7FE0A0),
    ],
  ),
  'treasureHunt': (
    motif: LightMotif.island,
    lights: [Color(0xFFFFB14D), Color(0xFF3FC7C0)],
  ),
  'countdowns': (
    motif: LightMotif.fireworks,
    lights: [Color(0xFFFF6FA8), Color(0xFFFFD36B), Color(0xFF6FA8FF)],
  ),
  'advent': (
    motif: LightMotif.calendar,
    lights: [Color(0xFFFFC66B), Color(0xFFFF8A6B), Color(0xFF8FB4FF)],
  ),
  'haunted': (
    motif: LightMotif.manor,
    lights: [Color(0xFF9B5CFF), Color(0xFF57D98A), Color(0xFFFF9A3D)],
  ),
  'christmasShow': (
    motif: LightMotif.tree,
    lights: [Color(0xFFFF6B5C), Color(0xFF57D98A), Color(0xFFFFD36B)],
  ),
  'redLightGreenLight': (
    motif: LightMotif.trafficLight,
    lights: [Color(0xFFFF4B4B), Color(0xFFFFC53D), Color(0xFF3FE07C)],
  ),
  'statues': (
    motif: LightMotif.dancers,
    lights: [Color(0xFF7FD8FF), Color(0xFFFF6FC3), Color(0xFFB07BFF)],
  ),
  'colourHunt': (
    motif: LightMotif.lens,
    lights: [
      Color(0xFFFFC53D),
      Color(0xFFFF5A7A),
      Color(0xFF4DB4FF),
      Color(0xFF5BD98A),
    ],
  ),
  'rhythm': (
    motif: LightMotif.road,
    lights: [
      Color(0xFFFFC26B),
      Color(0xFFFF6FC3),
      Color(0xFF5BC8FF),
    ],
  ),
  'piano': (
    motif: LightMotif.keys,
    lights: [
      Color(0xFFFF6B6B),
      Color(0xFFFFC53D),
      Color(0xFF5BD98A),
      Color(0xFF4DB4FF),
      Color(0xFFB07BFF),
    ],
  ),
  'hotCold': (
    motif: LightMotif.fireAndIce,
    lights: [Color(0xFF4DB4FF), Color(0xFFFF6A2B)],
  ),
  'sing': (
    motif: LightMotif.bars,
    lights: [Color(0xFFFF6B8A), Color(0xFFFFD166), Color(0xFF6FD3FF)],
  ),
  'noiseLight': (
    motif: LightMotif.gauge,
    lights: [Color(0xFF4FDB86), Color(0xFFFFC53D), Color(0xFFFF5548)],
  ),
  'gameSimon': (
    motif: LightMotif.pads,
    lights: [
      Color(0xFFFF4F5E),
      Color(0xFF4FDB86),
      Color(0xFFFFC53D),
      Color(0xFF4D8DFF),
    ],
  ),
  'countLights': (
    motif: LightMotif.bulbs,
    lights: [
      Color(0xFFFFC26B),
      Color(0xFF6FD3FF),
      Color(0xFFFF7A9A),
      Color(0xFF8FE08A),
    ],
  ),
  'colourWords': (
    motif: LightMotif.crayons,
    lights: [
      Color(0xFFFF5A5A),
      Color(0xFFFFB02E),
      Color(0xFFFFE14D),
      Color(0xFF4FC97A),
      Color(0xFF4D9BFF),
      Color(0xFFB07BFF),
    ],
  ),
  'farm': (
    motif: LightMotif.farm,
    lights: [Color(0xFFFFB06B), Color(0xFFFF8A9A), Color(0xFFFFE08A)],
  ),
  'colourMixing': (
    motif: LightMotif.mixing,
    lights: [Color(0xFFFF3B3B), Color(0xFF2FE05A), Color(0xFF3B6BFF)],
  ),
  'monsterSpray': (
    motif: LightMotif.monsters,
    lights: [Color(0xFF7FE0A0), Color(0xFFFF9AC0), Color(0xFF9B8CFF)],
  ),
  'toothFairy': (
    motif: LightMotif.pillow,
    lights: [Color(0xFFB98CFF), Color(0xFFFF9AD5), Color(0xFFFFE08A)],
  ),
  'whatNow': (
    motif: LightMotif.lanterns,
    lights: [Color(0xFFFFC26B), Color(0xFFFF7A9A), Color(0xFF6FD3FF)],
  ),
  'breathe': (
    motif: LightMotif.sea,
    lights: [Color(0xFF5FD4E8), Color(0xFF3C7BFF)],
  ),
  'moon': (
    motif: LightMotif.window,
    lights: [Color(0xFFCFDCFF), Color(0xFF3D55B8)],
  ),
  'feelings': (
    motif: LightMotif.hearts,
    lights: [Color(0xFFFF8FB0), Color(0xFFFFD36B)],
  ),
  'lullabies': (
    motif: LightMotif.sheep,
    lights: [Color(0xFFB9C8FF), Color(0xFFFFD98A)],
  ),
  'listeningStories': (
    motif: LightMotif.dragon,
    lights: [Color(0xFFFFB347), Color(0xFF7FE0A8), Color(0xFFFF7A5C)],
  ),
  'storyTv': (
    motif: LightMotif.screen,
    lights: [Color(0xFFFFB45C), Color(0xFF7F8BFF), Color(0xFFFF7FA8)],
  ),
  'twoLanguages': (
    motif: LightMotif.lanterns,
    lights: [Color(0xFF7FB8FF), Color(0xFFFFC26B), Color(0xFFFF7FA8)],
  ),
  'storyMaker': (
    motif: LightMotif.castle,
    lights: [Color(0xFFFF9A5C), Color(0xFFB36BFF), Color(0xFFFFD27A)],
  ),
  'dreamDiary': (
    motif: LightMotif.space,
    lights: [Color(0xFFB98CFF), Color(0xFF6FD3FF)],
  ),
  'stickers': (
    motif: LightMotif.confetti,
    lights: [
      Color(0xFFFFC26B),
      Color(0xFFFF7FB0),
      Color(0xFF7FC4FF),
      Color(0xFF9BE08A),
    ],
  ),
  'ritual': (
    motif: LightMotif.village,
    lights: [Color(0xFFFFC26B), Color(0xFF6A7BFF)],
  ),
  'napLight': (
    motif: LightMotif.hills,
    lights: [Color(0xFFFFB45C), Color(0xFF7FE0A0)],
  ),
  'otherLamps': (
    motif: LightMotif.lanterns,
    lights: [Color(0xFF6FE0C8), Color(0xFFFFC26B), Color(0xFFB98CFF)],
  ),
  'lightBoard': (
    motif: LightMotif.crayons,
    lights: [Color(0xFFFF6FA8), Color(0xFFFFC53D), Color(0xFF4DB4FF)],
  ),
  'cinema': (
    motif: LightMotif.screen,
    lights: [Color(0xFF6FA8FF), Color(0xFFFF7A6B)],
  ),
  'morse': (
    motif: LightMotif.lighthouse,
    lights: [Color(0xFFFFD98A), Color(0xFF5C8DFF)],
  ),
};
