import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/audio/audio_input.dart';
import '../../core/color/light_color.dart';
import '../../core/song/song_words.dart';
import '../common/app_text.dart';
import 'song_follower.dart';

/// The song the lights follow, in the player: what is known of it, what is
/// missing to know more.
class SongCard extends StatelessWidget {
  const SongCard({
    super.key,
    required this.song,
    required this.playing,
    required this.hearsRhythm,
    required this.canUseMicrophone,
  });

  final SongFollower song;

  /// The effect plays, or is paused.
  final bool playing;
  final bool hearsRhythm;

  /// The rhythm is taken from the phone's audio: the microphone may hear
  /// what that does not.
  final bool canUseMicrophone;

  /// How much one tap moves the words.
  static const _nudge = Duration(milliseconds: 250);

  static String _offset(AppLocalizations l10n, Duration nudge) {
    final ms = nudge.inMilliseconds;
    return l10n.milliseconds(ms > 0 ? '+$ms' : '$ms');
  }

  @override
  Widget build(BuildContext context) {
    final preferences = AppScope.of(context).preferences;
    return ListenableBuilder(
      listenable: Listenable.merge([song, preferences]),
      builder: (context, _) {
        final l10n = context.l10n;
        final theme = Theme.of(context);
        // The only phone that recognises songs by ear.
        final apple = song.ear.isSupported;
        final following = playing && song.isFollowing;
        final known = following ? song.song : null;
        final needsAccess =
            following && song.canKnow && song.hasAccess == false;
        final small = theme.textTheme.bodySmall;
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (known != null)
                  _Known(song: song)
                else if (!needsAccess)
                  Text(following
                      ? l10n.songWaiting
                      : apple
                          ? l10n.songHintApple
                          : l10n.songHint),
                if (needsAccess) ...[
                  if (known != null) const SizedBox(height: 12),
                  Text(apple ? l10n.songAccessApple : l10n.songAccess),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: () => unawaited(song.askAccess()),
                    child: Text(l10n.songAllow),
                  ),
                ],
                if (known != null && !hearsRhythm) ...[
                  const SizedBox(height: 8),
                  Text(l10n.songNoRhythm, style: small),
                  if (canUseMicrophone)
                    TextButton.icon(
                      onPressed: () => unawaited(
                          preferences.setMusicSource(MusicSource.microphone)),
                      icon: const Icon(Icons.mic_none),
                      label: Text(l10n.useMicrophone),
                    ),
                ],
                if (known != null && song.words == SongWords.found) ...[
                  const SizedBox(height: 8),
                  Text(l10n.songTiming, style: small),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () => song.setNudge(song.nudge - _nudge),
                        icon: const Icon(Icons.fast_rewind_outlined),
                        label: Text(l10n.songSooner),
                      ),
                      if (song.nudge != Duration.zero)
                        Text(_offset(l10n, song.nudge), style: small),
                      TextButton.icon(
                        onPressed: () => song.setNudge(song.nudge + _nudge),
                        icon: const Icon(Icons.fast_forward_outlined),
                        label: Text(l10n.songLater),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What Follow the Song may look for, outside the phone: nothing until
/// someone says yes.
class SongOptions extends StatelessWidget {
  const SongOptions({super.key, required this.song});

  final SongFollower song;

  @override
  Widget build(BuildContext context) {
    final preferences = AppScope.of(context).preferences;
    return ListenableBuilder(
      listenable: Listenable.merge([song, preferences]),
      builder: (context, _) {
        final l10n = context.l10n;
        return Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.lyrics_outlined),
              title: Text(l10n.songWordsTitle),
              subtitle: Text(l10n.songWordsSubtitle),
              value: preferences.songWords,
              onChanged: (value) => unawaited(preferences.setSongWords(value)),
            ),
            // The only phone that recognises songs by ear.
            if (song.ear.isSupported)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.hearing_outlined),
                title: Text(l10n.songListenTitle),
                subtitle: Text(preferences.songListen && song.ear.isUnavailable
                    ? l10n.songListenUnavailable
                    : l10n.songListenSubtitle),
                value: preferences.songListen,
                onChanged: (value) =>
                    unawaited(preferences.setSongListen(value)),
              ),
          ],
        );
      },
    );
  }
}

/// Title, artist and colours, and what became of the words.
class _Known extends StatelessWidget {
  const _Known({required this.song});

