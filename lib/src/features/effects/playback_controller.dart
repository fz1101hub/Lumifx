import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/audio/audio_input.dart';
import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/effect_renderer.dart';
import '../../core/effects/engine/gradient_light_output.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/effects/engine/light_output.dart';
import '../../core/hue/entertainment/entertainment_session.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_exceptions.dart';
import '../../core/hue/hue_models.dart';
import '../../core/hue/hue_schedules.dart';
import '../../core/lamps/ble_radio.dart';
import '../../core/lamps/lamp.dart';
import '../../core/lamps/lamp_session.dart';
import '../../core/problems.dart';
import '../../core/screen_wake.dart';
import '../../core/song/lyrics_source.dart';
import '../../core/song/now_playing_source.dart';
import '../../core/song/song_ear.dart';
import '../../core/sound/melody.dart';
import '../../core/sound/sound_player.dart';
import '../../core/sound/soundscape.dart';
import '../bridge/bridge_controller.dart';
import '../lamps/lamps_controller.dart';
import '../library/preferences_controller.dart';
import '../music/music_sync_controller.dart';
import '../playlists/playlist.dart';
import '../song/song_follower.dart';
import '../tv/camera_input.dart';
import '../tv/tv_sync_controller.dart';

export '../../core/effects/engine/gradient_light_output.dart';

/// Lamps shown when playing without a bridge.
const previewLightCount = 5;

enum PlaybackStatus { idle, starting, playing, paused }

enum PlaybackNoticeKind {
  /// Playing on the bridge was requested while it cannot be reached.
  bridgeUnreachable,

  /// The bridge is reached over the internet: too slow, and too many
  /// commands, for an effect.
  awayFromHome,

  /// Every light in the chosen room is on/off only; [PlaybackNotice.name]
  /// is the room.
  onOffOnlyLights,

  /// The chosen room or area no longer exists on the bridge.
  targetGone,

  /// None of the lamps of other makers answers.
  lampsSilent,

  /// Nor could they: the phone's Bluetooth cannot be used;
  /// [PlaybackNotice.error] is a [BluetoothClosed].
  bluetoothClosed,

  /// Starting failed; [PlaybackNotice.error] says why.
  startFailed,
  microphoneDenied,
  microphoneFailed,

  /// TV Sync: the camera was refused, or could not be opened.
  cameraDenied,
  cameraFailed,

  /// The microphone died mid-effect.
  microphoneStopped,

  /// The same three, for Music Sync from the phone's own audio.
  phoneAudioDenied,
  phoneAudioFailed,
  phoneAudioStopped,

  /// Something plays, but its app keeps the sound from being captured.
  phoneAudioBlocked,

  /// The stream ended on its own; [PlaybackNotice.error] says why, when
  /// known.
  streamEnded,

  /// The sleep timer ran out: the effect faded and the lights are off.
  sleepTimerDone,

  /// A one-shot effect (a timer, a game) came to its end and stopped;
  /// [PlaybackNotice.name] is its name.
  finished,
}

/// Something worth telling the user; the UI turns it into localised text.
class PlaybackNotice {
  const PlaybackNotice(this.kind, {this.name, this.error, this.problem});

  final PlaybackNoticeKind kind;
  final String? name;
  final Object? error;
  final BridgeProblem? problem;
}

/// One label of the lamp preview; the UI localises the generic ones.
sealed class SlotLabel {
  const SlotLabel();
}

/// A real light (or a gradient segment group) by name.
class NamedSlot extends SlotLabel {
  const NamedSlot(this.name);

  final String name;
}

/// A virtual lamp of the preview, numbered from 1.
class PreviewLamp extends SlotLabel {
  const PreviewLamp(this.number);

  final int number;
}

/// An entertainment channel whose lights are not known by name.
class UnnamedChannel extends SlotLabel {
  const UnnamedChannel(this.id);

  final int id;
}

/// Everything about playing one effect: where it plays, starting and
/// stopping the right output, the microphone for Music Sync, keeping the
/// screen on, and putting the lights back afterwards.
class PlaybackController extends ChangeNotifier {
  PlaybackController({
    required LightingEffect effect,
    required BridgeController bridge,
    required PreferencesController preferences,
    required AudioInput audioInput,
    AudioInput? phoneAudioInput,
    ScreenWake screenWake = const NoScreenWake(),
    this.sleepFade = const Duration(seconds: 20),
    this.muteAfter = const Duration(seconds: 5),
    LightingEffect? Function(String id)? resolveEffect,
    math.Random? random,
    SoundPlayer sound = const NoSoundPlayer(),
    CameraInput camera = const NoCameraInput(),
    NowPlayingSource nowPlaying = const NoNowPlaying(),
    LyricsSource lyrics = const NoLyrics(),
    SongRecogniser songRecogniser = const NoSongRecogniser(),
    LampsController? lamps,
  })  : _effect = effect,
        _lamps = lamps,
        song = SongFollower(
          source: nowPlaying,
          lyrics: lyrics,
          recogniser: songRecogniser,
        ),
        _camera = camera,
        _sound = sound,
        _resolveEffect = resolveEffect ?? ((_) => null),
        _random = random ?? math.Random(),
        _bridge = bridge,
        _preferences = preferences,
        _audioInput = audioInput,
        _phoneAudioInput = phoneAudioInput,
        _screenWake = screenWake,
        _targetKey = preferences.lastTarget,
        _controls = preferences.defaultControls,
        _defaults = preferences.defaultControls {
    _bridge.addListener(_onBridgeChanged);
    _preferences.addListener(_onPreferencesChanged);
    _allowSong();
  }

  /// What is known of the song that plays, and the lights that follow it.
  final SongFollower song;

  LightingEffect _effect;
  final BridgeController _bridge;

  /// The lamps of other makers.
  final LampsController? _lamps;
  final PreferencesController _preferences;
  final AudioInput _audioInput;
  final AudioInput? _phoneAudioInput;
  final ScreenWake _screenWake;

  /// How long the sleep timer takes to fade the lights to black.
  final Duration sleepFade;

  /// How long the phone's audio may give nothing before it is looked into.
  final Duration muteAfter;

  /// Finds a playlist's effects by id (built-in and the user's own).
  final LightingEffect? Function(String id) _resolveEffect;
  final math.Random _random;
  final SoundPlayer _sound;
  final CameraInput _camera;

  /// Watches the frames for lightning, to answer with thunder.
  StreamSubscription<List<LightFrame>>? _lightningWatch;
  Timer? _thunderTimer;
  DateTime? _lastThunder;
  bool _soundPlaying = false;

  /// The default controls last applied, to notice when Settings change them.
  EffectControls _defaults;

  /// The user picked a target here, so a late preferences load must not
  /// replace it.
  bool _targetChosen = false;

  Playlist? _playlist;
  int _playlistIndex = 0;

  _Bedtime? _bedtime;
  Timer? _bedtimeTimer;

  /// Watches a one-shot effect for its end.
  Timer? _endWatch;
  Timer? _playlistTimer;
  DateTime? _playlistNextAt;
  Duration? _playlistLeft;

  final _notices = StreamController<PlaybackNotice>.broadcast();
  PlaybackStatus _status = PlaybackStatus.idle;
  EffectPlayer? _player;
  MusicSyncController? _music;
  TvSyncController? _tv;
  String? _targetKey;
  EffectControls _controls;
  double _sensitivity = 1;
  List<SlotLabel>? _slotNames;
  Map<String, HueLightCommand> _restore = const {};

  /// Lights of the current target, for the sleep timer to switch off.
  List<String> _activeLightIds = const [];

  /// The lamps of other makers that play.
  LampSession? _others;

  /// What becomes of them when the effect ends.
  _LampsAfter _othersAfter = _LampsAfter.asTheyAre;
  Duration? _sleepAfter;
  DateTime? _sleepEndsAt;
  Timer? _sleepTimer;
  Timer? _sleepTicker;
  Timer? _fadeTimer;
  bool _fadingOut = false;
  bool _disposed = false;

  /// Bumped by every stop, so a start that completes afterwards knows it
  /// has been cancelled.
  int _generation = 0;

  /// The previous stop or cancellation still releasing its resources; a new
  /// start waits for it, so its `action: stop` cannot kill the new stream.
  Future<void>? _teardown;

  /// Things worth telling the user, e.g. why playback could not start.
  Stream<PlaybackNotice> get notices => _notices.stream;

  /// The effect playing, or the one that plays on the next [start].
  LightingEffect get effect => _effect;

  /// How long the lamps take to show what they are told; null when
  /// nothing plays.
  Duration? get latency => _player?.output.latency;

  /// Whether the lights are streamed to, rather than told one by one.
  bool get isStreaming => _hueOutput is EntertainmentLightOutput;

  /// The part of the output that goes to the bridge.
  LightOutput? get _hueOutput => switch (_player?.output) {
        JoinedLightOutput(:final hue) => hue,
        final output => output,
      };

  /// Where the effect playing is, by the clock its sound goes by.
  Duration get position => _player?.position ?? Duration.zero;

  /// The playlist being played, if any.
  Playlist? get playlist => _playlist;

  /// What the current effect sounds like (silent for most).
  Soundscape get soundscape {
    final own = soundscapeOf(effectToPlay);
    return own.isSilent &&
            soundKeepsAlive &&
            !_effect.usesMicrophone &&
            (_bedtime != null || _isAway && _playlist != null)
        ? Soundscape.hush
        : own;
  }

  /// The phone lets the app go on with the screen locked only as long as it
  /// plays sound (iOS): what is silent in the middle of a bedtime, or of a
  /// playlist playing on its own, gets a faint sea. Without it the lights
  /// would never go out at the end.
  bool soundKeepsAlive = false;

  /// The phone plays on with its screen off (Android, for as long as it
  /// shows the notification).
  bool goesOnWithScreenOff = false;

