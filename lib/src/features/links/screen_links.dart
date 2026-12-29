import 'package:flutter/widgets.dart';

import '../alerts/sound_alerts_screen.dart';
import '../bedtime/dream_diary_screen.dart';
import '../bedtime/monster_spray_screen.dart';
import '../bedtime/moon_screen.dart';
import '../bedtime/nap_light_screen.dart';
import '../bedtime/tooth_fairy_screen.dart';
import '../timers/interval_training_screen.dart';
import '../timers/light_clock_screen.dart';
import '../bedtime/ritual_screen.dart';
import '../calm/breathing_screen.dart';
import '../calm/feelings_screen.dart';
import '../family/family_sync_screen.dart';
import '../fun/board_game_screen.dart';
import '../fun/goal_screen.dart';
import '../fun/hide_and_seek_screen.dart';
import '../cinema/cinema_screen.dart';
import '../fun/countdowns_screen.dart';
import '../fun/fun_screen.dart';
import '../fun/haunted_party_screen.dart';
import '../fun/hot_cold_screen.dart';
import '../fun/noise_light_screen.dart';
import '../fun/family_quiz_screen.dart';
import '../fun/rhythm_screen.dart';
import '../fun/simon_screen.dart';
import '../fun/treasure_hunt_screen.dart';
import '../home/what_now_screen.dart';
import '../learn/colour_mixing_screen.dart';
import '../learn/farm_screen.dart';
import '../music/sing_colour_screen.dart';
import '../learn/colour_words_screen.dart';
import '../learn/counting_screen.dart';
import '../learn/morse_screen.dart';
import '../languages/two_languages_screen.dart';
import '../story_tv/story_tv_screen.dart';
import '../listening/listening_story_screen.dart';
import '../music_box/light_piano_screen.dart';
import '../music_box/music_box_screen.dart';
import '../routines/routines_screen.dart';
import '../routines/star_shop_screen.dart';
import '../routines/weekly_report_screen.dart';
import '../stickers/sticker_album_screen.dart';
import '../tales/tale_maker_screen.dart';
import '../timers/timers_screen.dart';
import 'app_link.dart';

/// The screen a [ScreenLink] opens.
Widget screenOf(AppScreen screen) => switch (screen) {
      AppScreen.ritual => const BedtimeRitualScreen(),
      AppScreen.routines => const RoutinesScreen(),
      AppScreen.starShop => const StarShopScreen(),
      AppScreen.stickers => const StickerAlbumScreen(),
      AppScreen.storyMaker => const TaleMakerScreen(),
      AppScreen.twoLanguages => const TwoLanguagesScreen(),
      AppScreen.storyTv => const StoryTvScreen(),
      AppScreen.listeningStories => const ListeningStoriesScreen(),
      AppScreen.lullabies => const MusicBoxScreen(festive: false),
      AppScreen.monsterSpray => const MonsterSprayScreen(),
      AppScreen.piano => const LightPianoScreen(),
      AppScreen.rhythm => const RhythmScreen(),
      AppScreen.games => const FunScreen(),
      AppScreen.cinema => const CinemaScreen(),
      AppScreen.timers => const TimersScreen(),
      AppScreen.breathing => const BreathingScreen(),
      AppScreen.simon => const SimonScreen(),
      AppScreen.counting => const CountingScreen(),
      AppScreen.colourWords => const ColourWordsScreen(),
      AppScreen.colourMixing => const ColourMixingScreen(),
      AppScreen.morse => const MorseScreen(),
      AppScreen.hotCold => const HotColdScreen(),
      AppScreen.halloween => const HauntedPartyScreen(),
      AppScreen.nap => const NapLightScreen(),
      AppScreen.lightClock => const LightClockScreen(),
      AppScreen.feelings => const FeelingsScreen(),
      AppScreen.moon => const MoonScreen(),
      AppScreen.intervals => const IntervalTrainingScreen(),
      AppScreen.goal => const GoalScreen(),
      AppScreen.toothFairy => const ToothFairyScreen(),
      AppScreen.boardGame => const BoardGameScreen(),
      AppScreen.hideSeek => const HideAndSeekScreen(),
      AppScreen.farm => const FarmScreen(),
      AppScreen.sing => const SingColourScreen(),
      AppScreen.weeklyReport => const WeeklyReportScreen(),
      AppScreen.treasureHunt => const TreasureHuntScreen(),
      AppScreen.familyQuiz => const FamilyQuizScreen(),
      AppScreen.dreamDiary => const DreamDiaryScreen(),
      AppScreen.soundAlerts => const SoundAlertsScreen(),
      AppScreen.familySync => const FamilySyncScreen(),
      AppScreen.noise => const NoiseLightScreen(),
      AppScreen.whatNow => const WhatNowScreen(),
      AppScreen.countdowns => const CountdownsScreen(),
    };

/// The route name of [screen], to tell when it is on top already.
String screenRouteName(AppScreen screen) => '/go/${screen.slug}';