  final SongFollower song;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cover = song.now?.cover;
    final words = switch (song.words) {
      SongWords.off => null,
      SongWords.looking => l10n.songWordsLooking,
      SongWords.found => l10n.songWordsFound(song.map!.moments.length),
      SongWords.none => l10n.songWordsNone,
      SongWords.unavailable => l10n.songWordsUnavailable,
    };
    final feeling = song.feeling;
    final told = [
      if (words != null) words,
      if (feeling != null) l10n.songFeels(feeling.name),
    ].join(' · ');
    final thing = song.thing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox.square(
            dimension: 56,
            child: cover == null
                ? _placeholder(theme)
                : Image.memory(
                    cover,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => _placeholder(theme),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(song.song!.title, style: theme.textTheme.titleMedium),
              if (song.song!.artist.isNotEmpty) Text(song.song!.artist),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final hex in song.palette)
                      Container(
                        width: 16,
                        height: 16,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _color(hex),
                        ),
                      ),
                  ],
                ),
              ),
              if (told.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(told, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        // What the lights show at this moment.
        ExcludeSemantics(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: thing == null
                ? const SizedBox(width: 32)
                : Icon(
                    _icon(thing),
                    key: ValueKey(thing),
                    size: 32,
                    color: theme.colorScheme.primary,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _placeholder(ThemeData theme) => ColoredBox(
        color: theme.colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.music_note),
      );

  static Color _color(String hex) {
    final color = LightColor.fromHex(hex);
    return Color.from(alpha: 1, red: color.r, green: color.g, blue: color.b);
  }

  static IconData _icon(SongThing thing) => switch (thing) {
        SongThing.fire => Icons.local_fire_department,
        SongThing.candle => Icons.emoji_objects,
        SongThing.storm => Icons.bolt,
        SongThing.rain => Icons.water_drop,
        SongThing.snow => Icons.ac_unit,
        SongThing.sunrise => Icons.wb_twilight,
        SongThing.sun => Icons.wb_sunny,
        SongThing.sunset => Icons.wb_twilight,
        SongThing.moon => Icons.nightlight,
        SongThing.stars => Icons.star,
        SongThing.space => Icons.rocket_launch,
        SongThing.rainbow => Icons.looks,
        SongThing.cloud => Icons.cloud,
        SongThing.smoke => Icons.foggy,
        SongThing.wind => Icons.air,
        SongThing.sky => Icons.filter_drama,
        SongThing.heaven => Icons.church,
        SongThing.hell => Icons.whatshot,
        SongThing.sea => Icons.waves,
        SongThing.water => Icons.water,
        SongThing.forest => Icons.forest,
        SongThing.flowers => Icons.local_florist,
        SongThing.autumn => Icons.eco,
        SongThing.desert => Icons.landscape,
        SongThing.summer => Icons.beach_access,
        SongThing.night => Icons.dark_mode,
        SongThing.light => Icons.lightbulb,
        SongThing.city => Icons.location_city,
        SongThing.road => Icons.directions_car,
        SongThing.home => Icons.home,
        SongThing.world => Icons.public,
        SongThing.eyes => Icons.visibility,
        SongThing.fireworks => Icons.celebration,
        SongThing.explosion => Icons.flare,
        SongThing.electric => Icons.electric_bolt,
        SongThing.siren => Icons.emergency,
        SongThing.photo => Icons.photo_camera,
        SongThing.diamond => Icons.diamond,
        SongThing.crown => Icons.castle,
        SongThing.money => Icons.paid,
        SongThing.magic => Icons.auto_fix_high,
        SongThing.ghost => Icons.bedtime,
        SongThing.poison => Icons.science,
        SongThing.christmas => Icons.card_giftcard,
        SongThing.bell => Icons.notifications,
        SongThing.clock => Icons.schedule,
        SongThing.wine => Icons.wine_bar,
        SongThing.sweet => Icons.cake,
        SongThing.music => Icons.music_note,
        SongThing.dance => Icons.nightlife,
        SongThing.jump => Icons.sports_gymnastics,
        SongThing.clap => Icons.back_hand,
        SongThing.walk => Icons.directions_walk,
        SongThing.run => Icons.directions_run,
        SongThing.fly => Icons.flight,
        SongThing.fall => Icons.south,
        SongThing.rise => Icons.north,
        SongThing.spin => Icons.cached,
        SongThing.shiver => Icons.vibration,
        SongThing.breath => Icons.spa,
        SongThing.phone => Icons.call,
        SongThing.beast => Icons.pets,
        SongThing.fight => Icons.sports_martial_arts,
        SongThing.heart => Icons.favorite,
        SongThing.heartbeat => Icons.monitor_heart,
        SongThing.kiss => Icons.favorite_border,
        SongThing.tears => Icons.sentiment_dissatisfied,
        SongThing.smile => Icons.sentiment_very_satisfied,
        SongThing.dream => Icons.hotel,
        SongThing.silence => Icons.volume_off,
        SongThing.red ||
        SongThing.yellow ||
        SongThing.orange ||
        SongThing.green ||
        SongThing.blue ||
        SongThing.pink ||
        SongThing.purple ||
        SongThing.white ||
        SongThing.silver ||
        SongThing.gold =>
          Icons.palette,
      };
}