  /// Nobody has touched the player for a while ([rest]), or someone has
  /// again. The screen is held on while an effect plays, but where the
  /// effect goes on without it a fireplace left alone for the night does
  /// not need it. TV Sync does: its camera closes with the screen.
  void letScreenRest(bool rest) {
    if (_status == PlaybackStatus.playing) {
      unawaited(_screenWake.keepOn(!rest ||
          !goesOnWithScreenOff ||
          playlistEffects.followedBy([_effect]).any((e) => e.usesCamera)));
    }
  }

  /// The app is not on the screen.
  bool _isAway = false;

  double get _soundVolume => _preferences.soundVolume * soundscape.volume;

  /// Starts (or replaces) the sounds of the current effect for [player].
  void _startSound(EffectPlayer player) {
    _stopSound();
    final scape = soundscape;
    if (!_preferences.soundOn || scape.isSilent) {
      return;
    }
    _soundPlaying = true;
    final follows = scape.melody != null && followsTune(_effect);
    final started = _sound.play(
      scape,
      volume: _soundVolume,
      // Switched on halfway: from where the lights are.
      from: follows ? player.position : Duration.zero,
    );
    if (follows) {
      unawaited(_followTune(player, scape, started));
    } else {
      unawaited(started);
    }
    if (scape.thunder) {
      unawaited(_sound.prepare(thunder: true));
      double? previous;
      _lightningWatch = player.frames.listen((frames) {
        if (frames.isEmpty) {
          return;
        }
        final mean =
            frames.fold<double>(0, (s, f) => s + f.brightness) / frames.length;
        // A sudden jump in brightness is a strike: thunder follows, a
        // moment later, as sound travels slower than light.
        if (previous != null && mean - previous! > 0.3) {
          _scheduleThunder();
        }
        previous = mean;
      });
    }
  }

  /// Bumped when the tune the lights follow stops or changes.
  int _tune = 0;
  Timer? _tuneTimer;
  bool _waitingForTune = false;

  /// How often the lights check where the tune is.
  static const _tuneCheck = Duration(milliseconds: 400);

