import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/playback_controller.dart';
import '../library/preferences_controller.dart';
import 'sound_timing.dart';

enum _Stage { intro, sound, light, check, done }

/// Sets the sound delay by itself: tap along with a sound, then with a
/// light, then see (and hear) whether the two come together.
class SoundTimingScreen extends StatefulWidget {
  const SoundTimingScreen({this.position, super.key});

  /// How far the beat is, instead of asking what plays (tests).
  final Duration Function()? position;

  @override
  State<SoundTimingScreen> createState() => _SoundTimingScreenState();
}

class _SoundTimingScreenState extends State<SoundTimingScreen> {
  late PlaybackController _playback;
  late PreferencesController _preferences;
  var _stage = _Stage.intro;
  var _taps = BeatTaps();
  Duration? _heard;
  bool _retry = false;
  bool _started = false;

  /// The delay to go back to when left half-way.
  Duration? _before;

  static const _nudge = Duration(milliseconds: 40);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playback = AppScope.of(context).playback;
    _preferences = AppScope.of(context).preferences;
  }

  @override
  void dispose() {
    final before = _before;
    final playback = _playback;
    final preferences = _preferences;
    if (_stage != _Stage.intro) {
      // After this frame: both tell their listeners.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (before != null) {
          unawaited(preferences.setSoundDelay(before));
        }
        if (playback.status != PlaybackStatus.idle) {
          unawaited(playback.stop());
        }
      });
    }
    super.dispose();
  }

  Future<void> _go(_Stage stage) async {
    setState(() {
      _stage = stage;
      _taps = BeatTaps();
      _started = false;
    });
    final beat = switch (stage) {
      _Stage.sound => TimingBeat.sound,
      _Stage.light => TimingBeat.light,
      _ => TimingBeat.both,
    };
    final effect = timingEffect(beat, name: context.l10n.soundTiming);
    // From the start, also when the same beat is played again.
    if (_playback.status != PlaybackStatus.idle) {
      await _playback.stop();
    }
    // The bridge may take its time, and the user leave meanwhile.
    if (!mounted || _stage != stage) {
      return;
    }
    await _playback.switchEffect(effect);
    if (!mounted || _stage != stage) {
      return;
    }
    await _playback.start();
    if (mounted && _stage == stage) {
      setState(() => _started = true);
    }
  }

  void _tap() {
    if (_playback.status != PlaybackStatus.playing || _taps.isComplete) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() => _taps.add(widget.position?.call() ?? _playback.position));
    if (!_taps.isComplete) {
      return;
    }
    final offset = _taps.offset;
    if (offset == null) {
      _retry = true;
      unawaited(_go(_stage));
      return;
    }
    _retry = false;
    if (_stage == _Stage.sound) {
      _heard = offset;
      unawaited(_go(_Stage.light));
      return;
    }
    final current = _preferences.soundDelay;
    _before = current;
    unawaited(_preferences.setSoundDelay(
        soundDelayFrom(heard: _heard!, seen: offset, current: current)));
    unawaited(_go(_Stage.check));
  }

  void _move(Duration by) {
    unawaited(_preferences.setSoundDelay(_preferences.soundDelay + by));
    if (_playback.status == PlaybackStatus.idle) {
      unawaited(_go(_Stage.check));
    }
  }

  void _finish() {
    // Kept: nothing to go back to.
    _before = null;
    setState(() => _stage = _Stage.done);
    unawaited(_playback.stop());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.soundTiming)),
      body: ListenableBuilder(
        listenable: Listenable.merge([_playback, _preferences]),
        builder: (context, _) {
          final ended = _started && _playback.status == PlaybackStatus.idle;
          final delay =
              l10n.milliseconds('${_preferences.soundDelay.inMilliseconds}');
          Widget text(String text) =>
              Text(text, style: theme.textTheme.titleMedium);
          return ListView(
            padding: context.pageInsets(),
            children: switch (_stage) {
              _Stage.intro => [
                  text(l10n.timingIntro),
                  HealthNote(l10n.healthNoteFlashes, compact: true),
                  const SizedBox(height: 16),
                  if (!_preferences.soundOn)
                    Card(
                      color: theme.colorScheme.tertiaryContainer,
                      child: SwitchListTile(
                        secondary: const Icon(Icons.volume_off_outlined),
                        title: Text(l10n.musicSoundsOff),
                        value: _preferences.soundOn,
                        onChanged: _preferences.setSoundOn,
                      ),
                    ),
                  if (_playback.selectedTarget == null)
                    Card(
                      color: theme.colorScheme.tertiaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.lightbulb_outline),
                        title: Text(l10n.timingNoLights),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed:
                        _preferences.soundOn && _playback.selectedTarget != null
                            ? () => _go(_Stage.sound)
                            : null,
                    child: Text(l10n.timingStart),
                  ),
                ],
              _Stage.sound || _Stage.light => [
                  Text(
                    l10n.pageOf(_stage == _Stage.sound ? 1 : 2, 3),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  text(_stage == _Stage.sound
                      ? l10n.timingTapSound
                      : l10n.timingTapLight),
                  if (_retry) ...[
                    const SizedBox(height: 8),
                    Text(l10n.timingRetry,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  if (ended)
                    FilledButton(
                      onPressed: () => _go(_stage),
                      child: Text(l10n.timingStart),
                    )
                  else
                    _TapPad(
                      label: l10n.timingTap,
                      icon: _stage == _Stage.sound
                          ? Icons.hearing
                          : Icons.visibility_outlined,
                      onTap: _tap,
                    ),
                  const SizedBox(height: 24),
                  LinearProgressIndicator(
                      value: _taps.counted / BeatTaps.needed),
                ],
              _Stage.check => [
                  Text(l10n.pageOf(3, 3), style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  text(l10n.timingCheck),
                  const SizedBox(height: 8),
                  Text(delay, style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.check),
                    onPressed: _finish,
                    label: Text(l10n.timingTogether),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _move(_nudge),
                    child: Text(l10n.timingLightFirst),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _move(-_nudge),
                    child: Text(l10n.timingSoundFirst),
                  ),
                  const SizedBox(height: 12),
                  if (ended)
                    TextButton(
                      onPressed: () => _go(_Stage.check),
                      child: Text(l10n.timingAgain),
                    ),
                ],
              _Stage.done => [
                  const Icon(Icons.check_circle_outline, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    l10n.timingDone(delay),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.done),
                  ),
                ],
            },
          );
        },
      ),
    );
  }
}

/// A large pad that answers the finger touching it, not leaving it: a
/// button would add its own delay.
class _TapPad extends StatelessWidget {
  const _TapPad({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => onTap(),
        child: Material(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 240,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 64, color: colors.onPrimaryContainer),
                const SizedBox(height: 12),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
