import 'package:flutter/material.dart';

import '../../core/lamps/lamp.dart';
import '../lamps/lamps_screen.dart';
import '../../app_scope.dart';
import '../bridge/remote_screen.dart';
import '../alerts/sound_alerts_screen.dart';
import '../automations/automations_screen.dart';
import '../backup/backup_screen.dart';
import '../bedtime/bedtime_screen.dart';
import '../bedtime/dream_diary_screen.dart';
import '../bedtime/monster_spray_screen.dart';
import '../bedtime/moon_screen.dart';
import '../bedtime/nap_light_screen.dart';
import '../bedtime/ritual_screen.dart';
import '../bedtime/tooth_fairy_screen.dart';
import '../board/light_board_screen.dart';
import '../buttons/hue_buttons_screen.dart';
import '../calm/breathing_screen.dart';
import '../calm/feelings_screen.dart';
import '../cinema/cinema_screen.dart';
import '../common/app_text.dart';
import '../family/family_sync_screen.dart';
import '../fun/advent_screen.dart';
import '../fun/birthday_screen.dart';
import '../fun/board_game_screen.dart';
import '../fun/countdowns_screen.dart';
import '../fun/family_quiz_screen.dart';
import '../fun/fun_screen.dart';
import '../fun/game_screen.dart';
import '../fun/goal_screen.dart';
import '../fun/haunted_party_screen.dart';
import '../fun/hide_and_seek_screen.dart';
import '../fun/hot_cold_screen.dart';
import '../fun/light_games.dart';
import '../fun/noise_light_screen.dart';
import '../fun/rhythm_screen.dart';
import '../fun/simon_screen.dart';
import '../fun/treasure_hunt_screen.dart';
import '../guests/guest_remote_screen.dart';
import '../house/automations_calendar_screen.dart';
import '../house/calendar_lights_screen.dart';
import '../house/doors_screen.dart';
import '../house/home_away_screen.dart';
import '../house/house_screen.dart';
import '../house/light_health_screen.dart';
import '../kids/kids_mode.dart';
import '../learn/colour_mixing_screen.dart';
import '../learn/colour_words_screen.dart';
import '../learn/counting_screen.dart';
import '../learn/farm_screen.dart';
import '../learn/morse_screen.dart';
import '../library/family_voices_screen.dart';
import '../languages/two_languages_screen.dart';
import '../story_tv/story_tv_screen.dart';
import '../links/links_screen.dart';
import '../listening/listening_story_screen.dart';
import '../links/nfc_stickers_screen.dart';
import '../music/sing_colour_screen.dart';
import '../music_box/light_piano_screen.dart';
import '../music_box/music_box_screen.dart';
import '../notifications/notification_lights_screen.dart';
import '../playlists/playlists_screen.dart';
import '../rooms/rooms_screen.dart';
import '../routines/routines_screen.dart';
import '../routines/star_shop_screen.dart';
import '../routines/weekly_report_screen.dart';
import '../settings/problem_report_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/sound_timing_screen.dart';
import '../stickers/sticker_album_screen.dart';
import '../tales/tale_maker_screen.dart';
import '../timers/interval_training_screen.dart';
import '../timers/light_clock_screen.dart';
import '../timers/timers_screen.dart';
import '../weather/weather_screen.dart';
import 'wall_panel_screen.dart';
import 'what_now_screen.dart';

/// Where a feature is listed; those [elsewhere] (in the settings, inside
/// another screen) are only found by the search.
enum FeatureGroup { family, more, house, games, elsewhere }

/// A place to go in the app, besides the effects: listed on the home or
/// among the games, found by the search, kept first or hidden by the user.
class AppFeature {
  const AppFeature(
      this.id, this.group, this.icon, this.title, this.subtitle, this.screen,
      {this.needs, this.contents = _nothing});

  /// Kept in the preferences: never to be changed.
  final String id;
  final FeatureGroup group;
  final IconData icon;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) subtitle;
  final Widget Function() screen;

  /// Names of what is inside, for the search.
  final List<String> Function(AppLocalizations l10n) contents;

  /// What it cannot do without, if anything.
  final bool Function(AppScope scope)? needs;

  bool isAvailable(AppScope scope) => needs?.call(scope) ?? true;

  void open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen()));

  static AppFeature? byId(String id) =>
      appFeatures.where((f) => f.id == id).firstOrNull;
}

