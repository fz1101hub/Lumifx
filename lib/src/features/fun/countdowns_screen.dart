import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import '../kids/kids_mode.dart';
import 'countdown.dart';
import 'countdown_art.dart';
import 'surprise_boxes_screen.dart';
import 'surprises.dart';

/// How many sleeps to the big days: a list of countdowns, each one a tap
/// away from the lights (a golden spark per sleep).
class CountdownsScreen extends StatelessWidget {
  const CountdownsScreen({super.key});

  Future<void> _show(BuildContext context, Countdown countdown) async {
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    final sleeps = countdown.sleepsFrom(scope.clock());
    final playback = scope.playback;
    await playback.switchEffect(
        countdown.effect(sleeps, countdown.sleepsText(sleeps, l10n)));
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
  }

  Future<void> _add(BuildContext context) async {
    final scope = AppScope.of(context);
    if (scope.preferences.countdowns.length >= Countdown.maxCountdowns) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.l10n.countdownsFull(Countdown.maxCountdowns)),
      ));
      return;
    }
    final countdown = await showDialog<Countdown>(
      context: context,
      builder: (_) => _CountdownDialog(today: scope.clock()),
    );
    if (countdown != null) {
      await scope.preferences.saveCountdown(countdown);
    }
  }

  Future<void> _delete(BuildContext context, Countdown countdown) async {
    final l10n = context.l10n;
    final AppScope(:preferences, :voices) = AppScope.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteRoutineQuestion(countdown.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) {
      return;
    }
    final hidden =
        preferences.surprisesOf(countdown.id)?.notes.isNotEmpty ?? false;
    // What someone put in the boxes goes too: a grown-up says so.
    if (!hidden ||
        await GrownUpGate.ask(context, title: l10n.surprisesDelete)) {
      await preferences.deleteCountdown(countdown.id);
      await voices?.deleteStory(SurpriseCalendar.filesOf(countdown.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final today = scope.clock();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.countdowns)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.countdownNew),
      ),
      body: ListenableBuilder(
        listenable: scope.preferences,
        builder: (context, _) {
          final all = scope.preferences.countdowns;
          bool past(Countdown countdown) => countdown.sleepsFrom(today) < 0;
          // The next one first, and larger; the past ones, latest first, last.
          final countdowns = [
            ...all.where((countdown) => !past(countdown)),
            ...all.reversed.where(past),
          ];
          return ListView(
            padding: context.pageInsets(bottom: 96),
            children: [
              if (countdowns.isEmpty)
                const FeatureBanner('countdowns', tall: true),
              Text(l10n.countdownsDescription,
                  style: theme.textTheme.bodyMedium),
              HealthNote(l10n.healthNoteFlashes, compact: true),
              const SizedBox(height: 16),
              if (countdowns.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.countdownEmpty, textAlign: TextAlign.center),
                ),
              for (final countdown in countdowns)
                _CountdownCard(
                  countdown: countdown,
                  sleeps: countdown.sleepsFrom(today),
                  large: countdown == countdowns.first && !past(countdown),
                  onShow: () => _show(context, countdown),
                  onDelete: () => _delete(context, countdown),
                  onSurprises: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SurpriseBoxesScreen(countdown: countdown),
                    ),
                  ),
                ),
              if (countdowns.isNotEmpty) const _OnHomeScreen(),
            ],
          );
        },
      ),
    );
  }
}

/// Puts the next day waited for on the phone's home screen, where the phone
/// lets an app ask for it.
class _OnHomeScreen extends StatefulWidget {
  const _OnHomeScreen();

  @override
  State<_OnHomeScreen> createState() => _OnHomeScreenState();
}

class _OnHomeScreenState extends State<_OnHomeScreen> {
  Future<bool>? _can;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _can ??= AppScope.of(context).widgets.canPin();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _can,
        builder: (context, snapshot) => snapshot.data != true
            ? const SizedBox.shrink()
            : Card(
                child: ListTile(
                  minVerticalPadding: 14,
                  leading: const Icon(Icons.add_to_home_screen),
                  title: Text(context.l10n.countdownOnHome),
                  subtitle: Text(context.l10n.countdownOnHomeHint),
                  onTap: AppScope.of(context).widgets.pinCountdown,
                ),
              ),
      );
}

/// A day waited for: its picture, and the sleeps left in large figures.
class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.countdown,
    required this.sleeps,
    required this.large,
    required this.onShow,
    required this.onDelete,
    required this.onSurprises,
  });

  final Countdown countdown;
  final int sleeps;
  final bool large;
  final VoidCallback onShow;
  final VoidCallback onDelete;
  final VoidCallback onSurprises;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final past = sleeps < 0;
    final date = DateFormat.yMMMMd(l10n.localeName).format(countdown.date);
    final (:motif, :lights) = countdownArt(countdown.name);
    Widget picture = CustomPaint(
      isComplex: true,
      size: Size.infinite,
      painter: LightArtPainter(motif: motif, lights: lights, seed: 3),
    );
    if (past) {
      // A memory by now.
      picture = Opacity(opacity: 0.35, child: picture);
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: large ? 176 : 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(child: RepaintBoundary(child: picture)),
                const Positioned.fill(
                  top: null,
                  child: SizedBox(
                    height: 44,
                    child: DecoratedBox(
                        decoration: BoxDecoration(gradient: Look.fade)),
                  ),
                ),
                // Said by the title.
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
                    child: FittedBox(
                      alignment: Alignment.centerLeft,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        past
                            ? '✓'
                            : sleeps == 0
                                ? '★'
                                : '$sleeps',
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: large ? 104 : 56,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: past ? theme.colorScheme.outline : Look.lamp,
                          shadows: const [
                            Shadow(color: Color(0xE6080C19), blurRadius: 18),
                            Shadow(color: Color(0xB3080C19), blurRadius: 5),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 6, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        past
                            ? countdown.name
                            : countdown.sleepsText(sleeps, l10n),
                        style: large
                            ? theme.textTheme.titleLarge
                            : theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        past ? '$date · ${l10n.countdownPast}' : date,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (!past)
                  IconButton(
                    tooltip: l10n.surprises,
                    icon: const Icon(Icons.card_giftcard),
                    onPressed: onSurprises,
                  ),
                if (!past)
                  IconButton.filled(
                    tooltip: l10n.countdownShow,
                    icon: const Icon(Icons.lightbulb_outline),
                    onPressed: onShow,
                  ),
                IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownDialog extends StatefulWidget {
  const _CountdownDialog({required this.today});

  final DateTime today;

  @override
  State<_CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<_CountdownDialog> {
  final _name = TextEditingController();
  late DateTime _date =
      DateTime(widget.today.year, widget.today.month, widget.today.day + 7);

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = widget.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 3, 12, 31),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMMd(l10n.localeName).format(_date);
    return AlertDialog(
      title: Text(l10n.countdownNew),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: Countdown.maxName,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.countdownName,
              hintText: l10n.countdownNameHint,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text(date),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(Countdown(
                    id: Countdown.newId(),
                    name: _name.text,
                    date: _date,
                  )),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