  /// Has the lights of a tune follow its sound: they wait for its first
  /// note (the phone may take seconds to make the sound the first time),
  /// then keep to where the sound is, since a player starts late, stalls,
  /// and runs on a clock of its own.
  Future<void> _followTune(
      EffectPlayer player, Soundscape scape, Future<void> started) async {
    final tune = ++_tune;
    bool over() => _disposed || tune != _tune || !identical(player, _player);
    player.holdAt = player.position;
    _waitingForTune = true;
    try {
      await started;
      // Playing, but not heard yet: a moment more.
      for (var i = 0; i < 20 && !over(); i++) {
        final at = await _sound.melodyPosition();
        if (at == null) {
          break;
        }
        if (at > Duration.zero) {
          if (!over()) {
            player.syncTo(at);
          }
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    } on Object {
      // No sound: the lights play on their own.
    }
    if (over()) {
      return;
    }
    _waitingForTune = false;
    player.holdAt = null;
    // Not at the very end, where a finished player may say anything.
    final end = scape.melody!.length * scape.melodyTimes -
        const Duration(milliseconds: 500);
    var asking = false;
    _tuneTimer?.cancel();
    _tuneTimer = Timer.periodic(_tuneCheck, (timer) async {
      if (over() || player.position >= end) {
        timer.cancel();
        return;
      }
      if (asking || _status != PlaybackStatus.playing) {
        return;
      }
      asking = true;
      final before = player.position;
      final at = await _sound.melodyPosition();
      asking = false;
      if (at == null ||
          at <= Duration.zero ||
          over() ||
          _status != PlaybackStatus.playing) {
        return;
      }
      // Asked for between two moments: take the middle one.
      final now = player.position;
      final drift = at - (before + (now - before) * 0.5);
      final off = drift.inMilliseconds.abs();
      if (off > 20 && off < 10000) {
        // A little at a time, the phone's answer being rough; at once
        // when it stalled or was late.
        player.syncTo(now + (off > 150 ? drift : drift * 0.5));
      }
    });
  }

  void _stopFollowingTune() {
    _tune++;
    _tuneTimer?.cancel();
    _tuneTimer = null;
    if (_waitingForTune) {
      _waitingForTune = false;
      _player?.holdAt = null;
    }
  }

  void _scheduleThunder() {
    final last = _lastThunder;
    if ((_thunderTimer?.isActive ?? false) ||
        (last != null &&
            DateTime.now().difference(last) < const Duration(seconds: 3))) {
      return;
    }
    // Close behind the flash, as if the storm were near: a long, real
    // delay reads as the sound lagging behind the light.
    _thunderTimer =
        Timer(Duration(milliseconds: 150 + _random.nextInt(450)), () {
      if (_status == PlaybackStatus.playing && _soundPlaying) {
        _lastThunder = DateTime.now();
        unawaited(_sound.thunder(volume: _preferences.soundVolume));
      }
    });
  }

  void _stopSound() {
    _stopFollowingTune();
    unawaited(_lightningWatch?.cancel());
    _lightningWatch = null;
    _thunderTimer?.cancel();
    _thunderTimer = null;
    if (_soundPlaying) {
      _soundPlaying = false;
      unawaited(_sound.stop());
    }
  }

  bool _systemReducesMotion = false;

  /// The phone asks apps to reduce motion (iOS Reduce Motion, Android
  /// "Remove animations"): flashes are softened as with the setting.
  bool get systemReducesMotion => _systemReducesMotion;
  set systemReducesMotion(bool value) {
    if (value == _systemReducesMotion) {
      return;
    }
    _systemReducesMotion = value;
    _player?.softFlashes = softFlashes;
    _notify();
  }

  /// Whether flashes are softened: by the user's setting or the phone's.
  bool get softFlashes => _preferences.softFlashes || _systemReducesMotion;

  /// Whether the player of [effectId] shows what plays now: the effect
  /// itself, or any effect of the playlist that plays (that player follows
  /// the playlist from one effect to the next).
  bool isShownBy(String effectId) =>
      _effect.id == effectId ||
      (_playlist?.effectIds.contains(effectId) ?? false) ||
      _bedtime?.storyId == effectId;

  /// Position of [effect] in the playlist's order (0-based).
  int get playlistIndex => _playlistIndex;

  /// The playlist's effects that still exist.
  List<LightingEffect> get playlistEffects => _playlistEffects(_playlist);

  List<LightingEffect> _playlistEffects(Playlist? playlist) => [
        for (final id in playlist?.effectIds ?? const <String>[])
          if (_resolveEffect(id) case final effect?) effect,
      ];

  /// Plays [playlist] from its first effect (or a random one when it
  /// shuffles, or number [from]), starting playback if nothing plays.
  /// Nothing happens when none of its effects exists any more.
  Future<void> playPlaylist(Playlist playlist, {int? from}) async {
    final effects = _playlistEffects(playlist);
    if (effects.isEmpty) {
      return;
    }
    _endBedtime();
    _playlist = playlist;
    _playlistIndex = from != null && from < effects.length
        ? from
        : playlist.shuffle
            ? _random.nextInt(effects.length)
            : 0;
    await _switchEffect(effects[_playlistIndex]);
    if (_status == PlaybackStatus.starting) {
      // Another effect was: this one takes its place.
      await _starting;
    } else if (_status == PlaybackStatus.idle) {
      await start();
    } else if (_status == PlaybackStatus.paused) {
      await resume();
    }
    if (_playlist == playlist) {
      if (_status == PlaybackStatus.playing) {
        _followPlaylist(playlist);
      } else {
        // It could not start (bridge away, microphone refused): no
        // playlist left behind that would never move on.
        _endPlaylist();
      }
    }
    _notify();
  }

  /// Whether [saveAsHueScene] can work now: an effect plays on a room or
  /// zone.
  bool get canSaveAsHueScene =>
      group != null &&
      _player != null &&
      _activeLightIds.isNotEmpty &&
      (_status == PlaybackStatus.playing || _status == PlaybackStatus.paused);

  /// The palette a dynamic Hue scene of the current effect would move
  /// through: for effects made of one drifting palette (the built-in
  /// ambient scenes and the user's own), null for stories and the like,
  /// whose events the bridge cannot play.
  HueScenePalette? get dynamicPalette {
    final effect = effectToPlay;
    final events = effect.events
        .where((e) => e.type == EffectEventTypes.ambientPalette)
        .toList();
    if (events.length != 1 || effect.events.length != 1) {
      return null;
    }
    final p = events.single.parameters;
    final palette = p['palette'];
    if (palette is! List || palette.length < 2) {
      return null;
    }
    double number(String key, double fallback) =>
        (p[key] as num?)?.toDouble() ?? fallback;
    final middle =
        (number('brightnessMin', 0.3) + number('brightnessMax', 0.8)) / 2;
    // The renderer's speeds run from about 0.015 (calm) to 0.12 (flames);
    // the bridge's from 0 to 1.
    final speed = number('speed', 0.05) * _controls.speed / 0.15;
    return HueScenePalette(
      colors: [
        for (final hex in palette.whereType<String>()) LightColor.fromHex(hex),
      ],
      brightness: (middle * _controls.brightness).clamp(0.05, 1.0),
      speed: speed.clamp(0.05, 1.0),
    );
  }

  /// Saves what the lights show right now as a scene named [name] in the
  /// room or zone, then refreshes the bridge so it appears with the other
  /// scenes. When [dynamic] and the effect has a [dynamicPalette], the
  /// scene keeps moving through it on its own. Throws when the bridge
  /// refuses.
  Future<HueScene?> saveAsHueScene(String name, {bool dynamic = false}) async {
    final group = this.group;
    final player = _player;
    final home = this.home;
    final client = _bridge.client;
    if (!canSaveAsHueScene ||
        group == null ||
        player == null ||
        home == null ||
        client == null) {
      return null;
    }
    final actions = lightCommands(
      home.lights,
      {
        for (final (i, id) in player.lightIds.indexed)
          if (i < player.currentFrames.length &&
              !id.startsWith(Lamp.slotPrefix))
            id: player.currentFrames[i],
      },
    );
    final id = await client.createScene(
      name: name,
      group: group,
      actions: actions,
      palette: dynamic ? dynamicPalette : null,
    );
    await _bridge.refresh();
    return this.home?.scenes.where((s) => s.id == id).firstOrNull ??
        HueScene(id: id, name: name, groupId: group.id);
  }

  /// Whether the effect can be scheduled on the bridge: one drifting
  /// palette (the bridge plays it as a dynamic scene) on a room or zone.
  bool get canScheduleOnBridge =>
      canSaveAsHueScene && dynamicPalette != null && group?.idV1 != null;

  /// Saves the effect as a dynamic Hue scene and has the bridge recall it
  /// at [hour]:[minute] on [days] (none: once), and switch the room off
  /// at the stop time if one is given. Runs with the phone off.
  Future<void> scheduleOnBridge({
    required String name,
    required int hour,
    required int minute,
    required List<int> days,
    int? stopHour,
    int? stopMinute,
  }) async {
    final groupId = group?.idV1;
    final client = _bridge.client;
    if (!canScheduleOnBridge || groupId == null || client == null) {
      throw const HueException('Play the effect on a room or zone first');
    }
    final scene = await saveAsHueScene(name, dynamic: true);
    final sceneId = scene?.idV1;
    if (sceneId == null) {
      throw const HueException('The bridge did not create the scene');
    }
    await client.createEffectSchedule(HueEffectScheduleDraft(
      name: name,
      groupId: groupId,
      sceneId: sceneId,
      hour: hour,
      minute: minute,
      days: days,
      stopHour: stopHour,
      stopMinute: stopMinute,
    ));
  }

  /// Moves the playlist on to its next effect now.
  Future<void> nextInPlaylist() async {
    final playlist = _playlist;
    final effects = _playlistEffects(playlist);
    if (playlist == null || effects.isEmpty) {
      return;
    }
    if (playlist.once &&
        _playlistIndex + 1 >= effects.length &&
        _sleepTimer == null) {
      await stop();
      return;
    }
    var next = (_playlistIndex + 1) % effects.length;
    if (playlist.shuffle && effects.length > 1) {
      next = _random.nextInt(effects.length - 1);
      if (next >= _playlistIndex) {
        next++;
      }
    }
    _playlistIndex = next;
    if (identical(effects[next], _effect)) {
      _playAgain();
    } else {
      await _switchEffect(effects[next]);
    }
    if (_playlist == playlist) {
      if (_status == PlaybackStatus.playing) {
        _followPlaylist(playlist);
      } else {
        // Paused: the time left was of the effect before.
        _playlistLeft = null;
      }
    }
    _notify();
  }

  /// The effect of [playlist] playing now began: it moves on after its
  /// time, or at the end of the music if it is a show.
  void _followPlaylist(Playlist playlist) {
    if (_effect.kind != EffectKind.show) {
      _armPlaylistTimer(playlist.each);
      return;
    }
    _playlistTimer?.cancel();
    _playlistTimer = null;
    _playlistNextAt = null;
    _playlistLeft = null;
    final effects = _playlistEffects(playlist);
    if (!playlist.shuffle && effects.length > 1) {
      prepareShow(effects[(_playlistIndex + 1) % effects.length]);
    }
  }

  /// Makes the music of [show] ahead (it takes the phone a moment the first
  /// time), so that it starts at once when it is its turn.
  void prepareShow(LightingEffect show) {
    if (show.kind == EffectKind.show && _preferences.soundOn) {
      unawaited(_sound.prepare(tune: soundscapeOf(show).melody));
    }
  }

  /// A one-shot effect alone in its playlist: from the start.
  void _playAgain() {
    final player = _player;
    if (player == null || _effect.isLooping) {
      return;
    }
    player.crossfadeTo(effectToPlay,
        over: _fadeInto(_effect, const Duration(milliseconds: 1500)));
    _watchEnd();
    _startSound(player);
    if (_status == PlaybackStatus.paused && _soundPlaying) {
      unawaited(_sound.pause());
    }
  }

  void _armPlaylistTimer(Duration after) {
    _playlistTimer?.cancel();
    _playlistLeft = null;
    _playlistNextAt = DateTime.now().add(after);
    _playlistTimer = Timer(after, () => unawaited(nextInPlaylist()));
  }

  void _pausePlaylistTimer() {
    final nextAt = _playlistNextAt;
    _playlistTimer?.cancel();
    _playlistTimer = null;
    if (nextAt != null) {
      final left = nextAt.difference(DateTime.now());
      _playlistLeft = left.isNegative ? Duration.zero : left;
    }
    _playlistNextAt = null;
  }

  void _endPlaylist() {
    _playlistTimer?.cancel();
    _playlistTimer = null;
    _playlistNextAt = null;
    _playlistLeft = null;
    _playlist = null;
  }

  PlaybackStatus get status => _status;
  bool get isPlaying => _status == PlaybackStatus.playing;
  bool get isBusy => _status == PlaybackStatus.starting;
  EffectPlayer? get player => _player;

  /// Every light (or only the one [at] along the room, 0 to 1) shows
  /// [color] at once for [length] at [brightness], over the effect: a
  /// game's answer to a tap. Nothing happens unless an effect plays.
  void flash(
    LightColor color, {
    Duration length = const Duration(milliseconds: 600),
    double? at,
    double brightness = 1,
  }) {
    if (_status == PlaybackStatus.playing) {
      _player?.flashNow(color, length: length, at: at, brightness: brightness);
    }
  }

  /// A clap of thunder on the phone (a scare at a Halloween party). Silent
  /// when sounds are off.
  Future<void> thunder() async {
    if (!_preferences.soundOn) {
      return;
    }
    await _sound.thunder(volume: _preferences.soundVolume);
  }

  /// Gets the notes [midis] of [instrument] (and the thunder) ready ahead,
  /// so the first key or scare sounds at once.
  Future<void> prepareSounds({
    Iterable<int> midis = const [],
    Instrument instrument = Instrument.musicBox,
    bool thunder = false,
  }) =>
      _sound.prepare(midis: midis, instrument: instrument, thunder: thunder);

  /// One note of [instrument] on the phone, on top of the effect's sounds
  /// (the light piano). Silent when sounds are off.
  Future<void> note(int midi, Instrument instrument) async {
    if (!_preferences.soundOn) {
      return;
    }
    await _sound.note(midi, instrument, volume: _preferences.soundVolume);
  }

  MusicSyncController? get music => _music;

  /// The camera watching the TV, while a TV Sync effect plays.
  TvSyncController? get tvSync => _tv;
  EffectControls get controls => _controls;
  double get sensitivity => _sensitivity;

  /// Where Music Sync listens: the preference, unless it asks for the
  /// phone's audio where that cannot be captured.
  MusicSource get musicSource =>
      _preferences.musicSource == MusicSource.phoneAudio &&
              _phoneAudioInput != null
          ? MusicSource.phoneAudio
          : MusicSource.microphone;

  /// How far ahead of the lamps Music Sync has to look. The microphone
  /// hears the music as the room does; the phone's own audio is caught
  /// before a slow speaker plays it.
  Duration get _musicLead {
    final player = _player;
    if (player == null) {
      return Duration.zero;
    }
    return _musicSourceInUse == MusicSource.phoneAudio
        ? player.lead
        : player.output.latency;
  }

  /// The source the current Music Sync controller listens to, if any.
  MusicSource? _musicSourceInUse;

  /// The dimmable lights of the selected room or zone, each with whether
  /// it takes part in the effect.
  List<({HueLight light, bool enabled})> get groupLights {
    final home = this.home;
    final group = this.group;
    if (home == null || group == null) {
      return const [];
    }
    final excluded = _preferences.excludedLights(group.id);
    return [
      for (final id in group.lightIds)
        if (home.lights[id] case final light? when light.isDimmable)
          (light: light, enabled: !excluded.contains(id)),
    ];
  }

  /// Leaves [lightId] out of effects on the selected room or zone, or
  /// brings it back. The last light cannot be left out. A running effect
  /// restarts on the new set of lights.
  Future<void> toggleLight(String lightId) async {
    final group = this.group;
    final lights = groupLights;
    final current = lights.where((l) => l.light.id == lightId).firstOrNull;
    if (group == null || current == null) {
      return;
    }
    if (current.enabled && lights.where((l) => l.enabled).length <= 1) {
      return;
    }
    final wasPlaying =
        _status == PlaybackStatus.playing || _status == PlaybackStatus.starting;
    final playlist = _playlist;
    final index = _playlistIndex;
    if (_status != PlaybackStatus.idle) {
      await stop();
    }
    await _preferences.setLightExcluded(group.id, lightId, current.enabled);
    _notify();
    if (wasPlaying) {
      if (playlist != null) {
        await playPlaylist(playlist, from: index);
      } else {
        await start();
      }
    }
  }

  /// The colour variant chosen for this effect, or null for the original.
  String? get variantId => _preferences.variantOf(effect.id);

  /// The effect with the chosen colour variant applied.
  LightingEffect get effectToPlay => effect.withVariant(variantId);

  /// The controls the lights run with: an effect with a tune keeps the
  /// tune's own pace whatever the speed set, so the lights stay with the
  /// music (and the music is not cut off when the lights end early); one
  /// tied to the clock keeps to the clock.
  EffectControls _playerControls(EffectControls controls) =>
      controls.speed != 1 &&
              (effectToPlay.keepsRealTime ||
                  soundscapeOf(effectToPlay).melody != null)
          ? controls.copyWith(speed: 1)
          : controls;

  /// How fast the lights' time runs now (see [_playerControls]).
  double get effectiveSpeed => _playerControls(_controls).speed;

  /// Plays [next] instead of the current effect, leaving any playlist
  /// or bedtime. When idle it is only selected; while playing or paused
  /// the lights cross-fade to it without being put back in between, and
  /// Music Sync starts or stops as needed.
  ///
  /// [crossfade] is how long the change takes: short when it answers a
  /// tap or a word (see [answer]).
  Future<void> switchEffect(
    LightingEffect next, {
    Duration crossfade = const Duration(milliseconds: 1500),
  }) async {
    if (_playlist != null) {
      _endPlaylist();
      _notify();
    }
    if (_fadingOut) {
      // Something else was chosen as the lights were going out: they come
      // back for it, and the timer counts again from now.
      _armSleepTimer();
    }
    _endBedtime();
    if (!identical(next, _effect)) {
      _forgetSleepOnce();
    }
    await _switchEffect(next, crossfade: crossfade);
  }

  /// The change of lights that goes with a word: "yellow!" is yellow
  /// while it is being said, not after.
  static const answer = Duration(milliseconds: 250);

  /// The night glow bedtime ends with.
  static const bedtimeGlowId = 'goodnight_glow';

  /// Bedtime is on: [story] now, then the night glow, then lights off.
  bool get inBedtime => _bedtime != null;

  /// When bedtime moves on to the night glow, and when the lights go off.
  DateTime? get bedtimeGlowAt => _bedtime?.glowAt;
  DateTime? get bedtimeOffAt => _bedtime?.offAt;

  /// Bedtime in one tap: [story] for [storyFor] at [brightness], then the
  /// night glow for [glowFor], then the lights fade out and switch off
  /// (the sleep timer). Controls and sleep timer go back to what they
  /// were when bedtime ends.
  Future<void> startBedtime(
    LightingEffect story, {
    required Duration storyFor,
    required Duration glowFor,
    double? brightness,
  }) async {
    final controls = _controls;
    _forgetSleepOnce();
    final sleep = _sleepAfter;
    await switchEffect(story);
    if (brightness != null) {
      setControls(_controls.copyWith(brightness: brightness));
    }
    setSleepTimer(storyFor + glowFor);
    if (_status == PlaybackStatus.starting) {
      await _starting;
    } else if (_status == PlaybackStatus.idle) {
      await start();
    } else if (_status == PlaybackStatus.paused) {
      await resume();
    }
    if (_status != PlaybackStatus.playing || !identical(_effect, story)) {
      // It could not start: leave things as they were.
      setControls(controls);
      setSleepTimer(sleep);
      return;
    }
    final now = DateTime.now();
    _preferences.recordBedtime(now);
    _bedtime = _Bedtime(
      storyId: story.id,
      glowAt: now.add(storyFor),
      offAt: now.add(storyFor + glowFor),
      controls: controls,
      sleepAfter: sleep,
    );
    // A silent story may need a sound to go on with the phone locked.
    _applySoundPreferences();
    _bedtimeTimer = Timer(storyFor, () {
      final glow = _resolveEffect(bedtimeGlowId);
      if (_bedtime != null && glow != null && _player != null) {
        unawaited(_switchEffect(glow, crossfade: const Duration(seconds: 8)));
      }
    });
    _notify();
  }

  /// When the one-shot effect playing reaches its end, the lights fade out
  /// and switch off instead of going back to how they were.
  bool _offAtEnd = false;

  /// Ends the one-shot effect now playing (a lullaby) by fading the
  /// lights out and switching them off; any other effect started since
  /// ends as usual.
  void switchOffAtEnd() {
    if (!_effect.isLooping) {
      _offAtEnd = true;
    }
  }

  ({String id, Duration position})? _lastPlayed;

  /// How far [effect] had come when it was last stopped, by itself at its
  /// end or before; zero when something else played since.
  Duration playedFor(LightingEffect effect) => switch (_lastPlayed) {
        (:final id, :final position) when id == effect.id => position,
        _ => Duration.zero,
      };

  /// A one-shot effect (a timer, a game, a show) stops by itself at its end
  /// and puts the lights back, or gives way to the next of the playlist;
  /// looping effects play until stopped.
  void _watchEnd() {
    _endWatch?.cancel();
    _endWatch = null;
    if (_effect.isLooping || _player == null) {
      return;
    }
    _endWatch = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final player = _player;
      if (player == null || _effect.isLooping) {
        _endWatch?.cancel();
        _endWatch = null;
        return;
      }
      // Fading out already: the last instant is held until the lights are
      // off.
      if (player.position >= _effect.cycleLength && !_fadingOut) {
        if (_offAtEnd && _status == PlaybackStatus.playing) {
          _offAtEnd = false;
          _cancelSleepTimer();
          _onSleepElapsed();
          return;
        }
        _endWatch?.cancel();
        _endWatch = null;
        final name = _effect.name;
        if (_playlist != null) {
          unawaited(nextInPlaylist());
          return;
        }
        if (_effect.kind == EffectKind.show && _sleepTimer != null) {
          // Once more, until it is time to switch the lights off.
          _playAgain();
          return;
        }
        unawaited(stop());
        // The end of a show speaks for itself; some pages for theirs.
        if (_effect.kind != EffectKind.show &&
            !_sayTheirOwnEnd.any(_effect.id.startsWith)) {
          _notice(PlaybackNotice(PlaybackNoticeKind.finished, name: name));
        }
      }
    });
  }

