import 'package:flutter/material.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/engine/light_frame.dart';
import '../common/announced.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import 'light_games.dart';

/// A light game: its rules and a start button, then the lights' calls in
/// big letters on their colour, for those who look at the phone.
class GameScreen extends StatefulWidget {
  const GameScreen({required this.game, this.playing, super.key});

  final LightGame game;

  /// The game already on the lights, when opened from the mini-player.
  final LightingEffect? playing;

  static String titleOf(AppLocalizations l10n, LightGame game) =>
      switch (game) {
        LightGame.redLightGreenLight => l10n.gameRedLight,
        LightGame.statues => l10n.gameStatues,
        LightGame.colourHunt => l10n.gameColourHunt,
      };

  static String rulesOf(AppLocalizations l10n, LightGame game) =>
      switch (game) {
        LightGame.redLightGreenLight => l10n.gameRedLightRules,
        LightGame.statues => l10n.gameStatuesRules,
        LightGame.colourHunt => l10n.gameColourHuntRules,
      };

  static IconData iconOf(LightGame game) => switch (game) {
        LightGame.redLightGreenLight => Icons.traffic_outlined,
        LightGame.statues => Icons.accessibility_new,
        LightGame.colourHunt => Icons.search,
      };

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GamePlan? _plan = switch (widget.playing) {
    final effect? => GamePlan.of(effect),
    null => null,
  };
  late LightingEffect? _effect = widget.playing;

  Future<void> _start() async {
    final l10n = context.l10n;
    final playback = AppScope.of(context).playback;
    final plan = GamePlan.random(widget.game);
    final effect = plan.effect(GameScreen.titleOf(l10n, widget.game));
    setState(() {
      _plan = plan;
      _effect = effect;
    });
    await playback.switchEffect(effect);
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final playback = AppScope.of(context).playback;
    return Scaffold(
      appBar: AppBar(title: Text(GameScreen.titleOf(l10n, widget.game))),
      body: ListenableBuilder(
        listenable: playback,
        builder: (context, _) {
          final plan = _plan;
          final effect = _effect;
          final player = playback.player;
          final running = plan != null &&
              effect != null &&
              playback.effect.id == effect.id &&
              player != null &&
              playback.status != PlaybackStatus.idle;
          if (!running) {
            return plan == null ? _intro(context) : _over(context);
          }
          return StreamBuilder<List<LightFrame>>(
            stream: player.frames,
            builder: (context, _) =>
                _playing(context, plan, playback, player.position),
          );
        },
      ),
    );
  }

  static IconData _iconOf(GameCue cue) => switch (cue) {
        GameCue.go => Icons.directions_run,
        GameCue.slowDown => Icons.hourglass_bottom,
        GameCue.stop => Icons.front_hand,
        GameCue.dance => Icons.music_note,
        GameCue.freeze => Icons.accessibility_new,
        GameCue.find => Icons.search,
        GameCue.found => Icons.celebration,
        GameCue.finish => Icons.emoji_events,
      };

  Widget _intro(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final preferences = AppScope.of(context).preferences;
    return ListView(
      padding: context.pageInsets(),
      children: [
        FeatureBanner(widget.game.name, tall: true),
        Text(GameScreen.rulesOf(l10n, widget.game),
            style: theme.textTheme.bodyLarge),
        HealthNote(l10n.healthNoteFlashes, compact: true),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: preferences,
          builder: (context, _) => SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.record_voice_over_outlined),
            title: Text(l10n.gameSayCalls),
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

  Widget _over(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PageBanner(LightMotif.trophy, Look.party, tall: true),
            Text(l10n.gameOver,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.replay),
                  label: Text(l10n.gameAgain),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _playing(
    BuildContext context,
    GamePlan plan,
    PlaybackController playback,
    Duration position,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final phase = plan.phaseAt(position) ?? plan.phases.last;
    final color = LightColor.fromHex(plan.colorOf(phase)).toColor();
    final onColor = inkOn(color);
    final left = phase.end - position.inMilliseconds / 1000;
    final done =
        (position.inMilliseconds / plan.length.inMilliseconds).clamp(0.0, 1.0);
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            color: color,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: FittedBox(
                    child: Container(
                      width: 190,
                      height: 190,
                      margin: const EdgeInsets.only(bottom: 28),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: onColor.withValues(alpha: 0.14),
                      ),
                      child:
                          Icon(_iconOf(phase.cue), size: 118, color: onColor),
                    ),
                  ),
                ),
                Announced(
                  spoken: AppScope.of(context).preferences.readAloud,
                  child: Text(
                    plan.callOf(phase, l10n),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall
                        ?.copyWith(color: onColor, fontWeight: FontWeight.w700),
                  ),
                ),
                if (phase.cue == GameCue.find) ...[
                  const SizedBox(height: 16),
                  Text(
                    '${left.ceil().clamp(0, GamePlan.huntSeconds)}',
                    style:
                        theme.textTheme.displayMedium?.copyWith(color: onColor),
                  ),
                ],
              ],
            ),
          ),
        ),
        LinearProgressIndicator(value: done),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: playback.toggle,
                  icon:
                      Icon(playback.isPlaying ? Icons.pause : Icons.play_arrow),
                  label: Text(playback.isPlaying ? l10n.pause : l10n.play),
                ),
                OutlinedButton.icon(
                  onPressed: playback.stop,
                  icon: const Icon(Icons.stop),
                  label: Text(l10n.stop),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
