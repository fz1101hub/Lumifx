import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/sound/soundscape.dart';
import '../../core/speech/speaker.dart';
import '../common/app_text.dart';
import '../calm/breathing.dart';
import '../fun/advent.dart';
import '../fun/birthday.dart';
import '../fun/countdown.dart';
import '../fun/light_games.dart';
import '../paths/path_story.dart';
import '../tales/tale.dart';
import '../timers/pomodoro.dart';
import '../library/effect_library.dart';

/// One line of a story, shown from [at] (seconds into the story's cycle)
/// until the next one.
typedef NarrationLine = (int at, String Function(AppLocalizations) text);

/// The words of every built-in story, timed to its events: the spark, the
/// footsteps, the lightning arrive on screen with the line about them.
final Map<String, List<NarrationLine>> storyNarration = {
  'world_aurora': [
    (0, (l) => l.narrationWorldAurora1),
    (6, (l) => l.narrationWorldAurora2),
    (12, (l) => l.narrationWorldAurora3),
    (20, (l) => l.narrationWorldAurora4),
    (30, (l) => l.narrationWorldAurora5),
    (44, (l) => l.narrationWorldAurora6),
  ],
  'world_cherry': [
    (0, (l) => l.narrationWorldCherry1),
    (8, (l) => l.narrationWorldCherry2),
    (16, (l) => l.narrationWorldCherry3),
    (22, (l) => l.narrationWorldCherry4),
    (32, (l) => l.narrationWorldCherry5),
    (43, (l) => l.narrationWorldCherry6),
  ],
  'world_sahara': [
    (0, (l) => l.narrationWorldSahara1),
    (10, (l) => l.narrationWorldSahara2),
    (20, (l) => l.narrationWorldSahara3),
    (30, (l) => l.narrationWorldSahara4),
    (40, (l) => l.narrationWorldSahara5),
    (51, (l) => l.narrationWorldSahara6),
  ],
  'world_amazon': [
    (0, (l) => l.narrationWorldAmazon1),
    (8, (l) => l.narrationWorldAmazon2),
    (16, (l) => l.narrationWorldAmazon3),
    (25, (l) => l.narrationWorldAmazon4),
    (37, (l) => l.narrationWorldAmazon5),
    (48, (l) => l.narrationWorldAmazon6),
  ],
  'emerald_trickster': [
    (0, (l) => l.narrationEmeraldTrickster1),
    (8, (l) => l.narrationEmeraldTrickster2),
    (20, (l) => l.narrationEmeraldTrickster3),
    (23, (l) => l.narrationEmeraldTrickster4),
    (30, (l) => l.narrationEmeraldTrickster5),
    (37, (l) => l.narrationEmeraldTrickster6),
  ],
  'enchanted_fairy': [
    (0, (l) => l.narrationEnchantedFairy1),
    (3, (l) => l.narrationEnchantedFairy2),
    (12, (l) => l.narrationEnchantedFairy3),
    (23, (l) => l.narrationEnchantedFairy4),
    (30, (l) => l.narrationEnchantedFairy5),
    (39, (l) => l.narrationEnchantedFairy6),
  ],
  'goblin_mine': [
    (0, (l) => l.narrationGoblinMine1),
    (3, (l) => l.narrationGoblinMine2),
    (12, (l) => l.narrationGoblinMine3),
    (19, (l) => l.narrationGoblinMine4),
    (24, (l) => l.narrationGoblinMine5),
    (32, (l) => l.narrationGoblinMine6),
    (43, (l) => l.narrationGoblinMine7),
  ],
  'sleeping_dragon': [
    (0, (l) => l.narrationSleepingDragon1),
    (7, (l) => l.narrationSleepingDragon2),
    (20, (l) => l.narrationSleepingDragon3),
    (24, (l) => l.narrationSleepingDragon4),
    (31, (l) => l.narrationSleepingDragon5),
    (36, (l) => l.narrationSleepingDragon6),
    (46, (l) => l.narrationSleepingDragon7),
  ],
  'mischievous_ghost': [
    (0, (l) => l.narrationMischievousGhost1),
    (6, (l) => l.narrationMischievousGhost2),
    (17, (l) => l.narrationMischievousGhost3),
    (20, (l) => l.narrationMischievousGhost4),
    (24, (l) => l.narrationMischievousGhost5),
    (33, (l) => l.narrationMischievousGhost6),
    (40, (l) => l.narrationMischievousGhost7),
  ],
  'haunted_manor': [
    (0, (l) => l.narrationHauntedManor1),
    (5, (l) => l.narrationHauntedManor2),
    (10, (l) => l.narrationHauntedManor3),
    (24, (l) => l.narrationHauntedManor4),
    (32, (l) => l.narrationHauntedManor5),
    (44, (l) => l.narrationHauntedManor6),
    (51, (l) => l.narrationHauntedManor7),
  ],
  'christmas_elves': [
    (0, (l) => l.narrationChristmasElves1),
    (4, (l) => l.narrationChristmasElves2),
    (13, (l) => l.narrationChristmasElves3),
    (18, (l) => l.narrationChristmasElves4),
    (28, (l) => l.narrationChristmasElves5),
    (34, (l) => l.narrationChristmasElves6),
    (47, (l) => l.narrationChristmasElves7),
  ],
  'hidden_treasure': [
    (0, (l) => l.narrationHiddenTreasure1),
    (4, (l) => l.narrationHiddenTreasure2),
    (13, (l) => l.narrationHiddenTreasure3),
    (19, (l) => l.narrationHiddenTreasure4),
    (28, (l) => l.narrationHiddenTreasure5),
    (36, (l) => l.narrationHiddenTreasure6),
    (46, (l) => l.narrationHiddenTreasure7),
  ],
  'krakens_cove': [
    (0, (l) => l.narrationKrakensCove1),
    (6, (l) => l.narrationKrakensCove2),
    (16, (l) => l.narrationKrakensCove3),
    (30, (l) => l.narrationKrakensCove4),
    (38, (l) => l.narrationKrakensCove5),
    (48, (l) => l.narrationKrakensCove6),
  ],
  'meteor_shower': [
    (0, (l) => l.narrationMeteorShower1),
    (5, (l) => l.narrationMeteorShower2),
    (13, (l) => l.narrationMeteorShower3),
    (23, (l) => l.narrationMeteorShower4),
    (30, (l) => l.narrationMeteorShower5),
    (37, (l) => l.narrationMeteorShower6),
    (47, (l) => l.narrationMeteorShower7),
  ],
  'dinosaur_valley': [
    (0, (l) => l.narrationDinosaurValley1),
    (9, (l) => l.narrationDinosaurValley2),
    (20, (l) => l.narrationDinosaurValley3),
    (26, (l) => l.narrationDinosaurValley4),
    (41, (l) => l.narrationDinosaurValley5),
    (50, (l) => l.narrationDinosaurValley6),
  ],
  'deep_sea_glow': [
    (0, (l) => l.narrationDeepSeaGlow1),
    (2, (l) => l.narrationDeepSeaGlow2),
    (11, (l) => l.narrationDeepSeaGlow3),
    (21, (l) => l.narrationDeepSeaGlow4),
    (28, (l) => l.narrationDeepSeaGlow5),
    (43, (l) => l.narrationDeepSeaGlow6),
    (53, (l) => l.narrationDeepSeaGlow7),
  ],
  'pumpkin_patch': [
    (0, (l) => l.narrationPumpkinPatch1),
    (6, (l) => l.narrationPumpkinPatch2),
    (17, (l) => l.narrationPumpkinPatch3),
    (25, (l) => l.narrationPumpkinPatch4),
    (33, (l) => l.narrationPumpkinPatch5),
    (43, (l) => l.narrationPumpkinPatch6),
  ],
  'witches_cauldron': [
    (0, (l) => l.narrationWitchesCauldron1),
    (12, (l) => l.narrationWitchesCauldron2),
    (21, (l) => l.narrationWitchesCauldron3),
    (27, (l) => l.narrationWitchesCauldron4),
    (34, (l) => l.narrationWitchesCauldron5),
    (44, (l) => l.narrationWitchesCauldron6),
  ],
  'vampires_castle': [
    (0, (l) => l.narrationVampiresCastle1),
    (5, (l) => l.narrationVampiresCastle2),
    (16, (l) => l.narrationVampiresCastle3),
    (24, (l) => l.narrationVampiresCastle4),
    (30, (l) => l.narrationVampiresCastle5),
    (38, (l) => l.narrationVampiresCastle6),
    (48, (l) => l.narrationVampiresCastle7),
  ],
  'trick_or_treat': [
    (0, (l) => l.narrationTrickOrTreat1),
    (4, (l) => l.narrationTrickOrTreat2),
    (8, (l) => l.narrationTrickOrTreat3),
    (12, (l) => l.narrationTrickOrTreat4),
    (18, (l) => l.narrationTrickOrTreat5),
    (27, (l) => l.narrationTrickOrTreat6),
    (34, (l) => l.narrationTrickOrTreat7),
    (39, (l) => l.narrationTrickOrTreat8),
    (47, (l) => l.narrationTrickOrTreat9),
  ],
  'santas_workshop': [
    (0, (l) => l.narrationSantasWorkshop1),
    (3, (l) => l.narrationSantasWorkshop2),
    (12, (l) => l.narrationSantasWorkshop3),
    (20, (l) => l.narrationSantasWorkshop4),
    (31, (l) => l.narrationSantasWorkshop5),
    (38, (l) => l.narrationSantasWorkshop6),
    (50, (l) => l.narrationSantasWorkshop7),
  ],
  'silent_snowfall': [
    (0, (l) => l.narrationSilentSnowfall1),
    (2, (l) => l.narrationSilentSnowfall2),
    (12, (l) => l.narrationSilentSnowfall3),
    (26, (l) => l.narrationSilentSnowfall4),
    (33, (l) => l.narrationSilentSnowfall5),
    (43, (l) => l.narrationSilentSnowfall6),
  ],
  'new_year_countdown': [
    (0, (l) => l.narrationNewYearCountdown1),
    (9, (l) => l.narrationNewYearCountdown2),
    (20, (l) => l.narrationNewYearCountdown3),
    (22, (l) => l.narrationNewYearCountdown4),
    (38, (l) => l.narrationNewYearCountdown5),
    (47, (l) => l.narrationNewYearCountdown6),
  ],
  'valentines_glow': [
    (0, (l) => l.narrationValentinesGlow1),
    (6, (l) => l.narrationValentinesGlow2),
    (15, (l) => l.narrationValentinesGlow3),
    (24, (l) => l.narrationValentinesGlow4),
    (31, (l) => l.narrationValentinesGlow5),
    (41, (l) => l.narrationValentinesGlow6),
  ],
  'carnival_parade': [
    (0, (l) => l.narrationCarnivalParade1),
    (4, (l) => l.narrationCarnivalParade2),
    (12, (l) => l.narrationCarnivalParade3),
    (18, (l) => l.narrationCarnivalParade4),
    (28, (l) => l.narrationCarnivalParade5),
    (37, (l) => l.narrationCarnivalParade6),
  ],
  'easter_egg_hunt': [
    (0, (l) => l.narrationEasterEggHunt1),
    (5, (l) => l.narrationEasterEggHunt2),
    (14, (l) => l.narrationEasterEggHunt3),
    (19, (l) => l.narrationEasterEggHunt4),
    (26, (l) => l.narrationEasterEggHunt5),
    (35, (l) => l.narrationEasterEggHunt6),
    (46, (l) => l.narrationEasterEggHunt7),
  ],
  'festival_of_lights': [
    (0, (l) => l.narrationFestivalOfLights1),
    (6, (l) => l.narrationFestivalOfLights2),
    (14, (l) => l.narrationFestivalOfLights3),
    (30, (l) => l.narrationFestivalOfLights4),
    (40, (l) => l.narrationFestivalOfLights5),
    (51, (l) => l.narrationFestivalOfLights6),
  ],
  'eight_little_lights': [
    (0, (l) => l.narrationEightLittleLights1),
    (6, (l) => l.narrationEightLittleLights2),
    (25, (l) => l.narrationEightLittleLights3),
    (31, (l) => l.narrationEightLittleLights4),
    (44, (l) => l.narrationEightLittleLights5),
    (53, (l) => l.narrationEightLittleLights6),
  ],
  'lunar_new_year': [
    (0, (l) => l.narrationLunarNewYear1),
    (8, (l) => l.narrationLunarNewYear2),
    (20, (l) => l.narrationLunarNewYear3),
    (26, (l) => l.narrationLunarNewYear4),
    (39, (l) => l.narrationLunarNewYear5),
    (49, (l) => l.narrationLunarNewYear6),
  ],
  'candlelight_carol': [
    (0, (l) => l.narrationCandlelightCarol1),
    (2, (l) => l.narrationCandlelightCarol2),
    (14, (l) => l.narrationCandlelightCarol3),
    (26, (l) => l.narrationCandlelightCarol4),
    (40, (l) => l.narrationCandlelightCarol5),
    (48, (l) => l.narrationCandlelightCarol6),
  ],
};

