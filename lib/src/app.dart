import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'core/audio/audio_input.dart';
import 'core/background_playback.dart';
import 'core/calendar/calendar_source.dart';
import 'core/cast/cast.dart';
import 'core/home_away_platform.dart';
import 'core/hue/hue_contact.dart';
import 'core/hue/hue_discovery.dart';
import 'core/lamps/ble_radio.dart';
import 'core/lamps/lamp_finder.dart';
import 'core/live_activity.dart';
import 'core/nfc/nfc_writer.dart';
import 'core/notification_lights_platform.dart';
import 'core/phone_files.dart';
import 'core/photos/photo_picker.dart';
import 'core/screen_wake.dart';
import 'core/song/lyrics_source.dart';
import 'core/song/now_playing_source.dart';
import 'core/song/song_ear.dart';
import 'core/sound/sound_player.dart';
import 'core/speech/speaker.dart';
import 'core/speech/voice_recordings.dart';
import 'core/weather/weather.dart';
import 'features/bridge/bridge_controller.dart';
import 'features/bridge/credential_store.dart';
import 'features/buttons/hue_button_listener.dart';
import 'features/common/app_text.dart';
import 'features/common/look.dart';
import 'features/effects/catalog/effect_catalog.dart';
import 'features/effects/effect_palette.dart';
import 'features/effects/mini_player.dart';
import 'features/effects/playback_controller.dart';
import 'features/effects/player_route.dart';
import 'features/effects/playing_route.dart';
import 'features/effects/read_aloud.dart';
import 'features/home/home_screen.dart';
import 'features/house/calendar_lights.dart';
import 'features/house/door_watch.dart';
import 'features/house/home_away.dart';
import 'features/kids/kids_mode.dart';
import 'features/lamps/lamps_controller.dart';
import 'features/library/effect_library.dart';
import 'features/library/preferences_controller.dart';
import 'features/links/app_link.dart';
import 'features/links/link_handler.dart';
import 'features/notifications/notification_lights_sync.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shortcuts/app_shortcuts.dart';
import 'features/shortcuts/home_widgets.dart';
import 'features/shortcuts/shortcuts_bridge.dart';
import 'features/stickers/sticker_album_screen.dart';
import 'features/stickers/sticker_watch.dart';
import 'features/story_tv/story_tv.dart';
import 'features/tv/camera_input.dart';

class LumiFxApp extends StatefulWidget {
  const LumiFxApp({
    required this.bridge,
    required this.discovery,
    required this.preferences,
    required this.audioInput,
    this.phoneAudioInput,
    this.shortcuts = const NoShortcuts(),
    this.widgets = const NoHomeWidgets(),
    this.castDiscovery = const NoCastDiscovery(),
    this.tvAddress,
    this.lampFinder = const NoLampFinder(),
    this.bluetooth = const NoBleRadio(),
    this.lampKeys,
    this.screenWake = const WakelockScreenWake(),
    this.background = const NoBackgroundPlayback(),
    this.clock = DateTime.now,
    this.sound = const NoSoundPlayer(),
    this.camera = const NoCameraInput(),
    this.speaker = const NoSpeaker(),
    this.photos = const NoPhotoPicker(),
    this.weather = const NoWeatherService(),
    this.voices,
    this.voiceRecorder = const NoVoiceRecorder(),
    this.voicePlayer = const NoVoicePlayer(),
    this.nfc = const NoNfcWriter(),
    this.notificationLights = const NoNotificationLights(),
    this.liveActivity = const NoLiveActivity(),
    this.calendar = const NoCalendar(),
    this.homeAway = const NoHomeAway(),
    this.nowPlaying = const NoNowPlaying(),
    this.lyrics = const NoLyrics(),
    this.songRecogniser = const NoSongRecogniser(),
    this.files = const NoPhoneFiles(),
    this.locale,
    @visibleForTesting this.fontFallback,
    super.key,
  });

  final BridgeController bridge;
  final BridgeDiscovery discovery;
  final PreferencesController preferences;
  final AudioInput audioInput;

  /// Music Sync from the phone's own audio, where the platform allows it.
  final AudioInput? phoneAudioInput;

  /// Home-screen shortcuts to the favourite effects.
  final AppShortcuts shortcuts;

  /// The home-screen widgets of the favourite effects and of the days
  /// waited for.
  final HomeWidgets widgets;

  /// The televisions with Google Cast on the Wi-Fi.
  final CastDiscovery castDiscovery;

