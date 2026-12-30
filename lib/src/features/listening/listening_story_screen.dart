import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/audio/audio_input.dart';
import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/problems.dart';
import '../../core/sound/melody.dart';
import '../common/announced.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import '../effects/read_along.dart';
import '../home/feature_art.dart';
import '../languages/two_languages.dart';
import 'listening_story.dart';
import 'room_ears.dart';

/// The stories that listen, to pick one.
class ListeningStoriesScreen extends StatelessWidget {
  const ListeningStoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.listeningStories)),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          const FeatureBanner('listeningStories'),
          Text(l10n.listeningStoriesDescription,
              style: Theme.of(context).textTheme.bodyLarge),
          HealthNote(l10n.healthNoteFlashes, compact: true),
          const SizedBox(height: 16),
          for (final story in listeningStories)
            MergeSemantics(
              child: Semantics(
                button: true,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ListeningStoryScreen(story: story),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: context.hasLargeText ? 90 : 130,
                          child: CustomPaint(
                            painter: LightArtPainter(
                              motif: story.cover.motif,
                              lights: story.cover.lights,
                              seed: 5,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(story.title(l10n),
                                  style:
                                      Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text(story.description(l10n),
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One story that listens. The microphone is on only while the story is
/// told, with this page in front; without it, a tap does what is asked.
class ListeningStoryScreen extends StatefulWidget {
  const ListeningStoryScreen({required this.story, this.playing, super.key});

  final ListeningStory story;

  /// The part already on the lights, when opened from the mini-player.
  final LightingEffect? playing;

  /// How long a part waits before the story goes on by itself: whoever was
  /// listening may have fallen asleep.
  static const patience = Duration(seconds: 45);

  @override
  State<ListeningStoryScreen> createState() => _ListeningStoryScreenState();
}

class _ListeningStoryScreenState extends State<ListeningStoryScreen>
    with WidgetsBindingObserver {
  late PlaybackController _playback;
  late AudioInput _microphone;
  var _ready = false;

  late ListeningPart? _part = switch (widget.playing) {
    final effect? => ListeningStory.of(effect)?.$2,
    null => null,
  };
  late LightingEffect? _effect = widget.playing;

  StreamSubscription<Uint8List>? _listening;
  RoomEars? _ears;

  /// The microphone may not be used: a tap does it.
  var _deaf = false;

  EffectPlayer? _player;
  StreamSubscription<List<LightFrame>>? _frames;

  /// The words are over: what was asked is being waited for.
  var _asking = false;
  var _answered = false;
  Timer? _settle;
  Timer? _patience;

  /// Taps in place of what is asked.
  var _taps = 0;
  final _heard = ValueNotifier((level: 0.0, progress: 0.0));
  Duration _lastLight = Duration.zero;
  final _clock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) {
      _ready = true;
      final scope = AppScope.of(context);
      _playback = scope.playback;
      _microphone = scope.audioInput;
      _playback.addListener(_onPlayback);
      if (widget.playing != null) {
        unawaited(_listen());
        _onPlayback();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_stopListening());
    } else if (state == AppLifecycleState.resumed && _isRunning) {
      unawaited(_listen());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _playback.removeListener(_onPlayback);
    unawaited(_frames?.cancel());
    _settle?.cancel();
    _patience?.cancel();
    final listening = _listening;
    _listening = null;
    if (listening != null) {
      unawaited(listening.cancel());
      unawaited(_microphone.stop());
    }
    _heard.dispose();
    super.dispose();
  }

  bool get _isRunning =>
      _effect != null &&
      _playback.effect.id == _effect!.id &&
      _playback.player != null &&
      _playback.status != PlaybackStatus.idle;

  Future<void> _start() async {
    _playback.setSleepTimer(null);
    // Ready to hear before the first question comes.
    await _listen();
    if (mounted) {
      await _play(widget.story.parts.first);
    }
  }

  Future<void> _listen() async {
    if (_listening != null) {
      return;
    }
    try {
      if (!await _microphone.requestPermission()) {
        if (mounted) {
          setState(() => _deaf = true);
        }
        return;
      }
      if (!mounted || _listening != null) {
        return;
      }
      final ears = RoomEars(sampleRate: _microphone.sampleRate);
      final audio = await _microphone.start();
      if (!mounted) {
        await _microphone.stop();
        return;
      }
      _ears = ears;
      _listening = audio.listen(
        (pcm) => _onSound(ears, pcm),
        onError: (Object error) {
          noteProblem('Listening story microphone', error);
          unawaited(_stopListening(deaf: true));
        },
        onDone: () => unawaited(_stopListening(deaf: true)),
      );
      if (_asking) {
        ears.listenFor(_part?.ask);
      }
      setState(() => _deaf = false);
    } on Object catch (error) {
      noteProblem('Listening story microphone', error);
      if (mounted) {
        setState(() => _deaf = true);
      }
    }
  }

  Future<void> _stopListening({bool deaf = false}) async {
    final listening = _listening;
    if (listening == null) {
      return;
    }
    _listening = null;
    _ears = null;
    unawaited(listening.cancel());
    if (mounted && deaf) {
      setState(() => _deaf = true);
    }
    await _microphone.stop();
  }

  Future<void> _play(ListeningPart part) async {
    final effect = widget.story.effectOf(part, context.l10n);
    _settle?.cancel();
    _patience?.cancel();
    _ears?.listenFor(null);
    setState(() {
      _part = part;
      _effect = effect;
      _asking = false;
      _answered = false;
      _taps = 0;
    });
    _heard.value = (level: 0, progress: 0);
    // The answer to what was just done: at once.
    await _playback.switchEffect(effect, crossfade: PlaybackController.answer);
    if (_playback.status == PlaybackStatus.idle) {
      await _playback.start();
    } else if (_playback.status == PlaybackStatus.paused) {
      await _playback.resume();
    }
  }

  void _onPlayback() {
    if (!mounted) {
      return;
    }
    final player = _isRunning ? _playback.player : null;
    final before = _player;
    if (!identical(player, before)) {
      unawaited(_frames?.cancel());
      _player = player;
      _frames = player?.frames.listen((_) => _onFrame(player));
    }
    if (before != null && player == null) {
      // Stopped, or told to the end.
      _settle?.cancel();
      _patience?.cancel();
      unawaited(_stopListening());
    }
    setState(() {});
  }

  void _onFrame(EffectPlayer player) {
    final part = _part;
    if (_asking ||
        !_isRunning ||
        part?.ask == null ||
        player.position < Duration(seconds: part!.seconds)) {
      return;
    }
    setState(() => _asking = true);
    // Not the last of the storyteller's own voice.
    _settle = Timer(const Duration(milliseconds: 350), () {
      _ears?.listenFor(part.ask);
    });
    _wait();
  }

  void _wait() {
    _patience?.cancel();
    _patience = Timer(ListeningStoryScreen.patience, () {
      if (_playback.status == PlaybackStatus.playing) {
        _onAnswer();
      } else if (mounted && _asking) {
        _wait();
      }
    });
  }

  void _onSound(RoomEars ears, Uint8List pcm) {
    final before = ears.clapsHeard;
    ears.add(pcm);
    final part = _part;
    if (!_asking ||
        _answered ||
        part == null ||
        _playback.status != PlaybackStatus.playing) {
      return;
    }
    _heard.value = (level: ears.level, progress: ears.progress);
    if (part.ask == Ask.clap) {
      if (ears.clapsHeard > before) {
        _onClap(ears.clapsHeard);
      }
    } else {
      _glow(part, ears.level, ears.progress);
    }
    if (ears.isDone) {
      _onAnswer();
    }
  }

  /// A lamp for each clap, along the room.
  void _onClap(int count) {
    unawaited(HapticFeedback.lightImpact());
    _playback.flash(
      LightColor.fromHex(_part!.answer),
      at: (count - 1) / (RoomEars.claps - 1),
      length: const Duration(milliseconds: 900),
    );
  }

  /// The lamps go along with the breath, the voice or the quiet.
  void _glow(ListeningPart part, double level, double progress) {
    final now = _clock.elapsed;
    if (now - _lastLight < const Duration(milliseconds: 90)) {
      return;
    }
    _lastLight = now;
    final brightness = switch (part.ask) {
      Ask.hush => 0.38 - 0.32 * progress,
      Ask.whisper => 0.10 + 0.25 * math.max(level, progress),
      _ => 0.10 + 0.55 * level + 0.35 * progress,
    };
    _playback.flash(
      LightColor.fromHex(part.answer),
      length: const Duration(milliseconds: 600),
      brightness: brightness.clamp(0.0, 1.0),
    );
  }

  void _onTap() {
    final part = _part;
    if (!_asking || _answered || part == null) {
      return;
    }
    if (part.ask == Ask.clap) {
      _taps++;
      final done = math.max(_taps, _ears?.clapsHeard ?? 0);
      _onClap(math.min(done, RoomEars.claps));
      _heard.value = (level: 1, progress: done / RoomEars.claps);
      if (done >= RoomEars.claps) {
        _onAnswer();
      }
      return;
    }
    _onAnswer();
  }

  void _onAnswer() {
    final part = _part;
    final next = part == null ? null : widget.story.after(part);
    if (_answered || !mounted || next == null) {
      return;
    }
    _answered = true;
    _patience?.cancel();
    _heard.value = (level: _heard.value.level, progress: 1);
    final quiet = part!.ask == Ask.hush || part.ask == Ask.whisper;
    if (!quiet) {
      unawaited(HapticFeedback.mediumImpact());
      unawaited(_playback.note(79, Instrument.musicBox));
    }
    _playback.flash(
      LightColor.fromHex(part.answer),
      length: const Duration(milliseconds: 1100),
      brightness: quiet ? 0.12 : 1,
    );
    // Seen to be done, then the story goes on.
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 650), () {
      if (mounted && _isRunning) {
        unawaited(_play(next));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final part = _part;
    final effect = _effect;
    return Scaffold(
      appBar: AppBar(title: Text(widget.story.title(l10n))),
      body: part != null && effect != null && _isRunning
          ? _playing(context, part, effect)
          : part != null && part.ask == null
              ? _theEnd(context)
              : _intro(context),
    );
  }

  Widget _intro(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final preferences = AppScope.of(context).preferences;
    final cover = widget.story.cover;
    return ListView(
      padding: context.pageInsets(),
      children: [
        PageBanner(cover.motif, cover.lights, tall: true),
        Text(widget.story.description(l10n), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.mic_none, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(l10n.listeningMicNote,
                  style: theme.textTheme.bodyMedium),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: preferences,
          builder: (context, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.record_voice_over_outlined),
            title: Text(l10n.readAloud),
            value: preferences.readAloud,
            onChanged: preferences.setReadAloud,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _start,
          icon: const Icon(Icons.play_arrow),
          label: Text(l10n.timerStart),
        ),
      ],
    );
  }

  Widget _playing(
      BuildContext context, ListeningPart part, LightingEffect effect) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final player = _playback.player!;
    final lines = ListeningStory.narrationOf(part, l10n)
        .where((line) => line.$2.isNotEmpty)
        .toList();
    final scope = AppScope.of(context);
    final others = TwoLanguages.of(
      effect,
      lines,
      TwoLanguages.chosen(
          scope.preferences, Localizations.localeOf(context).languageCode),
      scope.library,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, room) => ListView(
        padding: context.pageInsets(),
        children: [
          SizedBox(
            height: context.hasLargeText
                ? math.max(120, room.maxHeight * 0.22)
                : math.max(200, room.maxHeight * 0.44),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Look.cardRadius),
              child: ValueListenableBuilder(
                valueListenable: _heard,
                builder: (context, heard, picture) => Stack(
                  fit: StackFit.expand,
                  children: [
                    picture!,
                    CustomPaint(
                      painter: _AnswerPainter(
                        color: LightColor.fromHex(part.answer).toColor(),
                        gloom: part.ask == Ask.hush
                            ? 0.6 * heard.progress
                            : part.gloom * (1 - heard.progress),
                        glow: !_asking || part.ask == Ask.hush
                            ? 0
                            : math.max(heard.level * 0.8, heard.progress),
                      ),
                    ),
                  ],
                ),
                child: ExcludeSemantics(
                  child: AnimatedSwitcher(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 700),
                    child: SizedBox.expand(
                      key: ValueKey(part.id),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          isComplex: true,
                          painter: LightArtPainter(
                              motif: part.motif, lights: part.lights, seed: 5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<LightFrame>>(
            stream: player.frames,
            builder: (context, _) {
              final index = _asking
                  ? lines.length - 1
                  : narrationIndexAt(effect, lines, player.position);
              final other =
                  index == null ? null : others.elementAtOrNull(index);
              return Announced(
                spoken: AppScope.of(context).preferences.readAloud,
                child: Column(
                  children: [
                    Text(
                      index == null ? '' : lines[index].$2,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(height: 1.35),
                    ),
                    if (other != null) ...[
                      const SizedBox(height: 8),
                      SecondLanguageText(other,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          if (_asking && part.ask != null) ...[
            ValueListenableBuilder(
              valueListenable: _heard,
              builder: (context, heard, _) => _AskButton(
                ask: part.ask!,
                color: LightColor.fromHex(part.answer).toColor(),
                level: heard.level,
                progress: heard.progress,
                onTap: _onTap,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _deaf || _listening == null
                  ? l10n.listeningTapInstead
                  : l10n.listeningOrTap,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ] else
            Center(
              child: OutlinedButton.icon(
                onPressed: _playback.toggle,
                icon:
                    Icon(_playback.isPlaying ? Icons.pause : Icons.play_arrow),
                label: Text(_playback.isPlaying ? l10n.pause : l10n.play),
              ),
            ),
        ],
      ),
    );
  }

  Widget _theEnd(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final part = _part!;
    return ListView(
      padding: context.pageInsets(),
      children: [
        PageBanner(part.motif, part.lights, tall: true),
        Text(l10n.pathTheEnd,
            textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _start,
          icon: const Icon(Icons.replay),
          label: Text(l10n.listeningAgain),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

/// What is asked, big: a ring that fills as it is done, and waves that
/// follow the voice. A tap does it too.
class _AskButton extends StatelessWidget {
  const _AskButton({
    required this.ask,
    required this.color,
    required this.level,
    required this.progress,
    required this.onTap,
  });

  final Ask ask;
  final Color color;
  final double level;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (icon, label) = switch (ask) {
      Ask.blow => (Icons.air, l10n.askBlow),
      Ask.clap => (Icons.sign_language, l10n.askClap),
      Ask.hush => (Icons.volume_off_outlined, l10n.askHush),
      Ask.roar => (Icons.campaign_outlined, l10n.askRoar),
      Ask.sing => (Icons.music_note, l10n.askSing),
      Ask.whisper => (Icons.hearing, l10n.askWhisper),
    };
    return Semantics(
      button: true,
      label: label,
      value: '${(progress * 100).round()}%',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 168,
              width: double.infinity,
              child: CustomPaint(
                painter: _RingPainter(
                    color: color, level: level, progress: progress, ask: ask),
                child: Icon(icon, size: 56, color: Look.paper),
              ),
            ),
            Text(label,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(color: Color.lerp(color, Colors.white, 0.35))),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.color,
    required this.level,
    required this.progress,
    required this.ask,
  });

  final Color color;
  final double level;
  final double progress;
  final Ask ask;

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.level != level || old.progress != progress || old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    const r = 52.0;
    final glow = r * (1.2 + 0.35 * level);
    canvas
      ..drawCircle(
          centre,
          glow * 1.12,
          Paint()
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.25 + 0.4 * level),
              color.withValues(alpha: 0),
            ]).createShader(
                Rect.fromCircle(center: centre, radius: glow * 1.12)))
      ..drawCircle(
          centre,
          r,
          Paint()
            ..color = Color.lerp(Look.wall, color, 0.12 + 0.3 * progress)!);
    for (var i = 1; i <= 2; i++) {
      final wave = r + (glow - r) * i / 2;
      canvas.drawCircle(
          centre,
          wave + 6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withValues(alpha: (0.5 - 0.18 * i) * level));
    }
    final around = Rect.fromCircle(center: centre, radius: r + 4);
    canvas.drawCircle(
        centre,
        r + 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = Look.lifted);
    final done = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (ask == Ask.clap) {
      // One piece for each clap.
      const piece = 2 * math.pi / RoomEars.claps;
      for (var i = 0; i < (progress * RoomEars.claps).round(); i++) {
        canvas.drawArc(
            around, -math.pi / 2 + piece * i + 0.14, piece - 0.28, false, done);
      }
    } else if (progress > 0) {
      canvas.drawArc(around, -math.pi / 2, 2 * math.pi * progress, false, done);
    }
  }
}

/// The picture lights up with what is heard, and goes dark with the quiet.
class _AnswerPainter extends CustomPainter {
  const _AnswerPainter({
    required this.color,
    required this.glow,
    required this.gloom,
  });

  final Color color;
  final double glow;
  final double gloom;

  @override
  bool shouldRepaint(_AnswerPainter old) =>
      old.glow != glow || old.gloom != gloom || old.color != color;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    if (gloom > 0) {
      canvas.drawRect(
          all, Paint()..color = Look.night.withValues(alpha: gloom));
    }
    if (glow > 0) {
      final centre = Offset(size.width / 2, size.height * 0.62);
      final reach = size.longestSide * (0.25 + 0.55 * glow);
      canvas.drawRect(
          all,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(colors: [
              color.withValues(alpha: 0.75 * glow),
              color.withValues(alpha: 0),
            ]).createShader(Rect.fromCircle(center: centre, radius: reach)));
    }
  }
}
