import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/audio/audio_input.dart';
import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_models.dart';
import '../../core/hue/hue_schedules.dart';
import '../../core/sound/soundscape.dart';
import '../automations/automations_screen.dart';
import '../common/app_text.dart';
import '../common/lamp_row.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../entertainment/entertainment_area_editor.dart';
import '../languages/two_languages_screen.dart';
import '../library/scene_editor.dart';
import '../library/sharing.dart';
import '../library/story_editor.dart';
import '../library/voice_recording_screen.dart';
import '../music/music_sync_controller.dart';
import '../song/song_card.dart';
import '../story_tv/story_tv_screen.dart';
import '../tv/tv_sync_controller.dart';
import 'effect_palette.dart';
import 'light_color_ui.dart';
import 'night_light_screen.dart';
import 'playback_controller.dart';
import 'read_along.dart';

class EffectPlayerScreen extends StatefulWidget {
  const EffectPlayerScreen({required this.effect, super.key});

  final LightingEffect effect;

  @override
  State<EffectPlayerScreen> createState() => _EffectPlayerScreenState();
}

/// The player of one effect. Playback itself belongs to the app (see
/// `AppScope.playback`), so leaving this screen never stops the lights;
/// when another effect plays, Play here cross-fades to this one.
class _EffectPlayerScreenState extends State<EffectPlayerScreen> {
  PlaybackController get controller => AppScope.of(context).playback;

  final _scroll = ScrollController();

  /// Whether the picture has scrolled away, and the name with it: then the
  /// bar says it.
  final _pictureGone = ValueNotifier(false);

  /// How long the page is left alone before the screen may go off, where
  /// the effect goes on without it.
  static const _untouched = Duration(minutes: 10);
  Timer? _rest;

