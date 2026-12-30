import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/app.dart';
import 'package:lumifx/src/features/common/cover.dart';
import 'package:lumifx/src/features/family/family_sync_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:lumifx/src/features/guests/guest_remote_screen.dart';
import 'package:lumifx/src/features/alerts/sound_alerts_screen.dart';
import 'package:lumifx/src/features/alerts/sound_alerts.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/audio/audio_input.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_discovery.dart';
import 'package:lumifx/src/core/calendar/calendar_source.dart';
import 'package:lumifx/src/core/home_away_platform.dart';
import 'package:lumifx/src/core/screen_wake.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/photos/photo_picker.dart';
import 'package:lumifx/src/core/weather/weather.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';
import 'package:lumifx/src/features/automations/ok_to_wake_editor.dart';
import 'package:lumifx/src/features/bedtime/dream_diary.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/bridge_setup_screen.dart';
import 'package:lumifx/src/features/bridge/forget_bridge_dialog.dart';
import 'package:lumifx/src/features/house/home_away.dart';
import 'package:lumifx/src/features/links/app_link.dart';
import 'package:lumifx/src/features/music_box/my_tune.dart';
import 'package:lumifx/src/features/calm/breathing.dart';
import 'package:lumifx/src/features/calm/breathing_screen.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/effects/effect_player_screen.dart';
import 'package:lumifx/src/features/effects/mini_player.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/timers/interval_training.dart';
import 'package:lumifx/src/features/timers/interval_training_screen.dart';
import 'package:lumifx/src/features/timers/light_clock.dart';
import 'package:lumifx/src/features/calm/feelings.dart';
import 'package:lumifx/src/features/fun/board_game.dart';
import 'package:lumifx/src/features/fun/board_game_screen.dart';
import 'package:lumifx/src/features/fun/goal.dart';
import 'package:lumifx/src/features/fun/hide_and_seek.dart';
import 'package:lumifx/src/features/learn/farm.dart';
import 'package:lumifx/src/features/music/sing_colour.dart';
import 'package:lumifx/src/features/music/sing_colour_screen.dart';
import 'package:lumifx/src/features/learn/farm_screen.dart';
import 'package:lumifx/src/features/fun/hide_and_seek_screen.dart';
import 'package:lumifx/src/features/fun/goal_screen.dart';
import 'package:lumifx/src/features/bedtime/moon.dart';
import 'package:lumifx/src/features/bedtime/tooth_fairy.dart';
import 'package:lumifx/src/features/bedtime/tooth_fairy_screen.dart';
import 'package:lumifx/src/features/bedtime/moon_screen.dart';
import 'package:lumifx/src/features/calm/feelings_screen.dart';
import 'package:lumifx/src/features/timers/light_clock_screen.dart';
import 'package:lumifx/src/features/home/home_sky.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/fun/advent_screen.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/birthday_screen.dart';
import 'package:lumifx/src/features/fun/countdowns_screen.dart';
import 'package:lumifx/src/features/fun/game_screen.dart';
import 'package:lumifx/src/features/fun/light_games.dart';
import 'package:lumifx/src/features/fun/noise_light.dart';
import 'package:lumifx/src/features/fun/noise_light_screen.dart';
import 'package:lumifx/src/features/kids/kids_mode.dart';
import 'package:lumifx/src/features/fun/simon.dart';
import 'package:lumifx/src/features/fun/simon_screen.dart';
import 'package:lumifx/src/features/fun/family_quiz_screen.dart';
import 'package:lumifx/src/features/fun/family_quiz.dart';
import 'package:lumifx/src/features/fun/treasure_hunt_screen.dart';
import 'package:lumifx/src/features/fun/treasure_hunt.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/scene_editor.dart';
import 'package:lumifx/src/core/hue/hue_buttons.dart';
import 'package:lumifx/src/core/hue/hue_house.dart';
import 'package:lumifx/src/core/live_activity.dart';
import 'package:lumifx/src/core/nfc/nfc_writer.dart';
import 'package:lumifx/src/core/notification_lights_platform.dart';
import 'package:lumifx/src/core/sound/sound_player.dart';
import 'package:lumifx/src/core/speech/speaker.dart';
import 'package:lumifx/src/features/bedtime/monster_spray.dart';
import 'package:lumifx/src/features/cinema/cinema.dart';
import 'package:lumifx/src/features/cinema/cinema_screen.dart';
import 'package:lumifx/src/features/bedtime/monster_spray_screen.dart';
import 'package:lumifx/src/features/bedtime/nap_light.dart';
import 'package:lumifx/src/features/bedtime/nap_light_screen.dart';
import 'package:lumifx/src/features/bedtime/ritual_screen.dart';
import 'package:lumifx/src/features/learn/colour_words.dart';
import 'package:lumifx/src/features/links/nfc_stickers_screen.dart';
import 'package:lumifx/src/features/notifications/notification_lights_screen.dart';
import 'package:lumifx/src/features/effects/playing_route.dart';
import 'package:lumifx/src/features/learn/colour_mixing.dart';
import 'package:lumifx/src/features/learn/colour_mixing_screen.dart';
import 'package:lumifx/src/features/learn/colour_words_screen.dart';
import 'package:lumifx/src/features/learn/counting.dart';
import 'package:lumifx/src/features/learn/counting_screen.dart';
import 'package:lumifx/src/features/fun/haunted_party.dart';
import 'package:lumifx/src/features/fun/haunted_party_screen.dart';
import 'package:lumifx/src/features/fun/hot_cold.dart';
import 'package:lumifx/src/features/fun/hot_cold_screen.dart';
import 'package:lumifx/src/features/learn/morse.dart';
import 'package:lumifx/src/features/learn/morse_screen.dart';
import 'package:lumifx/src/features/music_box/light_piano.dart';
import 'package:lumifx/src/features/music_box/light_piano_screen.dart';
import 'package:lumifx/src/features/music_box/music_box_screen.dart';
import 'package:lumifx/src/features/tales/tale.dart';
import 'package:lumifx/src/features/tales/tale_maker_screen.dart';
import 'package:lumifx/src/features/paths/path_story_screen.dart';
import 'package:lumifx/src/features/playlists/playlist.dart';
import 'package:lumifx/src/features/routines/kid_routine.dart';
import 'package:lumifx/src/features/routines/routines_screen.dart';
import 'package:lumifx/src/features/routines/weekly_report_screen.dart';
import 'package:lumifx/src/features/routines/star_shop_screen.dart';
import 'package:lumifx/src/features/timers/light_timer.dart';
import 'package:lumifx/src/features/timers/pomodoro_screen.dart';
import 'package:lumifx/src/features/timers/timers_screen.dart';
import 'package:lumifx/src/features/settings/privacy_screen.dart';
import 'package:lumifx/src/features/settings/settings_screen.dart';
import 'package:lumifx/src/features/weather/weather_screen.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/library/sharing.dart';
import 'package:lumifx/src/features/library/story_editor.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_sound_player.dart';
import '../support/fake_background_playback.dart';
import '../support/fake_home_widgets.dart';
import '../support/fake_shortcuts.dart';
import '../support/phone_window.dart';

class _RecordingSpeaker implements Speaker {
  _RecordingSpeaker([this.available = const []]);

  final spoken = <(String, String)>[];
  final styles = <SpeechStyle>[];

  /// The phone's voices, for every language.
  final List<SpeechVoice> available;

  @override
  Future<void> speak(String text, String language,
      {SpeechStyle style = SpeechStyle.call,
      VoidCallback? onStart,
      VoidCallback? onDone}) async {
    spoken.add((text, language));
    styles.add(style);
    onStart?.call();
    onDone?.call();
  }

  @override
  Future<void> prepare(String language) async {}

  @override
  Duration get startDelay => const Duration(milliseconds: 350);

  @override
  Future<void> stop() async {}

  @override
  Future<List<SpeechVoice>> voices(String language) async =>
      voicesFor(available, language);
}

class _FakeNfc implements NfcWriter {
  _FakeNfc({this.available = true, this.enabled = true});

  final bool available;
  bool enabled;
  final written = <String>[];
  var settingsOpened = false;
  Completer<NfcWriteResult>? waiting;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<NfcWriteResult> write(String uri) {
    written.add(uri);
    return (waiting = Completer<NfcWriteResult>()).future;
  }

  @override
  Future<void> cancel() async => waiting?.complete(NfcWriteResult.cancelled);

  @override
  Future<void> openSettings() async => settingsOpened = true;
}

class _FakeNotificationLights implements NotificationLightsPlatform {
  var access = false;
  var accessAsked = false;
  final configured = <Map<String, Object?>?>[];

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => accessAsked = true;

  @override
  Future<List<InstalledApp>> apps() async => const [
        InstalledApp(package: 'com.ring', label: 'Ring'),
        InstalledApp(package: 'com.whatsapp', label: 'WhatsApp'),
      ];

  @override
  Future<void> configure(Map<String, Object?>? config) async =>
      configured.add(config);

  @override
  Future<bool> test(Map<String, double> xy) async => true;
}

class _FakeLiveActivity implements LiveActivity {
  @override
  bool get isSupported => true;

  int ended = 0;

  @override
  Future<bool> update(LiveActivityState state) async => true;

  @override
  Future<void> end() async => ended++;
}

class _FakeDiscovery implements BridgeDiscovery {
  @override
  Stream<HueBridgeInfo> discover({Duration timeout = Duration.zero}) =>
      Stream.value(
        const HueBridgeInfo(id: '001788fffe123456', host: '10.0.0.9'),
      );
}

/// Preferences of a user who has already seen the flashing-lights warning.
PreferencesController _warnedPreferences() =>
    PreferencesController(store: InMemoryKeyValueStore())
      ..setFlashWarningShown(true);

/// Hands back the same photo every time.
class _FakePhotoPicker implements PhotoPicker {
  _FakePhotoPicker(this.photo);

  final Uint8List? photo;
  final asked = <PhotoSource>[];

  @override
  Future<Uint8List?> pick(PhotoSource source, {double side = 512}) async {
    asked.add(source);
    if (photo == null) {
      throw const PhotoUnavailable('denied');
    }
    return photo;
  }
}

/// The weather of a sunny Milan with rain tomorrow, or no network.
class _FakeWeather implements WeatherService {
  _FakeWeather({this.online = true});

  bool online;
  final searches = <(String, String)>[];

  @override
  Future<List<WeatherPlace>> search(String name,
      {String language = 'en'}) async {
    searches.add((name, language));
    if (!online) {
      throw const WeatherUnavailable('offline');
    }
    return const [
      WeatherPlace(
          name: 'Milan',
          region: 'Lombardy',
          country: 'Italy',
          latitude: 45.46,
          longitude: 9.19),
    ];
  }

  @override
  Future<WeatherReport> forecast(WeatherPlace place) async {
    if (!online) {
      throw const WeatherUnavailable('offline');
    }
    return const WeatherReport(
      now: WeatherReading(kind: WeatherKind.clear, temperature: 21.4),
      tomorrow:
          WeatherReading(kind: WeatherKind.rain, temperature: 18, low: 12),
    );
  }
}

Future<void> _pumpApp(
  WidgetTester tester, {
  PhotoPicker photos = const NoPhotoPicker(),
  AudioInput? audioInput,
  WeatherService weather = const NoWeatherService(),
  DateTime Function()? clock,
  Speaker speaker = const NoSpeaker(),
  NfcWriter nfc = const NoNfcWriter(),
  NotificationLightsPlatform notificationLights = const NoNotificationLights(),
  LiveActivity liveActivity = const NoLiveActivity(),
  SoundPlayer? sound,
}) async {
  final bridge = BridgeController(store: InMemoryCredentialStore());
  await tester.runAsync(bridge.initialize);
  // Loaded as on a phone (links wait for that), past the welcome pages.
  final preferences = PreferencesController(store: InMemoryKeyValueStore());
  // In the test's own zone: the store answers at once, and later writes
  // must chain onto futures of this zone to complete in fake time.
  await preferences.setOnboardingDone();
  await preferences.load();
  await tester.pumpWidget(
    LumiFxApp(
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: audioInput ?? FakeAudioInput(),
      photos: photos,
      weather: weather,
      // A fixed time, so nothing depends on when the tests run (the home
      // suggests a routine in the morning and the ritual at night).
      clock: clock ?? () => DateTime(2026, 6, 15, 12),
      speaker: speaker,
      nfc: nfc,
      notificationLights: notificationLights,
      liveActivity: liveActivity,
      sound: sound ?? const NoSoundPlayer(),
    ),
  );
}