  /// The rhythm game and its applause, and the stories that listen.
  static const _sayTheirOwnEnd = [
    rhythmPrefix,
    '${LightingEffect.generatedPrefix}bravo',
    '${LightingEffect.generatedPrefix}ears:',
  ];

  /// Bedtime is over (stopped, or the user chose something else): the
  /// brightness and sleep timer from before come back.
  void _endBedtime() {
    final bedtime = _bedtime;
    if (bedtime == null) {
      return;
    }
    _bedtime = null;
    _bedtimeTimer?.cancel();
    _bedtimeTimer = null;
    _controls = bedtime.controls;
    _player?.controls = _playerControls(bedtime.controls);
    _sleepAfter = bedtime.sleepAfter;
    if (_status == PlaybackStatus.playing || _status == PlaybackStatus.paused) {
      // The user's own timer again, from now (or none).
      _armSleepTimer();
    } else {
      _cancelSleepTimer();
    }
    _notify();
  }

  /// How long the lights take to reach [next]: at most a moment for a show,
  /// whose first notes are its own.
  static Duration _fadeInto(LightingEffect next, Duration usual) =>
      next.kind == EffectKind.show && usual > _toShow ? _toShow : usual;
  static const _toShow = Duration(milliseconds: 600);

  Future<void> _switchEffect(
    LightingEffect next, {
    Duration crossfade = const Duration(milliseconds: 1500),
  }) async {
    if (identical(next, _effect)) {
      return;
    }
    _effect = next;
    if (!next.followsSong) {
      song.stop();
    }
    _offAtEnd = false;
    _player?.controls = _playerControls(_controls);
    final player = _player;
    if (player == null || _status == PlaybackStatus.starting) {
      _notify();
      return;
    }
    if (!next.usesMicrophone) {
      await _music?.stop();
    }
    if (!next.usesCamera) {
      await _tv?.stop();
    }
    if (next.usesMicrophone || next.usesCamera) {
      if (_status == PlaybackStatus.playing && !await _startListening()) {
        await stop();
        return;
      }
    }
    if (!identical(_player, player)) {
      return;
    }
    player.crossfadeTo(effectToPlay, over: _fadeInto(next, crossfade));
    _matchSong();
    _watchEnd();
    _startSound(player);
    if (_status == PlaybackStatus.paused && _soundPlaying) {
      unawaited(_sound.pause());
    }
    if (!next.isGenerated) {
      unawaited(_preferences.recordPlayed(next.id));
    }
    _notify();
  }

  /// Picks a colour variant; a running player switches colours in place.
  Future<void> setVariant(String? variantId) async {
    await _preferences.setVariant(effect.id, variantId);
    _player?.effect = effectToPlay;
    _notify();
  }

  /// The sleep timer the user chose, or null for none.
  Duration? get sleepTimer => _sleepAfter;

