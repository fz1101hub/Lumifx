import 'package:flutter/widgets.dart';

import 'core/calendar/calendar_source.dart';
import 'core/home_away_platform.dart';
import 'core/audio/audio_input.dart';
import 'core/background_playback.dart';
import 'core/cast/cast.dart';
import 'core/hue/hue_discovery.dart';
import 'core/live_activity.dart';
import 'core/nfc/nfc_writer.dart';
import 'core/notification_lights_platform.dart';
import 'core/phone_files.dart';
import 'core/photos/photo_picker.dart';
import 'core/speech/speaker.dart';
import 'core/speech/voice_recordings.dart';
import 'core/weather/weather.dart';
import 'features/house/calendar_lights.dart';
import 'features/house/door_watch.dart';
import 'features/bridge/bridge_controller.dart';
import 'features/effects/playback_controller.dart';
import 'features/lamps/lamps_controller.dart';
import 'features/library/effect_library.dart';
import 'features/library/preferences_controller.dart';
import 'features/shortcuts/home_widgets.dart';
import 'features/story_tv/story_tv.dart';

/// App-wide services, provided at the root of the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({
    required this.bridge,
    required this.discovery,
    required this.preferences,
    required this.audioInput,
    required this.playback,
    required this.library,
    this.background = const NoBackgroundPlayback(),
    this.clock = DateTime.now,
    this.phoneAudioInput,
    this.photos = const NoPhotoPicker(),
    this.weather = const NoWeatherService(),
    this.voices,
    this.voiceRecorder = const NoVoiceRecorder(),
    this.voicePlayer = const NoVoicePlayer(),
    this.speaker = const NoSpeaker(),
    this.nfc = const NoNfcWriter(),
    this.notificationLights = const NoNotificationLights(),
    this.liveActivity = const NoLiveActivity(),
    this.calendar = const NoCalendar(),
    this.calendarLights,
    this.doors,
    this.homeAway = const NoHomeAway(),
    this.files = const NoPhoneFiles(),
    this.widgets = const NoHomeWidgets(),
    this.castDiscovery = const NoCastDiscovery(),
    this.storyTv,
    this.lamps,
    required super.child,
    super.key,
  });

  final BridgeController bridge;
  final BridgeDiscovery discovery;
  final PreferencesController preferences;

  /// Microphone for Music Sync.
  final AudioInput audioInput;

  /// The phone's own audio for Music Sync; null where the platform cannot
  /// capture it.
  final AudioInput? phoneAudioInput;

  /// What plays on the lights, for the whole app: it keeps playing while
  /// the user moves between screens.
  final PlaybackController playback;

  /// Built-in effects and the user's own scenes.
  final EffectLibrary library;

  /// Playing on with the screen off (Android).
  final BackgroundPlayback background;

  /// Today, for the seasonal stories (tests pass a fixed date).
  final DateTime Function() clock;

  /// Photos to make scenes from.
  final PhotoPicker photos;

  /// The weather for the weather lights.
  final WeatherService weather;

  /// Story lines in the user's own voice.
  final VoiceRecordings? voices;
  final VoiceRecorder voiceRecorder;
  final VoicePlayer voicePlayer;

  /// The phone's voice, for words said aloud in the games.
  final Speaker speaker;

  /// Writes links on NFC stickers.
  final NfcWriter nfc;

  /// Flashes the lights for chosen apps' notifications (Android).
  final NotificationLightsPlatform notificationLights;

  /// The effect playing on the iPhone's lock screen.
  final LiveActivity liveActivity;

  /// The phone's appointments, and the lights before them.
  final CalendarSource calendar;
  final CalendarLightsSync? calendarLights;

  /// The doors and windows with a Hue contact sensor.
  final DoorWatch? doors;

  /// The phone's own geofencing, for leaving and coming home.
  final HomeAwayPlatform homeAway;

  /// The system's file picker and share sheet.
  final PhoneFiles files;

  /// The widgets on the phone's home screen.
  final HomeWidgets widgets;

  /// The televisions with Google Cast on the Wi-Fi.
  final CastDiscovery castDiscovery;

  /// The pictures of the stories on the television.
  final StoryTv? storyTv;

  /// The lamps of other makers.
  final LampsController? lamps;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      bridge != oldWidget.bridge ||
      discovery != oldWidget.discovery ||
      preferences != oldWidget.preferences ||
      audioInput != oldWidget.audioInput ||
      playback != oldWidget.playback ||
      library != oldWidget.library ||
      background != oldWidget.background ||
      phoneAudioInput != oldWidget.phoneAudioInput ||
      photos != oldWidget.photos ||
      weather != oldWidget.weather ||
      voices != oldWidget.voices ||
      voiceRecorder != oldWidget.voiceRecorder ||
      voicePlayer != oldWidget.voicePlayer ||
      speaker != oldWidget.speaker ||
      nfc != oldWidget.nfc ||
      notificationLights != oldWidget.notificationLights ||
      liveActivity != oldWidget.liveActivity ||
      calendar != oldWidget.calendar ||
      calendarLights != oldWidget.calendarLights ||
      doors != oldWidget.doors ||
      files != oldWidget.files ||
      widgets != oldWidget.widgets ||
      castDiscovery != oldWidget.castDiscovery ||
      storyTv != oldWidget.storyTv ||
      lamps != oldWidget.lamps ||
      homeAway != oldWidget.homeAway;
}
