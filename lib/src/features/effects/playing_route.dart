import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../../core/sound/melody.dart';
import '../../core/sound/soundscape.dart';
import '../alerts/sound_alerts.dart';
import '../alerts/sound_alerts_screen.dart';
import '../bedtime/dream_diary.dart';
import '../bedtime/dream_diary_screen.dart';
import '../bedtime/monster_spray.dart';
import '../bedtime/monster_spray_screen.dart';
import '../bedtime/moon.dart';
import '../bedtime/moon_screen.dart';
import '../bedtime/nap_light.dart';
import '../bedtime/tooth_fairy.dart';
import '../bedtime/tooth_fairy_screen.dart';
import '../bedtime/nap_light_screen.dart';
import '../timers/interval_training.dart';
import '../timers/interval_training_screen.dart';
import '../timers/light_clock.dart';
import '../timers/light_clock_screen.dart';
import '../calm/breathing.dart';
import '../calm/breathing_screen.dart';
import '../calm/feelings.dart';
import '../fun/board_game.dart';
import '../fun/board_game_screen.dart';
import '../fun/goal.dart';
import '../fun/hide_and_seek.dart';
import '../fun/family_quiz.dart';
import '../fun/family_quiz_screen.dart';
import '../fun/treasure_hunt.dart';
import '../fun/treasure_hunt_screen.dart';
import '../learn/farm.dart';
import '../music/sing_colour.dart';
import '../music/sing_colour_screen.dart';
import '../learn/farm_screen.dart';
import '../fun/hide_and_seek_screen.dart';
import '../fun/goal_screen.dart';
import '../calm/feelings_screen.dart';
import '../cinema/cinema.dart';
import '../cinema/cinema_screen.dart';
import '../fun/advent.dart';
import '../fun/advent_screen.dart';
import '../fun/birthday.dart';
import '../fun/birthday_screen.dart';
import '../fun/countdown.dart';
import '../fun/countdowns_screen.dart';
import '../fun/game_screen.dart';
import '../fun/haunted_party.dart';
import '../fun/haunted_party_screen.dart';
import '../fun/hot_cold.dart';
import '../fun/hot_cold_screen.dart';
import '../fun/light_games.dart';
import '../fun/noise_light.dart';
import '../fun/noise_light_screen.dart';
import '../fun/simon_screen.dart';
import '../learn/colour_mixing.dart';
import '../learn/colour_mixing_screen.dart';
import '../learn/colour_words.dart';
import '../fun/rhythm.dart';
import '../fun/rhythm_screen.dart';
import '../learn/colour_words_screen.dart';
import '../learn/counting.dart';
import '../learn/counting_screen.dart';
import '../learn/morse.dart';
import '../learn/morse_screen.dart';
import '../music_box/light_piano.dart';
import '../music_box/light_piano_screen.dart';
import '../music_box/music_box_screen.dart';
import '../listening/listening_story.dart';
import '../listening/listening_story_screen.dart';
import '../paths/path_story.dart';
import '../paths/path_story_screen.dart';
import '../routines/kid_routine.dart';
import '../routines/routines_screen.dart';
import '../routines/star_shop.dart';
import '../routines/star_shop_screen.dart';
import '../tales/tale.dart';
import '../tales/tale_maker_screen.dart';
import '../timers/light_timer.dart';
import '../timers/pomodoro.dart';
import '../timers/pomodoro_screen.dart';
import '../timers/timers_screen.dart';
import '../weather/weather_screen.dart';
import 'player_route.dart';