  /// Time left before the lights go out; null when no timer is running.
  Duration? get sleepRemaining {
    final endsAt = _sleepEndsAt;
    if (endsAt == null) {
      return null;
    }
    final left = endsAt.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// The last effect ended with the sleep timer, and nothing played since.
  bool get fellAsleep => _fellAsleep;
  bool _fellAsleep = false;

  /// The timer ran out and the effect is fading to black.
  bool get isFadingOut => _fadingOut;

  /// The latest bridge snapshot, kept while the bridge is temporarily
  /// unreachable so the chosen target does not vanish from the screen.
  HueHome? get home => _bridge.credentials == null ? null : _bridge.home;

  /// Paired, but the last contact with the bridge failed.
  bool get bridgeUnreachable =>
      _bridge.credentials != null && !_bridge.isConnected;

  /// Paired before streaming support: no Entertainment client key.
  bool get streamingUnavailable =>
      _bridge.credentials != null && _bridge.credentials?.clientKey == null;

  /// Rooms and zones that have lights.
  List<HueGroup> get groups =>
      home?.groups.where((g) => g.lightIds.isNotEmpty).toList() ?? const [];

  /// Entertainment areas that have channels; none without a client key,
  /// since streaming to them could only fail.
  List<HueEntertainmentArea> get areas => streamingUnavailable
      ? const []
      : home?.entertainmentAreas.where((a) => a.channels.isNotEmpty).toList() ??
          const [];

  /// The selected room or zone, looked up fresh because the bridge
  /// snapshot is replaced on every refresh.
  HueGroup? get group =>
      groups.where((g) => _targetKey == 'group:${g.id}').firstOrNull;

  HueEntertainmentArea? get area =>
      areas.where((a) => _targetKey == 'area:${a.id}').firstOrNull;

  static const _severalPrefix = 'groups:';

  /// The target key that plays on all of [groupIds] at once.
  static String severalRoomsKey(Iterable<String> groupIds) =>
      '$_severalPrefix${groupIds.join(',')}';

  /// The rooms and zones the effect plays on: the selected one, or the
  /// several chosen together (those that still exist).
  List<HueGroup> get roomGroups {
    final key = _targetKey;
    if (key != null && key.startsWith(_severalPrefix)) {
      final ids = key.substring(_severalPrefix.length).split(',');
      return [
        for (final id in ids)
          if (groups.where((g) => g.id == id).firstOrNull case final g?) g,
      ];
    }
    final single = group;
    return single == null ? const [] : [single];
  }

  /// Whether several rooms or zones play together.
  bool get playsSeveralRooms =>
      (_targetKey?.startsWith(_severalPrefix) ?? false) &&
      roomGroups.isNotEmpty;

  /// The target key of the lamps of other makers on their own.
  static const lampsKey = 'lamps';

  /// The lamps of other makers the user has added.
  List<Lamp> get lamps => _lamps?.lamps ?? const [];

  /// Whether the effect plays on those lamps alone, with no bridge.
  bool get playsLamps => _targetKey == lampsKey && lamps.isNotEmpty;

  /// The lamps of other makers the effect plays on: all of them, or those
  /// in the rooms it lights.
  List<Lamp> get lampsHere {
    if (playsLamps) {
      return lamps;
    }
    final rooms = roomGroups;
    final area = this.area;
    if (lamps.isEmpty || rooms.isEmpty && area == null) {
      return const [];
    }
    final lit = {
      for (final group in rooms) ...group.lightIds,
      if (area != null)
        for (final channel in area.channels) ...channel.lightIds,
    };
    bool plays(String room) =>
        rooms.any((g) => g.id == room) ||
        (groups
                .where((g) => g.id == room)
                .firstOrNull
                ?.lightIds
                .any(lit.contains) ??
            false);
    return [
      for (final lamp in lamps)
        if (lamp.room case final room? when plays(room)) lamp,
    ];
  }

  /// Where the effect plays, for labels: the area, the rooms or the lamps
  /// of other makers joined with "+"; null for the preview.
  String? get targetName =>
      area?.name ??
      (roomGroups.isNotEmpty
          ? roomGroups.map((g) => g.name).join(' + ')
          : playsLamps
              ? lamps.map((l) => l.name).join(' + ')
              : null);

  /// The selected target if it still exists; null means the preview.
  String? get selectedTarget =>
      roomGroups.isNotEmpty || area != null || playsLamps ? _targetKey : null;

  /// One label per slot of the lamp preview.
  List<SlotLabel> get lightNames {
    final playing = _slotNames;
    if (playing != null && _player != null) {
      return playing;
    }
    final home = this.home;
    final rooms = roomGroups;
    final area = this.area;
    final others = [
      for (final lamp in lampsHere)
        for (final name in lamp.slotNames) NamedSlot(name),
    ];
    if (home != null && rooms.isNotEmpty) {
      return [..._slotLabels(home, _lightsOfGroups(home, rooms)), ...others];
    }
    if (home != null && area != null) {
      return [..._channelNames(home, area), ...others];
    }
    if (others.isNotEmpty) {
      return others;
    }
    return [for (var i = 1; i <= previewLightCount; i++) PreviewLamp(i)];
  }

  Future<void> toggle() async {
    switch (_status) {
      case PlaybackStatus.idle:
        await start();
      case PlaybackStatus.playing:
        await pause();
      case PlaybackStatus.paused:
        await resume();
      case PlaybackStatus.starting:
        break;
    }
  }

  /// The start under way, together with any cancelled before it that is
  /// still closing what it opened.
  Future<void>? _starting;

  Future<void> start() {
    if (_status != PlaybackStatus.idle || _disposed) {
      return Future.value();
    }
    final before = _starting;
    final started = _start(before);
    late final Future<void> current;
    current = Future.wait([started, if (before != null) before])
        .then((_) {}, onError: (Object _) {})
        .whenComplete(() {
      if (identical(_starting, current)) {
        _starting = null;
      }
    });
    _starting = current;
    return started;
  }

  /// Whether the chosen room, zone or area can only be looked up once the
  /// bridge has told what is in the home.
  bool get _homeUnknown =>
      _targetKey != null &&
      _targetKey != lampsKey &&
      _bridge.credentials != null &&
      _bridge.home == null;

  Future<void> _start(Future<void>? before) async {
    _fellAsleep = false;
    final generation = ++_generation;
    bool cancelled() => _disposed || generation != _generation;
    _setStatus(PlaybackStatus.starting);

    EntertainmentLightOutput? streaming;
    LampSession? others;
    // From then on, stopping is what lets go of them.
    var handedOver = false;
    try {
      final teardown = _teardown;
      if (teardown != null) {
        await teardown;
        if (cancelled()) {
          return;
        }
      }
      final listeningFor = _effect;
      if (!await _startListening()) {
        if (!cancelled()) {
          _setStatus(PlaybackStatus.idle);
        }
        return;
      }
      if (cancelled()) {
        return await _cleanUpCancelled(null);
      }

      var lightIds = [for (var i = 0; i < previewLightCount; i++) 'p$i'];
      List<SlotLabel>? names;
      LightOutput output = const NullLightOutput();
      // A change waits for the next tick: often enough not to be noticed.
      var tick = const Duration(milliseconds: 40);
      var restore = <String, HueLightCommand>{};
      // What each slot shows before the effect, to fade in from; the
      // preview's lamps start dark.
      List<LightFrame>? showing;

      if (playsLamps) {
        if (_bridge.isAway) {
          return _abortStart(
              const PlaybackNotice(PlaybackNoticeKind.awayFromHome));
        }
        others = await _lamps!.open(lamps);
        var met = await others.meet(within: const Duration(milliseconds: 1500));
        if (met == 0 && !cancelled()) {
          met = await others.seek();
        }
        if (cancelled()) {
          others.letGo();
          return await _cleanUpCancelled(null);
        }
        if (met == 0) {
          final closed = others.bluetoothClosed;
          others.letGo();
          return _abortStart(closed == null
              ? const PlaybackNotice(PlaybackNoticeKind.lampsSilent)
              : PlaybackNotice(PlaybackNoticeKind.bluetoothClosed,
                  error: BluetoothClosed(closed)));
        }
        output = others;
        lightIds = others.slots;
        names = [for (final name in others.slotNames) NamedSlot(name)];
        showing = others.before;
      } else if (selectedTarget != null || _homeUnknown) {
        // Fresh state, both to find the lights and to restore them later.
        await _bridge.refresh();
        if (cancelled()) {
          return await _cleanUpCancelled(null);
        }
        final home = this.home;
        final client = _bridge.client;
        if (!_bridge.isConnected || home == null || client == null) {
          return _abortStart(PlaybackNotice(
            PlaybackNoticeKind.bridgeUnreachable,
            problem: _bridge.problem,
          ));
        }
        if (_bridge.isAway) {
          return _abortStart(
              const PlaybackNotice(PlaybackNoticeKind.awayFromHome));
        }
        final area = this.area;
        final rooms = roomGroups;
        if (area != null) {
          if (before != null) {
            // Stopped while it opened the same area: it would switch the
            // streaming off under this one.
            await before;
            if (cancelled()) {
              return await _cleanUpCancelled(null);
            }
          }
          restore = _snapshot(home, {
            for (final channel in area.channels) ...channel.lightIds,
          });
          streaming = await _bridge.openEntertainment(area);
          if (cancelled()) {
            return await _cleanUpCancelled(streaming);
          }
          output = streaming;
          lightIds = entertainmentSlotIds(area);
          names = _channelNames(home, area);
          showing = [
            for (final channel in area.spatialChannels)
              switch (channel.lightIds) {
                [final id, ...] when home.lights[id] != null =>
                  home.lights[id]!.currentFrame,
                _ => LightFrame.off,
              },
          ];
          // Hue recommends 50-60 messages per second; the bridge forwards
          // them to the lights at 25 Hz.
          tick = const Duration(milliseconds: 20);
          final opened = streaming;
          unawaited(opened.session.done.then(
            (_) => _onStreamEnded(opened, null),
            onError: (Object error) => _onStreamEnded(opened, error),
          ));
        } else if (rooms.isNotEmpty) {
          final usable = _lightsOfGroups(home, rooms);
          if (usable.isEmpty) {
            return _abortStart(PlaybackNotice(
              PlaybackNoticeKind.onOffOnlyLights,
              name: rooms.map((g) => g.name).join(' + '),
            ));
          }
          restore = _snapshot(home, {for (final id in usable) lightOfSlot(id)});
          output = hueRestOutput(
            // The bridge may be found again at another address meanwhile.
            () => _bridge.client ?? client,
            home.lights,
            onTrouble: _onBridgeTrouble,
          );
          lightIds = usable;
          names = _slotLabels(home, usable);
          showing = [
            for (final slot in usable) _currentFrameOfSlot(home, slot),
          ];
        } else {
          return _abortStart(
              const PlaybackNotice(PlaybackNoticeKind.targetGone));
        }
        final here = lampsHere;
        if (here.isNotEmpty) {
          others = await _lamps!.open(here);
          // Those that are off at the wall join in later, if at all.
          await others.meet();
          if (cancelled()) {
            others.letGo();
            return await _cleanUpCancelled(streaming);
          }
          output = JoinedLightOutput(output, others);
          lightIds = [...lightIds, ...others.slots];
          names = [
            ...names,
            for (final name in others.slotNames) NamedSlot(name),
          ];
          showing = [...showing, ...others.before];
        }
      }

      _tellOfBluetooth(others?.bluetoothClosed);
      _restore = _preferences.restoreLights ? restore : const {};
      // The real lights (an area's slots are channels, not lights), for
      // the sleep timer to switch off.
      _activeLightIds =
          selectedTarget == null ? const [] : restore.keys.toList();
      _keepLights();
      _slotNames = names;
      _others = others;
      handedOver = true;
      _othersAfter = _preferences.restoreLights
          ? _LampsAfter.asBefore
          : _LampsAfter.asTheyAre;
      // Assigned before play(): if the first tick throws, stop() can still
      // find and stop the player (and its timer).
      final player = _player = EffectPlayer(
        effect: effectToPlay,
        lightIds: lightIds,
        output: output,
        seed: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
        controls: _playerControls(_controls),
        tick: tick,
        // Read on every tick, so a later switch to (or from) a Music Sync
        // effect is picked up.
        audio: () {
          final music = _music;
          return _effect.usesMicrophone && music != null && music.isListening
              ? music.featuresIn(_musicLead)
              : null;
        },
        screen: () => _effect.usesCamera ? _tv?.colors : null,
      )
        ..softFlashes = softFlashes
        ..softRapidFlashes = !_preferences.flashWarningShown
        ..soundDelay = _preferences.soundDelay;
      if (_preferences.gentleStart) {
        player.fadeInFrom(
          showing ?? List.filled(lightIds.length, LightFrame.off),
          over: _fadeInto(_effect, const Duration(milliseconds: 2500)),
        );
      }
      player.play();
      _startSound(player);
      unawaited(_screenWake.keepOn(true));
      if (!effect.isGenerated) {
        unawaited(_preferences.recordPlayed(effect.id));
      }
      _armSleepTimer();
      _setStatus(PlaybackStatus.playing);
      _watchEnd();
      if (!identical(_effect, listeningFor)) {
        // Switched while starting: the microphone or camera opened for the
        // effect chosen first.
        unawaited(_matchInputs());
      }
    } on Object catch (error) {
      if (cancelled()) {
        if (!handedOver) {
          others?.letGo();
        }
        return _cleanUpCancelled(streaming);
      }
      final player = _player;
      _player = null;
      _others = null;
      others?.letGo();
      await player?.stop();
      await streaming?.close();
      return _abortStart(
          PlaybackNotice(PlaybackNoticeKind.startFailed, error: error));
    }
  }

  Future<void> pause() async {
    final player = _player;
    if (_status != PlaybackStatus.playing || player == null) {
      return;
    }
    player.pause();
    _pausePlaylistTimer();
    if (_soundPlaying) {
      unawaited(_sound.pause());
    }
    unawaited(_sound.stopCues());
    _setStatus(PlaybackStatus.paused);
    // No reason to keep the microphone open or the screen on while paused.
    unawaited(_screenWake.keepOn(false));
    await _stopInputs();
  }

  Future<void> resume() async {
    final player = _player;
    if (_status != PlaybackStatus.paused || player == null) {
      return;
    }
    if (!await _startListening()) {
      return;
    }
    if (_player != player) {
      // Stopped or retargeted while the microphone was starting.
      await _stopInputs();
      return;
    }
    player.play();
    unawaited(_screenWake.keepOn(true));
    if (_playlist case final playlist?) {
      if (_playlistLeft case final left?) {
        _armPlaylistTimer(left);
      } else {
        // A show, or an effect moved on to while paused.
        _followPlaylist(playlist);
      }
    }
    if (_soundPlaying) {
      unawaited(_sound.resume());
    }
    _setStatus(PlaybackStatus.playing);
  }

  /// Stops playback and, unless [restore] is false, puts the lights back.
  Future<void> stop({bool restore = true}) {
    if (_player case final player?) {
      _lastPlayed = (id: _effect.id, position: player.position);
    }
    _generation++;
    _offAtEnd = false;
    _endWatch?.cancel();
    _endWatch = null;
    // Faded out, the lights stay so while the player closes.
    _cancelSleepTimer(undoFade: false);
    _endPlaylist();
    _stopSound();
    // A piano note or a clap of thunder still ringing stops with the rest.
    unawaited(_sound.stopCues());
    final player = _player;
    final commands = _restore;
    final others = _others;
    final othersAfter = _othersAfter;
    _player = null;
    _others = null;
    _slotNames = null;
    _restore = const {};
    _activeLightIds = const [];
    _setStatus(PlaybackStatus.idle);
    _endBedtime();
    _forgetSleepOnce();
    final previous = _teardown;
    Future<void>? restoring;
    final stopped = () async {
      if (previous != null) {
        await previous;
      }
      try {
        await player?.stop();
      } finally {
        try {
          await _stopInputs();
        } finally {
          unawaited(_screenWake.keepOn(false));
          final client = _bridge.client;
          restoring = Future.wait([
            if (restore && commands.isNotEmpty && client != null)
              restoreLights(client, commands),
            if (others != null)
              _endOthers(others, restore ? othersAfter : _LampsAfter.asTheyAre),
          ]);
        }
      }
    }();
    // The next start waits for the lights to be put back as well, so it
    // never takes the effect's colours for the lights' own (to restore
    // later, or to fade in from); the caller only waits for the stop.
    late final Future<void> current;
    current = stopped
        .then((_) => restoring)
        .catchError((Object _) {})
        .whenComplete(() {
      if (_lightsKept && _player == null) {
        _lightsKept = false;
        unawaited(_preferences.keepLights(null));
      }
      if (identical(_teardown, current)) {
        _teardown = null;
      }
    });
    _teardown = current;
    return stopped;
  }

  bool _lightsKept = false;

  /// How long what was kept still says something of the lights.
  static const _lightsLast = Duration(hours: 12);

  /// Written down as an effect starts: if the phone ends the app halfway,
  /// the next launch can still put the lights back.
  void _keepLights() {
    final bridge = _bridge.credentials?.bridge.id;
    if (_restore.isEmpty || bridge == null) {
      return;
    }
    _lightsKept = true;
    unawaited(_preferences.keepLights(jsonEncode({
      'bridge': bridge,
      'at': DateTime.now().toUtc().toIso8601String(),
      'lights': {
        for (final MapEntry(:key, :value) in _restore.entries)
          key: value.toJson(),
      },
    })));
  }

  /// How the lights were before the effect that was playing when the app
  /// was last ended by force; null when they were put back. Told once.
  Future<Map<String, HueLightCommand>?> takeLightsLeft() async {
    final kept = await _preferences.keptLights();
    if (kept == null || _lightsKept) {
      return null;
    }
    await _preferences.keepLights(null);
    try {
      if (jsonDecode(kept)
          case {
            'bridge': final String bridge,
            'at': final String at,
            'lights': final Map<String, Object?> lights,
          }
          when bridge == _bridge.credentials?.bridge.id &&
              DateTime.now().difference(DateTime.parse(at)).abs() <
                  _lightsLast) {
        final commands = {
          for (final MapEntry(:key, :value) in lights.entries)
            if (HueLightCommand.fromJson(value) case final command?)
              key: command,
        };
        return commands.isEmpty ? null : commands;
      }
    } on FormatException {
      // Cut short as it was written.
    }
    return null;
  }

  /// Puts back what [takeLightsLeft] told, unless something plays by now.
  Future<void> putLightsBack(Map<String, HueLightCommand> lights) async {
    final client = _bridge.client;
    if (client != null && _status == PlaybackStatus.idle) {
      await restoreLights(client, lights, settle: Duration.zero);
      await _bridge.refresh();
    }
  }

  /// Completes when the lights are back to how they were, after a stop.
  Future<void> get settled => _teardown ?? Future.value();

  /// What was last said of the phone's Bluetooth.
  BleState? _bluetoothTold;

  /// The others play all the same without the lamps that need it: said
  /// once, not at every start.
  void _tellOfBluetooth(BleState? closed) {
    if (closed != null && closed != _bluetoothTold) {
      _notice(PlaybackNotice(PlaybackNoticeKind.bluetoothClosed,
          error: BluetoothClosed(closed)));
    }
    _bluetoothTold = closed;
  }

  static Future<void> _endOthers(LampSession others, _LampsAfter after) async {
    try {
      if (after != _LampsAfter.asTheyAre) {
        await others.putBack(off: after == _LampsAfter.off);
      }
    } finally {
      others.letGo();
    }
  }

  /// Set by the app where the platform can keep it running with the
  /// screen off (Android) and the user wants that.
  bool keepPlayingInBackground = false;

  /// The phone lets the app go on for its sound alone (iOS).
  bool keepMusicInBackground = false;

  /// The app went to the background. Unless it can keep running there,
  /// it cannot keep driving the lights, so it stops cleanly instead of
  /// leaving them frozen mid-effect. The preview stops too, as nobody sees
  /// it, unless it is a piece of music to be heard to its end.
  ///
  /// A pause stays a pause: the phone locks itself in the middle of a story
  /// that waits, and the story is to go on from there.
  Future<void> handleAppPaused() async {
    _isAway = true;
    if (_status == PlaybackStatus.idle) {
      return;
    }
    // The camera closes in the background, so TV Sync cannot go on.
    if ((selectedTarget != null
            ? keepPlayingInBackground
            : keepMusicInBackground &&
                _soundPlaying &&
                _playlist == null &&
                followsTune(_effect)) &&
        _status != PlaybackStatus.starting &&
        !_effect.usesCamera) {
      return;
    }
    await stop();
  }

  /// The app is on the screen again.
  void handleAppResumed() {
    _isAway = false;
    _applySoundPreferences();
  }

  Future<void> changeTarget(String? targetKey) async {
    if (targetKey == _targetKey) {
      return;
    }
    final wasPlaying =
        _status == PlaybackStatus.playing || _status == PlaybackStatus.starting;
    final playlist = _playlist;
    final index = _playlistIndex;
    await stop();
    _targetKey = targetKey;
    _targetChosen = true;
    unawaited(_preferences.setLastTarget(targetKey));
    _notify();
    if (wasPlaying) {
      if (playlist != null) {
        await playPlaylist(playlist, from: index);
      } else {
        await start();
      }
    }
  }

  void setControls(EffectControls controls) {
    _controls = controls;
    _player?.controls = _playerControls(controls);
    _notify();
  }

  void setSensitivity(double value) {
    _sensitivity = value;
    _music?.sensitivity = value;
    _notify();
  }

  /// Switches the lights off after [duration] (null: never). Counts wall
  /// time from now, or from the next start when nothing is playing.
  ///
  /// [once]: a timer that belongs to what plays now (the light that keeps
  /// the monsters away), not one the user chose for whatever plays.
  void setSleepTimer(Duration? duration, {bool once = false}) {
    _sleepAfter = duration;
    _sleepOnce = once && duration != null;
    _cancelSleepTimer();
    if (_status == PlaybackStatus.playing || _status == PlaybackStatus.paused) {
      _armSleepTimer();
    }
    _notify();
  }

  /// Whether the sleep timer goes with what plays now.
  bool get sleepsOnce => _sleepOnce;
  bool _sleepOnce = false;

  /// What the timer was for is over.
  void _forgetSleepOnce() {
    if (_sleepOnce) {
      _sleepOnce = false;
      _sleepAfter = null;
      _cancelSleepTimer();
    }
  }

  void _armSleepTimer() {
    final after = _sleepAfter;
    _cancelSleepTimer();
    if (after == null) {
      return;
    }
    _sleepEndsAt = DateTime.now().add(after);
    _sleepTimer = Timer(after, _onSleepElapsed);
    // Repaint the remaining time now and then.
    _sleepTicker =
        Timer.periodic(const Duration(seconds: 15), (_) => _notify());
  }

  /// Cancels the timer and, when the lights were already fading out, brings
  /// them (and the sound) back.
  void _cancelSleepTimer({bool undoFade = true}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _fadeTimer?.cancel();
    _fadeTimer = null;
    _sleepEndsAt = null;
    if (_fadingOut && undoFade) {
      _player?.masterLevel = 1;
      if (_soundPlaying) {
        unawaited(_sound.setVolume(_soundVolume));
      }
    }
    _fadingOut = false;
  }

  /// Fades the effect to black over [sleepFade], then switches the lights
  /// off for good instead of restoring them.
  void _onSleepElapsed() {
    final player = _player;
    if (_disposed || player == null) {
      return;
    }
    if (_status != PlaybackStatus.playing) {
      // Paused: nothing to fade, just finish.
      unawaited(_finishSleep());
      return;
    }
    _fadingOut = true;
    _sleepEndsAt = null;
    _notify();
    const step = Duration(milliseconds: 100);
    final steps = (sleepFade.inMilliseconds / step.inMilliseconds).ceil();
    var elapsed = 0;
    _fadeTimer = Timer.periodic(step, (timer) {
      elapsed++;
      player.masterLevel = (1 - elapsed / steps).clamp(0.0, 1.0);
      if (_soundPlaying) {
        unawaited(_sound.setVolume(_soundVolume * player.masterLevel));
      }
      if (elapsed >= steps) {
        timer.cancel();
        unawaited(_finishSleep());
      }
    });
  }

  Future<void> _finishSleep() async {
    const off = HueLightCommand(on: false, transition: Duration(seconds: 2));
    _restore = {for (final id in _activeLightIds) id: off};
    _othersAfter = _LampsAfter.off;
    _fellAsleep = true;
    await stop();
    _notice(const PlaybackNotice(PlaybackNoticeKind.sleepTimerDone));
  }

  /// Starts the microphone (or the phone's audio) for Music Sync effects,
  /// or the camera for TV Sync. Returns false (after telling the user why)
  /// when it cannot.
  Future<bool> _startListening() async {
    if (effect.usesCamera) {
      return _startWatching();
    }
    if (!effect.usesMicrophone) {
      return true;
    }
    final source = musicSource;
    var music = _music;
    if (music != null && _musicSourceInUse != source) {
      // The preference changed since: listen to the new source.
      await _dropMusic(music);
      music = null;
    }
    if (music == null) {
      final input = source == MusicSource.phoneAudio
          ? _phoneAudioInput ?? _audioInput
          : _audioInput;
      music = _music = MusicSyncController(input, muteAfter: muteAfter)
        ..sensitivity = _sensitivity;
      _musicSourceInUse = source;
      music.addListener(_onMusicChanged);
    }
    // Only the microphone hears what the phone does not know of.
    music.onSound = effect.followsSong && source == MusicSource.microphone
        ? song.ear.hear
        : null;
    await music.start();
    // A song has its colours and its words without the rhythm too.
    final needed = !effect.followsSong;
    if (music.status == MusicSyncStatus.listening) {
      _watchForMute(music, source);
      return true;
    }
    final denied = music.status == MusicSyncStatus.denied;
    if (needed || !_toldNoRhythm) {
      _toldNoRhythm = _toldNoRhythm || !needed;
      _notice(PlaybackNotice(switch (source) {
        MusicSource.phoneAudio => denied
            ? PlaybackNoticeKind.phoneAudioDenied
            : PlaybackNoticeKind.phoneAudioFailed,
        MusicSource.microphone => denied
            ? PlaybackNoticeKind.microphoneDenied
            : PlaybackNoticeKind.microphoneFailed,
      }));
    }
    return !needed;
  }

  /// Said once: whoever would rather not be listened to is not asked why
  /// at every song.
  bool _toldNoRhythm = false;

  Timer? _muteWatch;

  /// Whether the music that plays cannot be captured: its app does not let
  /// others hear it.
  bool get isAudioBlocked => _audioBlocked;
  bool _audioBlocked = false;

  /// Looks whether nothing comes from the phone's audio while something
  /// plays: the lights would stay still, and no one would know why.
  void _watchForMute(MusicSyncController music, MusicSource source) {
    _muteWatch?.cancel();
    _muteWatch = null;
    final input = _phoneAudioInput;
    if (source != MusicSource.phoneAudio || input is! SoundCheck) {
      _audioBlocked = false;
      return;
    }
    final check = input as SoundCheck;
    _muteWatch = Timer.periodic(muteAfter * 0.4, (timer) async {
      if (!identical(music, _music) || !music.isListening) {
        timer.cancel();
        return;
      }
      if (!music.isMute) {
        if (_audioBlocked) {
          _audioBlocked = false;
          _notify();
        }
        return;
      }
      if (_audioBlocked || !await check.isSoundPlaying()) {
        return;
      }
      if (!_audioBlocked && identical(music, _music) && music.isMute) {
        _audioBlocked = true;
        _notice(const PlaybackNotice(PlaybackNoticeKind.phoneAudioBlocked));
        _notify();
      }
    });
  }

  /// Follows the song, or no longer.
  void _matchSong() {
    final player = _player;
    if (player == null ||
        !_effect.followsSong ||
        _status != PlaybackStatus.playing) {
      song.stop();
      return;
    }
    song.start(
      player,
      // What the room hears is late already, with a slow speaker.
      lead: (heard) => heard ? player.output.latency : player.lead,
      hears: () => (_music?.isListening ?? false) && !_music!.isMute,
    );
  }

  void _allowSong() => song.allow(
        words: _preferences.songWords,
        listening: _preferences.songListen,
      );

  /// Opens the camera for TV Sync.
  Future<bool> _startWatching() async {
    final tv = _tv ??= TvSyncController(_camera)..addListener(_notify);
    await tv.start();
    switch (tv.status) {
      case TvSyncStatus.watching:
        return true;
      case TvSyncStatus.denied:
        _notice(const PlaybackNotice(PlaybackNoticeKind.cameraDenied));
      default:
        _notice(const PlaybackNotice(PlaybackNoticeKind.cameraFailed));
    }
    return false;
  }

  /// Opens the microphone or camera the current effect needs and closes
  /// the others; stops when the needed one cannot open.
  Future<void> _matchInputs() async {
    if (!_effect.usesMicrophone) {
      await _music?.stop();
    }
    if (!_effect.usesCamera) {
      await _tv?.stop();
    }
    if (_status == PlaybackStatus.playing && !await _startListening()) {
      await stop();
    }
  }

  /// Closes the microphone and the camera.
  Future<void> _stopInputs() async {
    _muteWatch?.cancel();
    _muteWatch = null;
    _audioBlocked = false;
    await Future.wait([
      if (_music case final music?) music.stop(),
      if (_tv case final tv?) tv.stop(),
    ]);
  }

  Future<void> _dropMusic(MusicSyncController music) async {
    if (identical(_music, music)) {
      _music = null;
      _musicSourceInUse = null;
      _audioBlocked = false;
    }
    music.removeListener(_onMusicChanged);
    await music.stop();
    music.dispose();
  }

  /// The Music Sync source preference changed: listen to the new one at
  /// once when an effect plays, else just drop the old controller so the
  /// next start uses the new source.
  Future<void> _switchMusicSource() async {
    final music = _music;
    if (music == null || _musicSourceInUse == musicSource) {
      return;
    }
    final wasListening = music.isListening;
    await _dropMusic(music);
    if (wasListening && _status == PlaybackStatus.playing && !_disposed) {
      await _startListening();
    }
    _notify();
  }

  void _abortStart(PlaybackNotice notice) {
    unawaited(_stopInputs());
    _setStatus(PlaybackStatus.idle);
    _notice(notice);
  }

  /// A stop or dispose happened while starting: undo what was set up.
  Future<void> _cleanUpCancelled(EntertainmentLightOutput? streaming) {
    final previous = _teardown;
    late final Future<void> current;
    current = () async {
      if (previous != null) {
        await previous;
      }
      await streaming?.close();
      if (_status == PlaybackStatus.idle || _disposed) {
        await _stopInputs();
      }
    }()
        .whenComplete(() {
      if (identical(_teardown, current)) {
        _teardown = null;
      }
    });
    return _teardown = current;
  }

  /// The microphone stopped on its own while an effect plays: say so, since
  /// the lights would otherwise just sit at the dim floor.
  void _onMusicChanged() {
    if (_disposed || _music?.status != MusicSyncStatus.failed) {
      return;
    }
    if (_status == PlaybackStatus.playing) {
      _notice(PlaybackNotice(_musicSourceInUse == MusicSource.phoneAudio
          ? PlaybackNoticeKind.phoneAudioStopped
          : PlaybackNoticeKind.microphoneStopped));
    }
  }

  void _onStreamEnded(LightOutput output, Object? error) {
    if (_disposed || _hueOutput != output) {
      return;
    }
    unawaited(stop());
    _notice(PlaybackNotice(PlaybackNoticeKind.streamEnded, error: error));
  }

  void _onBridgeChanged() {
    if (_bridge.isAway && _player != null && _activeLightIds.isNotEmpty) {
      // Someone went out with the phone: the lamps go back as they were.
      unawaited(stop());
      _notice(const PlaybackNotice(PlaybackNoticeKind.awayFromHome));
    }
    _notify();
  }

  /// The lamps have not answered for a while, or answer again: a fresh look
  /// at the bridge finds it at a new address, or says that it is gone.
  Future<void> _onBridgeTrouble(bool failing) async {
    if (_disposed) {
      return;
    }
    final known = bridgeUnreachable;
    await _bridge.refresh();
    if (failing && !known && bridgeUnreachable && isPlaying) {
      _notice(PlaybackNotice(
        PlaybackNoticeKind.bridgeUnreachable,
        problem: _bridge.problem,
      ));
    }
  }

  /// Settings changed while playing (e.g. soften flashes from the warning
  /// dialog): apply them to the running player.
  void _onPreferencesChanged() {
    _player?.softFlashes = softFlashes;
    _player?.softRapidFlashes = !_preferences.flashWarningShown;
    _player?.soundDelay = _preferences.soundDelay;
    _applySoundPreferences();
    _allowSong();
    final defaults = _preferences.defaultControls;
    if (defaults != _defaults) {
      // New defaults from Settings apply from now on.
      _defaults = defaults;
      setControls(defaults);
    }
    if (!_targetChosen &&
        _status == PlaybackStatus.idle &&
        _targetKey != _preferences.lastTarget) {
      // The saved preferences finished loading after this was created.
      _targetKey = _preferences.lastTarget;
    }
    if (_music != null && _musicSourceInUse != musicSource) {
      unawaited(_switchMusicSource());
    }
    _notify();
  }

  /// Sound switched on or off, or its volume changed, while playing.
  void _applySoundPreferences() {
    if (!_preferences.soundOn) {
      // Even with no soundscape playing (the piano's notes).
      unawaited(_sound.stopCues());
    }
    final player = _player;
    if (player == null || _status == PlaybackStatus.starting) {
      return;
    }
    final wanted = _preferences.soundOn && !soundscape.isSilent;
    if (wanted && !_soundPlaying) {
      _startSound(player);
      if (_status == PlaybackStatus.paused) {
        unawaited(_sound.pause());
      }
    } else if (!wanted && _soundPlaying) {
      _stopSound();
    } else if (_soundPlaying && !_fadingOut) {
      unawaited(_sound.setVolume(_soundVolume));
    }
  }

  void _setStatus(PlaybackStatus status) {
    _status = status;
    _matchSong();
    _bridge.patient = status != PlaybackStatus.idle && selectedTarget != null;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _notice(PlaybackNotice notice) {
    if (notice.error case final error?) {
      noteProblem('Playback, ${notice.kind.name}', error);
    }
    if (!_disposed) {
      _notices.add(notice);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelSleepTimer(undoFade: false);
    _bedtimeTimer?.cancel();
    _endWatch?.cancel();
    _endPlaylist();
    _stopSound();
    unawaited(_sound.stopCues());
    _bridge.removeListener(_onBridgeChanged);
    _preferences.removeListener(_onPreferencesChanged);
    final music = _music;
    music?.removeListener(_onMusicChanged);
    final tv = _tv;
    tv?.removeListener(_notify);
    unawaited(stop().whenComplete(() {
      music?.dispose();
      tv?.dispose();
    }));
    unawaited(_notices.close());
    song.dispose();
    super.dispose();
  }

  /// The effect's slots on a room or zone: one per light that can show
  /// an effect, or several for a gradient light (`<id>#<segment>`).
  /// On/off-only lights (plugs, relays) are skipped, since switching them
  /// several times a second is useless and can wear them out, and so are
  /// the lights the user left out.
  List<String> _effectLights(HueHome home, HueGroup group) {
    final excluded = _preferences.excludedLights(group.id);
    return [
      for (final id in group.lightIds)
        if (home.lights[id] case final light?
            when light.isDimmable && !excluded.contains(id))
          if (light.segments == 1)
            id
          else
            for (var s = 0; s < light.segments; s++) '$id#$s',
    ];
  }

  /// The slots of several rooms and zones, each light once (a light can
  /// be in a room and a zone).
  List<String> _lightsOfGroups(HueHome home, List<HueGroup> groups) {
    final seen = <String>{};
    return [
      for (final group in groups)
        for (final slot in _effectLights(home, group))
          if (seen.add(slot)) slot,
    ];
  }

  static LightFrame _currentFrameOfSlot(HueHome home, String slot) {
    final light = home.lights[lightOfSlot(slot)];
    if (light == null) {
      return LightFrame.off;
    }
    final hash = slot.indexOf('#');
    return hash < 0
        ? light.currentFrame
        : light.currentFrameOfSegment(
            int.parse(slot.substring(hash + 1)), light.segments);
  }

  static List<SlotLabel> _slotLabels(HueHome home, List<String> slots) => [
        for (final slot in slots)
          switch (slot.indexOf('#')) {
            -1 => NamedSlot(home.lights[slot]?.name ?? slot),
            final hash =>
              NamedSlot('${home.lights[slot.substring(0, hash)]?.name ?? slot} '
                  '${int.parse(slot.substring(hash + 1)) + 1}'),
          },
      ];

  static List<SlotLabel> _channelNames(
    HueHome home,
    HueEntertainmentArea area,
  ) =>
      [
        for (final channel in area.spatialChannels)
          channel.lightIds.isEmpty
              ? UnnamedChannel(channel.id)
              : NamedSlot(channel.lightIds
                  .map((id) => home.lights[id]?.name ?? id)
                  .join(' / ')),
      ];

  static Map<String, HueLightCommand> _snapshot(
    HueHome home,
    Iterable<String> lightIds,
  ) =>
      {
        for (final id in lightIds)
          if (home.lights[id] case final light?) id: light.restoreCommand,
      };
}

/// One command per light for the frames of [slots]: gradient segments are
/// combined into the light's gradient.
Map<String, HueLightCommand> lightCommands(
  Map<String, HueLight> lights,
  Map<String, LightFrame> slots, {
  Duration? transition,
}) {
  final segments = <String, List<(int, LightFrame)>>{};
  final commands = <String, HueLightCommand>{};
  slots.forEach((slot, frame) {
    final hash = slot.indexOf('#');
    if (hash >= 0) {
      segments
          .putIfAbsent(slot.substring(0, hash), () => [])
          .add((int.parse(slot.substring(hash + 1)), frame));
      return;
    }
    final light = lights[slot];
    commands[slot] = light == null
        ? HueLightCommand.fromColor(frame.color, frame.brightness,
            transition: transition)
        : HueLightCommand.forLight(light, frame.color, frame.brightness,
            transition: transition);
  });
  segments.forEach((id, parts) {
    parts.sort((a, b) => a.$1.compareTo(b.$1));
    commands[id] = HueLightCommand.gradient(
      [for (final p in parts) p.$2.color],
      [for (final p in parts) p.$2.brightness],
      transition: transition,
    );
  });
  return commands;
}

/// Sends frames to Hue lights through the REST API, adapting each command
/// to what the light supports. Gradient segments are sent together as one
/// gradient command per light, within the same command budget.
LightOutput hueRestOutput(
  HueBridgeClient Function() client,
  Map<String, HueLight> lights, {
  void Function(bool failing)? onTrouble,
}) {
  final segments = <String, Map<String, LightFrame>>{};
  final limited = RateLimitedLightOutput(
    // A slow command still on its way when the effect stops is waited for
    // until it has landed or failed, so it never undoes the restore.
    closeTimeout: HueBridgeClient.requestTimeout + const Duration(seconds: 1),
    onTrouble: onTrouble,
    send: (lightId, frame, transition) {
      final parts = segments[lightId] ?? {lightId: frame};
      final command = lightCommands(lights, parts, transition: transition);
      return client().setLight(lightId, command[lightId]!);
    },
  );
  return GradientLightOutput(limited, segments);
}

/// Puts lights back, one command at a time to stay within the bridge's
/// rate limit. Waits briefly first so effect commands still in flight do
/// not land after the restore. What the bridge refused, busy as it may
/// still be, is asked once more.
Future<void> restoreLights(
  HueBridgeClient client,
  Map<String, HueLightCommand> commands, {
  Duration settle = const Duration(milliseconds: 350),
  Duration gap = const Duration(milliseconds: 110),
  Duration again = const Duration(seconds: 1),
}) async {
  await Future<void>.delayed(settle);

  /// The lamps not put back; [patience]: how many times in a row the bridge
  /// may leave us without an answer.
  Future<List<String>> put(Iterable<String> ids,
      {required int patience}) async {
    final left = <String>[];
    var unanswered = 0;
    for (final id in ids) {
      if (unanswered >= patience) {
        left.add(id);
        continue;
      }
      try {
        await client.setLight(id, commands[id]!);
        unanswered = 0;
      } on HueException {
        // One light that fails does not hold up the others.
        left.add(id);
        unanswered = 0;
      } on Object {
        left.add(id);
        unanswered++;
      }
      await Future<void>.delayed(gap);
    }
    return left;
  }

  final left = await put(commands.keys, patience: 2);
  if (left.isNotEmpty) {
    await Future<void>.delayed(again);
    await put(left, patience: 1);
  }
}

/// What becomes of the lamps of other makers when an effect ends.
enum _LampsAfter { asBefore, asTheyAre, off }

/// What bedtime remembers to put back when it ends.
class _Bedtime {
  const _Bedtime({
    required this.storyId,
    required this.glowAt,
    required this.offAt,
    required this.controls,
    required this.sleepAfter,
  });

  final String storyId;
  final DateTime glowAt;
  final DateTime offAt;
  final EffectControls controls;
  final Duration? sleepAfter;
}
