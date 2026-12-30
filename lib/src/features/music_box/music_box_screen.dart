import 'package:flutter/material.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../../core/sound/melodies.dart';
import '../../core/sound/melody.dart';
import '../../core/sound/soundscape.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import 'melody_lights.dart';

/// Lullabies on a music box, or a Christmas light show with carols: the
/// tune plays on the phone and every note lights a lamp.
class MusicBoxScreen extends StatefulWidget {
  const MusicBoxScreen({required this.festive, super.key});

  /// Carols (a light show) rather than lullabies.
  final bool festive;

  static String nameOf(AppLocalizations l10n, Melody melody) =>
      switch (melody.id) {
        'brahms' => l10n.melodyBrahms,
        'twinkle' => l10n.melodyTwinkle,
        'frere_jacques' => l10n.melodyFrereJacques,
        'jingle_bells' => l10n.melodyJingleBells,
        'silent_night' => l10n.melodySilentNight,
        'au_clair' => l10n.melodyAuClair,
        'mary_lamb' => l10n.melodyMaryLamb,
        'hot_cross_buns' => l10n.melodyHotCrossBuns,
        'ode_to_joy' => l10n.melodyOdeToJoy,
        _ => l10n.melodyMerryChristmas,
      };

  /// The picture of a melody.
  static FeatureArt artOf(Melody melody) => switch (melody.id) {
        'jingle_bells' => const (
            motif: LightMotif.snowyVillage,
            lights: [Color(0xFFFFD36B), Color(0xFFFF7A6B), Color(0xFF8FC8FF)],
          ),
        'silent_night' => const (
            motif: LightMotif.candles,
            lights: [Color(0xFFFFB86B), Color(0xFF8C9BFF)],
          ),
        'merry_christmas' => const (
            motif: LightMotif.tree,
            lights: [Color(0xFFFF6B5C), Color(0xFF57D98A), Color(0xFFFFD36B)],
          ),
        'twinkle' => const (
            motif: LightMotif.space,
            lights: [Color(0xFF9B8CFF), Color(0xFFFFE08A)],
          ),
        'frere_jacques' => const (
            motif: LightMotif.castle,
            lights: [Color(0xFFFFB86B), Color(0xFFB98CFF)],
          ),
        'au_clair' => const (
            motif: LightMotif.sea,
            lights: [Color(0xFFDCE6FF), Color(0xFF7A8CFF)],
          ),
        'mary_lamb' => const (
            motif: LightMotif.sheep,
            lights: [Color(0xFFCFE0FF), Color(0xFFB9A8FF)],
          ),
        'hot_cross_buns' => const (
            motif: LightMotif.hearth,
            lights: [Color(0xFFFF9A4D), Color(0xFFFFD36B)],
          ),
        _ => const (
            motif: LightMotif.window,
            lights: [Color(0xFFFFD39A), Color(0xFF7A8CFF)],
          ),
      };

  @override
  State<MusicBoxScreen> createState() => _MusicBoxScreenState();
}

class _MusicBoxScreenState extends State<MusicBoxScreen> {
  int _times = 3;
  bool _switchOff = true;

  List<Melody> get _melodies => widget.festive ? carols : lullabies;

  Future<void> _play(Melody melody) async {
    final l10n = context.l10n;
    final playback = AppScope.of(context).playback;
    final times = widget.festive ? 1 : _times;
    final effect = melodyEffect(melody,
        times: times, name: MusicBoxScreen.nameOf(l10n, melody));
    await playback.switchEffect(effect);
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
    // A lullaby ends with the lights fading out and switching off.
    if (!widget.festive && _switchOff) {
      playback.switchOffAtEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final playback = scope.playback;
    final preferences = scope.preferences;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.festive ? l10n.christmasShow : l10n.lullabies),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([playback, preferences]),
        builder: (context, _) {
          final playing = playback.status != PlaybackStatus.idle
              ? soundscapeOf(playback.effect).melody?.id
              : null;
          return ListView(
            padding: context.pageInsets(),
            children: [
              PageBanner(
                tall: widget.festive,
                widget.festive ? LightMotif.tree : LightMotif.candles,
                widget.festive
                    ? const [
                        Color(0xFFFF4D4D),
                        Color(0xFF4DD97A),
                        Color(0xFFFFD36B)
                      ]
                    : const [Color(0xFFFFB86B), Color(0xFFB98CFF)],
              ),
              Text(
                widget.festive
                    ? l10n.christmasShowDescription
                    : l10n.lullabiesDescription,
                style: theme.textTheme.bodyMedium,
              ),
              HealthNote(widget.festive
                  ? l10n.healthNoteFlashes
                  : l10n.healthNoteVolume),
              if (!preferences.soundOn) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.tertiaryContainer,
                  child: SwitchListTile(
                    secondary: const Icon(Icons.volume_off_outlined),
                    title: Text(l10n.musicSoundsOff),
                    value: preferences.soundOn,
                    onChanged: preferences.setSoundOn,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (!widget.festive) ...[
                Text(l10n.lullabyTimes, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final times in const [1, 3, 5])
                      ChoiceChip(
                        label: Text(l10n.lullabyTimesCount(times)),
                        selected: _times == times,
                        onSelected: (_) => setState(() => _times = times),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.bedtime_outlined),
                  title: Text(l10n.lullabySwitchOff),
                  value: _switchOff,
                  onChanged: (on) => setState(() => _switchOff = on),
                ),
                const SizedBox(height: 8),
              ],
              for (final melody in _melodies)
                Card(
                  child: ListTile(
                    minVerticalPadding: 12,
                    leading: PictureThumb(MusicBoxScreen.artOf(melody)),
                    title: Text(MusicBoxScreen.nameOf(l10n, melody)),
                    subtitle: Text(_minutes(l10n, melody)),
                    selected: playing == melody.id,
                    trailing: playing == melody.id
                        ? IconButton(
                            tooltip: l10n.stop,
                            icon: const Icon(Icons.stop),
                            onPressed: playback.stop,
                          )
                        : IconButton(
                            tooltip: l10n.play,
                            icon: const Icon(Icons.play_arrow),
                            onPressed: () => _play(melody),
                          ),
                    onTap: () => _play(melody),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _minutes(AppLocalizations l10n, Melody melody) {
    final times = widget.festive ? 1 : _times;
    final seconds = (melody.length * times).inSeconds;
    return seconds < 60
        ? l10n.melodySeconds(seconds)
        : l10n.sleepTimerMinutes((seconds / 60).ceil());
  }
}

/// Whether [effect] plays a melody (for the mini-player).
bool isMelodyEffect(LightingEffect effect) =>
    effect.id.startsWith(melodyEffectPrefix);