void main() {
  usePhoneWindow();
  _tabletTests();
  _auditTests();

  testWidgets('home offers bridge setup and the kinds of experience',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('Connect your Hue Bridge'), findsOneWidget);
    expect(find.text('Scenes'), findsOneWidget);
    expect(find.text('Stories'), findsOneWidget);
    expect(find.text('Light shows'), findsOneWidget);
    expect(find.text('Interactive'), findsOneWidget);
  });

  testWidgets('a light show plays with its music, and all in a concert',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    await preferences.setSoundOn(false);
    await tester.ensureVisible(find.text('Light shows'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light shows'));
    await tester.pumpAndSettle();
    // Without sounds a show is half a show: one switch away.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(preferences.soundOn, isTrue);
    expect(find.byType(Switch), findsNothing);

    await tester.scrollUntilVisible(find.text('Can-can'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Can-can'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Can-can'));
    await tester.pumpAndSettle();
    expect(sound.prepared, ['tune can_can'], reason: 'ready before Play');
    expect(find.text('Speed'), findsNothing, reason: 'the music sets the pace');
    final playback =
        AppScope.of(tester.element(find.byType(EffectPlayerScreen))).playback;
    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(playback.isPlaying, isTrue);
    expect(sound.playing!.melody!.id, 'can_can');
    // At its end it stops by itself, without a word.
    playback.player!.advance(playback.effect.cycleLength);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(playback.isPlaying, isFalse);
    expect(find.byType(SnackBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Concert'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Concert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concert'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(playback.playlist?.name, 'Concert');
    expect(playback.effect.id, 'show_mountain_king');
    expect(find.textContaining('Concert'), findsWidgets);
    await tester.tap(find.byTooltip('Next effect'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(playback.effect.id, 'show_gymnopedie');
    await tester.runAsync(playback.stop);
    await tester.pumpAndSettle();
  });

  testWidgets('a story can be previewed without a bridge', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    expect(find.text('Emerald Trickster'), findsOneWidget);

    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    expect(find.text('Preview only'), findsOneWidget);
    expect(find.text('Lamp 1'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);

    // Leave the screen so the player stops its timer.
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('a story shows its words to read along, and can hide them',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    const opening = 'Shh… something small and green is hiding in this room.';
    expect(find.text(opening), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(opening), findsOneWidget, reason: 'the story begins');

    await _showInPlayer(tester, find.text('Read-along'));
    await tester.tap(find.text('Read-along'));
    await tester.pump();

    await tester.drag(find.text('Read-along'), const Offset(0, 1200));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pause'), findsOneWidget, reason: 'back at the top');
    expect(find.text(opening), findsNothing);
    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('TV Sync explains itself and a missing camera', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('TV Sync'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.ensureVisible(find.text('TV Sync'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TV Sync'));
    await tester.pumpAndSettle();
    expect(find.textContaining('point the camera at the TV'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('The camera could not be started.'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget, reason: 'nothing plays');
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('bedtime starts a calm story with its words, then glows',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('Bedtime'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Bedtime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bedtime'));
    await tester.pumpAndSettle();
    expect(find.text('Sleeping Dragon'), findsOneWidget);
    // Nothing that flashes is offered at bedtime.
    await tester.tap(find.text('Sleeping Dragon'));
    await tester.pumpAndSettle();
    expect(find.text('Haunted Manor'), findsNothing);
    // The stories to fall asleep to are at the top of the list.
    await tester.scrollUntilVisible(find.text('Counting Sheep'), -200,
        scrollable: find.byType(Scrollable).last);
    expect(tester.getTopLeft(find.text('Counting Sheep')).dy,
        lessThan(tester.getTopLeft(find.text('Enchanted Fairy')).dy));
    await tester.scrollUntilVisible(find.text('Silent Snowfall'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Silent Snowfall').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 min').first);
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Start bedtime'), 200);
    await tester.tap(find.text('Start bedtime'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Silent Snowfall'), findsOneWidget, reason: 'player');
    expect(find.text('Outside, the world is quiet.'), findsOneWidget);
    expect(find.textContaining('night glow at'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('a light timer counts down on screen and can be stopped',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    await tester.scrollUntilVisible(
      find.text('Light timers'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Light timers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light timers'));
    await tester.pumpAndSettle();
    expect(find.text('Brush your teeth'), findsOneWidget);
    expect(find.text('2 min'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Start').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining(RegExp(r'^[12]:\d\d$')), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(sound.playing?.melody?.id, 'twinkle',
        reason: 'a tune while brushing');

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Timer stopped'), findsOneWidget);
    expect(find.text("Time's up!"), findsNothing, reason: 'it is not');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Brush your teeth'), findsOneWidget);
  });

  Future<void> openBirthday(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Parties and games'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Parties and games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parties and games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Birthday party'));
    await tester.pumpAndSettle();
  }

  testWidgets('a birthday: candles, a wish, blow them out, a party',
      (tester) async {
    await _pumpApp(tester);
    await openBirthday(tester);
    await tester.enterText(find.byType(TextField).first, 'Anna');
    await tester.enterText(find.byType(TextField).last, '7');
    await tester.tap(find.text('Light the candles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Happy birthday, Anna!'), findsWidgets);
    expect(find.text('Blow out the candles'), findsOneWidget);

    await tester.tap(find.text('Blow out the candles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Whoosh! The candles are out.'), findsOneWidget);

    // The party plays once, then the lights go back.
    final playback =
        AppScope.of(tester.element(find.byType(BirthdayScreen))).playback;
    playback.player!.advance(const Duration(seconds: 31));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('7 years old today!'), findsOneWidget);
    expect(find.text('Again!'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Birthday party'), findsOneWidget);
  });

  testWidgets('leaving with the candles lit puts them out', (tester) async {
    await _pumpApp(tester);
    await openBirthday(tester);
    await tester.tap(find.text('Light the candles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(BirthdayScreen))).playback;
    expect(playback.isPlaying, isTrue);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    expect(playback.status, PlaybackStatus.idle);
  });

  testWidgets('blowing on the phone blows the candles out', (tester) async {
    final random = math.Random(3);
    final blow = Uint8List(44100 * 2);
    final data = ByteData.sublistView(blow);
    for (var i = 0; i < 44100; i++) {
      data.setInt16(i * 2, random.nextInt(50000) - 25000, Endian.little);
    }
    final microphone = FakeAudioInput(pcm: blow);
    await _pumpApp(tester, audioInput: microphone);
    await openBirthday(tester);
    await tester.tap(find.text('Light the candles'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Happy birthday!'), findsWidgets);

    await tester.tap(find.text('Blow on the phone'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Whoosh! The candles are out.'), findsOneWidget);
    expect(microphone.stopped, isTrue, reason: 'it stops listening');
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('a light game shows its calls and ends with a cheer',
      (tester) async {
    await _pumpApp(tester);
    await openBirthday(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Red light, green light'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Red light, green light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red light, green light'));
    await tester.pumpAndSettle();
    expect(find.textContaining('freeze on red'), findsOneWidget);
    expect(find.text('Say the calls out loud'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Green light: go!'), findsOneWidget);

    final playback =
        AppScope.of(tester.element(find.byType(GameScreen))).playback;
    final plan = GamePlan.of(playback.effect)!;
    final stop = plan.phases.firstWhere((p) => p.cue == GameCue.stop);
    playback.player!.advance(Duration(seconds: stop.at) -
        playback.player!.position +
        const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Red light: stop!'), findsOneWidget);

    playback.player!.advance(plan.length);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Game over! Well played!'), findsOneWidget);
    expect(find.text('Play again'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  Future<void> openWeather(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Weather lights'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Weather lights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weather lights'));
    await tester.pumpAndSettle();
  }

  testWidgets('weather lights: a city, the weather, on the lamps',
      (tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'GB');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final weather = _FakeWeather();
    await _pumpApp(tester, weather: weather);
    await openWeather(tester);
    expect(find.textContaining('Open-Meteo.com'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Mil');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(weather.searches, [('Mil', 'en')]);
    await tester.tap(find.text('Milan, Lombardy, Italy'));
    await tester.pumpAndSettle();

    expect(find.text('Now'), findsOneWidget);
    expect(find.text('Clear sky'), findsOneWidget);
    expect(find.text('21°'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Rain'), findsOneWidget);
    expect(find.text('18° / 12°'), findsOneWidget);

    await tester.tap(find.text('Show on the lights').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(WeatherScreen))).playback;
    expect(playback.effect.name, 'Weather in Milan');
    expect(playback.isPlaying, isTrue);
    // Its player, from the mini player, offers no favourite star.
    await tester.tap(find.descendant(
        of: find.byType(MiniPlayer), matching: find.text('Weather in Milan')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Weather in Milan'), findsWidgets);
    expect(find.byTooltip('Add to favorites'), findsNothing);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await playback.stop();
    await tester.pump(const Duration(seconds: 2));

    // Remembered, and can be changed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openWeather(tester);
    expect(find.text('Milan, Lombardy, Italy'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('weather lights say so when offline', (tester) async {
    final weather = _FakeWeather(online: false);
    await _pumpApp(tester, weather: weather);
    await openWeather(tester);
    await tester.enterText(find.byType(TextField), 'Milan');
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't get the weather"), findsOneWidget);
  });

  testWidgets('light memory: watch, repeat, a wrong colour ends the game',
      (tester) async {
    await _pumpApp(tester);
    await openBirthday(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Light memory'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Light memory'), findsOneWidget);
    // The same draw as the screen's, to know the colours.
    final expected = SimonGame(math.Random(3));
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const SimonScreen(seed: 3))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Watch the lights…'), findsOneWidget);

    Future<void> watch(int colours) async {
      for (var i = 0; i < colours * 3 + 3; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    String name(SimonColor color) => switch (color) {
          SimonColor.red => 'Red',
          SimonColor.green => 'Green',
          SimonColor.blue => 'Blue',
          SimonColor.yellow => 'Yellow',
        };

    expected.nextRound();
    await watch(1);
    expect(find.text('Your turn!'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(name(expected.sequence[0])));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Round 2'), findsOneWidget);

    expected.nextRound();
    await watch(2);
    expect(find.text('Your turn!'), findsOneWidget);
    final wrong =
        SimonColor.values.firstWhere((c) => c != expected.sequence[0]);
    await tester.tap(find.bySemanticsLabel(name(wrong)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Oops! You remembered 1 round.'), findsOneWidget);
    expect(find.text('New record!'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('calm breathing: choose, breathe with the circle, done',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('Calm breathing'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Calm breathing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calm breathing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Square breathing'));
    await tester.tap(find.text('1 min'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Start'), 100,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Breathe in…'), findsOneWidget);
    expect(find.text('1:04'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(BreathingScreen))).playback;
    playback.player!.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Hold…'), findsOneWidget);
    expect(find.text('0:59'), findsOneWidget);

    playback.player!.advance(const Duration(seconds: 64));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Well done'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('a pomodoro shows the round and the time left', (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('Light timers'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Light timers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light timers'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('2 rounds'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('2 rounds'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 rounds'));
    await tester.pump();
    await tester.tap(find.descendant(
        of: find.ancestor(
            of: find.text('Pomodoro'), matching: find.byType(ListTile)),
        matching: find.text('Start')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Focus: round 1 of 2'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^2[45]:\d\d$')), findsOneWidget);

    final playback =
        AppScope.of(tester.element(find.byType(PomodoroRunningScreen)))
            .playback;
    playback.player!.advance(const Duration(minutes: 25));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Break: stretch and drink some water'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Timer stopped'), findsOneWidget);
    expect(find.text('Well done, all rounds finished!'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('a choose-your-path story waits for the choice and follows it',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose your path'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The Lost Star'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('A little star has slipped'), findsOneWidget);
    expect(find.text('The quiet lake'), findsNothing);

    final playback =
        AppScope.of(tester.element(find.byType(PathStoryScreen))).playback;
    playback.player!.advance(const Duration(seconds: 18));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('The dark forest'), findsOneWidget);
    await tester.tap(find.text('The quiet lake'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('At the lake'), findsOneWidget);

    playback.player!.advance(const Duration(seconds: 18));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Ask the frog'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('The frog croaks'), findsOneWidget);

    // The ending plays once, then the lights go back.
    playback.player!.advance(const Duration(seconds: 21));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('The end'), findsOneWidget);
    expect(find.text('Try another path'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  Future<void> openFun(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Parties and games'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Parties and games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parties and games'));
    await tester.pumpAndSettle();
  }

  testWidgets('the advent calendar opens today\'s door, not tomorrow\'s',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 12, 5, 18));
    await openFun(tester);
    await tester.scrollUntilVisible(find.text('Advent calendar'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Advent calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advent calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Day 6'));
    await tester.pump();
    expect(
        find.textContaining('This door opens on December 6'), findsOneWidget);
    // The message leaves the windows it covers.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Day 5'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Day 5'), findsWidgets);
    final playback =
        AppScope.of(tester.element(find.byType(AdventScreen))).playback;
    expect(playback.effect.name, 'Day 5');
    playback.player!.advance(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('The northern lights are glowing!'), findsOneWidget);
    await playback.stop();
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a countdown counts the sleeps and shows them on the lights',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 10, 16, 9));
    await openFun(tester);
    await tester.scrollUntilVisible(find.text('How many sleeps?'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('How many sleeps?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How many sleeps?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No countdowns yet'), findsOneWidget);
    await tester.tap(find.text('New countdown'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Grandma');
    await tester.pump();
    // A week ahead by default.
    expect(find.text('October 23, 2026'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('7 sleeps to Grandma!'), findsOneWidget);

    await tester.tap(find.byTooltip('Show on the lights'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(CountdownsScreen))).playback;
    expect(playback.effect.name, '7 sleeps to Grandma!');
    await playback.stop();
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Grandma"?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('7 sleeps to Grandma!'), findsNothing);
  });

  testWidgets('the next countdown comes first, the past ones last',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 10, 16, 9));
    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    for (final (name, month, day) in const [
      ('Recital', 10, 2),
      ('Christmas', 12, 25),
      ('Grandma', 10, 20),
      ('First tooth', 10, 9),
    ]) {
      await preferences.saveCountdown(
          Countdown(id: name, name: name, date: DateTime(2026, month, day)));
    }
    await openFun(tester);
    await tester.ensureVisible(find.text('How many sleeps?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How many sleeps?'));
    await tester.pumpAndSettle();
    double height(Finder text) => tester.getSize(text).height;
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(
        top('4 sleeps to Grandma!'), lessThan(top('70 sleeps to Christmas!')));
    // The sleeps left, larger for the next one.
    expect(height(find.text('4')), greaterThan(height(find.text('70'))));
    await tester.scrollUntilVisible(find.text('Recital'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(top('First tooth'), lessThan(top('Recital')));
    // Only the days to come can be shown on the lights.
    expect(
        find.descendant(
            of: find.ancestor(
                of: find.text('Recital'), matching: find.byType(Card)),
            matching: find.byTooltip('Show on the lights')),
        findsNothing);
  });

  testWidgets('the advent calendar counts the nights to Christmas',
      (tester) async {
    for (final (month, day, words) in const [
      (11, 30, '25 nights to Christmas'),
      (12, 11, '14 nights to Christmas'),
      (12, 24, '1 night to Christmas'),
      (12, 25, null),
    ]) {
      await _pumpApp(tester, clock: () => DateTime(2026, month, day, 18));
      unawaited(tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute<void>(builder: (_) => const AdventScreen())));
      await tester.pumpAndSettle();
      expect(find.textContaining('to Christmas'),
          words == null ? findsNothing : findsOneWidget,
          reason: '$month/$day');
      if (words != null) {
        expect(find.text(words), findsOneWidget);
      }
      for (var window = 1; window <= 24; window++) {
        expect(find.bySemanticsLabel('Day $window'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  Future<void> answerGrownUpSum(WidgetTester tester,
      {bool right = true}) async {
    final question = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.contains(' + '));
    final match = RegExp(r'(\d+) \+ (\d+)').firstMatch(question)!;
    final sum = int.parse(match[1]!) + int.parse(match[2]!);
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        '${right ? sum : sum + 1}');
    await tester.tap(find.widgetWithText(FilledButton, 'Exit'));
    await tester.pumpAndSettle();
  }

  testWidgets('kids mode: big buttons, no way out without a grown-up',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Kids mode'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Kids mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kids mode'));
    await tester.pumpAndSettle();
    // Flashing effects cannot be chosen.
    for (var i = 0;
        i < 20 && find.text('Has flashes: not offered').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('Has flashes: not offered'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Start kids mode'), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Start kids mode'));
    await tester.pumpAndSettle();
    expect(find.byType(KidsModeScreen), findsOneWidget);

    await tester.tap(find
        .descendant(of: find.byType(GridView), matching: find.byType(InkWell))
        .first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(KidsModeScreen))).playback;
    expect(playback.isPlaying, isTrue);
    expect(find.byType(MiniPlayer), findsNothing);

    // Back does nothing.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(KidsModeScreen), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(playback.isPlaying, isFalse);

    await tester.tap(find.byTooltip('Grown-ups: exit'));
    await tester.pumpAndSettle();
    await answerGrownUpSum(tester, right: false);
    expect(find.text("That's not right."), findsOneWidget);
    // Another sum, after a moment.
    await tester.pump(const Duration(seconds: 3));
    await answerGrownUpSum(tester);
    expect(find.byType(KidsModeScreen), findsNothing);
    expect(
        AppScope.of(tester.element(find.byType(KidsSetupScreen)))
            .preferences
            .kidsLocked,
        isFalse);
  });

  testWidgets('kids mode is still on when LumiFX opens again', (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.setKidsLocked(true);
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(KidsModeScreen), findsOneWidget);
  });

  testWidgets('kids mode offers the games a grown-up kept', (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.setKidsLocked(true);
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Count the lights'), findsOneWidget);
    expect(find.text('Colours in another language'), findsOneWidget);
    expect(find.text('Light memory'), findsOneWidget);
    expect(find.text('Calm breathing'), findsOneWidget);

    await tester.tap(find.text('Light piano'));
    await tester.pumpAndSettle();
    expect(find.byType(LightPianoScreen), findsOneWidget);
    await tester.tap(find.text('E'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MiniPlayer), findsNothing,
        reason: 'no way to the player from a kids mode game');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(KidsModeScreen), findsOneWidget);

    await preferences.setKidsActivities(['counting']);
    await tester.pumpAndSettle();
    expect(find.text('Count the lights'), findsOneWidget);
    expect(find.text('Light piano'), findsNothing);
  });

  testWidgets('the mini-player leads back to a timer or a game screen',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('Light timers'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Light timers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light timers'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TimerRunningScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.descendant(
        of: find.byType(MiniPlayer), matching: find.text('Brush your teeth')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TimerRunningScreen), findsOneWidget);
    expect(find.textContaining(RegExp(r'^[12]:\d\d$')), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    // Back on the home, where the mini-player was tapped.
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await openBirthday(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Statues'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Statues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.descendant(
        of: find.byType(MiniPlayer), matching: find.text('Statues')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Dance!'), findsOneWidget,
        reason: 'the running game, not its rules');
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the home suggests the morning routine and the bedtime ritual',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 6, 15, 7, 30));
    expect(find.text('Good morning! Ready for the morning routine?'),
        findsOneWidget);
    await tester.tap(find.text('Good morning! Ready for the morning routine?'));
    await tester.pumpAndSettle();
    expect(find.byType(RoutineScreen), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('in the evening the home suggests the ritual, at noon nothing',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 6, 15, 19, 45));
    expect(find.text("It's nearly bedtime: start the ritual?"), findsOneWidget);
    await tester.tap(find.text("It's nearly bedtime: start the ritual?"));
    await tester.pumpAndSettle();
    expect(find.byType(BedtimeRitualScreen), findsOneWidget);

    await _pumpApp(tester);
    expect(find.text("It's nearly bedtime: start the ritual?"), findsNothing);
    expect(find.text('Good morning! Ready for the morning routine?'),
        findsNothing);
  });

  testWidgets('a picture routine fills the lamps and earns a star',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 10, 18, 7, 30));
    await tester.scrollUntilVisible(find.text('Morning and evening'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Morning and evening'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Morning and evening'));
    await tester.pumpAndSettle();
    expect(find.text('No stars yet'), findsOneWidget);

    // Only two steps, chosen by a grown-up.
    await tester.tap(find.byTooltip('Choose the steps').first);
    await tester.pumpAndSettle();
    for (final step in [
      'Wash your face',
      'Get dressed',
      'Breakfast',
      'Shoes and backpack',
    ]) {
      await tester.tap(find.text(step));
      await tester.pump();
    }
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('0 of 2 done'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;
    expect(playback.isPlaying, isTrue);

    await tester.tap(find.bySemanticsLabel('Get up'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1 of 2 done'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Brush your teeth'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Well done! You earned a star!'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('1 star'), findsOneWidget);
    // Next to the morning routine, and in the week.
    expect(find.byIcon(Icons.star), findsNWidgets(2));
  });

  testWidgets('brushing teeth in a routine runs the two-minute timer',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const RoutineScreen(routine: KidRoutine.morning))));
    await tester.pumpAndSettle();
    expect(find.text('0 of 6 done'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;
    // A screen reader can tick a step too.
    expect(
        tester
            .getSemantics(find.bySemanticsLabel('Get up'))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue);
    // A sleep timer set before waits while the timer runs.
    playback.setSleepTimer(const Duration(minutes: 30));

    await tester.tap(find.byTooltip('Two-minute timer'));
    await tester.pump();
    // One timer at a time: the button goes as soon as it is tapped.
    expect(find.byTooltip('Two-minute timer'), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TimerRunningScreen), findsOneWidget);
    expect(sound.playing?.melody?.id, 'twinkle');
    expect(playback.sleepTimer, isNull);

    // The time is up: the step is done.
    playback.player!.advance(playback.effect.cycleLength);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text("Time's up!"), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 6 done'), findsOneWidget);
    expect(find.byTooltip('Two-minute timer'), findsNothing);
    expect(playback.sleepTimer, const Duration(minutes: 30));
    playback.setSleepTimer(null);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('tidying up in a routine runs the ten-minute timer',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const RoutineScreen(routine: KidRoutine.evening))));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;
    await tester.scrollUntilVisible(
        find.byTooltip('Ten-minute tidy-up timer'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Ten-minute tidy-up timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(TimerRunningScreen), findsOneWidget);
    expect(playback.effect.id, LightTimer.tidyUp.effect(name: 'x').id);
    playback.player!.advance(playback.effect.cycleLength);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 6 done'), findsOneWidget);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('story time in a routine ticks when the story is told',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const RoutineScreen(routine: KidRoutine.evening))));
    await tester.pumpAndSettle();
    expect(find.text('0 of 6 done'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;

    await tester.scrollUntilVisible(find.byTooltip('Make up a story'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Make up a story'));
    await tester.pumpAndSettle();
    expect(find.byType(TaleMakerScreen), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tell the story'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Tell the story'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Tale.of(playback.effect), isNotNull);
    playback.player!.advance(playback.effect.cycleLength);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The end'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 of 6 done'), findsOneWidget);
    expect(find.byTooltip('Make up a story'), findsNothing);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('a lullaby plays its tune and then fades the lights out',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Lullabies'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Lullabies'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lullabies'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Just once'));
    await tester.pump();
    await tester.tap(find.text("Brahms's Lullaby"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(MusicBoxScreen))).playback;
    expect(playback.isPlaying, isTrue);
    expect(playback.soundscape.melody?.id, 'brahms');
    expect(playback.soundscape.melodyTimes, 1);
    expect(find.byTooltip('Stop'), findsOneWidget);
    // At the end of the tune the lights fade out, then switch off.
    playback.player!.advance(playback.effect.cycleLength);
    await tester.pump(const Duration(milliseconds: 600));
    expect(playback.isFadingOut, isTrue);
    await tester.pump(const Duration(seconds: 21));
    await tester.pump(const Duration(seconds: 2));
    expect(playback.isPlaying, isFalse);
  });

  testWidgets('the story maker tells the story the child chose',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Story maker'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Story maker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Story maker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Owl'));
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Momo'), findsOneWidget,
        reason: 'the hero brings its own name');
    await tester.enterText(find.byType(TextField), 'Sofia');
    await tester.tap(find.text('Kitten'));
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Sofia'), findsOneWidget,
        reason: 'a name the child typed stays');
    for (final choice in ['Cloud castle', 'A treasure map', 'Tell the story']) {
      await tester.scrollUntilVisible(find.text(choice), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text(choice));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(TaleMakerScreen))).playback;
    expect(playback.isPlaying, isTrue);
    expect(playback.effect.name, 'The story of Sofia');
    expect(find.textContaining('Once upon a time there was Sofia, a curious'),
        findsOneWidget);
    playback.player!.advance(const Duration(seconds: 31));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Sofia follows the map'), findsOneWidget);
    playback.player!.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The end'), findsOneWidget);
    await tester.tap(find.text('Save to My stories'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved in My stories'), findsOneWidget);
    final saved = AppScope.of(tester.element(find.byType(TaleMakerScreen)))
        .preferences
        .userStories
        .single;
    expect(saved.name, 'The story of Sofia');
    expect(saved.narration.first.$2, startsWith('Once upon a time'));
    await tester.tap(find.text('Another story'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(playback.isPlaying, isTrue);
    expect(playback.effect.name, 'The story of Sofia');
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('counting the lights: the blinks, the number, the voice',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    await tester.scrollUntilVisible(find.text('Parties and games'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Parties and games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parties and games'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Colours in another language'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Count the lights'), findsOneWidget);

    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const CountingScreen(seed: 7))));
    await tester.pumpAndSettle();
    final target = (CountingGame(math.Random(7))..next()).target;
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Watch and count…'), findsOneWidget);
    // The answers wait until the blinks are over.
    await tester.tap(find.text('1'));
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('How many?'), findsOneWidget);
    final wrong = target == 1 ? 2 : 1;
    await tester.tap(find.text('$wrong'));
    await tester.pump();
    expect(find.text("Not quite: let's count again"), findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
    await tester.tap(find.text('$target'));
    await tester.pump();
    expect(find.text('Yes, $target!'), findsOneWidget);
    expect(find.textContaining('One right answer'), findsOneWidget);
    expect(find.textContaining('New record!'), findsOneWidget);
    expect(
        AppScope.of(tester.element(find.byType(CountingScreen)))
            .preferences
            .countingBest,
        1);
    expect(speaker.spoken.last, ('$target', 'en-US'));
    final playback =
        AppScope.of(tester.element(find.byType(CountingScreen))).playback;
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 2));
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the colours are said in the language to learn', (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const ColourWordsScreen(seed: 3))));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(ColourWordsScreen))).playback;
    // English speakers start with Spanish.
    expect(find.text('rojo'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Next colour'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Next colour'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('naranja'), findsOneWidget);
    expect(speaker.spoken.last, ('naranja', 'es-ES'));
    expect(LearnColour.of(playback.effect), LearnColour.orange);

    await tester.scrollUntilVisible(find.text('Italiano'), -200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Italiano'));
    await tester.pump();
    expect(find.text('arancione'), findsOneWidget);
    expect(speaker.spoken.last, ('arancione', 'it-IT'));
    expect(
        AppScope.of(tester.element(find.byType(ColourWordsScreen)))
            .preferences
            .learnLanguage,
        'it',
        reason: 'chosen again next time');

    await tester.tap(find.text('Quiz'));
    await tester.pump();
    final quiz = ColourQuiz(math.Random(3))..next();
    expect(speaker.spoken.last, (quiz.target.word('it'), 'it-IT'));
    expect(find.text('Which colour is it?'), findsOneWidget);
    final wrong = quiz.choices.firstWhere((c) => c != quiz.target);
    await tester.scrollUntilVisible(
        find.bySemanticsLabel(wrong.word('en')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.bySemanticsLabel(wrong.word('en')));
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(quiz.target.word('en')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Well done!'), findsOneWidget);
    expect(LearnColour.of(playback.effect), quiz.target);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Which colour is it?'), findsOneWidget,
        reason: 'then the next word');
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('two paints mix on the lamps, then the quiz', (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const ColourMixingScreen(seed: 5))));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(ColourMixingScreen))).playback;
    expect(find.text('Pick a paint'), findsOneWidget);
    await tester.tap(find.text('yellow'));
    await tester.pump();
    expect(find.text('Now pick one to mix it with'), findsOneWidget);
    // White makes no colour with yellow.
    await tester.tap(find.text('white'));
    await tester.pump();
    expect(find.text('Now pick one to mix it with'), findsOneWidget);
    await tester.tap(find.text('blue'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('yellow + blue = green'), findsOneWidget);
    expect(
        ColourMix.of(playback.effect), (LearnColour.yellow, LearnColour.blue));
    await tester.pump(const Duration(seconds: 4));
    expect(speaker.spoken.last, ('green', 'en-US'));

    // The mini-player leads back here.
    expect(
        (routeForPlaying(playback.effect) as MaterialPageRoute<void>)
            .builder(tester.element(find.byType(ColourMixingScreen))),
        isA<ColourMixingScreen>());

    await tester.tap(find.text('Quiz'));
    await tester.pump();
    final quiz = MixQuiz(math.Random(5))..next();
    final (a, b) = quiz.paints;
    expect(find.text('What do ${a.word('en')} and ${b.word('en')} make?'),
        findsOneWidget);
    // The two paints are shown, not faded as if they could not be used.
    expect(
        tester
            .widget<Opacity>(find
                .ancestor(
                    of: find.text(a.word('en')), matching: find.byType(Opacity))
                .first)
            .opacity,
        1);
    final wrong = quiz.choices.firstWhere((c) => c != quiz.target);
    await tester.tap(find.text(wrong.word('en')));
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text(quiz.target.word('en')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Well done!'), findsOneWidget);
    expect(ColourMix.of(playback.effect), (a, b));
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Well done!'), findsNothing, reason: 'then the next pair');
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the family quiz: teams buzz, the grown-up judges, a winner',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const FamilyQuizScreen(seed: 3))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start the quiz'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Start the quiz'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Question 1 of 10'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(FamilyQuizScreen))).playback;
    expect(playback.status, PlaybackStatus.playing);

    await tester.tap(find.bySemanticsLabel('Team red!'));
    await tester.pump();
    expect(speaker.spoken.last.$1, 'Team red!');
    expect(find.textContaining('Answer: '), findsOneWidget);
    await tester.tap(find.text('Wrong'));
    await tester.pump();
    final said = speaker.spoken.length;
    await tester.tap(find.bySemanticsLabel('Team red!'));
    await tester.pump();
    expect(speaker.spoken, hasLength(said),
        reason: 'red is out for this question');
    await tester.tap(find.bySemanticsLabel('Team blue!'));
    await tester.pump();
    await tester.tap(find.text('Right'));
    await tester.tap(find.text('Right'));
    await tester.pump();
    expect(find.text('2'), findsNothing, reason: 'one point, not two');
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('Question 2 of 10'), findsOneWidget);

    for (var i = 2; i <= 10; i++) {
      await tester.tap(find.text('Next question'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Team blue wins!'), findsOneWidget);
    expect(speaker.spoken.last.$1, 'Team blue wins!');
    expect(playback.effect.id, FamilyQuiz.winner('', LearnColour.blue).id);
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('the tooth fairy comes at dawn and leaves a magic star',
      (tester) async {
    var now = DateTime(2026, 6, 15, 20);
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, clock: () => now, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const ToothFairyScreen())));
    await tester.pumpAndSettle();
    final scope = AppScope.of(tester.element(find.byType(ToothFairyScreen)));
    await tester.tap(find.text('The fairy will come tonight'));
    await tester.pumpAndSettle();
    expect(scope.preferences.toothFairy?.at, DateTime(2026, 6, 16, 6));
    expect(find.text('The fairy is coming at 6:00 AM'), findsOneWidget);

    // The next morning.
    now = DateTime(2026, 6, 16, 7, 30);
    await tester.pageBack();
    await tester.pumpAndSettle();
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const ToothFairyScreen())));
    await tester.pumpAndSettle();
    expect(find.text('The tooth fairy came!'), findsOneWidget);
    await tester.tap(find.text('Read her message'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(speaker.spoken.last.$1, startsWith('Dear friend, thank you'));
    expect(scope.preferences.stars, contains('2026-06-16:toothfairy'));
    expect(scope.preferences.toothFairy, isNull);
    expect(scope.playback.effect.id, ToothFairy.id);
    await scope.playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('the weekly report shows the stars and bedtimes of the week',
      (tester) async {
    await _pumpApp(tester, clock: () => DateTime(2026, 10, 28, 9));
    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    preferences
      ..earnStar('2026-10-26:morning')
      ..earnStar('2026-10-27:evening')
      ..earnStar('2026-10-28:morning')
      ..earnStar('2026-10-20:evening')
      ..recordBedtime(DateTime(2026, 10, 26, 21))
      ..recordBedtime(DateTime(2026, 10, 27, 21, 30));
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const WeeklyReportScreen())));
    await tester.pumpAndSettle();
    expect(find.text('3 stars this week'), findsOneWidget);
    expect(find.text('Last week: 1'), findsOneWidget);
    expect(find.text('Routines finished: 3'), findsOneWidget);
    expect(find.text('On average at 9:15 PM'), findsOneWidget);
    expect(find.text('Between 9:00 PM and 9:30 PM'), findsOneWidget);
    expect(find.text('Noted on 2 evenings'), findsOneWidget);
  });

  testWidgets('a tune played on the piano is kept, played back and shared',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const LightPianoScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record'));
    await tester.pump();
    for (final key in ['C', 'E', 'G']) {
      await tester.tap(find.bySemanticsLabel(key).first);
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.tap(find.text('Stop recording'));
    await tester.pump();
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(find.text('Name of your tune'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Keep'));
    await tester.pumpAndSettle();
    final scope = AppScope.of(tester.element(find.byType(LightPianoScreen)));
    expect(scope.preferences.myTunes.single.name, 'My tune 1');
    expect(scope.preferences.myTunes.single.notes, hasLength(3));
    expect(find.text('My tunes'), findsOneWidget);

    sound.calls.clear();
    await tester.tap(find.text('My tune 1'));
    await tester.pump(const Duration(seconds: 2));
    expect(sound.calls.where((c) => c.startsWith('note')), hasLength(3));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('My tune 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Copy link'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await scope.playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('the light farm says each animal and asks who says it',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const FarmScreen(seed: 2))));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Cow'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(FarmScreen))).playback;
    expect(FarmAnimal.of(playback.effect), FarmAnimal.cow);
    expect(speaker.spoken.last.$1, 'The cow says moo!');

    await tester.tap(find.text('Quiz'));
    await tester.pump();
    expect(speaker.spoken.last.$1, startsWith('Who says'));
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('hide and seek counts aloud as the lamps dim, then searches',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const HideAndSeekScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '10'));
    await tester.pump();
    await tester.tap(find.text('Start counting'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final playback =
        AppScope.of(tester.element(find.byType(HideAndSeekScreen))).playback;
    expect(HideAndSeek.countOf(playback.effect), 10);
    expect(speaker.spoken.last.$1, '1');
    playback.player!.advance(const Duration(seconds: 4));
    await tester.pump();
    await tester.pump();
    expect(speaker.spoken.last.$1, '5');
    playback.player!.advance(const Duration(seconds: 6));
    await tester.pump();
    await tester.pump();
    expect(speaker.spoken.last.$1, 'Ready or not, here I come!');
    await tester.tap(find.text('Found everyone!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(speaker.spoken.last.$1, startsWith('Found you all'));
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('the referee shows whose turn it is and rolls a light die',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => BoardGameScreen(random: math.Random(1)))));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '3'));
    await tester.pump();
    await tester.tap(find.text('Start the game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(BoardGameScreen))).playback;
    expect(BoardGame.of(playback.effect)?.player, 0);
    expect(find.text("Red's turn!"), findsOneWidget);
    expect(speaker.spoken.last.$1, "Red's turn!");

    await tester.tap(find.text('Next turn'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(BoardGame.of(playback.effect)?.player, 1);
    expect(speaker.spoken.last.$1, "Blue's turn!");

    // Opened again from the mini-player: still three play.
    await tester.pageBack();
    await tester.pumpAndSettle();
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const BoardGameScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next turn'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(BoardGame.of(playback.effect)?.player, 2, reason: 'not the first');

    await tester.tap(find.text('Roll the die'));
    await tester.pump();
    final rolled = int.parse(speaker.spoken.last.$1);
    expect(rolled, inInclusiveRange(1, 6));
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
  });

  testWidgets('a goal bursts in the team chosen, also from a link',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const GoalScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brazil'));
    await tester.pump();
    await tester.tap(find.text('GOAL!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final scope = AppScope.of(tester.element(find.byType(GoalScreen)));
    expect(Goal.colorsOf(scope.playback.effect), GoalTeam.brazil.colors);
    expect(scope.preferences.goalTeam, 'brazil');
    await scope.playback.stop(restore: false);
    await tester.pump(const Duration(seconds: 1));

    // From a link, as from an NFC sticker: the team chosen last.
    final message = const JSONMethodCodec().encodeMethodCall(
      const MethodCall(
          'pushRouteInformation', {'location': 'lumifx://app/goal'}),
    );
    await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(SystemChannels.navigation.name, message, (_) {});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(Goal.colorsOf(scope.playback.effect), GoalTeam.brazil.colors);
    expect(scope.playback.status, PlaybackStatus.playing);
    await scope.playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('interval training leads the workout in light and voice',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    await tester.scrollUntilVisible(find.text('Interval training'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Interval training'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interval training'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tabata'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, '4'));
    await tester.pump();
    await tester.tap(find.text('Start training'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final playback =
        AppScope.of(tester.element(find.byType(IntervalTrainingScreen)))
            .playback;
    final workout = IntervalWorkout.of(playback.effect)!;
    expect((workout.work.inSeconds, workout.rest.inSeconds, workout.rounds),
        (20, 10, 4));
    expect(find.text('Get ready'), findsOneWidget);

    // Just before the first work: the voice calls it, a moment early.
    playback.player!.advance(const Duration(milliseconds: 9800));
    await tester.pump();
    await tester.pump();
    expect(speaker.spoken.last.$1, 'Work!');
    playback.player!.advance(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(find.text('Round 1 of 4'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Start training'), findsOneWidget);
  });

  testWidgets('tonight\'s moon is named, drawn and shown by the lamps',
      (tester) async {
    final speaker = _RecordingSpeaker();
    // 15 June 2026: a new moon.
    await _pumpApp(tester, speaker: speaker);
    await tester.scrollUntilVisible(find.text('Tonight\'s moon'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Tonight\'s moon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tonight\'s moon'));
    await tester.pumpAndSettle();
    expect(find.text('New moon'), findsOneWidget);
    // Nine in the evening is another moment of the moon in every time zone.
    expect(
        find.textContaining(RegExp(r'^[01]% lit · Full moon in 1[345] days')),
        findsOneWidget);
    await tester.tap(find.text('Show it on the lights'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(MoonScreen))).playback;
    expect(Moon.of(playback.effect), MoonPhase.newMoon);
    expect(speaker.spoken.last.$1, 'Tonight the moon is: New moon.');
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('a feeling colours the room, is said aloud and offers help',
      (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    await tester.scrollUntilVisible(find.text('How do you feel?'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('How do you feel?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How do you feel?'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Angry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(FeelingsScreen))).playback;
    expect(Feeling.of(playback.effect), Feeling.angry);
    expect(playback.status, PlaybackStatus.playing);
    expect(speaker.spoken.last.$1, startsWith('You feel angry'));
    expect(find.text('Breathe together'), findsOneWidget);
    await tester.tap(find.text('Breathe together'));
    await tester.pumpAndSettle();
    expect(find.byType(BreathingScreen), findsOneWidget);
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('the light clock counts down in colour and says when to go',
      (tester) async {
    var now = DateTime(2026, 6, 15, 12);
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, clock: () => now, speaker: speaker);
    await tester.scrollUntilVisible(find.text('Light clock'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Light clock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light clock'));
    await tester.pumpAndSettle();
    // Half an hour from now by default.
    expect(find.text('At 12:30 PM'), findsOneWidget);
    await tester.tap(find.text('Mealtime'));
    await tester.pump();
    await tester.tap(find.text('Start the light clock'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    final playback =
        AppScope.of(tester.element(find.byType(LightClockScreen))).playback;
    expect(LightClock.of(playback.effect)!.at, DateTime(2026, 6, 15, 12, 30));
    expect(find.text('Plenty of time'), findsOneWidget);
    expect(find.text('30 minutes to go'), findsOneWidget);

    now = DateTime(2026, 6, 15, 12, 22);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Nearly time: get ready!'), findsOneWidget);
    expect(speaker.spoken.last.$1,
        'We eat in 8 minutes: time to wash your hands!');

    // The mini-player leads back here.
    expect(
        (routeForPlaying(playback.effect) as MaterialPageRoute<void>)
            .builder(tester.element(find.byType(LightClockScreen))),
        isA<LightClockScreen>());
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Start the light clock'), findsOneWidget);
  });

  testWidgets('the nap light glows amber, then green when the rest is over',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Nap light'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Nap light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nap light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20 min'));
    await tester.pump();
    final playback =
        AppScope.of(tester.element(find.byType(NapLightScreen))).playback;
    // Left by a lullaby earlier: it must not switch the nap light off.
    playback.setSleepTimer(const Duration(minutes: 3));
    await tester.tap(find.text('Start the nap'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(NapLight.restOf(playback.effect), const Duration(minutes: 20));
    expect(playback.sleepTimer, isNull);
    expect(find.text('Rest until the light turns green'), findsOneWidget);
    expect(find.text('Green in 20 minutes'), findsOneWidget);

    playback.player!.advance(const Duration(minutes: 20, seconds: 30));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Green: time to get up!'), findsOneWidget);

    // The mini-player leads back here.
    expect(
        (routeForPlaying(playback.effect) as MaterialPageRoute<void>)
            .builder(tester.element(find.byType(NapLightScreen))),
        isA<NapLightScreen>());
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Start the nap'), findsOneWidget);

    // The rest chosen comes back next time.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nap light'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '20 min'))
            .selected,
        isTrue);
  });

  testWidgets('a sung note lights the room in its colour', (tester) async {
    // One second of a middle C.
    const rate = 44100;
    final sung = ByteData(rate * 2);
    for (var i = 0; i < rate; i++) {
      sung.setInt16(
          i * 2,
          (0.5 * 32767 * math.sin(2 * math.pi * 261.6 * i / rate)).round(),
          Endian.little);
    }
    final microphone = FakeAudioInput(pcm: sung.buffer.asUint8List());
    await _pumpApp(tester, audioInput: microphone);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const SingColourScreen())));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(SingColourScreen))).playback;
    await tester.tap(find.text('Start singing'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(microphone.started, isTrue);
    expect(PitchWatch.isSinging(playback.effect), isTrue);
    expect(find.text('C'), findsOneWidget, reason: 'the note sung');
    expect(find.text('Hold it to make it brighter!'), findsOneWidget);
    // Middle C is halfway up: green, over the night blue.
    final frame = playback.player!.currentFrames.first;
    expect(frame.color.g, greaterThan(frame.color.r));

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(microphone.stopped, isTrue);
    expect(find.text('Start singing'), findsOneWidget);
  });

  testWidgets('a doorbell heard flashes the lights blue', (tester) async {
    // Ding, dong, then quiet.
    const rate = 44100;
    final beeps = ByteData(rate * 6);
    for (var i = 0; i < rate; i++) {
      final note = i < rate * 0.45 ? 880 : 698;
      beeps.setInt16(
          i * 2,
          (0.4 * 32767 * math.sin(2 * math.pi * note * i / rate)).round(),
          Endian.little);
    }
    final microphone = FakeAudioInput(pcm: beeps.buffer.asUint8List());
    await _pumpApp(tester, audioInput: microphone);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const SoundAlertsScreen(screenWake: _NoWake()))));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(SoundAlertsScreen))).playback;
    // What it is not for is always there, and asked the first time.
    final limits = find.textContaining('not a safety system');
    expect(limits, findsOneWidget);
    Future<void> start() async {
      await tester.scrollUntilVisible(find.text('Start listening'), 200,
          scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Start listening'));
      await tester.pumpAndSettle();
    }

    await start();
    expect(find.descendant(of: find.byType(AlertDialog), matching: limits),
        findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(microphone.started, isFalse, reason: 'not accepted');
    await start();
    await tester.tap(find.text('I understand'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AlertDialog), findsNothing);
    expect(microphone.started, isTrue);
    expect(SoundAlert.of(playback.effect), SoundAlert.doorbell);
    expect(find.textContaining('Doorbell at'), findsOneWidget);
    await tester.ensureVisible(find.text('Stop the lights'));
    await tester.pump();
    await tester.tap(find.text('Stop the lights'));
    await tester.pump(const Duration(seconds: 2));
    expect(playback.status, PlaybackStatus.idle);

    await tester.scrollUntilVisible(find.text('Stop'), -200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Listening… the lights will tell you.'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(microphone.stopped, isTrue);
  });

  testWidgets('the guest remote shows its code and QR on the home network',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) =>
                GuestRemoteScreen(address: InternetAddress.loopbackIPv4))));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Code \d{6}$')), findsOneWidget);
    expect(find.textContaining('127.0.0.1:'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.pageBack();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
  });

  testWidgets('family sync shares its code on the home network',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) =>
                FamilySyncScreen(address: InternetAddress.loopbackIPv4))));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Code [2-9A-Z]{10}$')), findsOneWidget);
    await tester.runAsync(() async {
      await tester.pageBack();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
  });

  testWidgets('the noise light turns red when it gets too loud',
      (tester) async {
    // Two seconds of shouting next to the phone.
    const rate = 44100;
    final loud = ByteData(rate * 4);
    for (var i = 0; i < rate * 2; i++) {
      loud.setInt16(
          i * 2,
          (0.5 * 32767 * math.sin(2 * math.pi * 440 * i / rate)).round(),
          Endian.little);
    }
    final microphone = FakeAudioInput(pcm: loud.buffer.asUint8List());
    await _pumpApp(tester, audioInput: microphone);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const NoiseLightScreen())));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(NoiseLightScreen))).playback;

    await tester.tap(find.text('Start listening'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(microphone.started, isTrue);
    expect(NoiseZone.of(playback.effect), NoiseZone.tooLoud);
    expect(find.text('Too loud!'), findsOneWidget);
    expect(find.text('Too loud once'), findsOneWidget);
    expect(find.byType(MiniPlayer), findsNothing,
        reason: 'the noise light plays only on its own screen');

    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(seconds: 2));
    expect(microphone.stopped, isTrue);
    expect(playback.isPlaying, isFalse);
    expect(find.text('Start listening'), findsOneWidget);

    // Something else stopping the lamps stops the listening too.
    await tester.tap(find.text('Start listening'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(microphone.startCount, 2);
    await playback.stop();
    await tester.pump(const Duration(milliseconds: 500));
    expect(microphone.stopped, isTrue);
    expect(find.text('Start listening'), findsOneWidget);

    // So does LumiFX going to the background.
    await tester.tap(find.text('Start listening'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(microphone.startCount, 3);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 1));
    expect(microphone.stopped, isTrue);
    expect(playback.isPlaying, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    // Leaving the screen stops listening, and the lamps.
    await tester.tap(find.text('Start listening'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(microphone.startCount, 4);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(NoiseLightScreen), findsNothing);
    expect(microphone.stopped, isTrue);
    expect(playback.isPlaying, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('the monster spray chases them away and leaves a guardian light',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Monster spray'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Monster spray'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monster spray'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(MonsterSprayScreen))).playback;
    expect(MonsterHunt.isHunting(playback.effect), isTrue);
    expect(find.text('5 monsters left'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Spray!'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('One monster left'), findsOneWidget);
    await tester.tap(find.text('Spray!'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('All gone! The room is safe.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(MonsterHunt.isGuardian(playback.effect), isTrue);
    expect(playback.sleepTimer, const Duration(minutes: 30));
    await tester.tap(find.text('15 min'));
    await tester.pump();
    expect(playback.sleepTimer, const Duration(minutes: 15));
    await playback.stop();
    playback.setSleepTimer(null);
    await tester.pumpAndSettle();
  });

  testWidgets('cinema mode dims for the film and brings the lights back',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Cinema mode'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Cinema mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cinema mode'));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(CinemaScreen))).playback;
    await tester.tap(find.text('Start the film'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Cinema.phaseOf(playback.effect), CinemaPhase.film);
    expect(playback.effect.id, endsWith(':glow'));
    expect(find.text('Enjoy the film'), findsOneWidget);
    await tester.tap(find.text('Soft glow during the film'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(playback.effect.id, endsWith(':dark'));

    await tester.tap(find.text('Intermission'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Cinema.phaseOf(playback.effect), CinemaPhase.intermission);
    expect(find.text('Back to the film'), findsOneWidget);

    await tester.tap(find.text('End of the film'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(Cinema.phaseOf(playback.effect), CinemaPhase.end);
    expect(find.text('The lights are coming back'), findsOneWidget);
    playback.player!.advance(Cinema.end('x').cycleLength);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(playback.status, PlaybackStatus.idle,
        reason: 'then the room goes back to how it was');
    await tester.pumpAndSettle();
  });

  testWidgets('a link is written on an NFC sticker', (tester) async {
    final nfc = _FakeNfc();
    await _pumpApp(tester, nfc: nfc);
    await tester.scrollUntilVisible(find.text('NFC stickers'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('NFC stickers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NFC stickers'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start bedtime'), 200,
        scrollable: find.byType(Scrollable).first);
    final bedtime = find.ancestor(
        of: find.text('Start bedtime'), matching: find.byType(ListTile));
    await tester.tap(find.descendant(
        of: bedtime, matching: find.byTooltip('Write on a sticker')));
    await tester.pump();
    expect(
        find.text('Hold a sticker near the back of the phone'), findsOneWidget);
    expect(nfc.written, ['lumifx://app/bedtime']);
    // Cancelled: nothing to say.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
        find.text('Hold a sticker near the back of the phone'), findsNothing);

    await tester.tap(find.descendant(
        of: bedtime, matching: find.byTooltip('Write on a sticker')));
    await tester.pump();
    nfc.waiting!.complete(NfcWriteResult.written);
    await tester.pumpAndSettle();
    expect(
        find.text('Hold a sticker near the back of the phone'), findsNothing);
    expect(find.text('Sticker ready: touch it with the phone to start'),
        findsOneWidget);
  });

  testWidgets('NFC switched off, or missing, is explained', (tester) async {
    final off = _FakeNfc(enabled: false);
    await _pumpApp(tester, nfc: off);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const NfcStickersScreen())));
    await tester.pumpAndSettle();
    expect(find.text('NFC is off'), findsOneWidget);
    expect(find.byTooltip('Write on a sticker'), findsNothing);
    await tester.tap(find.text('Turn on'));
    expect(off.settingsOpened, isTrue);
    // Back from the settings with NFC on.
    off.enabled = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('NFC is off'), findsNothing);
    expect(find.byTooltip('Write on a sticker'), findsWidgets);
  });

  testWidgets('a phone without NFC is told how else to do it', (tester) async {
    await _pumpApp(tester, nfc: _FakeNfc(available: false));
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const NfcStickersScreen())));
    await tester.pumpAndSettle();
    expect(find.textContaining('This phone cannot write NFC stickers'),
        findsOneWidget);
    expect(find.byTooltip('Write on a sticker'), findsNothing);
    expect(find.byTooltip('Copy link'), findsWidgets);
  });

  testWidgets('notification lights: access, an app and its colour',
      (tester) async {
    final platform = _FakeNotificationLights();
    await _pumpApp(tester, notificationLights: platform);
    expect(platform.configured, [null], reason: 'nothing to flash yet');
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const NotificationLightsScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Allow LumiFX to see notifications'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    expect(platform.accessAsked, isTrue);
    platform.access = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Allow LumiFX to see notifications'), findsNothing);

    expect(find.text('No apps chosen yet'), findsOneWidget);
    await tester.tap(find.text('Add an app'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'whats');
    await tester.pump();
    expect(find.text('Ring'), findsNothing);
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('Colour for WhatsApp'), findsOneWidget);
    await tester.tap(find
        .descendant(
            of: find.byType(AlertDialog), matching: find.byType(InkWell))
        .at(1));
    await tester.pumpAndSettle();
    final preferences =
        AppScope.of(tester.element(find.byType(NotificationLightsScreen)))
            .preferences;
    final settings = preferences.notificationLights;
    expect(settings.enabled, isTrue);
    expect(settings.rules.single.package, 'com.whatsapp');
    expect(settings.rules.single.color, '#0A84FF');
    expect(find.text('WhatsApp'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    expect(preferences.notificationLights.rules, isEmpty);
  });

  testWidgets('on iPhone the screen-off setting tells what iOS allows',
      (tester) async {
    await _pumpApp(tester, liveActivity: _FakeLiveActivity());
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.text('Keep playing with the screen off'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Effects with sounds go on when the iPhone'),
        findsOneWidget);
  });

  testWidgets('what an ended app left on the lock screen goes at the start',
      (tester) async {
    final live = _FakeLiveActivity();
    await _pumpApp(tester, liveActivity: live);
    expect(live.ended, 1);
  });

  testWidgets('a secret message is flashed in Morse, letter by letter',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const MorseScreen())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hi');
    await tester.pump();
    await tester.tap(find.text('Send with the lights'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(MorseScreen))).playback;
    expect(MorseMessage.of(playback.effect)?.$1.text, 'HI');
    playback.player!.advance(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('H  ....'), findsOneWidget);
    // H takes seven units, then three dark: I starts 3.5 s after H.
    playback.player!.advance(const Duration(milliseconds: 3500));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('I  ..'), findsOneWidget);
    await playback.stop();
    await tester.pumpAndSettle();
    expect(find.text('.... ..'), findsOneWidget, reason: 'the whole code');
  });

  testWidgets('hot and cold: warmer, colder and found it', (tester) async {
    final speaker = _RecordingSpeaker();
    await _pumpApp(tester, speaker: speaker);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const HotColdScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(HotColdScreen))).playback;
    expect(find.text('Cold'), findsOneWidget);
    expect(playback.effect.id, HotCold.effect(HotCold.start, 'x').id);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Warmer'));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Warm'), findsOneWidget);
    expect(speaker.spoken.last, ('Warm', 'en-US'));
    await tester.tap(find.text('Colder'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(playback.effect.id, HotCold.effect(4, 'x').id);
    await tester.tap(find.text('Found it!'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(playback.effect.id, HotCold.found('x').id);
    expect(speaker.spoken.last.$1, 'Found it!');
    await tester.tap(find.text('Play again'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Cold'), findsOneWidget);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the light piano plays notes and teaches a tune', (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const LightPianoScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('E'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(LightPianoScreen))).playback;
    expect(isPianoEffect(playback.effect), isTrue);
    expect(playback.isPlaying, isTrue);

    await tester.tap(find.text('Learn a song'));
    await tester.pump();
    expect(find.textContaining('0 of'), findsOneWidget);
    // The first tune offered, and its first key.
    final first = PianoLesson(pianoSongs.first).next!;
    Finder key(int index) {
      final label = pianoNoteName('en', index);
      // Two keys are C: the low one first.
      return find.bySemanticsLabel(label).at(index == 7 ? 1 : 0);
    }

    await tester.tap(key(first == 3 ? 4 : 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('0 of'), findsOneWidget, reason: 'not yet');
    await tester.tap(key(first));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('1 of'), findsOneWidget);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets(
      'the light piano plays a tune to repeat, one note longer each time',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => const LightPianoScreen(seed: 4))));
    await tester.pumpAndSettle();
    expect(sound.prepared, [for (final k in pianoKeys) 'note ${k.midi}'],
        reason: 'made ahead, so the first key sounds with its light');
    final playback =
        AppScope.of(tester.element(find.byType(LightPianoScreen))).playback;
    final tune = (PianoEcho(math.Random(4))..start()).keys;
    Finder key(int index) => find
        .bySemanticsLabel(pianoNoteName('en', index))
        .at(index == 7 ? 1 : 0);

    await tester.tap(find.text('Repeat after me'));
    await tester.pump();
    expect(find.text('Listen…'), findsOneWidget);
    expect(find.text('A tune of 3 notes'), findsOneWidget);
    // Keys tapped while the piano plays count for nothing.
    await tester.tap(key(tune.first));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Your turn!'), findsOneWidget);
    expect(sound.calls.where((c) => c.startsWith('note')),
        [for (final k in tune) 'note ${pianoKeys[k].midi}']);

    for (final k in tune) {
      await tester.tap(key(k));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Bravo! One more note'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('A tune of 4 notes · Best: 3 notes'), findsOneWidget);
    expect(find.text('Listen…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Your turn!'), findsOneWidget);

    // A wrong key: the same tune again.
    await tester.tap(key((tune.first + 1) % pianoKeys.length));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Oops! Listen again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('A tune of 4 notes · Best: 3 notes'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the light piano plays a song first, then teaches it',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const LightPianoScreen())));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(LightPianoScreen))).playback;
    await tester.tap(find.text('Learn a song'));
    await tester.pump();
    final song = pianoSongs.first;
    await tester.tap(find.text('Listen first'));
    await tester.pump();
    // Keys tapped meanwhile do not count.
    await tester.tap(find.bySemanticsLabel('D'));
    await tester.pump(song.length + const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(sound.calls.where((c) => c.startsWith('note')), [
      for (final (_, _, midi) in song.timeline())
        'note ${pianoKeys[pianoKeyFor(midi)!].midi}',
    ]);
    expect(find.textContaining('0 of ${song.notes.length}'), findsOneWidget,
        reason: 'listening teaches nothing yet');
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the light piano records a tune and plays it back',
      (tester) async {
    final sound = FakeSoundPlayer();
    await _pumpApp(tester, sound: sound);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const LightPianoScreen())));
    await tester.pumpAndSettle();
    final playback =
        AppScope.of(tester.element(find.byType(LightPianoScreen))).playback;
    await tester.tap(find.text('Record'));
    await tester.pump();
    for (final note in ['E', 'G']) {
      await tester.tap(find.bySemanticsLabel(note));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.tap(find.text('Stop recording'));
    await tester.pump();
    expect(
        sound.calls.where((c) => c.startsWith('note')), ['note 64', 'note 67']);
    await tester.tap(find.text('Play it back'));
    await tester.pump(const Duration(seconds: 2));
    expect(sound.calls.where((c) => c.startsWith('note')),
        ['note 64', 'note 67', 'note 64', 'note 67']);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('each child has a profile with their own stars', (tester) async {
    await _pumpApp(tester);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const RoutinesScreen())));
    await tester.pumpAndSettle();
    final preferences =
        AppScope.of(tester.element(find.byType(RoutinesScreen))).preferences;
    for (final name in ['Anna', 'Leo']) {
      await tester.tap(find.text('Add a child'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }
    expect(find.widgetWithText(ChoiceChip, 'Anna'), findsOneWidget);
    expect(preferences.activeChild?.name, 'Leo');
    preferences.earnStar('2026-10-18:morning');
    await tester.pump();
    expect(find.text('1 star', skipOffstage: false), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Anna'));
    await tester.pumpAndSettle();
    expect(preferences.activeChild?.name, 'Anna');
    expect(find.text('No stars yet', skipOffstage: false), findsOneWidget);

    await tester.tap(find.byTooltip('Children'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Remove Leo with their routines, stars and dreams?'),
        findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect([for (final c in preferences.children) c.name], ['Anna']);
  });

  testWidgets('the star shop: a grown-up adds a reward, stars buy it',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const StarShopScreen())));
    await tester.pumpAndSettle();
    final scope = AppScope.of(tester.element(find.byType(StarShopScreen)));
    final preferences = scope.preferences;
    Future<void> grownUp() async {
      final question = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .firstWhere((t) => t.contains(' + '));
      expect(question, startsWith('To go on'));
      final match = RegExp(r'(\d+) \+ (\d+)').firstMatch(question)!;
      await tester.enterText(
          find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(TextField)),
          '${int.parse(match[1]!) + int.parse(match[2]!)}');
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
    }

    expect(find.text('No stars to spend yet'), findsOneWidget);
    await tester.tap(find.text('Add a reward'));
    await tester.pumpAndSettle();
    await grownUp();
    await tester.enterText(find.byType(TextField), 'Ice cream');
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
    }
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(preferences.rewards.single.cost, 2);
    expect(find.textContaining('2 more stars'), findsOneWidget);

    preferences.earnStar('2026-10-17:morning');
    preferences.earnStar('2026-10-17:evening');
    preferences.earnStar('2026-10-18:morning');
    await tester.pumpAndSettle();
    expect(find.text('3 stars to spend'), findsOneWidget);
    await tester.tap(find.text('Get it'));
    await tester.pumpAndSettle();
    await grownUp();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Enjoy: Ice cream!'), findsOneWidget);
    expect(find.text('One star to spend'), findsOneWidget);
    expect(scope.playback.isPlaying, isTrue, reason: 'a party of light');
    await scope.playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('the bedtime ritual goes from step to step', (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Bedtime ritual'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Bedtime ritual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bedtime ritual'));
    await tester.pumpAndSettle();
    final scope = AppScope.of(tester.element(find.byType(BedtimeRitualScreen)));
    final playback = scope.playback;
    await scope.preferences.addChild('Mia');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    // The evening routine, then the monster spray, on their own screens.
    expect(find.byType(RoutineScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MonsterSprayScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 500));

    Future<void> finish() async {
      playback.player!.advance(playback.effect.cycleLength);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 500));
    }

    // A minute of calm breathing.
    expect(BreathingPattern.of(playback.effect),
        (BreathingPattern.flowerCandle, 1));
    expect(find.text('Step 3 of 6'), findsOneWidget);
    expect(find.text('Smell the flower…'), findsOneWidget);
    await finish();
    expect(playback.effect.name, 'The story of Mia');
    expect(find.text('Step 4 of 6'), findsOneWidget);

    await finish();
    expect(playback.effect.name, "Brahms's Lullaby");
    expect(find.text('Step 5 of 6'), findsOneWidget);
    await finish();
    expect(MonsterHunt.isGuardian(playback.effect), isTrue);
    expect(playback.sleepTimer, const Duration(minutes: 30));
    expect(find.text('Goodnight, Mia!'), findsOneWidget);
    await playback.stop();
    playback.setSleepTimer(null);
    await tester.pumpAndSettle();
  });

  testWidgets('the Halloween party scares whoever walks past the sensor',
      (tester) async {
    await _pumpApp(tester);
    final motion = StreamController<HueMotionEvent>.broadcast();
    addTearDown(motion.close);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(
            builder: (_) => HauntedPartyScreen(
                  motion: () => motion.stream,
                  sensors: const [HueMotionSensor(id: '5', name: 'Hallway')],
                ))));
    await tester.pumpAndSettle();
    expect(find.text('Hallway'), findsOneWidget);
    await tester.tap(find.text('Start the party'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(HauntedPartyScreen))).playback;
    expect(HauntedParty.isParty(playback.effect), isTrue);
    expect(find.text('Waiting for someone to walk past…'), findsOneWidget);

    motion.add(const HueMotionEvent(sensorId: '9', motion: true));
    await tester.pump();
    expect(find.text('No scares yet'), findsOneWidget, reason: 'another one');
    motion.add(const HueMotionEvent(sensorId: '5', motion: true));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('One scare'), findsOneWidget);
    motion.add(const HueMotionEvent(sensorId: '5', motion: true));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('One scare'), findsOneWidget, reason: 'a rest between');
    await tester.tap(find.text('Scare now'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('2 scares'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(playback.status, PlaybackStatus.idle);
  });

  testWidgets('a link opens the bedtime ritual, once, not in kids mode',
      (tester) async {
    await _pumpApp(tester);
    Future<void> openLink(String location) async {
      final message = const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': location}),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name, message, (_) {});
    }

    await openLink('lumifx://app/go/ritual');
    await tester.pumpAndSettle();
    expect(find.byType(BedtimeRitualScreen), findsOneWidget);
    await openLink('lumifx://app/go/ritual');
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(BedtimeRitualScreen), findsNothing,
        reason: 'it was opened only once');

    await openLink('lumifx://app/go/colour-mixing');
    await tester.pumpAndSettle();
    expect(find.byType(ColourMixingScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    await preferences.setKidsLocked(true);
    await tester.pumpAndSettle();
    await openLink('lumifx://app/go/piano');
    await tester.pumpAndSettle();
    expect(find.byType(LightPianoScreen), findsNothing);
    await preferences.setKidsLocked(false);
  });

  testWidgets('guess the letter the lamps flash in Morse', (tester) async {
    await _pumpApp(tester);
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const MorseScreen(seed: 2))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guess'));
    await tester.pump();
    await tester.tap(find.text('Flash a letter'));
    await tester.pump(const Duration(milliseconds: 500));
    final playback =
        AppScope.of(tester.element(find.byType(MorseScreen))).playback;
    final quiz = MorseQuiz(math.Random(2))..next();
    expect(MorseMessage.of(playback.effect)?.$1.text, quiz.target);
    expect(find.text('Which letter was it?'), findsOneWidget);
    final wrong = quiz.choices.firstWhere((l) => l != quiz.target);
    await tester.tap(find.widgetWithText(FilledButton, wrong));
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, quiz.target));
    await tester.pump();
    expect(find.textContaining('Well done!'), findsOneWidget);
    expect(find.text('One right answer'), findsOneWidget);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('a grown-up adds a step of their own to a routine',
      (tester) async {
    await _pumpApp(tester);
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const RoutinesScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Choose the steps').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Add a step'), 100,
        scrollable: find
            .descendant(
                of: find.byType(AlertDialog), matching: find.byType(Scrollable))
            .first);
    await tester.tap(find.text('Add a step'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog).last,
            matching: find.byType(TextField)),
        'Feed the cat');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Feed the cat'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start').last, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Start').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start').last);
    await tester.pumpAndSettle();
    expect(find.byType(RoutineScreen), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Feed the cat'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Feed the cat'), findsOneWidget);
    final playback =
        AppScope.of(tester.element(find.byType(RoutineScreen))).playback;
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('bridge setup lists discovered bridges', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Connect your Hue Bridge'));
    await tester.pumpAndSettle();
    expect(find.text('Hue Bridge 123456'), findsOneWidget);
    expect(find.text('10.0.0.9'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
  });

  testWidgets('favorites and recently played appear on the home screen',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('Favorites'), findsNothing);

    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pump();
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Recently played'), findsOneWidget);
    // Both shelves, and the mini-player: Ocean keeps playing.
    expect(find.text('Ocean'), findsNWidgets(3));
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump();
    expect(find.text('Ocean'), findsNWidgets(2));
  });

  testWidgets('an effect keeps playing across screens, with a mini-player',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    // On its own player there is no mini-player.
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(MiniPlayer), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);

    // Another effect's player says what plays; Play cross-fades to it.
    await tester.ensureVisible(find.text('Aurora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aurora'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ocean is playing now'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Pause'), findsOneWidget);
    expect(find.textContaining('is playing now'), findsNothing);

    // Back on the list, the mini-player shows Aurora; tapping it reopens
    // the player.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Aurora'), findsNWidgets(2));
    await tester.tap(find.text('Aurora').last);
    // The lamps animate while it plays: no settling, just let the page in.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pause'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
  });

  testWidgets('a playlist is made in the editor and plays its effects',
      (tester) async {
    await _pumpApp(tester);
    await tester.scrollUntilVisible(find.text('Playlists'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Playlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();
    expect(find.text('No playlists yet.'), findsOneWidget);

    await tester.tap(find.text('New playlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Evening');
    await tester.tap(find.text('5 min'));
    await tester.tap(find.text('Choose effects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fireplace'));
    await tester.tap(find.text('Ocean'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('2 effects'), findsOneWidget);
    // Ocean first.
    await tester.tap(find.byTooltip('Move up').last);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Evening'), findsOneWidget);
    expect(find.text('2 effects · 5 min each'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Play Evening'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ocean'), findsWidgets);
    expect(find.text('Playlist Evening · 1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next effect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Playlist Evening · 2 of 2'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
  });

  testWidgets('a lumifx:// link opens the player and plays, another stops',
      (tester) async {
    await _pumpApp(tester);
    Future<void> openLink(String location) async {
      final message = const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': location}),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name, message, (_) {});
    }

    await openLink('lumifx://app/play/aurora');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Aurora'), findsOneWidget, reason: 'the player title');
    expect(find.text('Pause'), findsOneWidget);

    await openLink('/stop');
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);

    // A flashing effect only opens until the warning has been seen.
    await openLink('lumifx://app/play/thunderstorm');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Thunderstorm'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a playlist link with flashes warns, then plays it all',
      (tester) async {
    await _pumpApp(tester);
    final scope = AppScope.of(tester.element(find.byType(Scaffold).first));
    await tester.runAsync(() => scope.preferences.savePlaylist(const Playlist(
          id: 'storm-night',
          name: 'Storm night',
          effectIds: ['ocean', 'thunderstorm'],
        )));
    final message = const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation',
          {'location': 'lumifx://app/playlist/Storm%20night'}),
    );
    await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(SystemChannels.navigation.name, message, (_) {});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Flashing lights'), findsOneWidget,
        reason: 'the first effect is calm, but the playlist is not');
    expect(scope.playback.status, PlaybackStatus.idle);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(scope.playback.playlist?.id, 'storm-night',
        reason: 'the playlist plays, not only its first effect');
    expect(scope.playback.status, PlaybackStatus.playing);
    await scope.playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('voice commands play, start bedtime and stop in any language',
      (tester) async {
    await _pumpApp(tester);
    Future<void> say(String words) async {
      final message = const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation',
            {'location': 'lumifx://app/voice/${Uri.encodeComponent(words)}'}),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name, message, (_) {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await say('Camino');
    expect(find.text('Fireplace'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    await say('ferma');
    expect(find.text('Play'), findsOneWidget);

    await say('Kaminfeuer bitte');
    expect(find.text('Pause'), findsOneWidget, reason: 'found inside a phrase');

    await say('nanna');
    // The player opens once bedtime has started.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sleeping Dragon'), findsOneWidget);
    expect(find.textContaining('night glow at'), findsOneWidget);

    await say('Stop');
    expect(find.text('Play'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('in kids mode, the voice plays only the chosen effects',
      (tester) async {
    await _pumpApp(tester);
    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    await preferences.setKidsEffects(['ocean']);
    await preferences.setKidsLocked(true);
    Future<void> say(String words) async {
      final message = const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation',
            {'location': 'lumifx://app/voice/${Uri.encodeComponent(words)}'}),
      );
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.navigation.name, message, (_) {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    final playback =
        AppScope.of(tester.element(find.byType(HomeScreen))).playback;
    await say('Fireplace');
    expect(playback.status, PlaybackStatus.idle, reason: 'not chosen');
    await say('Ocean');
    expect(playback.effect.id, 'ocean');
    expect(playback.isPlaying, isTrue);
    expect(find.text('Pause'), findsNothing,
        reason: 'no player opens over kids mode');
    await say('stop');
    expect(playback.isPlaying, isFalse);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a link on a cold start waits for the saved scenes to load',
      (tester) async {
    final store = InMemoryKeyValueStore();
    final earlier = PreferencesController(store: store);
    await earlier.setOnboardingDone();
    await earlier.saveUserScene(const UserScene(
      id: 'user:mine',
      name: 'My glow',
      colors: ['#FF0000', '#0000FF'],
    ));
    // The app starts with the preferences still loading.
    final preferences = PreferencesController(store: store);
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    final message = const JSONMethodCodec().encodeMethodCall(
      const MethodCall(
          'pushRouteInformation', {'location': 'lumifx://app/play/user:mine'}),
    );
    await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(SystemChannels.navigation.name, message, (_) {});
    await tester.pump();
    expect(find.text('My glow'), findsNothing, reason: 'not loaded yet');

    await preferences.load();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('My glow'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pump();
  });

  testWidgets('the welcome pages show once, on the very first launch',
      (tester) async {
    final store = InMemoryKeyValueStore();
    Future<void> launch() async {
      final bridge = BridgeController(store: InMemoryCredentialStore());
      await tester.runAsync(bridge.initialize);
      final preferences = PreferencesController(store: store);
      await tester.runAsync(preferences.load);
      await tester.pumpWidget(LumiFxApp(
        clock: () => DateTime(2026, 6, 15, 12),
        key: UniqueKey(),
        bridge: bridge,
        discovery: _FakeDiscovery(),
        preferences: preferences,
        audioInput: FakeAudioInput(),
      ));
      await tester.pumpAndSettle();
    }

    await launch();
    expect(find.text('Light that tells stories'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Connect now'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Try it right away'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Connect your Hue Bridge'), findsOneWidget,
        reason: 'the home with its bridge banner');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    // Next launch: straight to the home.
    await launch();
    expect(find.text('Light that tells stories'), findsNothing);
  });

  testWidgets('people updating the app never see the welcome pages',
      (tester) async {
    final store = InMemoryKeyValueStore();
    await store.write('lumifx.preferences.v1', '{"favorites": ["ocean"]}');
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: store);
    await tester.runAsync(preferences.load);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Light that tells stories'), findsNothing);
    expect(find.text('Favorites'), findsOneWidget);
  });

  testWidgets('a scene of your own is made, played, edited and deleted',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    // The editor's preview animates, so the screen never settles.
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('New scene'));
    await step();
    expect(find.text('Save'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Reading corner');
    // Three colours to start with; add a fourth and change the first.
    await tester.tap(find.bySemanticsLabel('Add a colour'));
    await step();
    await tester.tap(find.bySemanticsLabel('blue, Swatch 9'));
    await step();
    await tester.tap(find.bySemanticsLabel('Colour 1'));
    await step();
    await tester.tap(find.bySemanticsLabel('white, Swatch 20'));
    await step();
    await tester.tap(find.text('Calm'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await step();
    await tester.pumpAndSettle();

    // First in the list, labelled as the user's own.
    expect(find.text('Reading corner'), findsOneWidget);
    expect(find.text('My scenes'), findsOneWidget);
    await tester.tap(find.text('Reading corner'));
    await step();
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Edit scene'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'Reading nook');
    await tester.tap(find.text('Save'));
    await step();
    await step();
    expect(find.text('Reading nook'), findsOneWidget,
        reason: 'the player shows the edit, and keeps playing');
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit scene'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Delete'));
    await step();
    await tester.tap(find.text('Delete'));
    await step();
    await tester.pumpAndSettle();
    // Back on the list, without the scene, and nothing plays.
    expect(find.text('Reading nook'), findsNothing);
    expect(find.text('New scene'), findsOneWidget);
    expect(find.byType(MiniPlayer), findsNothing);
  });

  testWidgets('a scene edited before Play plays as edited', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('New scene'));
    await step();
    await tester.enterText(find.byType(TextField), 'Reading corner');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await step();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reading corner'));
    await step();

    // Edited from its player, before it ever played.
    await tester.tap(find.byTooltip('Edit scene'));
    await step();
    await tester.enterText(find.byType(TextField), 'Reading nook');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await step();
    await step();
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 300));
    final playback =
        AppScope.of(tester.element(find.byType(EffectPlayerScreen))).playback;
    expect(playback.effect.name, 'Reading nook',
        reason: 'the edit plays, not the scene as it was');
    await playback.stop(restore: false);
    await step();
  });

  testWidgets('a scene takes its colours from a photo', (tester) async {
    // Two thirds blue, one third orange.
    final photo = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawRect(const Rect.fromLTWH(0, 0, 30, 30),
            Paint()..color = const Color(0xFF0040FF))
        ..drawRect(const Rect.fromLTWH(20, 0, 10, 30),
            Paint()..color = const Color(0xFFFF8000));
      final image = await recorder.endRecording().toImage(30, 30);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    }))!;
    final photos = _FakePhotoPicker(photo);
    await _pumpApp(tester, photos: photos);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('New scene'));
    await step();
    expect(find.bySemanticsLabel('Colour 3'), findsOneWidget);
    await tester.tap(find.text('From a photo'));
    await step();
    await tester.tap(find.text('Take a photo'));
    await step();
    // The photo is decoded for real, outside the test's fake time.
    await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 300),
        ));
    await step();
    expect(photos.asked, [PhotoSource.camera]);
    expect(find.bySemanticsLabel('Colour 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Colour 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Colour 3'), findsNothing,
        reason: 'the two colours of the photo');
    final slots = tester.widgetList<ColorSlot>(find.byType(ColorSlot));
    final first = slots.first.color;
    expect(first.b, greaterThan(first.r), reason: 'blue, the most present');
  });

  testWidgets('a scene is made from a sentence', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('New scene'));
    await step();
    await tester.tap(find.text('From words'));
    await step();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'qwerty');
    await tester.tap(find.text('Make it'));
    await step();
    expect(find.textContaining("I don't know those words"), findsOneWidget);

    await tester.tap(find.text('From words'));
    await step();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'campfire under the stars');
    await tester.tap(find.text('Make it'));
    await step();
    expect(find.text('Campfire under the stars'), findsOneWidget,
        reason: 'the sentence names the scene');
    expect(find.bySemanticsLabel('Colour 5'), findsOneWidget);
    final slots = tester.widgetList<ColorSlot>(find.byType(ColorSlot));
    final first = slots.first.color;
    expect(first.r, greaterThan(first.b), reason: 'the fire first');
  });

  testWidgets('a photo that cannot be opened says so', (tester) async {
    await _pumpApp(tester, photos: _FakePhotoPicker(null));
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New scene'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('From a photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Choose a photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining("Couldn't open that photo"), findsOneWidget);
    expect(find.bySemanticsLabel('Colour 3'), findsOneWidget,
        reason: 'the colours stay as they were');
  });

  testWidgets('a story of your own is written, read along and deleted',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    // The editor's preview animates, so the screen never settles.
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tester.tap(find.text('New story'));
    await step();
    expect(find.text('No moments yet. Add the first one.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'The lost star');
    await tester.pump();

    // A first moment: words only, at the very start.
    await tester.scrollUntilVisible(
      find.text('Add a moment'),
      300,
      scrollable: find
          .descendant(
              of: find.byType(StoryEditor), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(find.text('Add a moment'));
    await tester.pump();
    await tester.tap(find.text('Add a moment'));
    await step();
    await tester.tap(find.text('Just words'));
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'Words to read along (optional)'),
        'Once upon a time, a star fell.');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await step();
    expect(find.text('0:00  Just words'), findsOneWidget);
    expect(find.text('Once upon a time, a star fell.'), findsOneWidget);

    // A second one: a spark, five seconds later.
    await tester.ensureVisible(find.text('Add a moment'));
    await tester.pump();
    await tester.tap(find.text('Add a moment'));
    await step();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await step();
    expect(find.text('0:05  Spark'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Preview from here').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Preview from here').last);
    await step();

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await step();
    await tester.pumpAndSettle();

    // First in the list, labelled as the user's own.
    expect(find.text('The lost star'), findsOneWidget);
    expect(find.text('My stories'), findsOneWidget);
    await tester.tap(find.text('The lost star'));
    await step();
    expect(find.text('Once upon a time, a star fell.'), findsOneWidget,
        reason: 'its words to read along');

    await tester.tap(find.byTooltip('Edit story'));
    await step();
    await tester.tap(find.byTooltip('Delete'));
    await step();
    await tester.tap(find.text('Delete'));
    await step();
    await tester.pumpAndSettle();
    expect(find.text('The lost star'), findsNothing);
    expect(find.text('New story'), findsOneWidget);
  });

  testWidgets('a shared link adds the scenes and playlists after asking',
      (tester) async {
    await _pumpApp(tester);
    const bundle = SharedBundle(
      scenes: [
        UserScene(
          id: 'user:theirs',
          name: 'Their scene',
          colors: ['#FF0000', '#0000FF'],
        ),
      ],
      playlists: [
        Playlist(
          id: 'their-playlist',
          name: 'Their playlist',
          effectIds: ['user:theirs', 'ocean'],
        ),
      ],
    );
    final message = const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': bundle.link}),
    );
    await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(SystemChannels.navigation.name, message, (_) {});
    await tester.pumpAndSettle();
    expect(find.text('Add these to LumiFX?'), findsOneWidget);
    expect(find.textContaining('Their scene'), findsOneWidget);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('2 items added.'), findsOneWidget);

    // The scene is in Scenes, and the playlist plays it.
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    expect(find.text('Their scene'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Playlists'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Playlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();
    expect(find.text('Their playlist'), findsOneWidget);
    expect(find.text('2 effects · 10 min each'), findsOneWidget,
        reason: 'the playlist points at the imported scene');
  });

  testWidgets('the night light shows the effect full screen', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Night light'));
    // The glows move all the time: step instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Tap to show this again'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    await tester.pump(const Duration(seconds: 4));
    // The hint fades away, and a tap brings it back.
    await tester.tapAt(const Offset(200, 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Play'), findsOneWidget, reason: 'back on the player');
  });

  testWidgets('the home puts the season\'s stories first', (tester) async {
    Future<void> launch(DateTime day) async {
      final bridge = BridgeController(store: InMemoryCredentialStore());
      await tester.runAsync(bridge.initialize);
      await tester.pumpWidget(LumiFxApp(
        key: UniqueKey(),
        bridge: bridge,
        discovery: _FakeDiscovery(),
        preferences: PreferencesController(store: InMemoryKeyValueStore()),
        audioInput: FakeAudioInput(),
        clock: () => day,
      ));
      await tester.pumpAndSettle();
    }

    await launch(DateTime(2026, 10, 20));
    expect(find.text('Halloween is coming'), findsOneWidget);
    expect(find.text('Pumpkin Patch'), findsOneWidget);

    await launch(DateTime(2026, 12, 24));
    expect(find.text('Christmas time'), findsOneWidget);
    expect(find.text('Halloween is coming'), findsNothing);

    await launch(DateTime(2026, 12, 6));
    expect(find.text('Happy Hanukkah'), findsOneWidget);
    expect(find.text('Eight Little Lights'), findsWidgets);
    expect(find.text('Christmas time'), findsOneWidget,
        reason: 'the festival joins the season');

    await launch(DateTime(2026, 6, 15));
    expect(find.text('Halloween is coming'), findsNothing);
    expect(find.text('Christmas time'), findsNothing);
    expect(find.text('Happy Hanukkah'), findsNothing);
  });

  testWidgets('effects can be searched and filtered', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Search effects and features'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'storm');
    await tester.pump();
    expect(find.text('Thunderstorm'), findsOneWidget);
    expect(find.text('Ocean'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Nothing found.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Scenes'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Nature'));
    await tester.pump();
    expect(find.text('Ocean'), findsOneWidget);
    expect(find.text('Fireplace'), findsNothing);
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('the storyteller voice is chosen, heard and kept',
      (tester) async {
    final speaker = _RecordingSpeaker(const [
      SpeechVoice(id: 'en-basic', name: 'Sam', locale: 'en-US'),
      SpeechVoice(
        id: 'en-premium',
        name: 'Ava',
        locale: 'en-US',
        quality: VoiceQuality.premium,
      ),
      SpeechVoice(
        id: 'en-online',
        name: 'Nova',
        locale: 'en-US',
        quality: VoiceQuality.premium,
        needsNetwork: true,
      ),
    ]);
    await _pumpApp(tester, speaker: speaker);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Storyteller voice'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Automatic: Ava'), findsOneWidget,
        reason: 'the most natural offline voice');
    await tester.ensureVisible(find.text('Storyteller voice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Storyteller voice'));
    await tester.pumpAndSettle();

    // Best first; a better voice is already there, so no tip.
    expect(find.text('Most natural'), findsOneWidget);
    expect(find.text('Most natural · Needs internet'), findsOneWidget);
    expect(find.text('Basic'), findsOneWidget);
    expect(find.textContaining('install more voices'), findsNothing);
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    expect(speaker.spoken.last.$1, startsWith('Once upon a time'));
    expect(speaker.styles.last, SpeechStyle.story);
    final scope = AppScope.of(tester.element(find.byType(Scaffold).last));
    expect(scope.preferences.speechVoiceFor('en-US'), 'en-basic');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget, reason: 'the voice chosen');
  });

  testWidgets('with only basic voices, the voice list says how to get better',
      (tester) async {
    await _pumpApp(tester,
        speaker: _RecordingSpeaker(const [
          SpeechVoice(id: 'en-basic', name: 'Sam', locale: 'en-US'),
        ]));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Storyteller voice'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Storyteller voice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Storyteller voice'));
    await tester.pumpAndSettle();
    expect(find.textContaining('install more voices'), findsOneWidget);
  });

  testWidgets('settings change the controls a new playback starts with',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Connect a Hue Bridge'), findsOneWidget);

    final brightness = find.byType(Slider).first;
    await tester.drag(brightness, const Offset(-1000, 0));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    final slider = tester.widget<Slider>(find.byType(Slider).first);
    expect(slider.value, 0);
  });

  testWidgets('settings make up for a speaker that is late', (tester) async {
    await _pumpApp(tester);
    final preferences =
        tester.widget<LumiFxApp>(find.byType(LumiFxApp)).preferences;
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('0 ms'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('0 ms'));
    await tester.pumpAndSettle();
    final slider = find.descendant(
        of: find.ancestor(of: find.text('0 ms'), matching: find.byType(Row)),
        matching: find.byType(Slider));
    await tester.drag(slider, const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(preferences.soundDelay, PreferencesController.maxSoundDelay);
    expect(find.text('+600 ms'), findsOneWidget);
  });

  testWidgets('Music Sync listens while playing and stops on pause',
      (tester) async {
    final input = FakeAudioInput();
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      // Beat effects flash: the one-time warning has been seen already.
      preferences: _warnedPreferences(),
      audioInput: input,
    ));

    await tester.ensureVisible(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactive'));
    await tester.pumpAndSettle();
    expect(find.text('Follow the Song'), findsOneWidget);
    await tester.tap(find.text('Beat Pulse'));
    await tester.pumpAndSettle();
    expect(find.text('Sensitivity'), findsOneWidget);
    expect(find.text('Speed'), findsNothing);

    await tester.runAsync(() async {
      await tester.tap(find.text('Play'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(input.started, isTrue);
    expect(find.textContaining('BPM'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Pause'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(input.stopped, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('Music Sync can follow the phone audio on Android 10+',
      (tester) async {
    final microphone = FakeAudioInput();
    final phone = FakeAudioInput();
    final preferences = _warnedPreferences();
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: microphone,
      phoneAudioInput: phone,
    ));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text("This phone's audio"), 200);
    await tester.ensureVisible(find.text("This phone's audio"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("This phone's audio"));
    await tester.pumpAndSettle();
    expect(preferences.musicSource, MusicSource.phoneAudio);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beat Pulse'));
    await tester.pumpAndSettle();
    expect(find.textContaining('what this phone is playing'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Play'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(phone.started, isTrue);
    expect(microphone.started, isFalse);
    await tester.runAsync(() async {
      await tester.tap(find.text('Pause'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('the phone audio choice is hidden where it cannot work',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Music Sync source'), findsNothing);
  });

  testWidgets('Music Sync explains a refused microphone', (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: _warnedPreferences(),
      audioInput: FakeAudioInput(granted: false),
    ));
    await tester.ensureVisible(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Interactive'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Party Chase'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Party Chase'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Party Chase'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Play'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('microphone access'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('a flashing effect warns once, and softening can be chosen',
      (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));

    // Ocean has no flashes: no warning.
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Flashing lights'), findsNothing);
    expect(find.text('Pause'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The lazy list has not built the card yet: scroll until it exists,
    // then bring it fully into view.
    await tester.scrollUntilVisible(find.text('Thunderstorm'), 200);
    await tester.ensureVisible(find.text('Thunderstorm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thunderstorm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('Flashing lights'), findsOneWidget);
    // Nothing plays until the user has chosen.
    expect(find.text('Pause'), findsNothing);
    await tester.tap(find.text('Soften flashes'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Pause'), findsOneWidget);
    expect(preferences.softFlashes, isTrue);
    expect(preferences.flashWarningShown, isTrue);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    // Shown once only.
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Flashing lights'), findsNothing);
    expect(find.text('Pause'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('colour variants are offered for scenes and remembered',
      (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Aurora'), 200);
    await tester.ensureVisible(find.text('Aurora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aurora'));
    await tester.pumpAndSettle();
    expect(find.text('Classic'), findsOneWidget);
    await tester.tap(find.text('Rose & gold'));
    await tester.pumpAndSettle();
    expect(preferences.variantOf('aurora'), 'rose_gold');
    await tester.pageBack();
    await tester.pumpAndSettle();
    // Stories have no variants.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    expect(find.text('Classic'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('a sleep timer can be set and shows the time left',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep timer'));
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsOneWidget);
    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();
    expect(find.text('30 min'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Lights off in 30 minutes'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('30 min'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('home-screen shortcuts follow the favourites and open the player',
      (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.recordPlayed('fireplace');
    await preferences.load();
    final shortcuts = FakeShortcuts();
    final widgets = FakeHomeWidgets();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      shortcuts: shortcuts,
      widgets: widgets,
      locale: const Locale('it'),
    ));
    await tester.pumpAndSettle();
    // Without favourites, the recently played effects are offered.
    expect(shortcuts.items.map((s) => s.title), ['Camino']);

    await preferences.toggleFavorite('aurora');
    await preferences.toggleFavorite('haunted_manor');
    await tester.pump();
    expect(shortcuts.items.map((s) => s.id),
        ['effect:haunted_manor', 'effect:aurora']);
    expect(shortcuts.items.first.title, 'La Villa Infestata');
    // The home-screen widget shows the same, with links that play them.
    expect(widgets.title, 'Preferiti');
    expect(
        widgets.effects.map((e) => e.name), ['La Villa Infestata', 'Aurora']);
    expect(widgets.effects.first.link, 'lumifx://app/play/haunted_manor');
    expect(widgets.effects.first.colors, isNotEmpty);

    // A watch scrolls through more of them than the shortcuts can show.
    for (final id in ['ocean', 'fireplace', 'thunderstorm', 'disco']) {
      await preferences.toggleFavorite(id);
    }
    await tester.pump();
    expect(shortcuts.items, hasLength(4));
    expect(widgets.effects, hasLength(6));

    shortcuts.launch('effect:aurora');
    await tester.pumpAndSettle();
    expect(find.text('Riproduci'), findsOneWidget);
    expect(find.text('Solo anteprima'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Unknown ids are ignored.
    shortcuts.launch('effect:nope');
    await tester.pumpAndSettle();
    expect(find.text('Riproduci'), findsNothing);

    // Nor does a player open over kids mode.
    await preferences.setKidsLocked(true);
    await tester.pumpAndSettle();
    shortcuts.launch('effect:aurora');
    await tester.pumpAndSettle();
    expect(find.text('Riproduci'), findsNothing);
  });

  testWidgets('the app speaks Italian', (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
      locale: const Locale('it'),
    ));
    expect(find.text('Collega il tuo Hue Bridge'), findsOneWidget);
    expect(find.text('Scene'), findsOneWidget);
    await tester.tap(find.text('Storie'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Il Burlone di Smeraldo'));
    await tester.pumpAndSettle();
    expect(find.text('Lampada 1'), findsOneWidget);
    expect(find.text('Riproduci'), findsOneWidget);
    await _showInPlayer(tester, find.text('Solo anteprima'));
    expect(find.text('Solo anteprima'), findsOneWidget);
    expect(find.text('Magia e fantasia'), findsNothing);
    // pageBack() looks for the English "Back" tooltip.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Magia e fantasia'), findsWidgets);
  });

  streamingTests();
}

class _FakeHomeAway implements HomeAwayPlatform {
  final configs = <Map<String, Object?>?>[];

  @override
  bool get isSupported => true;

  @override
  Future<bool> requestAccess() async => true;

  @override
  Future<({double latitude, double longitude})?> currentLocation() async =>
      (latitude: 45.07, longitude: 7.69);

  @override
  Future<void> configure(Map<String, Object?>? config) async =>
      configs.add(config);
}

class _NoWake implements ScreenWake {
  const _NoWake();

  @override
  Future<void> keepOn(bool on) async {}
}

class _FakeCalendar implements CalendarSource {
  _FakeCalendar(this.found);

  final List<CalendarEvent> found;
  var asked = false;

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => asked;

  @override
  Future<bool> requestAccess() async => asked = true;

  @override
  Future<List<CalendarEvent>> events(DateTime from, DateTime to) async => [
        for (final event in found)
          if (!event.start.isBefore(from) && event.start.isBefore(to)) event,
      ];
}

Future<BridgeController> _connectedBridge(
  WidgetTester tester, {
  String? clientKey,
  List<String>? puts,
  List<Object?>? bodies,
  List<HueCredentials> others = const [],
  String? fingerprint,
}) async {
  http.Response json(Object body) => http.Response(jsonEncode(body), 200);
  final store = InMemoryCredentialStore(
    HueCredentials(
      bridge: const HueBridgeInfo(id: '001788fffe123456', host: '127.0.0.1'),
      applicationKey: 'key',
      clientKey: clientKey,
      certificateFingerprint: fingerprint,
    ),
  );
  await store.saveOthers(others);
  final bridge = BridgeController(
    store: store,
    clientFactory: (pin, key) => HueBridgeClient(
      host: pin.host,
      applicationKey: key,
      client: MockClient((request) async {
        if (request.method == 'PUT') {
          puts?.add(request.url.path);
          return json({'data': <Object>[]});
        }
        if (request.method == 'POST') {
          puts?.add('POST ${request.url.path}');
          bodies?.add(jsonDecode(request.body));
          if (request.url.path.startsWith('/api/')) {
            return json([
              {
                'success': {'id': '${puts?.length ?? 1}'},
              },
            ]);
          }
          return json({
            'data': [
              {'rid': 's2', 'rtype': 'scene'},
            ],
          });
        }
        switch (request.url.path) {
          case '/api/key/sensors':
            return json({
              '2': {'type': 'ZLLPresence', 'name': 'Hallway sensor'},
            });
          case '/api/key/rules':
            return json(<String, Object>{});
          case '/api/key/schedules':
            return json({
              '7': {
                'name': 'Evening fire',
                'description': 'lumifx:abc:start',
                'command': {
                  'address': '/api/key/groups/1/action',
                  'method': 'PUT',
                  'body': {'scene': 'V1'},
                },
                'localtime': 'W003/T20:00:00',
                'status': 'enabled',
              },
              '8': {
                'name': 'Evening fire',
                'description': 'lumifx:abc:stop',
                'command': {
                  'address': '/api/key/groups/1/action',
                  'method': 'PUT',
                  'body': {'on': false},
                },
                'localtime': 'W003/T22:00:00',
                'status': 'enabled',
              },
              '9': {
                'name': 'Mia',
                'description': 'lumifx:ok1:wake-night',
                'command': {
                  'address': '/api/key/groups/1/action',
                  'method': 'PUT',
                  'body': {'on': true, 'bri': 20},
                },
                'localtime': 'W121/T19:30:00',
                'status': 'enabled',
              },
              '10': {
                'name': 'Mia',
                'description': 'lumifx:ok1:wake-green',
                'command': {
                  'address': '/api/key/groups/1/action',
                  'method': 'PUT',
                  'body': {'on': true, 'bri': 160},
                },
                'localtime': 'W124/T06:45:00',
                'status': 'enabled',
              },
            });
          case '/api/key/lights':
            return json({
              '1': {
                'name': 'Sofa',
                'productname': 'Hue color lamp',
                'swversion': '1.104.2',
                'uniqueid': '00:17:88:01:00:00:00:01-0b',
                'state': {'on': true, 'reachable': true},
                'swupdate': {'state': 'noupdates'},
              },
              '2': {
                'name': 'Porch',
                'uniqueid': '00:17:88:01:00:00:00:02-0b',
                'state': {'on': false, 'reachable': false},
                'swupdate': {'state': 'noupdates'},
              },
            });
          case '/api/key/config':
            return json({
              'swupdate2': {'state': 'anyreadytoinstall'},
            });
          case '/clip/v2/resource/behavior_script':
            return json({
              'data': [
                {
                  'id': 'sleep-script',
                  'metadata': {'name': 'Basic go to sleep routine'},
                },
              ],
            });
          case '/clip/v2/resource/behavior_instance':
            return json({
              'data': [
                {
                  'id': 'w1',
                  'script_id': HueBridgeClient.wakeUpScriptId,
                  'enabled': true,
                  'metadata': {'name': 'School days'},
                  'configuration': {
                    'fade_in_duration': {'seconds': 1800},
                    'when': {
                      'recurrence_days': [
                        'monday',
                        'tuesday',
                        'wednesday',
                        'thursday',
                        'friday',
                      ],
                      'time_point': {
                        'type': 'time',
                        'time': {'hour': 7, 'minute': 0},
                      },
                    },
                    'where': [
                      {
                        'group': {'rid': 'r1', 'rtype': 'room'},
                      },
                    ],
                  },
                },
              ],
            });
          case '/clip/v2/resource/scene':
            return json({
              'data': [
                {
                  'id': 's1',
                  'metadata': {'name': 'Movie night'},
                  'group': {'rid': 'r1', 'rtype': 'room'},
                  'status': {'active': 'inactive'},
                },
              ],
            });
          case '/clip/v2/resource/light':
            return json({
              'data': [
                {
                  'id': 'l1',
                  'owner': {'rid': 'd1', 'rtype': 'device'},
                  'metadata': {'name': 'Sofa'},
                  'on': {'on': true},
                  'dimming': {'brightness': 50.0},
                },
              ],
            });
          case '/clip/v2/resource/room':
            return json({
              'data': [
                {
                  'id': 'r1',
                  'id_v1': '/groups/1',
                  'metadata': {'name': 'Living room'},
                  'children': [
                    {'rid': 'd1', 'rtype': 'device'},
                  ],
                  'services': <Object>[],
                },
              ],
            });
          case '/clip/v2/resource/entertainment_configuration':
            return json({
              'data': [
                {
                  'id': '1a8d99cc-967b-44f2-9202-43f976c0fa6b',
                  'metadata': {'name': 'TV area'},
                  'status': 'inactive',
                  'channels': [
                    {
                      'channel_id': 0,
                      'position': {'x': 0, 'y': 0, 'z': 0},
                      'members': <Object>[],
                    },
                  ],
                },
              ],
            });
        }
        return json({'data': <Object>[]});
      }),
    ),
  );
  await tester.runAsync(bridge.initialize);
  return bridge;
}

void streamingTests() {
  testWidgets('the light health check shows the lamps and what to do',
      (tester) async {
    final bridge = await _connectedBridge(tester);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Light health check'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light health check'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('1 lamp needs a look'), findsOneWidget);
    expect(
        find.textContaining('The bridge has an update ready'), findsOneWidget);
    expect(find.text("Can't be reached"), findsOneWidget);
    expect(find.textContaining('switched on at the wall'), findsOneWidget);
    expect(find.text('Hue color lamp · 1.104.2'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Porch')).dy,
        lessThan(tester.getTopLeft(find.text('Sofa')).dy),
        reason: 'lamps with a problem first');
  });

  testWidgets('the automations calendar shows each day and switches off',
      (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    await tester.pumpWidget(LumiFxApp(
      // A Monday.
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Automations calendar'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Automations calendar'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('School days'), findsOneWidget);
    expect(find.text('Wake up · Living room'), findsOneWidget);
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('Evening fire'), findsNothing);

    await tester.tap(find.text('Sat'));
    await tester.pumpAndSettle();
    expect(find.text('Evening fire'), findsOneWidget);
    expect(find.text('Scheduled effect · Living room'), findsOneWidget);
    expect(find.text('School days'), findsNothing);

    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.descendant(
          of: find.widgetWithText(Card, 'School days'),
          matching: find.byType(Switch)));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(puts, contains('/clip/v2/resource/behavior_instance/w1'));
  });

  testWidgets('the light board paints a lamp with a finger', (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Light board'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light board'));
    await tester.pumpAndSettle();
    expect(find.text('Living room'), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('Sofa'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsLabel('Sofa'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(puts.where((p) => p == '/clip/v2/resource/light/l1'), hasLength(1));

    // The same paint again sends nothing; off does.
    await tester.runAsync(() async {
      await tester.tap(find.bySemanticsLabel('Sofa'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    expect(puts.where((p) => p == '/clip/v2/resource/light/l1'), hasLength(1));
    await tester.ensureVisible(find.bySemanticsLabel('Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Off'));
    await tester.pump();
    await tester.ensureVisible(find.text('Paint them all'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Paint them all'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    expect(puts.where((p) => p == '/clip/v2/resource/light/l1'), hasLength(2));
  });

  testWidgets('the treasure hunt reads riddles, lights rooms and ends in gold',
      (tester) async {
    final puts = <String>[];
    final speaker = _RecordingSpeaker();
    final motion = StreamController<HueMotionEvent>.broadcast();
    addTearDown(motion.close);
    final bridge = await _connectedBridge(tester, puts: puts);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      speaker: speaker,
    ));
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(
            builder: (_) => TreasureHuntScreen(
                  motion: () => motion.stream,
                  sensors: const [
                    HueMotionSensor(id: '5', name: 'Kitchen sensor'),
                  ],
                  rooms: const [
                    HueGroup(
                        id: 'k',
                        name: 'Kitchen',
                        kind: HueGroupKind.room,
                        lightIds: [],
                        groupedLightId: 'gk',
                        archetype: 'kitchen'),
                    HueGroup(
                        id: 'a',
                        name: 'Attic',
                        kind: HueGroupKind.room,
                        lightIds: [],
                        groupedLightId: 'ga'),
                  ],
                ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Attic'));
    await tester.pump();
    expect(
        tester
            .widget<FilledButton>(find.ancestor(
                of: find.text('Start the hunt'),
                matching: find.byType(FilledButton)))
            .onPressed,
        isNull,
        reason: 'two rooms at least');
    await tester.tap(find.text('Kitchen'));
    await tester.pump();
    await tester.tap(find.text('Start the hunt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Clue 1 of 2'), findsOneWidget);
    expect(find.text('Look in the room called Attic!'), findsOneWidget,
        reason: 'the attic was chosen first');
    expect(speaker.spoken.last.$1, 'Look in the room called Attic!');
    await tester.runAsync(() async {
      await tester.tap(find.text('Light the way'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    expect(puts, contains('/clip/v2/resource/grouped_light/ga'));

    // Not before the riddle has been heard.
    await tester.tap(find.text('Found it!'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Clue 1 of 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text('Found it!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Clue 2 of 2'), findsOneWidget);
    expect(speaker.spoken.last.$1, startsWith('Well done!'));
    expect(speaker.spoken.last.$1, contains('fridge hums'));

    // Walking into the kitchen past its sensor finds it.
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.runAsync(() async {
      motion.add(const HueMotionEvent(sensorId: '5', motion: true));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('You found the treasure!'), findsOneWidget);
    expect(preferences.stars, contains('2026-06-15:treasure'));
    final playback =
        AppScope.of(tester.element(find.byType(TreasureHuntScreen))).playback;
    expect(playback.effect.id, TreasureHunt.treasure('').id);
    await playback.stop(restore: false);
    await tester.pumpAndSettle();
  });

  testWidgets('lights before appointments are set on the bridge',
      (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    final calendar = _FakeCalendar([
      CalendarEvent(title: 'Dentist', start: DateTime(2026, 6, 15, 15, 30)),
      CalendarEvent(title: 'Piano lesson', start: DateTime(2026, 6, 15, 17)),
      CalendarEvent(
          title: 'Holiday', start: DateTime(2026, 6, 15), allDay: true),
    ]);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      calendar: calendar,
    ));
    await tester.scrollUntilVisible(
        find.text('Lights before appointments'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lights before appointments'));
    await tester.pumpAndSettle();
    expect(puts, isNot(contains('POST /api/key/schedules')),
        reason: 'nothing on the bridge until switched on');

    await tester.runAsync(() async {
      await tester.tap(find.text('Light up before appointments'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    // The settings are saved, then the appointments read.
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(calendar.asked, isTrue);
    expect(preferences.calendarLights?.groupId, '1');
    expect(puts.where((p) => p == 'POST /api/key/schedules'), hasLength(2),
        reason: 'one per timed appointment');
    await tester.scrollUntilVisible(find.text('Dentist'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Piano lesson'), findsOneWidget);
    expect(find.text('Holiday'), findsNothing);
  });

  testWidgets('another bridge is chosen from home like a room', (tester) async {
    final bridge = await _connectedBridge(tester, others: const [
      HueCredentials(
        bridge: HueBridgeInfo(
            id: '001788fffe654321', host: '127.0.0.2', name: 'Beach house'),
        applicationKey: 'key',
      ),
    ]);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Switch to Beach house'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(bridge.credentials?.bridge.name, 'Beach house');
    expect(find.text('Beach house'), findsOneWidget);
    expect(bridge.otherBridges.single.bridge.id, '001788fffe123456');
  });

  testWidgets('home is set where the phone is and handed to the phone',
      (tester) async {
    final puts = <String>[];
    final bridge =
        await _connectedBridge(tester, puts: puts, fingerprint: 'ab' * 32);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.load();
    final platform = _FakeHomeAway();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      homeAway: platform,
    ));
    await tester.scrollUntilVisible(find.text('Leaving and coming home'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leaving and coming home'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Set home here'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    expect(puts, contains('POST /api/key/sensors'));
    final settings = preferences.homeAway!;
    expect((settings.latitude, settings.longitude), (45.07, 7.69));
    expect(platform.configs.last?['sensor'], settings.sensorId);
    expect(platform.configs.last?['latitude'], 45.07);

    final hall = find.widgetWithText(ChoiceChip, 'Living room');
    await tester.ensureVisible(hall);
    await tester.pump();
    await tester.tap(hall);
    await tester.pump();
    expect(preferences.homeAway?.hallGroupId, '1');
    expect(platform.configs.last?['hallGroup'], '1');
  });

  testWidgets('rooms list the Hue scenes of each group and recall them',
      (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Rooms & zones'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Rooms & zones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rooms & zones'));
    await tester.pumpAndSettle();
    expect(find.text('Living room'), findsOneWidget);
    expect(find.text('Hue scenes'), findsOneWidget);
    await tester.tap(find.text('Movie night'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(puts, contains('/clip/v2/resource/scene/s1'));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'around the house: away mode, night path, natural light, reminders',
      (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Around the house'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Around the house'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Around the house'));
    await tester.pumpAndSettle();
    expect(find.text('Away mode'), findsOneWidget);

    await tester.tap(find.text('New away mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Living room'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(puts.where((p) => p == 'POST /api/key/schedules'), hasLength(2));

    await tester.scrollUntilVisible(find.text('New night path'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('New night path'));
    await tester.pumpAndSettle();
    expect(find.text('Hallway sensor'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(puts.where((p) => p == 'POST /api/key/rules'), hasLength(2));

    await tester.scrollUntilVisible(find.text('Natural light in a room'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Natural light in a room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Living room').last);
    await tester.pumpAndSettle();
    expect(
        puts.where((p) => p == 'POST /clip/v2/resource/scene'), hasLength(5));
    expect(puts, contains('POST /clip/v2/resource/smart_scene'));
    expect(puts, contains('/clip/v2/resource/smart_scene/s2'),
        reason: 'switched on at once');
    expect(preferences.naturalLightIds, {'s2'});

    // A light reminder: a colour on Tuesdays, off half an hour later.
    await tester.scrollUntilVisible(find.text('New light reminder'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('New light reminder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Plastic out');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Living room'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(puts.where((p) => p == 'POST /api/key/schedules'), hasLength(4));

    // The night switch-off.
    await tester.scrollUntilVisible(find.text('Set the night switch-off'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Set the night switch-off'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Living room'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(puts.where((p) => p == 'POST /api/key/schedules'), hasLength(5));
  });

  testWidgets('a playing effect can be saved as a Hue scene', (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setLastTarget('group:r1');
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    expect(find.text('Save as Hue scene'), findsNothing);
    await tester.runAsync(() async {
      await tester.tap(find.text('Play'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await _showInPlayer(tester, find.text('Save as Hue scene'));
    await tester.tap(find.text('Save as Hue scene'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Blue hour');
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(puts, contains('POST /clip/v2/resource/scene'));
    expect(find.textContaining('in Living room'), findsOneWidget);
    // A command may still be on its way to the bridge: stopping waits for
    // it (up to RateLimitedLightOutput.closeTimeout).
    await tester.runAsync(() async {
      await tester.tap(find.text('Stop'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(seconds: 8));
  });

  Future<FakeBackgroundPlayback> playOceanInLivingRoom(
    WidgetTester tester, {
    bool keepPlaying = true,
    List<String> favorites = const [],
  }) async {
    final bridge = await _connectedBridge(tester);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    for (final id in favorites.reversed) {
      await preferences.toggleFavorite(id);
    }
    await preferences.setLastTarget('group:r1');
    await preferences.setKeepPlayingScreenOff(keepPlaying);
    final background = FakeBackgroundPlayback();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      background: background,
    ));
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Play'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    return background;
  }

  // The phone locks and unlocks (no frames are drawn while paused).
  void lockAndUnlock(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testWidgets('the notification (and a Wear OS watch) plays the next favourite',
      (tester) async {
    final background =
        await playOceanInLivingRoom(tester, favorites: ['ocean', 'aurora']);
    expect(background.favouriteLabel, 'Next favourite');
    expect(background.bedtimeLabel, 'Bedtime');
    await tester.runAsync(() async {
      background.press('favourite');
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    final playback =
        AppScope.of(tester.element(find.byType(Navigator).first)).playback;
    expect(playback.effect.id, 'aurora');
    await tester.runAsync(() async {
      background.press('favourite');
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(playback.effect.id, 'ocean', reason: 'round and round');
    await tester.runAsync(playback.stop);
    await tester.pumpAndSettle();
  });

  testWidgets('on Android an effect plays on with the screen off',
      (tester) async {
    final background = await playOceanInLivingRoom(tester);
    expect(background.shown, isTrue);
    expect(background.title, 'Ocean');
    expect(background.text, 'Living room');

    lockAndUnlock(tester);
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget, reason: 'the effect went on');

    // Stop from the notification.
    background.pressStop();
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);
    expect(background.shown, isFalse);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('with the setting off, locking the phone stops the effect',
      (tester) async {
    final background = await playOceanInLivingRoom(tester, keepPlaying: false);
    expect(background.shown, isFalse);
    lockAndUnlock(tester);
    await tester.pump();
    expect(find.text('Play'), findsOneWidget);
    // Let the light commands started in real time finish, then the
    // restore and the output's close timeout run out in test time.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('wake-up and bedtime routines are listed and created',
      (tester) async {
    final puts = <String>[];
    final bridge = await _connectedBridge(tester, puts: puts);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.scrollUntilVisible(find.text('Wake-up & bedtime'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Wake-up & bedtime'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Wake-up & bedtime'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(find.text('School days'), findsOneWidget);
    expect(find.textContaining('7:00 AM · Mon, Tue, Wed, Thu, Fri'),
        findsOneWidget);
    expect(find.textContaining('Living room · 30 min'), findsOneWidget);
    // Below the routines: ok-to-wake lights and scheduled effects.
    final list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.text('Mia'), 200, scrollable: list);
    expect(find.textContaining('Amber from 7:30 PM, green at 6:45 AM'),
        findsOneWidget);
    await tester.scrollUntilVisible(find.text('New ok-to-wake light'), 100,
        scrollable: list);
    await tester.scrollUntilVisible(find.text('Evening fire'), 200,
        scrollable: list);
    expect(find.text('Scheduled effects'), findsOneWidget);
    expect(find.textContaining('until 10:00 PM'), findsOneWidget);
    await tester.drag(list, const Offset(0, 2000));
    await tester.pumpAndSettle();

    // Switch it off.
    await tester.runAsync(() async {
      await tester.tap(find.byType(Switch).first);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(puts, contains('/clip/v2/resource/behavior_instance/w1'));

    // A new bedtime routine for the living room.
    await tester.tap(find.text('New routine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to sleep').first);
    await tester.pump();
    expect(find.text('10:30 PM'), findsOneWidget);
    expect(find.text('Every day'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Living room'));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(puts, contains('POST /clip/v2/resource/behavior_instance'));
    expect(find.text('New routine'), findsOneWidget,
        reason: 'back on the list');
  });

  testWidgets('the wall panel shows the time, rooms and favourites',
      (tester) async {
    tester.view.physicalSize = const Size(2048, 1536);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final bridge = await _connectedBridge(tester);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.toggleFavorite('ocean');
    await tester.pumpWidget(LumiFxApp(
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      clock: () => DateTime(2026, 6, 15, 10, 30),
    ));
    await tester.tap(find.byTooltip('Wall panel'));
    await tester.pumpAndSettle();
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.textContaining('June 15'), findsOneWidget);
    expect(find.text('Living room'), findsOneWidget);
    expect(find.text('Movie night'), findsOneWidget, reason: 'Hue scenes');

    // A favourite plays at once, on the last room used (here the preview).
    await tester.tap(find.text('Ocean'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MiniPlayer), findsOneWidget);

    // After two minutes without a touch the panel dims; a tap wakes it.
    await tester.pump(const Duration(minutes: 2, seconds: 2));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity).last).opacity,
      greaterThan(0.5),
    );
    await tester.tapAt(const Offset(500, 300));
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity).last).opacity,
      0,
    );
    await tester.tap(find.bySemanticsLabel('Stop'));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('player offers entertainment areas and reports start errors',
      (tester) async {
    final bridge = await _connectedBridge(tester);
    expect(bridge.status, BridgeStatus.connected);
    await tester.pumpWidget(
      LumiFxApp(
        clock: () => DateTime(2026, 6, 15, 12),
        bridge: bridge,
        discovery: _FakeDiscovery(),
        preferences: PreferencesController(store: InMemoryKeyValueStore()),
        audioInput: FakeAudioInput(),
      ),
    );

    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();

    // These credentials predate Entertainment support (no client key), so
    // areas are not offered and the player says why.
    await _showInPlayer(tester, find.textContaining('pair again'));
    expect(find.textContaining('pair again'), findsOneWidget);
    await _showInPlayer(tester, find.text('Preview only'));
    await tester.tap(find.text('Preview only'));
    await tester.pumpAndSettle();
    expect(find.text('TV area · streaming'), findsNothing);
    expect(find.text('Living room · 1 light'), findsWidgets);

    await tester.tap(find.text('Living room · 1 light').last);
    await tester.pumpAndSettle();
    expect(find.text('Sofa'), findsOneWidget);
  });

  testWidgets('player offers entertainment areas when streaming is possible',
      (tester) async {
    final bridge = await _connectedBridge(tester, clientKey: 'A' * 32);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    await _showInPlayer(tester, find.text('Preview only'));
    expect(find.textContaining('pair again'), findsNothing);

    await tester.tap(find.text('Preview only'));
    await tester.pumpAndSettle();
    expect(find.text('TV area · streaming'), findsWidgets);
    await tester.tap(find.text('TV area · streaming').last);
    await tester.pumpAndSettle();
    expect(find.text('Channel 0'), findsOneWidget);
  });
}

/// Scrolls the player down to [text], below its picture.
Future<void> _showInPlayer(WidgetTester tester, Finder text) async {
  final page = find
      .descendant(
          of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(text, 150, scrollable: page);
  if (tester.getCenter(text).dy < 100) {
    // From under the bar.
    await tester.drag(page, const Offset(0, 140));
  }
  await tester.pump(const Duration(milliseconds: 100));
}

/// The tablet layouts: a wide window, as on an iPad or a 10" tablet.
Future<void> _pumpWideApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(2048, 2732);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await _pumpApp(tester);
}

void _tabletTests() {
  testWidgets('the home greets by the hour', (tester) async {
    for (final (hour, greeting) in [
      (4, 'Good night'),
      (5, 'Good morning'),
      (12, 'Good afternoon'),
      (18, 'Good evening'),
      (22, 'Good night'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _pumpApp(tester, clock: () => DateTime(2026, 6, 15, hour));
      expect(find.text(greeting), findsOneWidget, reason: '$hour');
      expect(find.byType(HomeSky), findsOneWidget);
    }
  });

  testWidgets('the player names the effect in its bar once scrolled away',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    Finder inBar() => find.descendant(
        of: find.byType(SliverAppBar),
        matching: find.text('Emerald Trickster'));
    expect(inBar(), findsNothing);
    expect(find.text('Emerald Trickster'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(inBar(), findsOneWidget);
  });

  testWidgets('on a tablet the home sections sit side by side', (tester) async {
    await _pumpWideApp(tester);
    final scenes = tester.getTopLeft(find.text('Scenes'));
    final stories = tester.getTopLeft(find.text('Stories'));
    final shows = tester.getTopLeft(find.text('Light shows'));
    final interactive = tester.getTopLeft(find.text('Interactive'));
    double top(String title) => tester
        .getTopLeft(find.ancestor(
            of: find.text(title), matching: find.byType(PictureTile)))
        .dy;
    for (final other in ['Stories', 'Light shows', 'Interactive']) {
      expect(top(other), top('Scenes'), reason: other);
    }
    expect(shows.dx, greaterThan(stories.dx));
    expect(interactive.dx, greaterThan(shows.dx));
    expect(stories.dx, greaterThan(scenes.dx));
    expect(interactive.dx, greaterThan(stories.dx));
  });

  testWidgets('on a tablet the effects form a grid and the player two panes',
      (tester) async {
    await _pumpWideApp(tester);
    await tester.tap(find.text('Stories'));
    await tester.pumpAndSettle();
    final first = tester.getTopLeft(find.text('Emerald Trickster'));
    final second = tester.getTopLeft(find.text('Enchanted Fairy'));
    expect(second.dy, first.dy, reason: 'two cards share the first row');
    expect(second.dx, greaterThan(first.dx));

    await tester.tap(find.text('Emerald Trickster'));
    await tester.pumpAndSettle();
    // The picture with the lamps is on the left; where it plays and the
    // Play button are on the right.
    final lamp = tester.getCenter(find.text('Lamp 1'));
    final target = tester.getCenter(find.text('Play on'));
    final play = tester.getCenter(find.text('Play'));
    expect(target.dx, greaterThan(lamp.dx + 200));
    expect(play.dx, greaterThan(lamp.dx + 200));
    expect(play.dy, greaterThan(target.dy));
    expect(find.text('Brightness'), findsOneWidget);
  });
}

/// Opens [location] as the system does with a tapped link.
Future<void> _openLink(WidgetTester tester, String location) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      const JSONMethodCodec().encodeMethodCall(
          MethodCall('pushRouteInformation', {'location': location})),
      (_) {});
}

Future<void> _open(WidgetTester tester, Widget screen) async {
  unawaited(tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute<void>(builder: (_) => screen)));
  await tester.pumpAndSettle();
}

/// The app with a bridge; what is sent to it goes in [puts].
Future<(BridgeController, PreferencesController)> _pumpWithBridge(
    WidgetTester tester, List<String> puts,
    {HomeAwayPlatform homeAway = const NoHomeAway()}) async {
  final bridge =
      await _connectedBridge(tester, puts: puts, fingerprint: 'ab' * 32);
  final preferences = PreferencesController(store: InMemoryKeyValueStore());
  await preferences.setOnboardingDone();
  await preferences.load();
  await tester.pumpWidget(LumiFxApp(
    clock: () => DateTime(2026, 6, 15, 12),
    bridge: bridge,
    discovery: _FakeDiscovery(),
    preferences: preferences,
    audioInput: FakeAudioInput(),
    homeAway: homeAway,
  ));
  await tester.pumpAndSettle();
  return (bridge, preferences);
}

void _auditTests() {
  testWidgets('a link that names nothing opens no second home', (tester) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.setKidsLocked(true);
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(KidsModeScreen), findsOneWidget);
    for (final link in ['lumifx://app/', 'lumifx://app/nothing', '/other']) {
      await _openLink(tester, link);
      await tester.pumpAndSettle();
      expect(find.byType(KidsModeScreen), findsOneWidget, reason: link);
      expect(find.byType(HomeScreen), findsNothing, reason: link);
    }
  });

  testWidgets('a link to a room the bridge does not have plays nowhere',
      (tester) async {
    await _pumpWithBridge(tester, []);
    final playback =
        AppScope.of(tester.element(find.byType(HomeScreen))).playback;
    await _openLink(tester, 'lumifx://app/play/aurora?room=Attic');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(playback.status, PlaybackStatus.idle);
    expect(find.text('There\u2019s no room or area called “Attic”.'),
        findsNothing);
    expect(find.textContaining('called “Attic”'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets(
      'a shared tune is added once a grown-up agrees, beside one\'s own',
      (tester) async {
    await _pumpApp(tester);
    final preferences =
        AppScope.of(tester.element(find.byType(HomeScreen))).preferences;
    const mine = MyTune(name: 'Song', notes: [(Duration.zero, 1)]);
    const theirs = MyTune(name: 'Song', notes: [(Duration.zero, 5)]);
    await preferences.saveTune(mine);
    final link = AppLink.tune(theirs.name, theirs.encoded);
    await _openLink(tester, link);
    await tester.pumpAndSettle();
    expect(find.text('Add the tune “Song”?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(preferences.myTunes, hasLength(1));

    await _openLink(tester, link);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(preferences.myTunes, hasLength(2));
    expect(preferences.myTunes.firstWhere((t) => t.name == 'Song').encoded,
        mine.encoded,
        reason: 'one\'s own is still there');
    expect(find.byType(LightPianoScreen), findsOneWidget);
  });

  testWidgets('a sync link says what goes where, only within the home',
      (tester) async {
    await _pumpApp(tester);
    await _openLink(tester, AppLink.sync('8.8.8.8', 4000, '123456'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('That address is not on the home Wi-Fi.'), findsOneWidget);
    await _openLink(tester, AppLink.sync('192.168.1.9', 4000, '123456'));
    await tester.pumpAndSettle();
    expect(find.textContaining('192.168.1.9'), findsOneWidget);
    expect(find.textContaining('children\'s names'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a new ok-to-wake light goes to the room the old API knows',
      (tester) async {
    final posts = <Object?>[];
    final bridge = await _connectedBridge(tester, bodies: posts);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: PreferencesController(store: InMemoryKeyValueStore()),
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
    await _open(tester, const OkToWakeEditor());
    await tester.runAsync(() async {
      await tester.tap(find.text('Save'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(posts, isNotEmpty);
    for (final body in posts) {
      expect(jsonEncode(body), contains('/groups/1/action'));
    }
  });

  testWidgets('forgetting the bridge stops the lights and the watching',
      (tester) async {
    final platform = _FakeHomeAway();
    final (bridge, preferences) =
        await _pumpWithBridge(tester, [], homeAway: platform);
    await preferences.setHomeAway(
        const HomeAwaySettings(latitude: 45, longitude: 7, sensorId: '5'));
    await tester.pump();
    expect(platform.configs.last?['sensor'], '5');
    final context = tester.element(find.byType(HomeScreen));
    final playback = AppScope.of(context).playback;
    await tester.runAsync(() async {
      await playback.start();
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(playback.status, isNot(PlaybackStatus.idle));

    unawaited(confirmForgetBridge(context, bridge));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Forget'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    for (var i = 0; i < 10 && bridge.credentials != null; i++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pumpAndSettle();
    expect(playback.status, PlaybackStatus.idle);
    expect(bridge.credentials, isNull);
    expect(preferences.homeAway, isNull);
    expect(platform.configs.last, isNull, reason: 'the phone stops watching');
  });

  testWidgets('a child removed takes the voices of their dreams along',
      (tester) async {
    final voices = _DeletedVoices();
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.load();
    await preferences.addChild('Anna');
    final leo = await preferences.addChild('Leo');
    final dream = Dream.told(
        id: 'd1', child: leo, date: DateTime(2026, 6, 14), words: 'snow');
    await preferences.saveDream(dream);
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: _FakeDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      voices: voices,
    ));
    await tester.pumpAndSettle();
    await _open(tester, const RoutinesScreen());
    await tester.tap(find.byTooltip('Children'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(preferences.children.single.name, 'Anna');
    expect(voices.deleted, [dream.recordingKey]);
  });

  testWidgets('the privacy policy can be read in the app, in one language',
      (tester) async {
    await _pumpApp(tester);
    await _open(tester, const SettingsScreen());
    await tester.scrollUntilVisible(find.text('Open-source licences'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Privacy policy'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.text('LumiFX Privacy Policy'), findsOneWidget);
    final document = File(PrivacyScreen.asset).readAsStringSync();
    final english = PrivacyScreen.textFor(document, 'de');
    final italian = PrivacyScreen.textFor(document, 'it');
    expect(english, contains('## Children'));
    expect(english, isNot(contains('## Minori')));
    expect(italian, startsWith('# Informativa sulla privacy'));
    expect(PrivacyScreen.blocksOf('One\ntwo\n\n- a\n  b\n- c'),
        ['One two', '- a b', '- c']);
  });

  // Overflows are errors in tests: the page only has to be shown.
  for (final (name, screen) in <(String, Widget)>[
    ('routines', const RoutinesScreen()),
    ('feelings', const FeelingsScreen()),
    ('the farm', const FarmScreen(seed: 1)),
    ('the weekly report', const WeeklyReportScreen()),
    ('the advent calendar', const AdventScreen()),
    ('the monster spray', const MonsterSprayScreen()),
    ('the bridge set-up', const BridgeSetupScreen()),
    ('the star shop', const StarShopScreen()),
    ('the referee', const BoardGameScreen()),
    ('counting', const CountingScreen(seed: 1)),
  ]) {
    testWidgets('$name fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpApp(tester, clock: () => DateTime(2026, 12, 15, 12));
      await tester.pumpAndSettle();
      // The home is not what is looked at here.
      tester.takeException();
      await _open(tester, screen);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 3; i++) {
        final page = find.byType(Scrollable);
        if (page.evaluate().isEmpty) {
          break;
        }
        await tester.drag(page.last, const Offset(0, -400),
            warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
    });
  }
}

class _DeletedVoices extends NoVoiceRecordings {
  final deleted = <String>[];

  @override
  Future<void> deleteStory(String storyId) async => deleted.add(storyId);
}