/// When the sentences after a line's first are said, by the second the line
/// starts at: "Oh no, the wrong ingredient! Crackle! Flash!" is one line to
/// read, but its flash comes with the last word, not with the first. Every
/// language cuts these lines into the same number of sentences.
const storyBeats = <String, Map<int, List<int>>>{
  'world_aurora': {
    30: [35],
  },
  'world_amazon': {
    25: [28],
    37: [41],
  },
  'emerald_trickster': {
    8: [10],
    23: [24],
    37: [41],
  },
  'enchanted_fairy': {
    12: [13, 15],
    39: [45],
  },
  'goblin_mine': {
    12: [13, 14],
    19: [21],
    32: [36],
    43: [46],
  },
  'sleeping_dragon': {
    7: [10, 13, 16],
    46: [50],
  },
  'mischievous_ghost': {
    17: [18],
    33: [34],
    40: [45],
  },
  'haunted_manor': {
    24: [26],
    51: [55],
  },
  'christmas_elves': {
    34: [36],
    47: [50],
  },
  'hidden_treasure': {
    19: [22],
    46: [50],
  },
  'krakens_cove': {
    6: [7, 8],
    30: [32],
    38: [41],
    48: [51],
  },
  'meteor_shower': {
    5: [7, 9],
    13: [15, 17, 19],
    23: [26],
    47: [51],
  },
  'dinosaur_valley': {
    20: [22, 24],
    26: [28, 30],
    41: [44],
    50: [56],
  },
  'deep_sea_glow': {
    21: [23],
    43: [45],
    53: [59],
  },
  'pumpkin_patch': {
    17: [18],
    33: [36],
    43: [47],
  },
  'witches_cauldron': {
    21: [23, 24],
    44: [47],
  },
  'vampires_castle': {
    24: [26],
    30: [33],
    48: [52],
  },
  'trick_or_treat': {
    39: [41],
  },
  'santas_workshop': {
    12: [14, 15, 16],
    38: [42],
  },
  'silent_snowfall': {
    43: [47],
  },
  'new_year_countdown': {
    9: [10, 11, 12],
    47: [54],
  },
  'valentines_glow': {
    41: [43, 46],
  },
  'carnival_parade': {
    28: [32],
    37: [40],
  },
  'easter_egg_hunt': {
    35: [38],
    46: [48],
  },
  'festival_of_lights': {
    51: [55],
  },
  'eight_little_lights': {
    31: [36],
    53: [59],
  },
  'lunar_new_year': {
    49: [53],
  },
};

