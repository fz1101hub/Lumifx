import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/playback_controller.dart';
import 'advent_art.dart';
import 'countdown.dart';
import 'countdown_art.dart';
import 'gift_art.dart';
import 'surprise_editor_screen.dart';
import 'surprise_reveal.dart';
import 'surprises.dart';

/// The days before a big day as boxes on a shelf, one to open each day:
/// the lights count the sleeps left, and out comes what the family hid.
class SurpriseBoxesScreen extends StatelessWidget {
  const SurpriseBoxesScreen({required this.countdown, super.key});

  final Countdown countdown;

  /// How many boxes there can be: as many as the nights left, or as were
  /// chosen when there were more.
  int _most(int sleeps, SurpriseCalendar? surprises) =>
      math.max(sleeps, surprises?.days ?? 0).clamp(1, SurpriseCalendar.maxDays);

  static List<int> _days(int chosen) =>
      [for (var night = chosen; night >= 0; night--) night];

  Future<void> _open(BuildContext context, int night) async {
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    await scope.preferences.openSurprise(countdown.id, night);
    final playback = scope.playback;
    // The nights really left: a box missed two days ago is opened today.
    final sleeps = math.max(countdown.sleepsFrom(scope.clock()), 0);
    await playback.switchEffect(
        countdown.effect(sleeps, countdown.sleepsText(sleeps, l10n)));
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
    if (context.mounted) {
      await showSurprise(context, countdown.id, night,
          told: const Duration(seconds: 4));
    }
  }

  void _prepare(BuildContext context, int sleeps) {
    final surprises =
        AppScope.of(context).preferences.surprisesOf(countdown.id);
    final most = _most(sleeps, surprises);
    unawaited(SurpriseEditorScreen.open(
      context,
      SurpriseEditorScreen(
        calendar: countdown.id,
        maxDays: most,
        days: (chosen) => _days(math.min(chosen, most)),
        dayName: (l10n, night) => l10n.surpriseNights(night),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final sleeps = countdown.sleepsFrom(scope.clock());
    final (:motif, :lights) = countdownArt(countdown.name);
    return Scaffold(
      appBar: AppBar(
        title: Text(countdown.name),
        actions: [
          IconButton(
            tooltip: l10n.surprisesPrepare,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _prepare(context, sleeps),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: scope.preferences,
        builder: (context, _) {
          final surprises = scope.preferences.surprisesOf(countdown.id);
          final nights = _days(math.min(
              (surprises ?? const SurpriseCalendar()).days,
              _most(sleeps, surprises)));
          void tap(int night) {
            if (night >= sleeps) {
              unawaited(_open(context, night));
              return;
            }
            final date = DateFormat.MMMMd(l10n.localeName).format(DateTime(
                countdown.date.year,
                countdown.date.month,
                countdown.date.day - night));
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.surpriseWait(date))));
          }

          final columns = context.isWide
              ? 6
              : context.hasLargeText
                  ? 3
                  : 4;
          return ListView(
            padding: context.pageInsets(maxWidth: 900, top: 8),
            children: [
              ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Look.cardRadius),
                  child: SizedBox(
                    height: context.isWide ? 220 : 150,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        isComplex: true,
                        size: Size.infinite,
                        painter: LightArtPainter(
                            motif: motif, lights: lights, seed: 3),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(countdown.sleepsText(math.max(sleeps, 0), l10n),
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(l10n.surprisesIntro, style: theme.textTheme.bodyMedium),
              HealthNote(l10n.healthNoteFlashes, compact: true),
              const SizedBox(height: 14),
              for (var i = 0; i < nights.length; i += columns)
                _Shelf(
                  children: [
                    for (var j = i; j < i + columns; j++)
                      Expanded(
                        child: j >= nights.length
                            ? const SizedBox()
                            : _Box(
                                night: nights[j],
                                state: nights[j] < sleeps
                                    ? AdventWindow.shut
                                    : surprises?.opened.contains(nights[j]) ??
                                            false
                                        ? AdventWindow.open
                                        : AdventWindow.ready,
                                lit: nights[j] == sleeps,
                                onTap: () => tap(nights[j]),
                              ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A row of boxes on its plank.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(children: children),
            ),
            Container(
              height: 9,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(3)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF8A6648), Color(0xFF54392A)],
                ),
              ),
            ),
          ],
        ),
      );
}

class _Box extends StatelessWidget {
  const _Box({
    required this.night,
    required this.state,
    required this.lit,
    required this.onTap,
  });

  final int night;
  final AdventWindow state;
  final bool lit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: context.l10n.surpriseNights(night),
        value: state.label(context.l10n),
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: AspectRatio(
              aspectRatio: 0.92,
              child: CustomPaint(painter: GiftPainter(night, state, lit: lit)),
            ),
          ),
        ),
      );
}
