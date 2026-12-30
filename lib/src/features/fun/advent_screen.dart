import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/playback_controller.dart';
import '../effects/light_color_ui.dart';
import '../effects/read_along.dart';
import 'advent.dart';
import 'advent_art.dart';
import 'surprise_editor_screen.dart';
import 'surprise_reveal.dart';
import 'surprises.dart';

/// The advent calendar: 24 doors in a jumbled order, each opening on its
/// day in December to a surprise of light.
class AdventScreen extends StatelessWidget {
  const AdventScreen({super.key});

  /// The doors' places on the calendar, jumbled as on a paper one.
  static const order = [
    7, 15, 2, 21, 11, 18, 4, 23, 9, 1, 14, 20, //
    6, 17, 12, 3, 24, 10, 19, 5, 13, 22, 8, 16,
  ];

  Future<void> _open(BuildContext context, int day) async {
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    final today = scope.clock();
    if (!scope.preferences.isAdventOpened(day, scope.clock())) {
      scope.preferences.earnSticker('advent');
    }
    await scope.preferences.openAdventDoor(day, today);
    final playback = scope.playback;
    await playback.switchEffect(Advent.effect(day, l10n.adventDay(day)));
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
    if (context.mounted) {
      await showSurprise(context, SurpriseCalendar.adventId, day,
          told: const Duration(seconds: 7));
    }
  }

  void _prepare(BuildContext context) => unawaited(SurpriseEditorScreen.open(
        context,
        SurpriseEditorScreen(
          calendar: SurpriseCalendar.adventId,
          days: (_) => [for (var day = 1; day <= Advent.days; day++) day],
          dayName: (l10n, day) => l10n.adventDay(day),
        ),
      ));

  /// How long until Christmas, in the weeks before it.
  static String? _nights(AppLocalizations l10n, DateTime today) {
    final nights = DateTime.utc(today.year, 12, 25)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    return nights >= 1 && nights <= 60 ? l10n.adventNights(nights) : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final today = scope.clock();
    final openUpTo = Advent.openUpTo(today);
    final year = today.month == 1 ? today.year - 1 : today.year;
    final nights = _nights(l10n, today);
    final still = MediaQuery.disableAnimationsOf(context);

    void tap(int day) {
      if (day <= openUpTo) {
        _open(context, day);
        return;
      }
      final date =
          DateFormat.MMMMd(l10n.localeName).format(DateTime(year, 12, day));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.adventWait(date))));
    }

    return Scaffold(
      appBar: AppBar(
        // Whole beside two signs, on a small phone too.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l10n.advent)),
        actions: [
          HealthSign(l10n.healthNoteFlashes),
          IconButton(
            tooltip: l10n.surprisesPrepare,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _prepare(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([scope.preferences, scope.playback]),
        builder: (context, _) {
          final playback = scope.playback;
          final playingDay = playback.status == PlaybackStatus.idle
              ? null
              : Advent.dayOf(playback.effect);
          final player = playingDay == null ? null : playback.player;
          final sky = context.pageInsets(top: 8, bottom: 12);
          Widget words(Widget child) => Padding(
                // Beside the moon.
                padding: sky + const EdgeInsets.only(right: 68),
                child: child,
              );
          return LayoutBuilder(
            builder: (context, page) {
              final house = AdventHouse(
                width: page.maxWidth,
                height: page.maxHeight - 104,
                wide: page.maxWidth >= Breakpoints.wide,
              );
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: page.maxHeight),
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: AdventSkyPainter(
                                // The words take its place.
                                moon: player != null
                                    ? null
                                    : Offset(
                                        page.maxWidth - sky.right - 24, 54),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: player == null
                                ? words(Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (nights != null) ...[
                                        Text(nights,
                                            style:
                                                theme.textTheme.headlineSmall),
                                        const SizedBox(height: 4),
                                      ],
                                      Text(
                                        openUpTo == 0
                                            ? l10n.adventLocked
                                            : l10n.adventDescription,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ],
                                  ))
                                : Padding(
                                    padding: sky,
                                    child: StreamBuilder<List<LightFrame>>(
                                      stream: player.frames,
                                      builder: (context, _) => ReadAlongCaption(
                                        effect: playback.effect,
                                        lines:
                                            Advent.narration(playingDay!, l10n),
                                        player: player,
                                      ),
                                    ),
                                  ),
                          ),
                          SizedBox(
                            width: house.width,
                            height: house.height,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child:
                                      _LitHouse(house: house, player: player),
                                ),
                                for (final (i, day) in order.indexed)
                                  Positioned.fromRect(
                                    rect: house.window(i),
                                    child: _Window(
                                      day: day,
                                      state: day > openUpTo
                                          ? AdventWindow.shut
                                          : scope.preferences
                                                  .isAdventOpened(day, today)
                                              ? AdventWindow.open
                                              : AdventWindow.ready,
                                      lit: playingDay == null
                                          ? today.month == 12 &&
                                              day == today.day
                                          : day == playingDay,
                                      onTap: () => tap(day),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: _Snowfall(still ? null : player),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// The house, its lights in the colours of the room while a surprise plays.
class _LitHouse extends StatelessWidget {
  const _LitHouse({required this.house, required this.player});

  static const _colours = [
    Color(0xFFFF6B5C),
    Color(0xFFFFD166),
    Color(0xFF6BE08F),
    Color(0xFF6FB6FF),
  ];

  final AdventHouse house;
  final EffectPlayer? player;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: StreamBuilder<List<LightFrame>>(
          stream: player?.frames,
          builder: (context, _) {
            final frames = player?.currentFrames ?? const <LightFrame>[];
            return RepaintBoundary(
              child: CustomPaint(
                painter: AdventHousePainter(
                  house,
                  frames.isEmpty
                      ? _colours
                      : [
                          for (final frame in frames)
                            frame.color.toColor().withValues(
                                alpha: 0.25 +
                                    0.75 * frame.brightness.clamp(0.0, 1.0)),
                        ],
                ),
              ),
            );
          },
        ),
      );
}

/// It snows while a surprise plays.
class _Snowfall extends StatelessWidget {
  const _Snowfall(this.player);

  final EffectPlayer? player;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<LightFrame>>(
        stream: player?.frames,
        builder: (context, _) => RepaintBoundary(
          child: CustomPaint(
            painter: SnowfallPainter(
                (player?.position ?? Duration.zero).inMilliseconds / 1000),
          ),
        ),
      );
}

class _Window extends StatelessWidget {
  const _Window({
    required this.day,
    required this.state,
    required this.lit,
    required this.onTap,
  });

  final int day;
  final AdventWindow state;
  final bool lit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: context.l10n.adventDay(day),
        value: state.label(context.l10n),
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: CustomPaint(
              painter: AdventWindowPainter(day, state, lit: lit),
            ),
          ),
        ),
      );
}