/// [lines] as the voice tells them: those with lights of their own further
/// on are cut into sentences, each said when its lights come.
List<(int, String)> spokenLinesOf(
  LightingEffect effect,
  List<(int, String)> lines,
) {
  final beats = storyBeats[effect.id] ??
      PathStory.of(effect)?.$2.beats ??
      Tale.of(effect)?.beats;
  if (beats == null) {
    return lines;
  }
  return [
    for (final (at, text) in lines)
      if ((beats[at], sentencesOf(text)) case (final later?, final sentences)
          // A hero called "Dr. Fox" cuts a line where it should not be:
          // it is then said whole.
          when sentences.length == later.length + 1)
        for (final (i, sentence) in sentences.indexed)
          (i == 0 ? at : later[i - 1], sentence)
      else
        (at, text),
  ];
}

/// The lines of [effect] to read along, with the second each appears: a
/// built-in story's, a birthday party's, a game's calls, or the words of a
/// story the user made. Empty when it has none.
List<(int, String)> narrationOf(
  LightingEffect effect,
  AppLocalizations l10n,
  EffectLibrary library,
) {
  if (storyNarration[effect.id] case final lines?) {
    return [for (final (at, text) in lines) (at, text(l10n))];
  }
  if (Birthday.of(effect) case final birthday?) {
    return birthday.narration(effect, l10n);
  }
  if (GamePlan.of(effect) case final game?) {
    return game.narration(l10n);
  }
  if (BreathingPattern.of(effect) case (final pattern, final minutes)) {
    return pattern.narration(minutes, l10n);
  }
  if (Pomodoro.of(effect) case final pomodoro?) {
    return pomodoro.narration(l10n);
  }
  if (PathStory.of(effect) case (_, final part)) {
    return PathStory.narrationOf(part, l10n);
  }
  if (Tale.of(effect) case final tale?) {
    return tale.narration(l10n);
  }
  if (Advent.dayOf(effect) case final day?) {
    return Advent.narration(day, l10n);
  }
  if (Countdown.sleepsOf(effect) != null) {
    // Its name says it: "5 sleeps to Anna's birthday!".
    return [(0, effect.name)];
  }
  return library.userStory(effect.id)?.narration ?? const [];
}

