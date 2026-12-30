import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app.dart';
import 'package:lumifx/src/core/audio/audio_input.dart';
import 'package:lumifx/src/core/background_playback.dart';
import 'package:lumifx/src/core/cast/cast.dart';
import 'package:lumifx/src/core/hue/hue_discovery.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/lamp_finder.dart';
import 'package:lumifx/src/core/phone_files.dart';
import 'package:lumifx/src/core/song/lyrics_source.dart';
import 'package:lumifx/src/core/song/now_playing_source.dart';
import 'package:lumifx/src/core/song/song_ear.dart';
import 'package:lumifx/src/core/photos/photo_picker.dart';
import 'package:lumifx/src/core/sound/sound_player.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/shortcuts/home_widgets.dart';

import 'fake_audio_input.dart';

/// Starts the app past its welcome pages, at noon of a day in June, and
/// gives back its preferences.
Future<PreferencesController> pumpLumiFx(
  WidgetTester tester, {
  BridgeController? bridge,
  PhoneFiles files = const NoPhoneFiles(),
  SoundPlayer sound = const NoSoundPlayer(),
  AudioInput? microphone,
  AudioInput? phoneAudio,
  NowPlayingSource nowPlaying = const NoNowPlaying(),
  LyricsSource lyrics = const NoLyrics(),
  SongRecogniser songRecogniser = const NoSongRecogniser(),
  VoiceRecordings? voices,
  VoiceRecorder voiceRecorder = const NoVoiceRecorder(),
  VoicePlayer voicePlayer = const NoVoicePlayer(),
  PhotoPicker photos = const NoPhotoPicker(),
  HomeWidgets widgets = const NoHomeWidgets(),
  CastDiscovery castDiscovery = const NoCastDiscovery(),
  InternetAddress? tvAddress,
  LampFinder lampFinder = const NoLampFinder(),
  BleRadio bluetooth = const NoBleRadio(),
  BackgroundPlayback background = const NoBackgroundPlayback(),
  DateTime? now,
}) async {
  final controller =
      bridge ?? BridgeController(store: InMemoryCredentialStore());
  if (bridge == null) {
    await tester.runAsync(controller.initialize);
  }
  // In the test's own zone: later writes must chain onto futures of this
  // zone to complete in fake time.
  final preferences = PreferencesController(store: InMemoryKeyValueStore());
  await preferences.setOnboardingDone();
  await preferences.setHealthRead();
  await preferences.load();
  await tester.pumpWidget(LumiFxApp(
    bridge: controller,
    discovery: const NoDiscovery(),
    preferences: preferences,
    audioInput: microphone ?? FakeAudioInput(),
    phoneAudioInput: phoneAudio,
    files: files,
    sound: sound,
    nowPlaying: nowPlaying,
    lyrics: lyrics,
    songRecogniser: songRecogniser,
    voices: voices,
    voiceRecorder: voiceRecorder,
    voicePlayer: voicePlayer,
    photos: photos,
    widgets: widgets,
    castDiscovery: castDiscovery,
    tvAddress: tvAddress,
    lampFinder: lampFinder,
    bluetooth: bluetooth,
    background: background,
    clock: () => now ?? DateTime(2026, 6, 15, 12),
  ));
  await tester.pumpAndSettle();
  return preferences;
}

class NoDiscovery implements BridgeDiscovery {
  const NoDiscovery();

  @override
  Stream<HueBridgeInfo> discover(
          {Duration timeout = const Duration(seconds: 5)}) =>
      const Stream.empty();
}

/// Scrolls the page until [finder] shows.
Future<void> scrollTo(WidgetTester tester, Finder finder,
    {double step = 200}) async {
  await tester.scrollUntilVisible(finder, step,
      scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}