/// Where the mini-player leads for [effect]: an effect made for one use
/// (a timer, a game, a party…) opens its own screen, everything else the
/// player.
Route<void> routeForPlaying(LightingEffect effect) {
  if (!effect.isGenerated) {
    return playerRoute(effect);
  }
  final id = effect.id;
  Widget? screen;
  if (id.startsWith('${LightingEffect.generatedPrefix}timer:')) {
    screen = TimerRunningScreen(
      effect: effect,
      length: effect.cycleLength - LightTimer.ending,
    );
  } else if (Pomodoro.of(effect) case final pomodoro?) {
    screen = PomodoroRunningScreen(pomodoro: pomodoro, effect: effect);
  } else if (GamePlan.of(effect) case final plan?) {
    screen = GameScreen(game: plan.game, playing: effect);
  } else if (BreathingPattern.of(effect) != null) {
    screen = BreathingScreen(playing: effect);
  } else if (Birthday.of(effect) != null) {
    screen = BirthdayScreen(playing: effect);
  } else if (PathStory.of(effect) case (final story, _)) {
    screen = PathStoryScreen(story: story, playing: effect);
  } else if (ListeningStory.of(effect) case (final story, _)) {
    screen = ListeningStoryScreen(story: story, playing: effect);
  } else if (Tale.of(effect) != null) {
    screen = TaleMakerScreen(playing: effect);
  } else if (Rhythm.of(effect) != null) {
    screen = const RhythmScreen();
  } else if (Advent.dayOf(effect) != null) {
    screen = const AdventScreen();
  } else if (Countdown.sleepsOf(effect) != null) {
    screen = const CountdownsScreen();
  } else if (soundscapeOf(effect).melody case final Melody melody) {
    screen = MusicBoxScreen(festive: melody.instrument == Instrument.bells);
  } else if (MonsterHunt.isHunting(effect) || MonsterHunt.isGuardian(effect)) {
    screen = MonsterSprayScreen(playing: effect);
  } else if (NapLight.restOf(effect) != null) {
    screen = const NapLightScreen();
  } else if (LightClock.of(effect) != null) {
    screen = const LightClockScreen();
  } else if (Feeling.of(effect) != null) {
    screen = const FeelingsScreen();
  } else if (Moon.of(effect) != null) {
    screen = const MoonScreen();
  } else if (IntervalWorkout.of(effect) != null) {
    screen = const IntervalTrainingScreen();
  } else if (Goal.colorsOf(effect) != null) {
    screen = const GoalScreen();
  } else if (effect.id == ToothFairy.id) {
    screen = const ToothFairyScreen();
  } else if (BoardGame.of(effect) != null) {
    screen = const BoardGameScreen();
  } else if (HideAndSeek.countOf(effect) != null) {
    screen = const HideAndSeekScreen();
  } else if (SoundAlert.of(effect) != null) {
    screen = const SoundAlertsScreen();
  } else if (Dream.isDream(effect)) {
    screen = const DreamDiaryScreen();
  } else if (FamilyQuiz.isQuiz(effect)) {
    screen = const FamilyQuizScreen();
  } else if (effect.id == TreasureHunt.treasure('').id) {
    screen = const TreasureHuntScreen();
  } else if (FarmAnimal.of(effect) != null) {
    screen = const FarmScreen();
  } else if (PitchWatch.isSinging(effect)) {
    screen = const SingColourScreen();
  } else if (Cinema.phaseOf(effect) != null) {
    screen = const CinemaScreen();
  } else if (isPianoEffect(effect)) {
    screen = const LightPianoScreen();
  } else if (HauntedParty.isParty(effect)) {
    screen = const HauntedPartyScreen();
  } else if (NoiseZone.of(effect) != null) {
    screen = const NoiseLightScreen();
  } else if (HotCold.isHotCold(effect)) {
    screen = const HotColdScreen();
  } else if (CountingGame.isCounting(effect)) {
    screen = const CountingScreen();
  } else if (MorseMessage.of(effect) != null) {
    screen = MorseScreen(playing: effect);
  } else if (ColourMix.of(effect) != null) {
    screen = ColourMixingScreen(playing: effect);
  } else if (LearnColour.of(effect) != null) {
    screen = ColourWordsScreen(playing: effect);
  } else if (isRewardParty(effect)) {
    screen = const StarShopScreen();
  } else if (KidRoutine.of(effect) != null) {
    screen = const RoutinesScreen();
  } else if (id.startsWith('${LightingEffect.generatedPrefix}simon')) {
    screen = const SimonScreen();
  } else if (id.startsWith('${LightingEffect.generatedPrefix}weather:')) {
    screen = const WeatherScreen();
  }
  if (screen == null) {
    return playerRoute(effect);
  }
  final page = screen;
  return MaterialPageRoute<void>(builder: (_) => page);
}
