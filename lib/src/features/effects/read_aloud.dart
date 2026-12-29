import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/speech/speaker.dart';
import '../../core/speech/voice_recordings.dart';
import '../common/app_text.dart';
import '../languages/two_languages.dart';
import '../library/effect_library.dart';
import '../library/preferences_controller.dart';
import 'playback_controller.dart';
import 'read_along.dart';

/// Reads a story's words aloud as they appear, in the app's language,
/// while it plays and the setting is on; quiet when paused or stopped.
/// Lines the user recorded in their own voice play instead, whether the
/// setting is on or not.
///
/// The voice leads and the lights follow, as with someone telling a story
/// with a hand on the switch: each line, or each sentence with lights of
/// its own (see [storyBeats]), starts a moment early, by as much
/// as this voice takes to begin; its lights wait for the first word; and
/// the story does not go on to the next line while the last is still
/// being told.
class ReadAloud {
  ReadAloud({
    required this.playback,
    required this.preferences,
    required this.library,
    required this.speaker,
    required this.locale,
    VoiceRecordings? voices,
    this.voicePlayer = const NoVoicePlayer(),
  }) : voices = voices ?? NoVoiceRecordings();

  final PlaybackController playback;
  final PreferencesController preferences;
  final EffectLibrary library;
  final Speaker speaker;
  final VoiceRecordings voices;
  final VoicePlayer voicePlayer;

  /// The app's language now.
  final Locale Function() locale;

  /// Beyond what the voice usually takes: a word a touch early goes
  /// unnoticed, lights kept waiting for it do not.
  static const _margin = Duration(milliseconds: 40);

  /// The longest the lights wait for a voice to begin, and for it to
  /// finish a line; past it they go on without.
  static const _longestStart = Duration(milliseconds: 2500);
  static const _longestLine = Duration(seconds: 20);

  /// A line in the user's own voice may be longer.
  static const _longestRecording =
      Duration(seconds: 3 + VoiceRecordings.longest);
  Duration _patience = _longestLine;

  StreamSubscription<List<LightFrame>>? _frames;
  EffectPlayer? _player;
  LightingEffect? _effect;
  List<(int, String)> _lines = const [];

  /// The same lines in the second language (null where there is none), and
  /// its speech tag.
  List<String?> _others = const [];
  String? _otherLanguage;

  /// A voice for the second language that never starts is not waited for
  /// again; the first one is.
  bool _tellingOther = false;
  bool _otherReports = true;

  /// The last line said, and on which pass of the story.
  (int, int)? _spoken;
  bool _started = false;

  /// The language the voice was made ready for.
  String? _prepared;

  /// Counts the lines said, so one cut short does not speak for the next.
  int _line = 0;

  /// A line is being said, since then; and whether it was heard to start.
  Stopwatch? _telling;
  bool _heard = false;

  /// The lights are kept waiting for the voice.
  bool _holding = false;

