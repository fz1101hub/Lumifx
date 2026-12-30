import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/live_stage.dart';
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import '../learn/colour_words.dart';
import 'game_art.dart';
import 'goal.dart';

/// Goal! Pick a team (or make one from up to three colours), then the big
/// button bursts the room into its colours.
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key});

  static String teamName(AppLocalizations l10n, GoalTeam team) =>
      switch (team) {
        GoalTeam.italy => l10n.goalTeamItaly,
        GoalTeam.germany => l10n.goalTeamGermany,
        GoalTeam.france => l10n.goalTeamFrance,
        GoalTeam.spain => l10n.goalTeamSpain,
        GoalTeam.netherlands => l10n.goalTeamNetherlands,
        GoalTeam.brazil => l10n.goalTeamBrazil,
        GoalTeam.japan => l10n.goalTeamJapan,
        GoalTeam.england => l10n.goalTeamEngland,
      };

  /// Plays the goal for the team chosen last (from the screen, a link).
  static Future<void> celebrate(
      PlaybackController playback, String name, String? choice) async {
    playback.setSleepTimer(null);
    await playback.switchEffect(Goal.effect(name, Goal.colorsOfChoice(choice)));
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
  }

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  List<String>? _own;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final preferences = scope.preferences;
    final choice = preferences.goalTeam ?? GoalTeam.italy.name;
    final isOwn = GoalTeam.values.asNameMap()[choice] == null;
    final own = _own ?? (isOwn ? Goal.colorsOfChoice(choice) : <String>[]);
    // The colours side by side in one small round badge.
    Widget dots(List<String> colors) => ClipOval(
          child: SizedBox.square(
            dimension: 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final c in colors)
                  Expanded(
                    child: ColoredBox(color: LightColor.fromHex(c).toColor()),
                  ),
              ],
            ),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.goal)),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          _Pitch(
            colors: [
              for (final color in Goal.colorsOfChoice(choice))
                LightColor.fromHex(color).toColor(),
            ],
            label: l10n.goalButton,
            onTap: () {
              unawaited(HapticFeedback.heavyImpact());
              unawaited(GoalScreen.celebrate(
                  scope.playback, l10n.goal, preferences.goalTeam));
            },
          ),
          const SizedBox(height: 16),
          Text(l10n.goalDescription, style: theme.textTheme.bodyMedium),
          HealthNote(l10n.healthNoteFlashes),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final team in GoalTeam.values)
                ChoiceChip(
                  avatar: dots(team.colors),
                  label: Text(GoalScreen.teamName(l10n, team)),
                  selected: choice == team.name,
                  onSelected: (_) {
                    unawaited(preferences.setGoalTeam(team.name));
                    setState(() => _own = null);
                  },
                ),
              ChoiceChip(
                avatar: own.isEmpty ? null : dots(own),
                label: Text(l10n.goalOwnTeam),
                selected: isOwn,
                onSelected: (_) => setState(() => _own = own),
              ),
            ],
          ),
          if (isOwn || _own != null) ...[
            const SizedBox(height: 16),
            Text(l10n.goalOwnColours, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, color) in Goal.swatches.indexed)
                  Semantics(
                    button: true,
                    selected: own.contains(color),
                    label:
                        '${colourNameOf(color, Localizations.localeOf(context).languageCode)}, '
                        '${l10n.sceneSwatch(i + 1)}',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        final next = [...own];
                        if (!next.remove(color) && next.length < 3) {
                          next.add(color);
                        }
                        setState(() => _own = next);
                        if (next.isNotEmpty) {
                          unawaited(preferences.setGoalTeam(next.join(',')));
                        }
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: LightColor.fromHex(color).toColor(),
                          border: Border.all(
                            color: own.contains(color)
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.outlineVariant,
                            width: own.contains(color) ? 4 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          Text(l10n.goalLinkHint, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// The stadium in the colours of the team, and the ball to tap when they
/// score.
class _Pitch extends StatelessWidget {
  const _Pitch({
    required this.colors,
    required this.label,
    required this.onTap,
  });

  final List<Color> colors;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final height = LiveStage.heightOf(context) * 1.18;
    final ball = height * 0.42;
    return LiveStage(
      LightMotif.stadium,
      // One colour after the other along the stands.
      colors,
      height: height,
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style:
                            Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Color(0xE6080C19), blurRadius: 18),
                            Shadow(color: Color(0xB3080C19), blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CustomPaint(
                    size: Size.square(ball),
                    painter: BallPainter(colors),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
