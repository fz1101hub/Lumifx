import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart' as look;
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import '../library/preferences_controller.dart';
import '../shows/light_show.dart';
import 'rhythm.dart';
import 'rhythm_art.dart';

enum _Stage { choose, play, result }

/// Tap in time with the music of the light shows: lanterns come along a
/// road of light, and each one caught lights up the room.
class RhythmScreen extends StatefulWidget {
  const RhythmScreen({this.position, super.key});

  /// Where the music is, instead of asking what plays (tests).
  final Duration Function()? position;

  @override
  State<RhythmScreen> createState() => _RhythmScreenState();
}

class _RhythmScreenState extends State<RhythmScreen>
    with SingleTickerProviderStateMixin {
  late PlaybackController _playback;
  late PreferencesController _preferences;
  var _listening = false;
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  final _clock = Stopwatch()..start();

  var _stage = _Stage.choose;
  late var _level = RhythmLevel.values.asNameMap()[_preferences.rhythmLevel] ??
      RhythmLevel.beat;
  LightShow? _show;
  RhythmGame? _game;
  var _newBest = false;

  RhythmHit? _hit;
  Duration _hitAt = Duration.zero;
  Duration _roomAt = const Duration(seconds: -9);

  /// The last position the player told, and when.
  Duration _told = Duration.zero;
  Duration _toldAt = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_listening) {
      _listening = true;
      _playback = AppScope.of(context).playback;
      _preferences = AppScope.of(context).preferences;
      _playback.addListener(_onPlayback);
    }
  }

  @override
  void dispose() {
    _playback.removeListener(_onPlayback);
    _ticker.dispose();
    _frame.dispose();
    final playback = _playback;
    if (_isOurs && playback.status != PlaybackStatus.idle) {
      // The game is over without its player: after this frame, as it tells
      // its listeners.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => unawaited(playback.stop()));
    }
    super.dispose();
  }

  bool get _isOurs => Rhythm.of(_playback.effect) != null;

  /// Where the music is now: the player tells it a few times a second, the
  /// clock fills in between.
  Duration get _position {
    if (widget.position case final position?) {
      return position();
    }
    final told = _playback.position;
    final now = _clock.elapsed;
    if (told != _told) {
      _told = told;
      _toldAt = now;
    }
    final since = now - _toldAt;
    return _playback.status == PlaybackStatus.playing && _told > Duration.zero
        ? _told +
            (since < const Duration(milliseconds: 150)
                ? since
                : const Duration(milliseconds: 150))
        : _told;
  }

  Future<void> _start(LightShow show) async {
    final playback = _playback;
    // From its beginning, also when the same piece is played again.
    if (playback.status != PlaybackStatus.idle) {
      await playback.stop();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _show = show;
      _game = RhythmGame(Rhythm.notesOf(show.score, _level), _level,
          late: _preferences.soundDelay);
      _hit = null;
      _newBest = false;
      _stage = _Stage.play;
    });
    playback.setSleepTimer(null);
    await playback
        .switchEffect(Rhythm.effect(show, context.l10n.effectName(show)));
    await playback.start();
    if (mounted && _stage == _Stage.play && !_ticker.isActive) {
      unawaited(_ticker.start());
    }
  }

  void _tick(Duration _) {
    final game = _game;
    if (game != null &&
        _playback.status == PlaybackStatus.playing &&
        game.advance(_position)) {
      _answer(RhythmHit.missed);
    }
    _frame.value++;
  }

  void _answer(RhythmHit? hit) {
    _hit = hit;
    _hitAt = _clock.elapsed;
    // The streak and the word above the ring.
    setState(() {});
  }

  void _tap() {
    final game = _game;
    if (_stage != _Stage.play ||
        game == null ||
        _playback.status != PlaybackStatus.playing) {
      return;
    }
    final hit = game.tap(_position);
    if (hit != null) {
      unawaited(HapticFeedback.lightImpact());
      _light(game, hit);
    }
    _answer(hit);
  }

  /// The lamps answer: the one where the note is, brighter and brighter
  /// with a streak; then the whole room, never faster than is safe.
  void _light(RhythmGame game, RhythmHit hit) {
    final place = game.notes[game.lastNote!].place;
    final sparks = _look?.sparks ?? const ['#FFD36B'];
    final color = sparks[(place * (sparks.length - 1)).round()];
    final now = _clock.elapsed;
    final room =
        game.streak >= 8 && now - _roomAt >= const Duration(milliseconds: 420);
    if (room) {
      _roomAt = now;
    }
    _playback.flash(
      LightColor.fromHex(room && game.streak % 8 == 0 ? '#FFE3A0' : color),
      length: Duration(milliseconds: hit == RhythmHit.perfect ? 520 : 380),
      at: room ? null : place,
      brightness: ((hit == RhythmHit.perfect ? 0.75 : 0.5) +
              0.03 * game.streak.clamp(0, 8))
          .clamp(0.0, 1.0),
    );
  }

  /// How the room looks at this point of the music.
  Look? get _look {
    final show = _show;
    if (show == null) {
      return null;
    }
    var i = 0;
    while (
        i + 1 < show.looks.length && show.score.startOf(i + 1) <= _position) {
      i++;
    }
    return show.looks[i];
  }

  void _onPlayback() {
    if (_stage != _Stage.play || !mounted) {
      return;
    }
    final over = _playback.status == PlaybackStatus.idle || !_isOurs;
    final game = _game;
    if (!over || game == null || !_ticker.isActive) {
      return;
    }
    _ticker.stop();
    if (!game.isOver) {
      // Stopped halfway.
      setState(() => _stage = _Stage.choose);
      return;
    }
    final show = _show!;
    if (game.stars > 0) {
      _preferences.earnSticker('rhythm');
    }
    setState(() {
      _newBest = _preferences.recordRhythm(
          '${_level.name}:${show.score.id}', game.percent);
      _stage = _Stage.result;
    });
    if (game.stars >= 2 && _isOurs) {
      unawaited(() async {
        await _playback.switchEffect(Rhythm.bravo(context.l10n.rhythm));
        await _playback.start();
      }());
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _stage != _Stage.play,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) {
            unawaited(_playback.stop());
          }
        },
        child: Scaffold(
          appBar: AppBar(
              title: Text(_stage == _Stage.choose
                  ? context.l10n.rhythm
                  : context.l10n.effectName(_show!))),
          body: switch (_stage) {
            _Stage.choose => _choose(context),
            _Stage.play => _play(context),
            _Stage.result => _result(context),
          },
        ),
      );

  Widget _choose(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => ListView(
        padding: context.pageInsets(maxWidth: 900),
        children: [
          const FeatureBanner('rhythm'),
          Text(l10n.rhythmRules, style: theme.textTheme.bodyLarge),
          HealthNote(l10n.healthNoteFlashes),
          if (!_preferences.soundOn) ...[
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _preferences.setSoundOn(true),
              icon: const Icon(Icons.volume_up_outlined),
              label: Text(l10n.rhythmSoundOn),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final level in RhythmLevel.values)
                ChoiceChip(
                  label: Text(switch (level) {
                    RhythmLevel.beat => l10n.rhythmBeat,
                    RhythmLevel.rhythm => l10n.rhythmRhythm,
                    RhythmLevel.melody => l10n.rhythmMelody,
                  }),
                  selected: _level == level,
                  onSelected: (_) {
                    setState(() => _level = level);
                    unawaited(_preferences.setRhythmLevel(level.name));
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: context.pictureColumns,
            childAspectRatio: context.pictureColumns == 1 ? 1.8 : 1.12,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              for (final show in Rhythm.pieces)
                _Piece(
                  show: show,
                  best: _preferences
                      .rhythmBest('${_level.name}:${show.score.id}'),
                  onTap: _preferences.soundOn ? () => _start(show) : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _play(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final game = _game!;
    final show = _show!;
    return Semantics(
      button: true,
      label: l10n.rhythmTap,
      onTap: _tap,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        // As the finger lands: a tap is told only once it is lifted.
        onPointerDown: (_) => _tap(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: RhythmPainter(
                  game: game,
                  // Seen when it is heard, if the speaker is slow.
                  position: () =>
                      (_position - _preferences.soundDelay).inMicroseconds /
                      1e6,
                  colors: () => [
                    for (final hex in _look?.sparks ?? const ['#FFD36B'])
                      LightColor.fromHex(hex).toColor(),
                  ],
                  hit: () => _hit,
                  sinceHit: () =>
                      (_clock.elapsed - _hitAt).inMicroseconds / 1e6,
                  repaint: _frame,
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 4,
              child: ValueListenableBuilder(
                valueListenable: _frame,
                builder: (context, _, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: (_position.inMilliseconds /
                            show.score.length.inMilliseconds)
                        .clamp(0.0, 1.0),
                    backgroundColor: look.Look.lifted,
                  ),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    game.streak >= 3 ? '×${game.streak}' : '',
                    style: theme.textTheme.displayMedium
                        ?.copyWith(color: look.Look.lamp),
                  ),
                  Text(
                    switch (_hit) {
                      RhythmHit.perfect => l10n.rhythmPerfect,
                      RhythmHit.good => l10n.rhythmGood,
                      RhythmHit.missed => l10n.rhythmMissed,
                      null => game.lastNote == null ? l10n.rhythmTap : '',
                    },
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final game = _game!;
    return ListView(
      padding: context.pageInsets(),
      children: [
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Icon(
                  i < game.stars
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: i == 1 ? 104 : 80,
                  color: i < game.stars ? look.Look.lamp : look.Look.lifted,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            switch (game.stars) {
              3 => l10n.rhythmStars3,
              2 => l10n.rhythmStars2,
              1 => l10n.rhythmStars1,
              _ => l10n.rhythmStars0,
            },
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 14),
        Text(l10n.rhythmResult(game.percent, game.bestStreak),
            textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        if (_newBest) ...[
          const SizedBox(height: 8),
          Text(l10n.simonNewBest,
              textAlign: TextAlign.center,
              style:
                  theme.textTheme.titleMedium?.copyWith(color: look.Look.lamp)),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: () => _start(_show!),
          icon: const Icon(Icons.replay),
          label: Text(l10n.gameAgain),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => setState(() => _stage = _Stage.choose),
          child: Text(l10n.rhythmOther),
        ),
      ],
    );
  }
}

/// One piece to play, with the stars of its best game.
class _Piece extends StatelessWidget {
  const _Piece({required this.show, required this.best, required this.onTap});

  final LightShow show;
  final int best;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stars = best >= 85
        ? 3
        : best >= 60
            ? 2
            : best >= 30
                ? 1
                : 0;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: PictureTile(
        picture: LightArt(show),
        onTap: onTap ?? () {},
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.effectName(show),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: look.Look.paper)),
            if (best > 0)
              Text('${'★' * stars}${'☆' * (3 - stars)}  $best%',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: look.Look.lamp)),
          ],
        ),
      ),
    );
  }
}