  /// A voice that never says when it starts is not waited for.
  bool _reports = true;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    playback.addListener(_update);
    preferences.addListener(_update);
    _update();
  }

  void dispose() {
    playback.removeListener(_update);
    preferences.removeListener(_update);
    _quiet();
  }

  String get _supportedCode => _supported(locale()).languageCode;
  String get _language => speechLanguage(_supportedCode);
  String? _secondCode;

  void _translate() {
    final effect = _effect;
    final second = _secondCode;
    _otherLanguage = second == null ? null : speechLanguage(second);
    _others = effect == null
        ? const []
        : TwoLanguages.of(effect, _lines, second, library, spoken: true);
  }

  void _update() {
    final second = TwoLanguages.chosen(preferences, _supportedCode);
    if (second != _secondCode) {
      _secondCode = second;
      _otherReports = true;
      // The lines of the story being told, in the new language.
      _translate();
    }
    if (_language case final language when language != _prepared) {
      _prepared = language;
      unawaited(speaker.prepare(language));
    }
    final player = playback.player;
    final effect = playback.effect;
    final wanted = (preferences.readAloud || voices.hasAny(effect.id)) &&
        player != null &&
        // Chosen, but the lights are still on the last effect while its
        // camera or microphone closes: its time is not this story's.
        player.effect.id == effect.id &&
        playback.status == PlaybackStatus.playing;
    if (player == null) {
      // Stopped: played again, the story starts from its first words.
      _effect = null;
    }
    if (!wanted) {
      _quiet();
      return;
    }
    if (!identical(effect, _effect)) {
      // A new story starts from its first words, the last one's cut off
      // rather than queued before them.
      if (_spoken != null) {
        // The new effect started free to go on (or waits for its tune).
        _holding = false;
        _forgetLine();
        unawaited(speaker.stop());
        unawaited(voicePlayer.stop());
      }
      _effect = effect;
      _spoken = null;
      final l10n = lookupAppLocalizations(_supported(locale()));
      _lines = spokenLinesOf(effect, narrationOf(effect, l10n, library));
      _translate();
    }
    if (_lines.isEmpty) {
      _quiet();
      return;
    }
    if (identical(player, _player) && _frames != null) {
      return;
    }
    unawaited(_frames?.cancel());
    _player = player;
    _frames = player.frames.listen((_) => _onFrame(player));
    _onFrame(player);
  }

  void _onFrame(EffectPlayer player) {
    final effect = _effect;
    if (effect == null || !identical(player, _player)) {
      return;
    }
    final waits = _reports && narrationLeads(effect);
    _checkWaiting();

    final speed = playback.effectiveSpeed;
    final delay =
        _recordedAhead(effect) ? voicePlayer.startDelay : speaker.startDelay;
    // The lights render ahead of the position by what the lamps take, and
    // a speaker's own delay is theirs to make up for: the voice only has
    // to begin on time.
    final lead = (delay + _margin) * speed;
    final ahead = player.position + lead;
    final cycle = effect.cycleLength;
    final pass = effect.isLooping && cycle > Duration.zero
        ? ahead.inMicroseconds ~/ cycle.inMicroseconds
        : 0;
    final index = narrationIndexAt(effect, _lines, ahead);
    if (index == null || (pass, index) == _spoken) {
      if (waits && _telling != null && _endsSoon(effect, player, lead)) {
        // The story does not end in the middle of its last words.
        _hold(player, player.position);
      }
      return;
    }
    if (waits && _telling != null) {
      // Still on the last line.
      _hold(player, player.position);
      return;
    }

    _spoken = (pass, index);
    final (at, text) = _lines[index];
    final recorded = voices.pathOf(effect.id, at);
    // An empty line only waits for the one before it to be over.
    if (text.isEmpty || (recorded == null && !preferences.readAloud)) {
      _release();
      return;
    }
    final line = ++_line;
    _heard = false;
    _tellingOther = false;
    // What is left of the last line's lights gives way to this one's.
    player.clearOver();
    _patience = recorded == null ? _longestLine : _longestRecording;
    if (waits) {
      _telling = Stopwatch()..start();
      // When the line comes, counted from the story's first pass; a line
      // joined half-way has its lights already.
      final moment = cycle * pass + Duration(seconds: at);
      if (moment < player.position) {
        _release();
      } else {
        // Up to the instant before it: nothing of it shows yet.
        _hold(
            player,
            moment == Duration.zero
                ? moment
                : moment - const Duration(milliseconds: 1));
      }
    }
    void onStart() {
      if (line != _line || _heard) {
        return;
      }
      _heard = true;
      _reports = true;
      _release();
    }

    void onDone() {
      if (line != _line) {
        return;
      }
      if (waits && _tellOther(player, effect, index, line)) {
        return;
      }
      _telling = null;
      _release();
    }

    if (recorded != null) {
      unawaited(voicePlayer.play(recorded, onStart: onStart, onDone: onDone));
    } else {
      unawaited(speaker.speak(
        text,
        _language,
        style: SpeechStyle.story,
        onStart: onStart,
        onDone: onDone,
      ));
    }
  }

  /// Says line [index] again in the second language, its lights with it;
  /// false when it has none.
  bool _tellOther(
      EffectPlayer player, LightingEffect effect, int index, int line) {
    final text = _others.elementAtOrNull(index);
    final language = _otherLanguage;
    if (text == null ||
        language == null ||
        !_otherReports ||
        !preferences.readAloud) {
      return false;
    }
    // The next line waits for this one too; the lights of this one go on.
    _telling = Stopwatch()..start();
    _tellingOther = true;
    _heard = false;
    _patience = _longestLine;
    void onStart() {
      if (line != _line || _heard) {
        return;
      }
      _heard = true;
      final echo = TwoLanguages.echo(
        effect,
        at: _lines[index].$1,
        until: _lines.elementAtOrNull(index + 1)?.$1 ??
            effect.cycleLength.inSeconds,
        now: effect.isLooping && effect.cycleLength > Duration.zero
            ? Duration(
                microseconds: player.position.inMicroseconds %
                    effect.cycleLength.inMicroseconds)
            : player.position,
      );
      if (echo != null) {
        player.showOver(
          echo,
          length: echo.cycleLength,
          attack: const Duration(milliseconds: 60),
          release: TwoLanguages.echoTail,
        );
      }
    }

    unawaited(speaker.speak(
      text,
      language,
      style: SpeechStyle.story,
      onStart: onStart,
      onDone: () {
        if (line == _line) {
          _telling = null;
          _release();
        }
      },
    ));
    return true;
  }

  /// Whether the next line is one the user recorded.
  bool _recordedAhead(LightingEffect effect) {
    if (!voices.hasAny(effect.id)) {
      return false;
    }
    final next = ((_spoken?.$2 ?? -1) + 1) % _lines.length;
    return voices.pathOf(effect.id, _lines[next].$1) != null;
  }

  bool _endsSoon(LightingEffect effect, EffectPlayer player, Duration lead) =>
      !effect.isLooping &&
      player.position < effect.cycleLength &&
      player.position + lead + const Duration(milliseconds: 100) >=
          effect.cycleLength;

  /// Lets the lights go on when the voice keeps them waiting too long.
  void _checkWaiting() {
    final telling = _telling;
    if (telling == null) {
      return;
    }
    if (!_heard && telling.elapsed > _longestStart) {
      if (_tellingOther) {
        _otherReports = false;
      } else {
        _reports = false;
      }
      _telling = null;
      _release();
    } else if (telling.elapsed > _patience) {
      _telling = null;
      _release();
    }
  }

  void _hold(EffectPlayer player, Duration at) {
    _holding = true;
    player.holdAt = at;
  }

  /// Lets the lights go on, if it is this that keeps them.
  void _release() {
    if (_holding) {
      _holding = false;
      _player?.holdAt = null;
    }
  }

  /// The line being said was cut short.
  void _forgetLine() {
    _line++;
    _telling = null;
    _release();
  }

  /// Stops speaking; the place in the story is kept for a resume, which
  /// tells again the line this cuts short.
  void _quiet() {
    final wasListening = _frames != null;
    unawaited(_frames?.cancel());
    _frames = null;
    if (wasListening) {
      if (_telling != null) {
        _spoken = null;
      }
      _forgetLine();
    }
    _player = null;
    if (wasListening) {
      unawaited(speaker.stop());
      unawaited(voicePlayer.stop());
    }
  }

  static Locale _supported(Locale locale) =>
      AppLocalizations.supportedLocales
          .where((l) => l.languageCode == locale.languageCode)
          .firstOrNull ??
      const Locale('en');
}
