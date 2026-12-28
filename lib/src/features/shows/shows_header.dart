import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/player_route.dart';
import '../music_box/music_box_screen.dart';
import '../playlists/playlist.dart';
import 'concert.dart';

/// Above the light shows: the sounds, when they are off; the concert; and
/// the way to the Christmas carols.
class ShowsHeader extends StatelessWidget {
  const ShowsHeader({super.key});

  Future<void> _playAll(BuildContext context, List<String> ids) async {
    final playback = AppScope.of(context).playback;
    await playback.playPlaylist(Playlist(
      id: 'concert',
      name: context.l10n.concert,
      effectIds: ids,
      once: true,
    ));
    // With no bridge or no lights the player says what is missing.
    if (context.mounted) {
      await openPlayer(context, playback.effect);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final words = Theme.of(context).textTheme;
    final preferences = AppScope.of(context).preferences;
    final concert = concertShows(AppScope.of(context).clock());
    final minutes =
        concert.fold(Duration.zero, (sum, show) => sum + show.loopDuration!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: preferences,
          builder: (context, _) => preferences.soundOn
              ? const SizedBox.shrink()
              : Card(
                  color: colors.tertiaryContainer,
                  child: SwitchListTile(
                    secondary: const Icon(Icons.volume_off_outlined),
                    title: Text(l10n.musicSoundsOff),
                    value: preferences.soundOn,
                    onChanged: preferences.setSoundOn,
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 200),
            child: PictureTile(
              radius: Look.cardRadius,
              picture: CustomPaint(
                isComplex: true,
                painter: LightArtPainter(
                  motif: LightMotif.stage,
                  lights: const [
                    Color(0xFFFF4FA3),
                    Color(0xFF35C9FF),
                    Color(0xFFFFD23F),
                    Color(0xFF9B6BFF),
                  ],
                  seed: 3,
                ),
              ),
              onTap: () =>
                  unawaited(_playAll(context, [for (final s in concert) s.id])),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.concert,
                            style:
                                words.titleLarge?.copyWith(color: Look.paper)),
                        const SizedBox(height: 3),
                        Text(
                          l10n.concertSubtitle(
                              concert.length, minutes.inMinutes),
                          style: words.bodyMedium?.copyWith(color: Look.paper),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: Look.lamp,
                    foregroundColor: Look.onLamp,
                    child: Icon(Icons.play_arrow_rounded, size: 30),
                  ),
                ],
              ),
            ),
          ),
        ),
        Card(
          child: ListTile(
            minVerticalPadding: 16,
            leading: const LampIcon(Icons.celebration_outlined),
            title: Text(l10n.christmasShow),
            subtitle: Text(l10n.christmasShowSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MusicBoxScreen(festive: true),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