  /// Where to serve the stories' pictures instead of the phone's address
  /// on the Wi-Fi (tests).
  final InternetAddress? tvAddress;

  /// Looks for the lamps of other makers on the Wi-Fi.
  final LampFinder lampFinder;

  /// For the Hue lamps with Bluetooth.
  final BleRadio bluetooth;

  /// Keeps their keys; null keeps them only while the app is open (tests).
  final CredentialStore? lampKeys;

  /// Keeps the screen on while an effect plays.
  final ScreenWake screenWake;

  /// Keeps effects playing with the screen off (Android).
  final BackgroundPlayback background;

  /// Today, for the seasonal stories on the home.
  final DateTime Function() clock;

  /// Plays the ambient sounds of effects.
  final SoundPlayer sound;

  /// Watches the TV for TV Sync.
  final CameraInput camera;

  /// Reads stories aloud.
  final Speaker speaker;

  /// Photos to make scenes from.
  final PhotoPicker photos;

  /// The weather for the weather lights.
  final WeatherService weather;

  /// Story lines in the user's own voice; none by default.
  final VoiceRecordings? voices;

  /// Writes links on NFC stickers (Android).
  final NfcWriter nfc;

  /// Flashes the lights for chosen apps' notifications (Android).
  final NotificationLightsPlatform notificationLights;

  /// The effect playing on the iPhone's lock screen.
  final LiveActivity liveActivity;

  /// The phone's appointments, for the lights before them.
  final CalendarSource calendar;

  /// The phone's own geofencing, for leaving and coming home.
  final HomeAwayPlatform homeAway;

  /// For the effect that follows the song playing.
  final NowPlayingSource nowPlaying;
  final LyricsSource lyrics;
  final SongRecogniser songRecogniser;

  /// The system's file picker, for backups.
  final PhoneFiles files;
  final VoiceRecorder voiceRecorder;
  final VoicePlayer voicePlayer;

  /// Forces a language; null follows the device (tests pass one).
  final Locale? locale;

  /// Font families to fall back on for scripts Roboto lacks. Phones do
  /// this by themselves; the screenshot test, which has no system fonts,
  /// passes a Japanese font here.
  final List<String>? fontFallback;

  @override
  State<LumiFxApp> createState() => _LumiFxAppState();
}

