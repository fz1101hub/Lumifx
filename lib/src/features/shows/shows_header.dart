import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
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
        Card(
          color: colors.primaryContainer,
          child: ListTile(
            minVerticalPadding: 16,
            leading: Icon(Icons.queue_music, color: colors.onPrimaryContainer),
            title: Text(l10n.concert),
            subtitle:
                Text(l10n.concertSubtitle(concert.length, minutes.inMinutes)),
            textColor: colors.onPrimaryContainer,
            trailing: Icon(Icons.play_arrow, color: colors.onPrimaryContainer),
            onTap: () =>
                unawaited(_playAll(context, [for (final s in concert) s.id])),
          ),
        ),
        Card(
          child: ListTile(
            minVerticalPadding: 16,
            leading: const Icon(Icons.celebration_outlined),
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