List<String> _nothing(AppLocalizations l10n) => const [];

bool _connected(AppScope scope) => scope.bridge.isConnected;

/// Every feature, in the order the lists show them.
final List<AppFeature> appFeatures = [
  AppFeature('whatNow', FeatureGroup.family, Icons.lightbulb_outline,
      (l) => l.whatNow, (l) => l.whatNowSubtitle, () => const WhatNowScreen()),
  AppFeature(
      'ritual',
      FeatureGroup.family,
      Icons.nights_stay_outlined,
      (l) => l.ritual,
      (l) => l.ritualSubtitle,
      () => const BedtimeRitualScreen()),
  AppFeature('bedtime', FeatureGroup.family, Icons.bedtime_outlined,
      (l) => l.bedtime, (l) => l.bedtimeSubtitle, () => const BedtimeScreen()),
  AppFeature(
      'napLight',
      FeatureGroup.family,
      Icons.wb_twilight,
      (l) => l.napLight,
      (l) => l.napLightSubtitle,
      () => const NapLightScreen()),
  AppFeature('moon', FeatureGroup.family, Icons.nightlight_round, (l) => l.moon,
      (l) => l.moonSubtitle, () => const MoonScreen()),
  AppFeature(
      'dreamDiary',
      FeatureGroup.family,
      Icons.cloud_outlined,
      (l) => l.dreamDiary,
      (l) => l.dreamDiarySubtitle,
      () => const DreamDiaryScreen()),
  AppFeature(
      'toothFairy',
      FeatureGroup.family,
      Icons.auto_awesome,
      (l) => l.toothFairy,
      (l) => l.toothFairySubtitle,
      () => const ToothFairyScreen()),
  AppFeature(
      'monsterSpray',
      FeatureGroup.family,
      Icons.sanitizer_outlined,
      (l) => l.monsterSpray,
      (l) => l.monsterSpraySubtitle,
      () => const MonsterSprayScreen()),
  AppFeature(
      'lullabies',
      FeatureGroup.family,
      Icons.music_note_outlined,
      (l) => l.lullabies,
      (l) => l.lullabiesSubtitle,
      () => const MusicBoxScreen(festive: false)),
  AppFeature(
      'listeningStories',
      FeatureGroup.family,
      Icons.hearing,
      (l) => l.listeningStories,
      (l) => l.listeningStoriesSubtitle,
      () => const ListeningStoriesScreen()),
  AppFeature(
      'twoLanguages',
      FeatureGroup.family,
      Icons.translate,
      (l) => l.twoLanguages,
      (l) => l.twoLanguagesSubtitle,
      () => const TwoLanguagesScreen()),
  AppFeature('storyTv', FeatureGroup.family, Icons.connected_tv,
      (l) => l.storyTv, (l) => l.storyTvSubtitle, () => const StoryTvScreen()),
  AppFeature(
      'storyMaker',
      FeatureGroup.family,
      Icons.auto_stories_outlined,
      (l) => l.storyMaker,
      (l) => l.storyMakerSubtitle,
      () => const TaleMakerScreen()),
  AppFeature(
      'breathe',
      FeatureGroup.family,
      Icons.spa_outlined,
      (l) => l.breathe,
      (l) => l.breatheSubtitle,
      () => const BreathingScreen()),
  AppFeature('feelings', FeatureGroup.family, Icons.mood, (l) => l.feelings,
      (l) => l.feelingsSubtitle, () => const FeelingsScreen()),
  AppFeature('timers', FeatureGroup.family, Icons.timer_outlined,
      (l) => l.timers, (l) => l.timersSubtitle, () => const TimersScreen()),
  AppFeature(
      'lightClock',
      FeatureGroup.family,
      Icons.traffic_outlined,
      (l) => l.lightClock,
      (l) => l.lightClockSubtitle,
      () => const LightClockScreen()),
  AppFeature(
      'kidRoutines',
      FeatureGroup.family,
      Icons.checklist,
      (l) => l.kidRoutines,
      (l) => l.kidRoutinesSubtitle,
      () => const RoutinesScreen()),
  AppFeature(
      'stickers',
      FeatureGroup.family,
      Icons.auto_awesome_motion_outlined,
      (l) => l.stickers,
      (l) => l.stickersSubtitle,
      () => const StickerAlbumScreen()),
  AppFeature(
      'weeklyReport',
      FeatureGroup.family,
      Icons.insights_outlined,
      (l) => l.weeklyReport,
      (l) => l.weeklyReportSubtitle,
      () => const WeeklyReportScreen()),
  AppFeature('fun', FeatureGroup.family, Icons.celebration_outlined,
      (l) => l.fun, (l) => l.funSubtitle, () => const FunScreen()),
  AppFeature(
      'kidsMode',
      FeatureGroup.family,
      Icons.child_care,
      (l) => l.kidsMode,
      (l) => l.kidsModeSubtitle,
      () => const KidsSetupScreen()),
  AppFeature(
      'playlists',
      FeatureGroup.more,
      Icons.queue_music,
      (l) => l.playlists,
      (l) => l.playlistsSubtitle,
      () => const PlaylistsScreen()),
  AppFeature(
      'familySync',
      FeatureGroup.more,
      Icons.devices_outlined,
      (l) => l.familySync,
      (l) => l.familySyncSubtitle,
      () => const FamilySyncScreen()),
  AppFeature(
      'guestRemote',
      FeatureGroup.more,
      Icons.qr_code_2,
      (l) => l.guestRemote,
      (l) => l.guestRemoteSubtitle,
      () => const GuestRemoteScreen()),
  AppFeature(
      'soundAlerts',
      FeatureGroup.more,
      Icons.hearing_outlined,
      (l) => l.soundAlerts,
      (l) => l.soundAlertsSubtitle,
      () => const SoundAlertsScreen()),
  AppFeature('weather', FeatureGroup.more, Icons.wb_sunny_outlined,
      (l) => l.weather, (l) => l.weatherSubtitle, () => const WeatherScreen()),
  AppFeature(
      'intervals',
      FeatureGroup.more,
      Icons.fitness_center,
      (l) => l.intervals,
      (l) => l.intervalsSubtitle,
      () => const IntervalTrainingScreen()),
  AppFeature('cinema', FeatureGroup.more, Icons.movie_outlined, (l) => l.cinema,
      (l) => l.cinemaSubtitle, () => const CinemaScreen()),
  AppFeature('nfcStickers', FeatureGroup.more, Icons.nfc, (l) => l.nfcStickers,
      (l) => l.nfcStickersSubtitle, () => const NfcStickersScreen()),
  AppFeature(
      'roomsAndZones',
      FeatureGroup.house,
      Icons.meeting_room_outlined,
      (l) => l.roomsAndZones,
      (l) => l.roomsAndZonesSubtitle,
      () => const RoomsScreen(),
      needs: _connected),
  AppFeature('routines', FeatureGroup.house, Icons.alarm, (l) => l.routines,
      (l) => l.routinesSubtitle, () => const AutomationsScreen(),
      needs: _connected),
  AppFeature(
      'homeAway',
      FeatureGroup.house,
      Icons.directions_walk,
      (l) => l.homeAway,
      (l) => l.homeAwaySubtitle,
      () => const HomeAwayScreen(),
      needs: _connected),
  AppFeature(
      'calendarLights',
      FeatureGroup.house,
      Icons.event_available_outlined,
      (l) => l.calendarLights,
      (l) => l.calendarLightsSubtitle,
      () => const CalendarLightsScreen(),
      needs: _connected),
  AppFeature(
      'automationsCalendar',
      FeatureGroup.house,
      Icons.calendar_view_week,
      (l) => l.automationsCalendar,
      (l) => l.automationsCalendarSubtitle,
      () => const AutomationsCalendarScreen(),
      needs: _connected),
  AppFeature('house', FeatureGroup.house, Icons.house_outlined, (l) => l.house,
      (l) => l.houseSubtitle, () => const HouseScreen(),
      needs: _connected,
      contents: (l) => [
            l.awayMode,
            l.nightPath,
            l.naturalLight,
            l.lightReminders,
            l.nightOff,
          ]),
  AppFeature('doors', FeatureGroup.house, Icons.meeting_room_outlined,
      (l) => l.doors, (l) => l.doorsSubtitle, () => const DoorsScreen(),
      needs: _connected),
  AppFeature(
      'lightBoard',
      FeatureGroup.house,
      Icons.brush_outlined,
      (l) => l.lightBoard,
      (l) => l.lightBoardSubtitle,
      () => const LightBoardScreen(),
      needs: _connected),
  AppFeature(
      'otherLamps',
      FeatureGroup.house,
      Icons.light_outlined,
      (l) => l.otherLamps,
      (l) => l.otherLampsSubtitle,
      () => const LampsScreen(),
      // Names of makers: the same in every language.
      contents: (l) => [for (final brand in LampBrand.values) brand.label]),
  AppFeature(
      'lightHealth',
      FeatureGroup.house,
      Icons.health_and_safety_outlined,
      (l) => l.lightHealth,
      (l) => l.lightHealthSubtitle,
      () => const LightHealthScreen(),
      needs: _connected),
  AppFeature(
      'notificationLights',
      FeatureGroup.house,
      Icons.notifications_active_outlined,
      (l) => l.notificationLights,
      (l) => l.notificationLightsSubtitle,
      () => const NotificationLightsScreen(),
      needs: (scope) =>
          _connected(scope) && scope.notificationLights.isSupported),
  AppFeature(
      'birthday',
      FeatureGroup.games,
      Icons.cake_outlined,
      (l) => l.birthday,
      (l) => l.birthdaySubtitle,
      () => const BirthdayScreen()),
  AppFeature('goal', FeatureGroup.games, Icons.sports_soccer, (l) => l.goal,
      (l) => l.goalSubtitle, () => const GoalScreen()),
  AppFeature(
      'boardGame',
      FeatureGroup.games,
      Icons.casino_outlined,
      (l) => l.boardGame,
      (l) => l.boardGameSubtitle,
      () => const BoardGameScreen()),
  AppFeature(
      'hideSeek',
      FeatureGroup.games,
      Icons.visibility_off_outlined,
      (l) => l.hideSeek,
      (l) => l.hideSeekSubtitle,
      () => const HideAndSeekScreen()),
  AppFeature(
      'familyQuiz',
      FeatureGroup.games,
      Icons.quiz_outlined,
      (l) => l.familyQuiz,
      (l) => l.familyQuizSubtitle,
      () => const FamilyQuizScreen()),
  AppFeature(
      'treasureHunt',
      FeatureGroup.games,
      Icons.explore_outlined,
      (l) => l.treasureHunt,
      (l) => l.treasureHuntSubtitle,
      () => const TreasureHuntScreen()),
  AppFeature(
      'countdowns',
      FeatureGroup.games,
      Icons.hourglass_bottom,
      (l) => l.countdowns,
      (l) => l.countdownsSubtitle,
      () => const CountdownsScreen()),
  AppFeature('advent', FeatureGroup.games, Icons.calendar_month_outlined,
      (l) => l.advent, (l) => l.adventSubtitle, () => const AdventScreen()),
  AppFeature('haunted', FeatureGroup.games, Icons.nightlife, (l) => l.haunted,
      (l) => l.hauntedSubtitle, () => const HauntedPartyScreen()),
  AppFeature(
      'christmasShow',
      FeatureGroup.games,
      Icons.celebration_outlined,
      (l) => l.christmasShow,
      (l) => l.christmasShowSubtitle,
      () => const MusicBoxScreen(festive: true)),
  for (final game in LightGame.values)
    AppFeature(
        game.name,
        FeatureGroup.games,
        GameScreen.iconOf(game),
        (l) => GameScreen.titleOf(l, game),
        (l) => switch (game) {
              LightGame.redLightGreenLight => l.gameRedLightSubtitle,
              LightGame.statues => l.gameStatuesSubtitle,
              LightGame.colourHunt => l.gameColourHuntSubtitle,
            },
        () => GameScreen(game: game)),
  AppFeature('rhythm', FeatureGroup.games, Icons.music_note, (l) => l.rhythm,
      (l) => l.rhythmSubtitle, () => const RhythmScreen()),
  AppFeature('piano', FeatureGroup.games, Icons.piano_outlined, (l) => l.piano,
      (l) => l.pianoSubtitle, () => const LightPianoScreen()),
  AppFeature('hotCold', FeatureGroup.games, Icons.thermostat, (l) => l.hotCold,
      (l) => l.hotColdSubtitle, () => const HotColdScreen()),
  AppFeature('sing', FeatureGroup.games, Icons.mic_external_on_outlined,
      (l) => l.sing, (l) => l.singSubtitle, () => const SingColourScreen()),
  AppFeature(
      'noiseLight',
      FeatureGroup.games,
      Icons.traffic_outlined,
      (l) => l.noiseLight,
      (l) => l.noiseLightSubtitle,
      () => const NoiseLightScreen()),
  AppFeature(
      'gameSimon',
      FeatureGroup.games,
      Icons.psychology_outlined,
      (l) => l.gameSimon,
      (l) => l.gameSimonSubtitle,
      () => const SimonScreen()),
  AppFeature(
      'countLights',
      FeatureGroup.games,
      Icons.filter_9_plus_outlined,
      (l) => l.countLights,
      (l) => l.countLightsSubtitle,
      () => const CountingScreen()),
  AppFeature(
      'colourWords',
      FeatureGroup.games,
      Icons.translate,
      (l) => l.colourWords,
      (l) => l.colourWordsSubtitle,
      () => const ColourWordsScreen()),
  AppFeature('farm', FeatureGroup.games, Icons.pets, (l) => l.farm,
      (l) => l.farmSubtitle, () => const FarmScreen()),
  AppFeature(
      'colourMixing',
      FeatureGroup.games,
      Icons.palette_outlined,
      (l) => l.colourMixing,
      (l) => l.colourMixingSubtitle,
      () => const ColourMixingScreen()),
  AppFeature('morse', FeatureGroup.games, Icons.more_horiz, (l) => l.morse,
      (l) => l.morseSubtitle, () => const MorseScreen()),
  AppFeature('starShop', FeatureGroup.elsewhere, Icons.storefront_outlined,
      (l) => l.starShop, (l) => l.kidRoutines, () => const StarShopScreen()),
  AppFeature(
      'hueButtons',
      FeatureGroup.elsewhere,
      Icons.radio_button_checked,
      (l) => l.hueButtons,
      (l) => l.hueButtonsSubtitle,
      () => const HueButtonsScreen(),
      needs: _connected),
  AppFeature('backup', FeatureGroup.elsewhere, Icons.settings_backup_restore,
      (l) => l.backup, (l) => l.backupSubtitle, () => const BackupScreen(),
      needs: (scope) => scope.files.isSupported),
  AppFeature(
      'wallPanel',
      FeatureGroup.elsewhere,
      Icons.tablet_outlined,
      (l) => l.wallPanel,
      (l) => l.wallPanelDescription,
      () => const WallPanelScreen()),
  AppFeature('links', FeatureGroup.elsewhere, Icons.link, (l) => l.linksTitle,
      (l) => l.linksSubtitle, () => const LinksScreen()),
  AppFeature('settings', FeatureGroup.elsewhere, Icons.settings_outlined,
      (l) => l.settings, (l) => l.readAloud, () => const SettingsScreen(),
      contents: (l) => [
            l.speed,
            l.gentleStart,
            l.restoreLights,
            l.softFlashes,
            l.homeCustomize,
          ]),
  AppFeature(
      'soundTiming',
      FeatureGroup.elsewhere,
      Icons.touch_app_outlined,
      (l) => l.soundTiming,
      (l) => l.timingGuidedSubtitle,
      () => const SoundTimingScreen()),
  AppFeature(
      'report',
      FeatureGroup.elsewhere,
      Icons.support_outlined,
      (l) => l.reportProblem,
      (l) => l.reportSubtitle,
      () => const ProblemReportScreen()),
  AppFeature(
      'familyVoices',
      FeatureGroup.elsewhere,
      Icons.mic_none,
      (l) => l.familyVoices,
      (l) => l.familyVoicesSubtitle,
      () => const FamilyVoicesScreen(),
      needs: (scope) => scope.voices != null,
      contents: (l) => [l.recordVoices]),
  AppFeature(
      'remote',
      FeatureGroup.elsewhere,
      Icons.public,
      (l) => l.remoteControl,
      (l) => l.remoteSubtitle,
      () => const RemoteScreen(),
      needs: (scope) =>
          scope.bridge.credentials != null &&
          (scope.bridge.remote?.isAvailable ?? false)),
];