class _LumiFxAppState extends State<LumiFxApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _routes = RouteTracker();
  late final EffectLibrary _library = EffectLibrary(widget.preferences);
  late final LampsController _lamps;
  late final PlaybackController _playback;
  late final VoiceRecordings _voices = widget.voices ?? NoVoiceRecordings();
  late final LinkHandler _links;
  late final HueButtonListener _buttons;
  late final DoorWatch _doors;
  late final ReadAloud _readAloud;
  late final StickerWatch _stickers;
  late final StoryTv _storyTv;
  late final NotificationLightsSync _notificationLights;
  late final CalendarLightsSync _calendarLights;
  late final HomeAwaySync _homeAway;
  StreamSubscription<PlaybackNotice>? _notices;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lamps = LampsController(
      preferences: widget.preferences,
      secrets: widget.lampKeys ?? InMemoryCredentialStore(),
      finder: widget.lampFinder,
      bluetooth: widget.bluetooth,
    );
    _playback = PlaybackController(
      effect: effectCatalog.first,
      bridge: widget.bridge,
      preferences: widget.preferences,
      audioInput: widget.audioInput,
      phoneAudioInput: widget.phoneAudioInput,
      screenWake: widget.screenWake,
      resolveEffect: _library.byId,
      sound: widget.sound,
      camera: widget.camera,
      nowPlaying: widget.nowPlaying,
      lyrics: widget.lyrics,
      songRecogniser: widget.songRecogniser,
      lamps: _lamps,
    );
    _notices = _playback.notices.listen(_showNotice);
    unawaited(_voices.load());
    didChangeAccessibilityFeatures();
    widget.background.onStop = () => unawaited(_playback.stop());
    widget.background.onAction =
        (action) => unawaited(_backgroundAction(action));
    _playback.addListener(_syncBackground);
    widget.preferences.addListener(_syncBackground);
    widget.preferences.addListener(_maybeWelcome);
    widget.preferences.addListener(_maybeKidsMode);
    widget.bridge.addListener(_maybeWelcome);
    widget.bridge.addListener(_maybeLightsLeft);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeWelcome();
      _maybeLightsLeft();
      _maybeKidsMode();
      // Perhaps started by the phone, with nobody looking.
      final state = WidgetsBinding.instance.lifecycleState;
      if (mounted && (state == null || state == AppLifecycleState.resumed)) {
        _lamps.resume();
      }
    });
    _links = LinkHandler(
      playback: _playback,
      library: _library,
      preferences: widget.preferences,
      bridge: widget.bridge,
      navigatorKey: _navigatorKey,
    );
    _buttons = HueButtonListener(
      bridge: widget.bridge,
      preferences: widget.preferences,
      playback: _playback,
      library: _library,
    )..start();
    _doors = DoorWatch(
      bridge: widget.bridge,
      preferences: widget.preferences,
      playback: _playback,
      clock: widget.clock,
      onLeftOpen: _showLeftOpen,
    )..start();
    _stickers =
        StickerWatch(playback: _playback, preferences: widget.preferences)
          ..start();
    widget.preferences.onStickerPacket = _showSticker;
    _readAloud = ReadAloud(
      playback: _playback,
      preferences: widget.preferences,
      library: _library,
      speaker: widget.speaker,
      voices: _voices,
      voicePlayer: widget.voicePlayer,
      locale: _shownLocale,
    )..start();
    _storyTv = StoryTv(
      playback: _playback,
      preferences: widget.preferences,
      library: _library,
      locale: _shownLocale,
      address: widget.tvAddress,
    );
    _notificationLights = NotificationLightsSync(
      platform: widget.notificationLights,
      preferences: widget.preferences,
      bridge: widget.bridge,
    );
    _homeAway = HomeAwaySync(
      platform: widget.homeAway,
      preferences: widget.preferences,
      bridge: widget.bridge,
    );
    _calendarLights = CalendarLightsSync(
      calendar: widget.calendar,
      preferences: widget.preferences,
      bridge: widget.bridge,
      clock: widget.clock,
    );
    // One left on the lock screen by an app that iOS ended while playing.
    if (widget.liveActivity.isSupported) {
      unawaited(widget.liveActivity.end());
    }
    // Opened from a link: the platform hands it over as the first route.
    final initial = AppLink.parse(
        WidgetsBinding.instance.platformDispatcher.defaultRouteName);
    if (initial != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => unawaited(_links.handle(initial)));
    }
  }

  String? _backgroundShown;

  /// How long a pause keeps the phone awake when nothing is to end it.
  static const _longPause = Duration(minutes: 30);
  Timer? _pauseEnds;
  bool _pausedLong = false;

  /// The phone did not let the effect playing go on in the background
  /// (started from there, on Android 12 and later).
  bool _backgroundRefused = false;

  /// The app is not on the screen.
  bool _isAway = false;

  /// Shows the "playing" notification (which keeps Android from
  /// suspending the app) while an effect plays on real lights, and hides
  /// it otherwise.
  void _syncBackground() {
    final background = widget.background;
    final playback = _playback;
    final preferences = widget.preferences;
    // iOS lets an app run on in the background only while it plays sound:
    // effects with ambient sounds or a tune go on with the phone locked.
    final soundKeepsAlive = playback.soundKeepsAlive =
        widget.liveActivity.isSupported &&
            preferences.keepPlayingScreenOff &&
            preferences.soundOn;
    final soundscape = playback.soundscape;
    final iosAudio = soundKeepsAlive &&
        (soundscape.ambiences.isNotEmpty || soundscape.melody != null);
    // Paused too: the timer that switches the lights off goes on. With no
    // timer, only for a while: it keeps the phone awake.
    final waiting = playback.status == PlaybackStatus.paused &&
        playback.sleepRemaining == null;
    if (!waiting) {
      _pauseEnds?.cancel();
      _pauseEnds = null;
      _pausedLong = false;
    } else if (!_pausedLong) {
      _pauseEnds ??= Timer(_longPause, () {
        _pauseEnds = null;
        _pausedLong = true;
        _syncBackground();
      });
    }
    final active = playback.status == PlaybackStatus.playing ||
        playback.status == PlaybackStatus.paused && !_pausedLong;
    if (!active) {
      _backgroundRefused = false;
    }
    playback.keepPlayingInBackground = (background.isSupported &&
            preferences.keepPlayingScreenOff &&
            !_backgroundRefused) ||
        iosAudio;
    playback.keepMusicInBackground = iosAudio;
    _syncLiveActivity();
    if (_isAway &&
        playback.status == PlaybackStatus.playing &&
        playback.selectedTarget != null &&
        !playback.keepPlayingInBackground) {
      // Started, or moved on to something silent, with nothing to keep the
      // app going: it would stop halfway, wherever the lights are.
      unawaited(playback.handleAppPaused());
      return;
    }
    final context = _navigatorKey.currentContext;
    final wanted = background.isSupported &&
        playback.keepPlayingInBackground &&
        active &&
        playback.selectedTarget != null &&
        context != null;
    playback.goesOnWithScreenOff = wanted;
    if (!wanted) {
      if (_backgroundShown != null) {
        _backgroundShown = null;
        unawaited(background.hide());
      }
      return;
    }
    final l10n = context.l10n;
    final where = playback.targetName ?? '';
    final playlist = playback.playlist;
    final title = l10n.effectName(playback.effect);
    final text = playlist == null ? where : '${playlist.name} · $where';
    // Asked for up front when a playlist will reach a Music Sync effect:
    // Android refuses to add the microphone later from the background.
    final microphone = (playback.effect.usesMicrophone ||
            playback.playlistEffects.any((e) => e.usesMicrophone)) &&
        playback.musicSource == MusicSource.microphone;
    // Also on a paired Wear OS watch: the next favourite and bedtime.
    final favourite =
        preferences.favorites.isEmpty ? null : l10n.watchNextFavourite;
    final key = '$title|$text|$microphone|${l10n.stop}|$favourite';
    if (key == _backgroundShown) {
      return;
    }
    _backgroundShown = key;
    unawaited(background
        .show(
      title: title,
      text: text,
      stopLabel: l10n.stop,
      microphone: microphone,
      favouriteLabel: favourite,
      bedtimeLabel: l10n.bedtime,
    )
        .then((shown) {
      if (!shown && mounted && key == _backgroundShown) {
        _backgroundShown = null;
        _backgroundRefused = true;
        _syncBackground();
      }
    }));
  }

  /// The notification's (or the watch's) next favourite or bedtime.
  Future<void> _backgroundAction(String action) async {
    if (action == 'bedtime') {
      await _links.handle(const BedtimeLink());
      return;
    }
    if (action != 'favourite') {
      return;
    }
    final favorites = [
      for (final id in widget.preferences.favorites)
        if (_library.byId(id) case final effect?)
          if (kidsModeAllows(widget.preferences, _library, effect)) effect,
    ];
    if (favorites.isEmpty) {
      return;
    }
    final at = favorites.indexWhere((e) => e.id == _playback.effect.id);
    await _playback.switchEffect(favorites[(at + 1) % favorites.length]);
    if (_playback.status == PlaybackStatus.idle) {
      await _playback.start();
    }
  }

  String? _liveShown;

  /// The effect on the iPhone's lock screen and Dynamic Island while it
  /// plays on real lights, with a Stop.
  void _syncLiveActivity() {
    final live = widget.liveActivity;
    if (!live.isSupported) {
      return;
    }
    final playback = _playback;
    final context = _navigatorKey.currentContext;
    final wanted = widget.preferences.keepPlayingScreenOff &&
        playback.status != PlaybackStatus.idle &&
        playback.selectedTarget != null &&
        context != null;
    if (!wanted) {
      if (_liveShown != null) {
        _liveShown = null;
        unawaited(live.end());
      }
      return;
    }
    final l10n = context.l10n;
    final state = LiveActivityState(
      effect: l10n.effectName(playback.effect),
      room: playback.targetName ?? '',
      playing: playback.status == PlaybackStatus.playing,
      colors: [
        for (final color in effectPalette(playback.effect).take(4))
          color.toARGB32(),
      ],
      stopLabel: l10n.stop,
    );
    final key = jsonEncode(state.toJson());
    if (key == _liveShown) {
      return;
    }
    _liveShown = key;
    unawaited(live.update(state));
  }

  bool _welcomed = false;

  /// The welcome pages, once, right after installing: only when nothing
  /// was stored before and no bridge is paired (so updates never show it).
  void _maybeWelcome() {
    final preferences = widget.preferences;
    final bridge = widget.bridge;
    if (_welcomed ||
        !preferences.isLoaded ||
        !preferences.isFirstRun ||
        preferences.onboardingDone ||
        bridge.status == BridgeStatus.initializing ||
        bridge.credentials != null) {
      return;
    }
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }
    _welcomed = true;
    unawaited(navigator.push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const OnboardingScreen(),
    )));
  }

  bool _lightsAsked = false;

  /// The phone ended LumiFX while an effect played: the lights are still
  /// as it left them, and can be put back.
  Future<void> _maybeLightsLeft() async {
    if (_lightsAsked ||
        !widget.bridge.isConnected ||
        widget.bridge.isAway ||
        widget.preferences.kidsLocked) {
      return;
    }
    _lightsAsked = true;
    final lights = await _playback.takeLightsLeft();
    final context = _navigatorKey.currentContext;
    if (lights == null ||
        !mounted ||
        context == null ||
        !context.mounted ||
        _playback.status != PlaybackStatus.idle) {
      return;
    }
    _messengerKey.currentState?.showSnackBar(SnackBar(
      content: Text(context.l10n.lightsLeft),
      duration: const Duration(seconds: 15),
      persist: _noticesStay(context),
      action: SnackBarAction(
        label: context.l10n.putLightsBack,
        onPressed: () => unawaited(_playback.putLightsBack(lights)),
      ),
    ));
  }

  bool _kidsReopened = false;

  /// Kids mode was on when LumiFX closed: it opens in it again.
  void _maybeKidsMode() {
    final preferences = widget.preferences;
    if (_kidsReopened || !preferences.isLoaded) {
      return;
    }
    _kidsReopened = true;
    final navigator = _navigatorKey.currentState;
    if (preferences.kidsLocked && navigator != null) {
      unawaited(openKidsMode(navigator));
    }
  }

  /// A `lumifx://` link while the app runs.
  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    final link = AppLink.parse(routeInformation.uri.toString());
    if (link != null) {
      unawaited(_links.handle(link));
    }
    // A link that means nothing goes no further: the navigator would take
    // it for a page, and open a second home (over kids mode, too).
    return Future.value(true);
  }

  /// A notice with a button stays until it is answered only for who uses a
  /// screen reader, and needs the time; the others see it go by itself.
  static bool _noticesStay(BuildContext context) =>
      MediaQuery.accessibleNavigationOf(context);

  void _showNotice(PlaybackNotice notice) {
    final context = _navigatorKey.currentContext;
    final messenger = _messengerKey.currentState;
    if (context == null || messenger == null) {
      return;
    }
    final blocked = notice.kind == PlaybackNoticeKind.phoneAudioBlocked;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(describePlaybackNotice(context.l10n, notice)),
        duration: Duration(seconds: blocked ? 12 : 4),
        persist: _noticesStay(context),
        action: blocked
            ? SnackBarAction(
                label: context.l10n.useMicrophone,
                onPressed: () => unawaited(
                    widget.preferences.setMusicSource(MusicSource.microphone)),
              )
            : null,
      ));
  }

  /// A packet for the album: told where there are children, or to who
  /// looked at the album before.
  void _showSticker(String child) {
    final context = _navigatorKey.currentContext;
    final messenger = _messengerKey.currentState;
    final preferences = widget.preferences;
    if (context == null ||
        messenger == null ||
        !(preferences.children.isNotEmpty ||
            preferences.kidsLocked ||
            preferences.stickersSeen)) {
      return;
    }
    final l10n = context.l10n;
    final name = preferences.children
        .where((c) => c.id == child)
        .firstOrNull
        ?.name
        .trim();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(name == null || name.isEmpty
            ? l10n.stickerEarnedYou
            : l10n.stickerEarned(name)),
        duration: const Duration(seconds: 6),
        persist: _noticesStay(context),
        action: SnackBarAction(
          label: l10n.stickerOpen,
          onPressed: () {
            final navigator = _navigatorKey.currentState;
            if (navigator != null) {
              unawaited(
                  openStickerAlbum(navigator, kids: preferences.kidsLocked));
            }
          },
        ),
      ));
  }

  void _showLeftOpen(HueContactSensor door) {
    final context = _navigatorKey.currentContext;
    final messenger = _messengerKey.currentState;
    if (context == null || messenger == null) {
      return;
    }
    final l10n = context.l10n;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 10),
        persist: _noticesStay(context),
        content: Text(l10n.doorLeftOpen(door.name)),
        action: SnackBarAction(
          label: l10n.doorIKnow,
          onPressed: () async {
            final here = _navigatorKey.currentContext;
            if (!widget.preferences.kidsLocked ||
                here != null &&
                    await GrownUpGate.ask(here,
                        title: l10n.doorLeftOpen(door.name))) {
              _doors.hush(door);
            }
          },
        ),
      ));
  }

  @override
  void didChangeAccessibilityFeatures() {
    final features =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
    _playback.systemReducesMotion =
        features.disableAnimations || features.reduceMotion;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // In the background the app is suspended and cannot keep driving the
    // lights: stop cleanly instead of leaving them frozen mid-effect.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isAway = true;
      unawaited(_playback.handleAppPaused());
      _lamps.pause();
      // Hue buttons keep working while an effect plays on with the screen
      // off; otherwise the app is suspended and the connection with it.
      if (_playback.status == PlaybackStatus.idle ||
          !_playback.keepPlayingInBackground) {
        _buttons.pause();
        _doors.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      _isAway = false;
      _playback.handleAppResumed();
      // From here the phone allows it.
      _backgroundRefused = false;
      _syncBackground();
      _buttons.resume();
      _doors.resume();
      _calendarLights.resumed();
      _lamps.resume();
      // Perhaps home again, or no longer.
      if (widget.bridge.isAway ||
          widget.bridge.status == BridgeStatus.unreachable) {
        unawaited(widget.bridge.refresh(lookHome: true));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.preferences.removeListener(_maybeWelcome);
    widget.preferences.removeListener(_maybeKidsMode);
    widget.preferences.removeListener(_syncBackground);
    _playback.removeListener(_syncBackground);
    _pauseEnds?.cancel();
    widget.background.onStop = null;
    widget.background.onAction = null;
    if (_backgroundShown != null) {
      unawaited(widget.background.hide());
    }
    if (_liveShown != null) {
      unawaited(widget.liveActivity.end());
    }
    widget.bridge.removeListener(_maybeWelcome);
    widget.bridge.removeListener(_maybeLightsLeft);
    unawaited(_notices?.cancel());
    _buttons.dispose();
    _doors.dispose();
    _readAloud.dispose();
    _storyTv.dispose();
    _stickers.dispose();
    widget.preferences.onStickerPacket = null;
    _notificationLights.dispose();
    _calendarLights.dispose();
    _homeAway.dispose();
    _playback.dispose();
    _lamps.dispose();
    _routes.dispose();
    super.dispose();
  }

  void _openPlaying() {
    final navigator = _navigatorKey.currentState;
    if (navigator != null) {
      unawaited(navigator.push(routeForPlaying(_playback.effect)));
    }
  }

  /// The language on the screen.
  Locale _shownLocale() {
    final context = _navigatorKey.currentContext;
    return context == null
        ? WidgetsBinding.instance.platformDispatcher.locale
        : Localizations.localeOf(context);
  }

  static Route<void> _homeRoute() => MaterialPageRoute<void>(
        settings: const RouteSettings(name: Navigator.defaultRouteName),
        builder: (_) => const HomeScreen(),
      );

  @override
  Widget build(BuildContext context) {
    return AppScope(
      bridge: widget.bridge,
      discovery: widget.discovery,
      preferences: widget.preferences,
      audioInput: widget.audioInput,
      phoneAudioInput: widget.phoneAudioInput,
      playback: _playback,
      library: _library,
      background: widget.background,
      clock: widget.clock,
      photos: widget.photos,
      weather: widget.weather,
      voices: _voices,
      voiceRecorder: widget.voiceRecorder,
      voicePlayer: widget.voicePlayer,
      speaker: widget.speaker,
      nfc: widget.nfc,
      notificationLights: widget.notificationLights,
      liveActivity: widget.liveActivity,
      calendar: widget.calendar,
      calendarLights: _calendarLights,
      doors: _doors,
      homeAway: widget.homeAway,
      files: widget.files,
      widgets: widget.widgets,
      castDiscovery: widget.castDiscovery,
      storyTv: _storyTv,
      lamps: _lamps,
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        navigatorObservers: [_routes],
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        locale: widget.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: Look.theme(fontFallback: widget.fontFallback),
        builder: (context, child) => ShortcutsBridge(
          shortcuts: widget.shortcuts,
          widgets: widget.widgets,
          clock: widget.clock,
          preferences: widget.preferences,
          library: _library,
          navigatorKey: _navigatorKey,
          child: PlaybackShell(
            controller: _playback,
            routes: _routes,
            onOpen: _openPlaying,
            locked: () => widget.preferences.kidsLocked,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        // A link at launch arrives as the initial route: the app still
        // opens on the home, and the link is handled on top of it.
        onGenerateInitialRoutes: (_) => [_homeRoute()],
        onGenerateRoute: (settings) =>
            settings.name == Navigator.defaultRouteName ? _homeRoute() : null,
      ),
    );
  }
}