/// Whether the lights of [effect] wait for the voice that tells it: a story
/// may take its time, while breaths, games, timers and tunes keep to
/// theirs, the voice only calling out.
bool narrationLeads(LightingEffect effect) =>
    !effect.keepsRealTime &&
    !effect.id.startsWith(melodyEffectPrefix) &&
    Birthday.of(effect) == null &&
    GamePlan.of(effect) == null &&
    BreathingPattern.of(effect) == null &&
    Pomodoro.of(effect) == null;

/// The index in [lines] of the line to show at [position] into [effect],
/// or null before the first line and after a story that does not loop has
/// ended.
int? narrationIndexAt(
  LightingEffect effect,
  List<(int, String)> lines,
  Duration position,
) {
  if (lines.isEmpty) {
    return null;
  }
  final cycle = effect.cycleLength;
  var at = position;
  if (cycle > Duration.zero) {
    if (effect.isLooping) {
      at = Duration(
          microseconds: position.inMicroseconds % cycle.inMicroseconds);
    } else if (position >= cycle) {
      return null;
    }
  }
  int? index;
  for (var i = 0; i < lines.length; i++) {
    if (at.inMilliseconds >= lines[i].$1 * 1000) {
      index = i;
    }
  }
  return index;
}

/// The story's words in time with its lights, big enough to read aloud
/// from across a bed. Without a player it shows the opening line.
class ReadAlongCaption extends StatelessWidget {
  const ReadAlongCaption({
    required this.effect,
    required this.lines,
    this.player,
    super.key,
  });

  final LightingEffect effect;
  final List<(int, String)> lines;
  final EffectPlayer? player;

  @override
  Widget build(BuildContext context) {
    final player = this.player;
    if (player == null) {
      return _caption(context, narrationIndexAt(effect, lines, Duration.zero));
    }
    return StreamBuilder<List<LightFrame>>(
      stream: player.frames,
      builder: (context, _) => _caption(
        context,
        narrationIndexAt(effect, lines, player.position),
      ),
    );
  }

  Widget _caption(BuildContext context, int? index) {
    if (index == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final text = lines[index].$2;
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(
              Icons.auto_stories_outlined,
              color: theme.colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 16),
            Expanded(
              // Screen readers read each new line as it appears.
              child: Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 400),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Text(
                    text,
                    key: ValueKey(index),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
