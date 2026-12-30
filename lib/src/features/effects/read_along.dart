import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/sound/soundscape.dart';
import '../../core/speech/speaker.dart';
import '../calm/breathing.dart';
import '../common/announced.dart';
import '../common/app_text.dart';
import '../fun/advent.dart';
import '../fun/birthday.dart';
import '../fun/countdown.dart';
import '../fun/light_games.dart';
import '../languages/two_languages.dart';
import '../library/effect_library.dart';
import '../listening/listening_story.dart';
import '../paths/path_story.dart';
import '../tales/tale.dart';
import '../timers/pomodoro.dart';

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
  'cinderella': [
    (0, (l) => l.narrationCinderella1),
    (9, (l) => l.narrationCinderella2),
    (19, (l) => l.narrationCinderella3),
    (30, (l) => l.narrationCinderella4),
    (41, (l) => l.narrationCinderella5),
    (51, (l) => l.narrationCinderella6),
    (60, (l) => l.narrationCinderella7),
    (70, (l) => l.narrationCinderella8),
  ],
  'three_little_pigs': [
    (0, (l) => l.narrationThreeLittlePigs1),
    (13, (l) => l.narrationThreeLittlePigs2),
    (21, (l) => l.narrationThreeLittlePigs3),
    (30, (l) => l.narrationThreeLittlePigs4),
    (39, (l) => l.narrationThreeLittlePigs5),
    (50, (l) => l.narrationThreeLittlePigs6),
    (61, (l) => l.narrationThreeLittlePigs7),
    (69, (l) => l.narrationThreeLittlePigs8),
  ],
  'jack_and_the_beanstalk': [
    (0, (l) => l.narrationJackAndTheBeanstalk1),
    (12, (l) => l.narrationJackAndTheBeanstalk2),
    (22, (l) => l.narrationJackAndTheBeanstalk3),
    (31, (l) => l.narrationJackAndTheBeanstalk4),
    (43, (l) => l.narrationJackAndTheBeanstalk5),
    (54, (l) => l.narrationJackAndTheBeanstalk6),
    (64, (l) => l.narrationJackAndTheBeanstalk7),
    (74, (l) => l.narrationJackAndTheBeanstalk8),
  ],
  'lighthouse_keeper': [
    (0, (l) => l.narrationLighthouseKeeper1),
    (9, (l) => l.narrationLighthouseKeeper2),
    (20, (l) => l.narrationLighthouseKeeper3),
    (33, (l) => l.narrationLighthouseKeeper4),
    (44, (l) => l.narrationLighthouseKeeper5),
    (56, (l) => l.narrationLighthouseKeeper6),
    (66, (l) => l.narrationLighthouseKeeper7),
  ],
  'sleepy_train': [
    (0, (l) => l.narrationSleepyTrain1),
    (10, (l) => l.narrationSleepyTrain2),
    (22, (l) => l.narrationSleepyTrain3),
    (33, (l) => l.narrationSleepyTrain4),
    (49, (l) => l.narrationSleepyTrain5),
    (60, (l) => l.narrationSleepyTrain6),
    (69, (l) => l.narrationSleepyTrain7),
  ],
  'counting_sheep': [
    (0, (l) => l.narrationCountingSheep1),
    (9, (l) => l.narrationCountingSheep2),
    (16, (l) => l.narrationCountingSheep3),
    (24, (l) => l.narrationCountingSheep4),
    (34, (l) => l.narrationCountingSheep5),
    (43, (l) => l.narrationCountingSheep6),
    (53, (l) => l.narrationCountingSheep7),
  ],
  'rocket_to_the_moon': [
    (0, (l) => l.narrationRocketToTheMoon1),
    (9, (l) => l.narrationRocketToTheMoon2),
    (15, (l) => l.narrationRocketToTheMoon3),
    (25, (l) => l.narrationRocketToTheMoon4),
    (37, (l) => l.narrationRocketToTheMoon5),
    (47, (l) => l.narrationRocketToTheMoon6),
    (58, (l) => l.narrationRocketToTheMoon7),
    (69, (l) => l.narrationRocketToTheMoon8),
  ],
  'toy_box': [
    (0, (l) => l.narrationToyBox1),
    (8, (l) => l.narrationToyBox2),
    (18, (l) => l.narrationToyBox3),
    (28, (l) => l.narrationToyBox4),
    (38, (l) => l.narrationToyBox5),
    (51, (l) => l.narrationToyBox6),
    (63, (l) => l.narrationToyBox7),
    (72, (l) => l.narrationToyBox8),
  ],
  'world_savanna': [
    (0, (l) => l.narrationWorldSavanna1),
    (11, (l) => l.narrationWorldSavanna2),
    (21, (l) => l.narrationWorldSavanna3),
    (34, (l) => l.narrationWorldSavanna4),
    (45, (l) => l.narrationWorldSavanna5),
    (57, (l) => l.narrationWorldSavanna6),
  ],
  'world_stromboli': [
    (0, (l) => l.narrationWorldStromboli1),
    (10, (l) => l.narrationWorldStromboli2),
    (20, (l) => l.narrationWorldStromboli3),
    (32, (l) => l.narrationWorldStromboli4),
    (46, (l) => l.narrationWorldStromboli5),
    (57, (l) => l.narrationWorldStromboli6),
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
  'cinderella': {
    9: [12],
    19: [22],
    41: [43, 45, 47],
    51: [55],
    60: [64],
  },
  'three_little_pigs': {
    0: [4, 6, 8],
    13: [15],
    21: [24],
    30: [33],
    39: [43],
    50: [54, 56],
  },
  'jack_and_the_beanstalk': {
    0: [5, 6, 7],
    31: [34],
    43: [47],
    54: [56],
    64: [67],
  },
  'lighthouse_keeper': {
    9: [15],
    33: [38],
    44: [46],
    56: [59],
  },
  'sleepy_train': {
    0: [4],
    10: [12],
    33: [39],
    69: [72],
  },
  'counting_sheep': {
    9: [12],
    16: [19],
    24: [28],
    43: [47],
    53: [60],
  },
  'rocket_to_the_moon': {
    0: [3],
    9: [10, 11, 12, 13],
    25: [28],
    58: [61],
  },
  'toy_box': {
    8: [11],
    38: [41, 42],
    51: [55],
  },
  'world_savanna': {
    21: [25],
    34: [36],
  },
  'world_stromboli': {
    20: [22],
    32: [37],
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
      ListeningStory.of(effect)?.$2.beats ??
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
  if (ListeningStory.of(effect) case (_, final part)) {
    return ListeningStory.narrationOf(part, l10n);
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
    !followsTune(effect) &&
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
    // Built again at every line, not at every frame.
    return StreamBuilder<int?>(
      stream: player.frames
          .map((_) => narrationIndexAt(effect, lines, player.position))
          .distinct(),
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
    final scope = AppScope.of(context);
    final other = TwoLanguages.of(
      effect,
      lines,
      TwoLanguages.chosen(
          scope.preferences, Localizations.localeOf(context).languageCode),
      scope.library,
    ).elementAtOrNull(index);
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
              child: Announced(
                spoken: scope.preferences.readAloud ||
                    scope.voices?.pathOf(effect.id, lines[index].$1) != null,
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 400),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Column(
                    key: ValueKey(index),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          height: 1.3,
                        ),
                      ),
                      if (other != null) ...[
                        const SizedBox(height: 8),
                        SecondLanguageText(
                          other,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ],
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

/// A line in the second language, under the first.
class SecondLanguageText extends StatelessWidget {
  const SecondLanguageText(this.text, {this.style, this.textAlign, super.key});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final second = TwoLanguages.chosen(AppScope.of(context).preferences,
        Localizations.localeOf(context).languageCode);
    return Text(
      text,
      textAlign: textAlign,
      // Screen readers say it with that language's voice.
      locale: second == null ? null : Locale(second),
      style: style?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
    );
  }
}