  /// Somebody is here.
  void _touched() {
    final c = _restingPlayback;
    if (c == null) {
      return;
    }
    c.letScreenRest(false);
    _rest?.cancel();
    _rest = Timer.periodic(_untouched, (_) {
      // Not while another page is open over this one: it may need it.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        c.letScreenRest(true);
      }
    });
  }

  PlaybackController? _restingPlayback;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _pictureGone.value = _scroll.offset > 330);
  }

  @override
  void dispose() {
    _rest?.cancel();
    _restingPlayback?.letScreenRest(false);
    _scroll.dispose();
    _pictureGone.dispose();
    super.dispose();
  }

  /// Whether the app's playback is on this screen's effect (or on the
  /// playlist this effect belongs to, which this screen then follows).
  bool _isCurrent(PlaybackController c) => c.isShownBy(widget.effect.id);

  /// This screen's effect, looked up again so an edited scene or story of
  /// the user's shows (and plays) its edit.
  LightingEffect get _latest =>
      AppScope.of(context).library.byId(widget.effect.id) ?? widget.effect;

  /// The effect to show: this screen's, or the playlist's current one.
  LightingEffect _shown(PlaybackController c) =>
      (c.playlist != null || c.inBedtime) && _isCurrent(c) ? c.effect : _latest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = controller;
    if (_restingPlayback == null) {
      _restingPlayback = c;
      _touched();
    }
    if (c.status == PlaybackStatus.idle && !_isCurrent(c)) {
      // Nothing plays: this effect becomes the one Play starts. After the
      // frame, since listeners of the playback cannot rebuild mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && c.status == PlaybackStatus.idle) {
          unawaited(c.switchEffect(_latest));
          c.prepareShow(_latest);
        }
      });
    }
  }

  Future<void> _createArea() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const EntertainmentAreaEditor()),
    );
  }

  static const _sleepOptions = [15, 30, 45, 60, 90];

  Future<void> _chooseSleepTimer() async {
    final l10n = context.l10n;
    final current = controller.sleepTimer?.inMinutes ?? 0;
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.sleepTimer),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              l10n.sleepTimerDescription,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          for (final option in [0, ..._sleepOptions])
            ListTile(
              leading: Icon(option == current
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off),
              title: Text(option == 0
                  ? l10n.sleepTimerOff
                  : l10n.sleepTimerMinutes(option)),
              onTap: () => Navigator.of(context).pop(option),
            ),
        ],
      ),
    );
    if (minutes != null) {
      controller
          .setSleepTimer(minutes == 0 ? null : Duration(minutes: minutes));
    }
  }

  /// When bedtime moves on to the night glow and turns the lights off.
  String _bedtimeLabel(BuildContext context, PlaybackController c) {
    final l10n = context.l10n;
    final localizations = MaterialLocalizations.of(context);
    final h24 = MediaQuery.alwaysUse24HourFormatOf(context);
    String time(DateTime? at) => at == null
        ? ''
        : localizations.formatTimeOfDay(TimeOfDay.fromDateTime(at),
            alwaysUse24HourFormat: h24);
    final glowAt = c.bedtimeGlowAt;
    final off = time(c.bedtimeOffAt);
    return glowAt != null && glowAt.isAfter(DateTime.now())
        ? l10n.bedtimeProgress(time(glowAt), off)
        : l10n.bedtimeGlowNow(off);
  }

  String _sleepLabel(AppLocalizations l10n, PlaybackController c) {
    if (c.isFadingOut) {
      return l10n.sleepTimerFading;
    }
    final remaining = c.sleepRemaining;
    if (remaining != null) {
      // Round up, so "1 minute" is shown until the lights actually go out.
      return l10n.sleepTimerRemaining((remaining.inSeconds / 60).ceil());
    }
    final timer = c.sleepTimer;
    return timer == null
        ? l10n.sleepTimer
        : l10n.sleepTimerMinutes(timer.inMinutes);
  }

  /// The dropdown entry that opens the several-rooms picker.
  static const _severalRooms = '__several__';

  Future<void> _chooseSeveralRooms() async {
    final c = controller;
    final chosen = await showDialog<List<String>>(
      context: context,
      builder: (_) => _SeveralRoomsDialog(
        groups: c.groups,
        selected: {for (final g in c.roomGroups) g.id},
      ),
    );
    if (!mounted) {
      return;
    }
    if (chosen == null || chosen.isEmpty) {
      // Rebuild so the dropdown shows the target again.
      setState(() {});
      return;
    }
    await c.changeTarget(chosen.length == 1
        ? 'group:${chosen.single}'
        : PlaybackController.severalRoomsKey(chosen));
  }

  /// Asks for a name and saves the lights' current colours as a Hue
  /// scene in the room or zone.
  Future<void> _saveAsHueScene(LightingEffect effect) async {
    final l10n = context.l10n;
    final c = controller;
    final room = c.group?.name ?? '';
    final answer = await showDialog<(String, bool)>(
      context: context,
      builder: (_) => _SceneNameDialog(
        initial: l10n.effectName(effect),
        canMove: c.dynamicPalette != null,
      ),
    );
    if (answer == null || answer.$1.trim().isEmpty || !mounted) {
      return;
    }
    final (name, dynamic) = answer;
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      final scene = await c.saveAsHueScene(name, dynamic: dynamic);
      message = scene == null
          ? l10n.sceneNotSaved
          : l10n.sceneSaved(scene.name, room);
    } on Object catch (error) {
      message = l10n.couldNotSaveScene(describeError(l10n, error));
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Asks when, then has the bridge play the effect at that time.
  Future<void> _schedule(LightingEffect effect) async {
    final l10n = context.l10n;
    final c = controller;
    final draft = await showDialog<_ScheduleChoice>(
      context: context,
      builder: (_) => _ScheduleDialog(initialName: l10n.effectName(effect)),
    );
    if (draft == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await c.scheduleOnBridge(
        name: draft.name,
        hour: draft.start.hour,
        minute: draft.start.minute,
        days: draft.days,
        stopHour: draft.stop?.hour,
        stopMinute: draft.stop?.minute,
      );
      message = l10n.scheduleSaved(draft.name);
    } on Object catch (error) {
      message = l10n.couldNotSchedule(describeError(l10n, error));
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Play/pause, with a one-time warning before the first effect that
  /// flashes. Nothing plays until the user has chosen.
  Future<void> _toggle() async {
    final c = controller;
    final current = _isCurrent(c);
    if ((!current || c.status == PlaybackStatus.idle) &&
        widget.effect.hasRapidFlashes &&
        !await confirmFlashingLights(context)) {
      return;
    }
    if (!mounted) {
      return;
    }
    final latest = _latest;
    if (!current) {
      await c.switchEffect(latest);
      if (c.status == PlaybackStatus.idle) {
        await c.start();
      } else if (c.status == PlaybackStatus.paused) {
        await c.resume();
      }
      return;
    }
    if (c.status == PlaybackStatus.idle &&
        c.playlist == null &&
        !c.inBedtime &&
        !identical(c.effect, latest)) {
      // Edited since it was chosen: the edit is what plays.
      await c.switchEffect(latest);
    }
    await c.toggle();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Listener(
        onPointerDown: (_) => _touched(),
        child: _buildFor(context, _shown(controller)),
      ),
    );
  }

  Widget _buildFor(BuildContext context, LightingEffect effect) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final description = l10n.effectDescription(effect);
    final name = l10n.effectName(effect);
    final actions = <Widget>[
      if (AppScope.of(context).library.userScene(effect.id)
          case final scene?) ...[
        IconButton(
          tooltip: l10n.share,
          icon: const Icon(Icons.share_outlined),
          onPressed: () =>
              showShareDialog(context, SharedBundle(scenes: [scene])),
        ),
        IconButton(
          tooltip: l10n.editScene,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SceneEditor(scene: scene),
            ),
          ),
        ),
      ],
      if (AppScope.of(context).library.userStory(effect.id)
          case final story?) ...[
        IconButton(
          tooltip: l10n.share,
          icon: const Icon(Icons.share_outlined),
          onPressed: () =>
              showShareDialog(context, SharedBundle(stories: [story])),
        ),
        IconButton(
          tooltip: l10n.editStory,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StoryEditor(story: story),
            ),
          ),
        ),
      ],
      if (effect.kind == EffectKind.story)
        if (AppScope.of(context).storyTv case final tv?)
          ListenableBuilder(
            listenable: tv,
            builder: (context, _) => IconButton(
              tooltip: l10n.storyTv,
              isSelected: tv.isOn,
              icon: const Icon(Icons.connected_tv),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const StoryTvScreen()),
              ),
            ),
          ),
      IconButton(
        tooltip: l10n.nightLight,
        icon: const Icon(Icons.nightlight_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => NightLightScreen(effect: effect),
          ),
        ),
      ),
      // Made for one use: nothing to find again among the favourites.
      if (!effect.isGenerated) _FavoriteButton(effectId: effect.id),
    ];
    return Scaffold(
      backgroundColor: context.isWide ? null : Look.night,
      appBar:
          context.isWide ? AppBar(title: Text(name), actions: actions) : null,
      body: Builder(
        builder: (context) {
          final c = controller;
          final busy = c.isBusy;
          final current = _isCurrent(c);
          final preferences = AppScope.of(context).preferences;
          final narration =
              narrationOf(effect, l10n, AppScope.of(context).library);
          final variantId = preferences.variantOf(effect.id);
          void setVariant(String? id) => current
              ? c.setVariant(id)
              : preferences.setVariant(effect.id, id);
          final playing = current && c.isPlaying;
          final active = current &&
              (c.status == PlaybackStatus.playing ||
                  c.status == PlaybackStatus.paused);
          final other = !current && c.status != PlaybackStatus.idle;
          final playlist = current ? c.playlist : null;
          final groups = c.groups;
          final areas = c.areas;
          final targetKeys = [
            for (final area in areas) 'area:${area.id}',
            for (final group in groups) 'group:${group.id}',
            if (c.lamps.isNotEmpty) PlaybackController.lampsKey,
          ];
          final controls = c.controls;
          // What to play and where (setup) and the lamps with the
          // transport and sliders (stage): one column on a phone, two
          // panes side by side on a tablet.
          final variant = effect.variants
              .where((variant) => variant.id == variantId)
              .firstOrNull;
          final picture = _LitPicture(
            effect: effect,
            colors: variant == null
                ? null
                : [
                    for (final hex in variant.palette)
                      LightColor.fromHex(hex).toColor(),
                  ],
            lit: active,
            player: current ? c.player : null,
            names: [
              for (final slot in c.lightNames) describeSlot(l10n, slot),
            ],
          );
          final head = <Widget>[
            if (!context.isWide)
              Semantics(
                header: true,
                child: Text(name, style: theme.textTheme.headlineMedium),
              ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                description,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            if (HealthNote.of(l10n, effect) case final note?)
              HealthNote(note, compact: true),
            if (effect.variants.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _VariantChip(
                    label: l10n.variantClassic,
                    colors: effectPalette(effect),
                    selected: variantId == null,
                    onSelected: () => setVariant(null),
                  ),
                  for (final variant in effect.variants)
                    _VariantChip(
                      label: l10n.variantName(variant),
                      colors: [
                        for (final hex in variant.palette)
                          LightColor.fromHex(hex).toColor(),
                      ],
                      selected: variantId == variant.id,
                      onSelected: () => setVariant(variant.id),
                    ),
                ],
              ),
            ],
          ];
          final where = <Widget>[
            DropdownButtonFormField<String?>(
              // Rebuilt when the available targets change, so the field
              // never holds a value that is no longer in the list.
              key: ValueKey(Object.hashAll([...targetKeys, c.selectedTarget])),
              initialValue: c.selectedTarget,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.playOn,
              ),
              items: [
                DropdownMenuItem(value: null, child: Text(l10n.previewOnly)),
                for (final area in areas)
                  DropdownMenuItem(
                    value: 'area:${area.id}',
                    child: _TargetLabel(
                      icon: Icons.bolt,
                      text: l10n.targetStreaming(area.name),
                    ),
                  ),
                for (final group in groups)
                  DropdownMenuItem(
                    value: 'group:${group.id}',
                    child: _TargetLabel(
                      icon: Icons.meeting_room_outlined,
                      text: l10n.targetGroup(group.name, group.lightIds.length),
                    ),
                  ),
                if (c.lamps.isNotEmpty)
                  DropdownMenuItem(
                    value: PlaybackController.lampsKey,
                    child: _TargetLabel(
                      icon: Icons.light_outlined,
                      text: l10n.otherLampsTarget(c.lamps.length),
                    ),
                  ),
                if (c.playsSeveralRooms)
                  DropdownMenuItem(
                    value: c.selectedTarget,
                    child: _TargetLabel(
                      icon: Icons.house_outlined,
                      text: c.targetName!,
                    ),
                  ),
                if (groups.length > 1)
                  DropdownMenuItem(
                    value: _severalRooms,
                    child: _TargetLabel(
                      icon: Icons.add_home_outlined,
                      text: l10n.severalRooms,
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (value) => value == _severalRooms
                      ? _chooseSeveralRooms()
                      : c.changeTarget(value),
            ),
            if (c.playsSeveralRooms) ...[
              const SizedBox(height: 8),
              Text(l10n.severalRoomsHint, style: theme.textTheme.bodySmall),
            ],
            if (!c.playsLamps && c.lampsHere.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l10n.otherLampsAlso(
                    [for (final lamp in c.lampsHere) lamp.name].join(', ')),
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (c.bridgeUnreachable && !c.playsLamps) ...[
              const SizedBox(height: 8),
              Text(
                l10n.playerBridgeUnreachable,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            if (c.streamingUnavailable) ...[
              const SizedBox(height: 8),
              Text(
                l10n.playerStreamingUnavailable,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (effect.prefersStreaming && c.group != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.playerPrefersStreaming,
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (c.groupLights.length > 1) ...[
              const SizedBox(height: 12),
              Text(l10n.lightsToPlay, style: theme.textTheme.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final entry in c.groupLights)
                    FilterChip(
                      label: Text(entry.light.name),
                      selected: entry.enabled,
                      onSelected:
                          busy ? null : (_) => c.toggleLight(entry.light.id),
                    ),
                ],
              ),
            ],
            if (c.home != null && !c.streamingUnavailable && areas.isEmpty)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.playerCreateAreaHint,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: busy ? null : _createArea,
                    child: Text(l10n.createArea),
                  ),
                ],
              ),
          ];
          final live = <Widget>[
            if (playlist != null)
              _InfoCard(
                icon: Icons.queue_music,
                text: l10n.playlistProgress(
                  playlist.name,
                  c.playlistIndex + 1,
                  c.playlistEffects.length,
                ),
                action: IconButton(
                  tooltip: l10n.nextEffect,
                  icon: const Icon(Icons.skip_next),
                  onPressed: busy ? null : c.nextInPlaylist,
                ),
              ),
            if (current && c.inBedtime)
              _InfoCard(
                icon: Icons.bedtime_outlined,
                text: _bedtimeLabel(context, c),
              ),
            if (narration.isNotEmpty && preferences.readAlong) ...[
              const SizedBox(height: 16),
              ReadAlongCaption(
                effect: effect,
                lines: narration,
                player: current ? c.player : null,
              ),
            ],
            if (effect.usesCamera) ...[
              const SizedBox(height: 16),
              _TvSyncPanel(
                tv: current ? c.tvSync : null,
                player: current ? c.player : null,
              ),
            ],
            if (effect.followsSong) ...[
              const SizedBox(height: 16),
              SongCard(
                song: c.song,
                playing: current && active,
                hearsRhythm:
                    (c.music?.isListening ?? false) && !c.music!.isMute,
                canUseMicrophone: c.musicSource == MusicSource.phoneAudio,
              ),
            ],
            if (effect.usesMicrophone &&
                (!effect.followsSong ||
                    current && (c.music?.isListening ?? false))) ...[
              const SizedBox(height: 16),
              _MusicMeter(
                player: current ? c.player : null,
                music: current ? c.music : null,
                source: c.musicSource,
              ),
            ],
          ];
          final transport = <Widget>[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(58),
                        textStyle: theme.textTheme.titleMedium),
                    onPressed: busy ? null : _toggle,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(playing ? Icons.pause : Icons.play_arrow),
                    label: Text(busy
                        ? l10n.connecting
                        : playing
                            ? l10n.pause
                            : l10n.play),
                  ),
                ),
                if (active) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(58),
                        textStyle: theme.textTheme.titleMedium,
                      ),
                      onPressed: c.stop,
                      icon: const Icon(Icons.stop),
                      label: Text(l10n.stop),
                    ),
                  ),
                ],
              ],
            ),
            // Below the button it speaks of, which stays in sight.
            if (other)
              _InfoCard(
                icon: Icons.graphic_eq,
                text: l10n.nowPlayingOther(l10n.effectName(c.effect)),
              ),
          ];
          final more = <Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (active && c.canSaveAsHueScene)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _saveAsHueScene(effect),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(l10n.saveAsHueScene),
                  ),
                if (active && c.canScheduleOnBridge)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _schedule(effect),
                    icon: const Icon(Icons.schedule),
                    label: Text(l10n.scheduleOnBridge),
                  ),
                OutlinedButton.icon(
                  onPressed: busy || c.isFadingOut ? null : _chooseSleepTimer,
                  icon: Icon(c.sleepTimer == null
                      ? Icons.bedtime_outlined
                      : Icons.bedtime),
                  label: Text(_sleepLabel(l10n, c)),
                ),
              ],
            ),
          ];
          final adjust = <Widget>[
            if (effect.followsSong) ...[
              SongOptions(song: c.song),
              const SizedBox(height: 16),
            ],
            _ControlSlider(
              label: l10n.brightness,
              value: controls.brightness,
              onChanged: (v) => c.setControls(controls.copyWith(brightness: v)),
            ),
            _ControlSlider(
              label: l10n.intensity,
              value: controls.intensity,
              onChanged: (v) => c.setControls(controls.copyWith(intensity: v)),
            ),
            if (effect.usesMicrophone)
              _ControlSlider(
                label: l10n.sensitivity,
                value: c.sensitivity,
                min: 0.5,
                max: 2.5,
                onChanged: c.setSensitivity,
              )
            // A show keeps the tempo of its music.
            else if (effect.kind != EffectKind.show)
              _ControlSlider(
                label: l10n.speed,
                value: controls.speed,
                min: 0.25,
                max: 3,
                onChanged: (v) => c.setControls(controls.copyWith(speed: v)),
              ),
            if (!soundscapeOf(effect).isSilent) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(preferences.soundOn
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined),
                title: Text(l10n.sound),
                subtitle: Text(effect.kind == EffectKind.show
                    ? l10n.soundDescriptionShow
                    : l10n.soundDescription),
                value: preferences.soundOn,
                onChanged: preferences.setSoundOn,
              ),
              if (preferences.soundOn)
                _ControlSlider(
                  label: l10n.volume,
                  value: preferences.soundVolume,
                  onChanged: preferences.setSoundVolume,
                ),
            ],
            if (narration.isNotEmpty)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.auto_stories_outlined),
                title: Text(l10n.readAlong),
                subtitle: Text(l10n.readAlongDescription),
                value: preferences.readAlong,
                onChanged: preferences.setReadAlong,
              ),
            if (narration.isNotEmpty)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.record_voice_over_outlined),
                title: Text(l10n.readAloud),
                subtitle: Text(l10n.readAloudDescription),
                value: preferences.readAloud,
                onChanged: preferences.setReadAloud,
              ),
            if (narration.isNotEmpty &&
                narrationLeads(effect) &&
                storyNarration.containsKey(effect.id))
              const SecondLanguageTile(contentPadding: EdgeInsets.zero),
            if (AppScope.of(context).voices case final voices?)
              if (VoiceRecordingScreen.linesOf(
                      effect, l10n, AppScope.of(context).library)
                  case final lines when lines.isNotEmpty)
                ListenableBuilder(
                  listenable: voices,
                  builder: (context, _) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mic_none),
                    title: Text(l10n.recordVoices),
                    subtitle: Text(voices.hasAny(effect.id)
                        ? l10n.recordedLines(
                            voices.countOf(effect.id, lines), lines.length)
                        : l10n.familyVoicesSubtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => VoiceRecordingScreen(
                            storyId: effect.id, lines: lines),
                      ),
                    ),
                  ),
                ),
          ];
          final panel = Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: adjust,
              ),
            ),
          );
          if (context.isWide) {
            return ListView(
              padding: context.pageInsets(maxWidth: 1100),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(Look.cardRadius),
                            child: SizedBox(height: 340, child: picture),
                          ),
                          const SizedBox(height: 16),
                          ...head,
                          ...live,
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...where,
                          ...transport,
                          ...more,
                          const SizedBox(height: 20),
                          panel,
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          }
          // Lower with very large text, to leave Play in sight.
          final large = MediaQuery.textScalerOf(context).scale(10) > 15;
          final pictureHeight = math.min(
              330.0, MediaQuery.sizeOf(context).height * (large ? 0.3 : 0.44));
          return CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Look.night,
                expandedHeight: pictureHeight,
                // The name is below the picture until it scrolls away.
                title: ValueListenableBuilder(
                  valueListenable: _pictureGone,
                  builder: (context, gone, _) =>
                      gone ? Text(name) : const SizedBox.shrink(),
                ),
                actions: actions,
                flexibleSpace: FlexibleSpaceBar(background: picture),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                sliver: SliverList.list(
                  children: [
                    ...head,
                    ...live,
                    ...transport,
                    const SizedBox(height: 18),
                    // Right below: where it plays, or that it only shows here.
                    ...where,
                    ...more,
                    const SizedBox(height: 20),
                    panel,
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// When the bridge should play the effect.
class _ScheduleChoice {
  const _ScheduleChoice({
    required this.name,
    required this.start,
    required this.days,
    this.stop,
  });

  final String name;
  final TimeOfDay start;
  final List<int> days;
  final TimeOfDay? stop;
}

class _ScheduleDialog extends StatefulWidget {
  const _ScheduleDialog({required this.initialName});

  final String initialName;

  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  TimeOfDay _start = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay? _stop;
  final _days = <int>{0, 1, 2, 3, 4, 5, 6};

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<TimeOfDay?> _pick(TimeOfDay initial) =>
      showTimePicker(context: context, initialTime: initial);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final stop = _stop;
    return AlertDialog(
      title: Text(l10n.scheduleTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.scheduleDescription, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            maxLength: HueEffectSchedule.maxName,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.name,
            ),
          ),
          TimeTile(
            icon: Icons.schedule,
            title: l10n.scheduleStartAt,
            time: _start,
            onTap: () async {
              final picked = await _pick(_start);
              if (picked != null) {
                setState(() => _start = picked);
              }
            },
          ),
          Text(l10n.routineDays, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var d = 0; d < 7; d++)
                FilterChip(
                  label: Text(weekdayName(context, d)),
                  selected: _days.contains(d),
                  onSelected: (on) => setState(
                    () => on ? _days.add(d) : _days.remove(d),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            describeDays(context, (_days.toList()..sort())),
            style: theme.textTheme.bodySmall,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.scheduleStop),
            value: stop != null,
            onChanged: (on) => setState(() => _stop = on
                ? TimeOfDay(hour: (_start.hour + 2) % 24, minute: _start.minute)
                : null),
          ),
          if (stop != null)
            TimeTile(
              icon: Icons.power_settings_new,
              title: l10n.scheduleStopAt,
              time: stop,
              onTap: () async {
                final picked = await _pick(stop);
                if (picked != null) {
                  setState(() => _stop = picked);
                }
              },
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
              : () => Navigator.of(context).pop(_ScheduleChoice(
                    name: _name.text.trim(),
                    start: _start,
                    days: _days.toList()..sort(),
                    stop: _stop,
                  )),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// TV Sync: the camera picture with the part that is read, the colours
/// it finds left to right, and how to aim; a hint before it plays.
class _TvSyncPanel extends StatelessWidget {
  const _TvSyncPanel({required this.tv, required this.player});

  final TvSyncController? tv;
  final EffectPlayer? player;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tv = this.tv;
    final player = this.player;
    final preview = tv?.buildPreview();
    if (tv == null || player == null || !tv.isWatching) {
      return Row(
        children: [
          const Icon(Icons.videocam_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l10n.tvSyncHint, style: theme.textTheme.bodySmall),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview != null)
          Semantics(
            label: l10n.tvSyncPreview,
            image: true,
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 200,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      preview,
                      // The middle of the picture is what counts.
                      Positioned.fill(
                        child: FractionallySizedBox(
                          widthFactor: 0.7,
                          heightFactor: 0.7,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border:
                                  Border.all(color: Colors.white70, width: 2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        // The colours found, left to right, at the player's pace.
        ExcludeSemantics(
          child: StreamBuilder<List<LightFrame>>(
            stream: player.frames,
            builder: (context, _) {
              final colors = tv.colors;
              if (colors == null) {
                return const SizedBox(height: 16);
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 16,
                  child: Row(
                    children: [
                      for (var i = 0; i < colors.zones; i++)
                        Expanded(
                          child: ColoredBox(
                            color: LightFrame(
                              colors.colors[i],
                              colors.levels[i],
                            ).toDisplayColor(),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(l10n.tvSyncAim, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Ticks for the rooms and zones that should play together.
class _SeveralRoomsDialog extends StatefulWidget {
  const _SeveralRoomsDialog({required this.groups, required this.selected});

  final List<HueGroup> groups;
  final Set<String> selected;

  @override
  State<_SeveralRoomsDialog> createState() => _SeveralRoomsDialogState();
}

class _SeveralRoomsDialogState extends State<_SeveralRoomsDialog> {
  late final Set<String> _chosen = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.severalRooms),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final group in widget.groups)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(group.name),
              subtitle: Text(l10n.lightCount(group.lightIds.length)),
              value: _chosen.contains(group.id),
              onChanged: (on) => setState(() {
                on ?? false ? _chosen.add(group.id) : _chosen.remove(group.id);
              }),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.of(context).pop([
                    for (final g in widget.groups)
                      if (_chosen.contains(g.id)) g.id,
                  ]),
          child: Text(l10n.done),
        ),
      ],
    );
  }
}

/// Asks for the name of a new Hue scene (the bridge keeps at most 32
/// characters).
class _SceneNameDialog extends StatefulWidget {
  const _SceneNameDialog({required this.initial, required this.canMove});

  final String initial;

  /// The effect can be saved as a scene that keeps moving.
  final bool canMove;

  @override
  State<_SceneNameDialog> createState() => _SceneNameDialogState();
}

class _SceneNameDialogState extends State<_SceneNameDialog> {
  late final _name = TextEditingController(
    text: widget.initial.length > HueBridgeClient.maxSceneNameLength
        ? widget.initial.substring(0, HueBridgeClient.maxSceneNameLength)
        : widget.initial,
  );

  late bool _moving = widget.canMove;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.saveAsHueScene),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.saveAsHueSceneDescription),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: HueBridgeClient.maxSceneNameLength,
            decoration: InputDecoration(
              labelText: l10n.name,
            ),
            onSubmitted: (value) => Navigator.of(context).pop((value, _moving)),
          ),
          if (widget.canMove)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.sceneKeepsMoving),
              subtitle: Text(l10n.sceneKeepsMovingDescription),
              value: _moving,
              onChanged: (value) => setState(() => _moving = value),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((_name.text, _moving)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// A short note above the lamps (what else plays, the playlist).
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            if (action case final action?)
              action
            else
              const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

/// A colour variant: a swatch of its palette and its name.
class _VariantChip extends StatelessWidget {
  const _VariantChip({
    required this.label,
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<Color> colors;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: colors.length > 1
                ? [...colors, colors.first]
                : [...colors, ...colors],
          ),
        ),
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

/// The one-time warning before the first effect with lightning or beats.
/// Returns false when the user has not answered (nothing should play);
/// true at once when the warning was already shown.
Future<bool> confirmFlashingLights(BuildContext context) async {
  final preferences = AppScope.of(context).preferences;
  if (preferences.flashWarningShown) {
    return true;
  }
  final soften = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _FlashWarningDialog(),
  );
  if (soften == null) {
    return false;
  }
  unawaited(preferences.setFlashWarningShown(true));
  if (soften) {
    unawaited(preferences.setSoftFlashes(true));
  }
  return true;
}

/// Shown once before the first effect with lightning or beats.
class _FlashWarningDialog extends StatelessWidget {
  const _FlashWarningDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      icon: const Icon(Icons.flash_on_outlined),
      title: Text(l10n.photosensitivityTitle),
      content: Text(l10n.photosensitivityBody),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.healthDoNotPlay),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.continueAction),
        ),
        // The gentler choice stands out.
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.softenFlashes),
        ),
      ],
    );
  }
}

/// Live bass / mid / treble levels, a beat light and the tempo.
class _MusicMeter extends StatelessWidget {
  const _MusicMeter({
    required this.player,
    required this.music,
    required this.source,
  });

  final EffectPlayer? player;
  final MusicSyncController? music;
  final MusicSource source;

  @override
  Widget build(BuildContext context) {
    final player = this.player;
    final music = this.music;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final phoneAudio = source == MusicSource.phoneAudio;
    if (player == null || music == null || !music.isListening) {
      return Row(
        children: [
          Icon(phoneAudio ? Icons.phone_android : Icons.mic_none, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              phoneAudio ? l10n.musicSyncHintPhoneAudio : l10n.musicSyncHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      );
    }
    // Repaint with the player's frames, which already run at tick rate.
    return StreamBuilder<List<LightFrame>>(
      stream: player.frames,
      builder: (context, _) {
        final f = music.features;
        final onBeat = f.secondsSinceBeat < 0.12;
        return Row(
          children: [
            Icon(
              phoneAudio ? Icons.phone_android : Icons.mic,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            for (final (label, value) in [
              (l10n.bass, f.bass),
              (l10n.mid, f.mid),
              (l10n.treble, f.treble),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.labelSmall),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: value,
                        semanticsLabel: label,
                        semanticsValue: '${(value * 100).round()}%',
                      ),
                    ],
                  ),
                ),
              ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onBeat
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 64,
              child: Text(
                f.bpm == null ? l10n.listening : l10n.bpm(f.bpm!.round()),
                style: theme.textTheme.labelMedium,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.effectId});

  final String effectId;

  @override
  Widget build(BuildContext context) {
    final preferences = AppScope.of(context).preferences;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final favorite = preferences.isFavorite(effectId);
        final l10n = context.l10n;
        return IconButton(
          tooltip: favorite ? l10n.removeFromFavorites : l10n.addToFavorites,
          icon: Icon(favorite ? Icons.star : Icons.star_border),
          onPressed: () => preferences.toggleFavorite(effectId),
        );
      },
    );
  }
}

class _TargetLabel extends StatelessWidget {
  const _TargetLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// The picture of the effect in the room: while it plays, the lamps stand in
/// front of it and light it with what they really show.
class _LitPicture extends StatelessWidget {
  const _LitPicture({
    required this.effect,
    required this.colors,
    required this.lit,
    required this.player,
    required this.names,
  });

  final LightingEffect effect;

  /// Of the variant chosen.
  final List<Color>? colors;
  final bool lit;
  final EffectPlayer? player;
  final List<String> names;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(child: LightArt(effect, colors: colors)),
          // Down to the page, and up to the buttons.
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Look.night.withValues(alpha: lit ? 0.72 : 0.5),
                  Look.night.withValues(alpha: lit ? 0.55 : 0),
                  Look.night.withValues(alpha: lit ? 0.6 : 0.1),
                  Look.night,
                ],
                stops: const [0, 0.34, 0.68, 1],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: 0,
            child: _LampPreview(player: player, names: names),
          ),
        ],
      );
}

class _LampPreview extends StatelessWidget {
  const _LampPreview({required this.player, required this.names});

  final EffectPlayer? player;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final player = this.player;
    // One description for screen readers instead of a light per lamp,
    // which would change many times a second.
    return Semantics(
      container: true,
      label: context.l10n.lampPreview(names.length, names.join(', ')),
      excludeSemantics: true,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: player == null
                  ? _lamps(const [])
                  : StreamBuilder<List<LightFrame>>(
                      stream: player.frames,
                      initialData: player.currentFrames,
                      builder: (context, snapshot) =>
                          _lamps(snapshot.data ?? const []),
                    ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _names(context)),
        ],
      ),
    );
  }

  Widget _lamps(List<LightFrame> frames) => CustomPaint(
        size: Size.infinite,
        painter: LampRowPainter(
          frames.length == names.length
              ? frames
              : List.filled(names.length, LightFrame.off),
          floor: 34,
        ),
      );

  /// Under each lamp its name, when there is room for it.
  Widget _names(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxWidth / math.max(1, names.length);
          if (room < 54) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                for (final name in names)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: Look.paper),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
}

class _ControlSlider extends StatelessWidget {
  const _ControlSlider({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(88),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
            semanticFormatterCallback: (v) =>
                '$label ${(100 * (v - min) / (max - min)).round()}%',
          ),
        ),
      ],
    );
  }
}
