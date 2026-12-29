import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'src/app.dart';
import 'src/core/audio/audio_input.dart';
import 'src/core/audio/phone_audio_input.dart';
import 'src/core/background_playback.dart';
import 'src/core/calendar/calendar_source.dart';
import 'src/core/cast/cast.dart';
import 'src/core/home_away_platform.dart';
import 'src/core/hue/hue_discovery.dart';
import 'src/core/lamps/lamp_finder.dart';
import 'src/core/lamps/phone_ble.dart';
import 'src/core/live_activity.dart';
import 'src/core/nfc/nfc_writer.dart';
import 'src/core/notification_lights_platform.dart';
import 'src/core/phone_files.dart';
import 'src/core/photos/photo_picker.dart';
import 'src/core/problems.dart';
import 'src/core/song/lyrics_source.dart';
import 'src/core/song/now_playing_source.dart';
import 'src/core/song/song_ear.dart';
import 'src/core/sound/sound_player.dart';
import 'src/core/speech/speaker.dart';
import 'src/core/speech/voice_recordings.dart';
import 'src/core/weather/weather.dart';
import 'src/features/bridge/bridge_controller.dart';
import 'src/features/bridge/credential_store.dart';
import 'src/features/bridge/remote_access.dart';
import 'src/features/common/font_licences.dart';
import 'src/features/library/preferences_controller.dart';
import 'src/features/shortcuts/app_shortcuts.dart';
import 'src/features/shortcuts/home_widgets.dart';
import 'src/features/tv/plugin_camera_input.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  watchForProblems();
  registerFontLicences();
  // One quick platform call: Android 10+ can also feed Music Sync with
  // what the phone itself plays. No answer is no reason to keep the first
  // screen waiting.
  final phoneAudioCheck = PhoneAudioInput.ifSupported()
      .timeout(const Duration(seconds: 2), onTimeout: () => null);
  final files = ChannelPhoneFiles();
  unawaited(files.tidy());
  final discovery = CompositeBridgeDiscovery([
    const MdnsBridgeDiscovery(),
    CloudBridgeDiscovery(),
  ]);
  final store = SharedPreferencesStore();
  final credentials = SecureCredentialStore();
  await forgetEarlierInstall(store, credentials);
  final bridge = BridgeController(
    store: credentials,
    discovery: discovery,
    remote: RemoteAccess(
      store: credentials,
      openBrowser: (page) =>
          launchUrl(page, mode: LaunchMode.externalApplication),
    ),
  );
  unawaited(bridge.initialize());
  // Loaded before the first frame: nothing can be changed (and saved over
  // the stored scenes, profiles and stars) before they are read.
  final preferences = PreferencesController(store: store);
  await preferences.load();
  final phoneAudio = await phoneAudioCheck;
  runApp(
    LumiFxApp(
      bridge: bridge,
      discovery: discovery,
      preferences: preferences,
      audioInput: MicrophoneAudioInput(),
      phoneAudioInput: phoneAudio,
      shortcuts: const QuickActionsShortcuts(),
      widgets: const ChannelHomeWidgets(),
      castDiscovery: const NsdCastDiscovery(),
      lampFinder: const NetworkLampFinder(),
      bluetooth: PhoneBleRadio(),
      lampKeys: credentials,
      background: ChannelBackgroundPlayback(),
      sound: AudioplayersSoundPlayer(),
      camera: PluginCameraInput(),
      speaker: TtsSpeaker(voiceFor: preferences.speechVoiceFor),
      photos: PluginPhotoPicker(),
      weather: OpenMeteoWeather(),
      voices: FileVoiceRecordings(),
      voiceRecorder: PluginVoiceRecorder(),
      voicePlayer: AudioplayersVoicePlayer(),
      nfc: ChannelNfcWriter(),
      notificationLights: ChannelNotificationLights(),
      liveActivity: ChannelLiveActivity(),
      calendar: ChannelCalendar(),
      homeAway: ChannelHomeAway(),
      nowPlaying: ChannelNowPlaying(),
      lyrics: LrclibLyrics(),
      songRecogniser: ChannelSongRecogniser(),
      files: files,
    ),
  );
}
