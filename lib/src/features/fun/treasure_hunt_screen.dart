import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../../core/hue/hue_buttons.dart';
import '../../core/hue/hue_house.dart';
import '../../core/hue/hue_models.dart';
import '../../core/problems.dart';
import '../../core/speech/speaker.dart';
import '../common/announced.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../bridge/bridge_controller.dart';
import '../effects/playback_controller.dart';
import 'treasure_hunt.dart';

/// The treasure hunt: rooms chosen in order, a riddle read aloud for each,
/// the room lit as a hint, found with a tap, its sensor or a sticker, then
/// the box to open, if there is one, the golden treasure and a star.
class TreasureHuntScreen extends StatefulWidget {
  const TreasureHuntScreen({this.motion, this.sensors, this.rooms, super.key});

  /// Rooms instead of the bridge's (tests).
  final List<HueGroup>? rooms;

  /// Someone going by, instead of the bridge's events (tests).
  final Stream<HueMotionEvent> Function()? motion;

  /// Sensors instead of the bridge's (tests).
  final List<HueMotionSensor>? sensors;

  static String riddle(AppLocalizations l10n, HueGroup room) =>
      switch (TreasureHunt.kindOf(room.archetype)) {
        RoomKind.living => l10n.riddleLiving,
        RoomKind.kitchen => l10n.riddleKitchen,
        RoomKind.dining => l10n.riddleDining,
        RoomKind.bedroom => l10n.riddleBedroom,
        RoomKind.kids => l10n.riddleKids,
        RoomKind.bathroom => l10n.riddleBathroom,
        RoomKind.office => l10n.riddleOffice,
        RoomKind.hallway => l10n.riddleHallway,
        RoomKind.garden => l10n.riddleGarden,
        RoomKind.other => l10n.riddleOther(room.name),
      };

  @override
  State<TreasureHuntScreen> createState() => _TreasureHuntScreenState();
}

class _TreasureHuntScreenState extends State<TreasureHuntScreen> {
  final _chosen = <HueGroup>[];
  var _sensors = const <HueMotionSensor>[];

  /// The contact sensor on the box with the treasure, if there is one.
  String? _chest;

  /// Every room is found; the box is still to be opened.
  bool _atChest = false;

  /// The clue being looked for; null before the start, the number of
  /// rooms once the treasure is found.
  int? _step;
  StreamSubscription<HueMotionEvent>? _motion;
  StreamSubscription<void>? _stickers;

  @override
  void initState() {
    super.initState();
    _stickers = TreasureHunt.stickerTaps.listen((_) => _found());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSensors());
  }

  @override
  void dispose() {
    unawaited(_motion?.cancel());
    unawaited(_stickers?.cancel());
    _retry?.cancel();
    _pause?.cancel();
    unawaited(_ended?.cancel());
    unawaited(_putBack());
    super.dispose();
  }

  Future<void> _loadSensors() async {
    final client = AppScope.of(context).bridge.client;
    final sensors = widget.sensors ??
        (client == null
            ? const <HueMotionSensor>[]
            : await client
                .fetchPassageSensors()
                .catchError((Object _) => <HueMotionSensor>[]));
    if (mounted) {
      setState(() => _sensors = sensors);
    }
  }

  void _say(String text) {
    final scope = AppScope.of(context);
    if (!scope.preferences.soundOn) {
      return;
    }
    final language =
        speechLanguage(Localizations.localeOf(context).languageCode);
    unawaited(() async {
      await scope.speaker.stop();
      await scope.speaker.speak(text, language, style: SpeechStyle.story);
    }());
  }

  /// How the rooms were before the hunt.
  Map<String, HueLightCommand> _before = const {};
  late PlaybackController _playback;
  late BridgeController _bridge;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playback = AppScope.of(context).playback;
    _bridge = AppScope.of(context).bridge;
  }

  /// Who goes away leaves the house as it was: no green kitchen, and no
  /// gold bedroom at night.
  Future<void> _putBack() async {
    final before = _before;
    _before = const {};
    if (before.isEmpty) {
      return;
    }
    // Not while the page is being taken down: stopping redraws whatever
    // listens to the player.
    await Future<void>.value();
    if (TreasureHunt.isTreasure(_playback.effect) &&
        _playback.status != PlaybackStatus.idle) {
      await _playback.stop();
    }
    await _playback.settled;
    final client = _bridge.client;
    if (client != null) {
      await restoreLights(client, before, settle: Duration.zero);
    }
  }

  Future<void> _light(HueGroup room, String color) async {
    final client = AppScope.of(context).bridge.client;
    final grouped = room.groupedLightId;
    if (client == null || grouped == null) {
      return;
    }
    try {
      await client.setGroupedLight(
          grouped,
          HueLightCommand.fromColor(LightColor.fromHex(color), 1,
              transition: const Duration(milliseconds: 400)));
    } on Object catch (error) {
      noteProblem('Treasure hunt', error);
    }
  }

  void _ask(int step, {String before = ''}) {
    final l10n = context.l10n;
    _breathe();
    setState(() {
      _step = step;
      _atChest = false;
    });
    _say('$before${TreasureHuntScreen.riddle(l10n, _chosen[step])}'.trim());
    _listen();
  }

  var _starting = false;

  Future<void> _start() async {
    if (_starting) {
      return;
    }
    _starting = true;
    try {
      await _begin();
    } finally {
      _starting = false;
    }
  }

  Future<void> _begin() async {
    final playback = _playback;
    if (playback.status != PlaybackStatus.idle) {
      await playback.stop();
    }
    await playback.settled;
    await _bridge.refresh();
    if (!mounted) {
      return;
    }
    final lights = _bridge.home?.lights ?? const <String, HueLight>{};
    _before = {
      for (final room in _chosen)
        for (final id in room.lightIds)
          if (lights[id] case final light?) id: light.restoreCommand,
      // Another hunt after the first: what they were before both.
      ..._before,
    };
    _ask(0);
  }

  /// Just asked: who opens the door, the sensor and the finger on "Found"
  /// would each count for a room.
  Timer? _pause;
  static const _between = Duration(seconds: 2);

  void _breathe() {
    _pause?.cancel();
    _pause = Timer(_between, () => setState(() => _pause = null));
  }

  Timer? _retry;
  StreamSubscription<PlaybackNotice>? _ended;

  /// Watches the sensor named after the room being looked for, or the one
  /// on the box.
  void _listen() {
    _retry?.cancel();
    unawaited(_motion?.cancel());
    _motion = null;
    final step = _step;
    if (step == null || step >= _chosen.length) {
      return;
    }
    final sensor = _atChest
        ? _chest
        : TreasureHunt.sensorIn(_chosen[step].name, _sensors, chest: _chest);
    if (sensor == null) {
      return;
    }
    final client = AppScope.of(context).bridge.client;
    final events = widget.motion?.call() ?? client?.passageEvents();
    void again() {
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 5), _listen);
    }

    _motion = events?.listen(
      (event) {
        if (event.motion && event.sensorId == sensor) {
          unawaited(_found());
        }
      },
      onError: (Object _) => again(),
      onDone: again,
    );
  }

  Future<void> _found() async {
    final step = _step;
    if (step == null || step >= _chosen.length || !mounted || _pause != null) {
      return;
    }
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    unawaited(HapticFeedback.heavyImpact());
    if (!_atChest) {
      unawaited(_light(_chosen[step], TreasureHunt.found));
      if (step + 1 < _chosen.length) {
        _ask(step + 1, before: '${l10n.treasureWellDone} ');
        return;
      }
      if (_chest != null) {
        _breathe();
        setState(() => _atChest = true);
        _say(l10n.treasureOpenChest);
        _listen();
        return;
      }
    }
    unawaited(_motion?.cancel());
    _motion = null;
    _retry?.cancel();
    setState(() => _step = _chosen.length);
    _say(l10n.treasureTreasure);
    final today = scope.clock();
    scope.preferences.earnStar('${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}:treasure');
    scope.preferences.earnSticker('treasureHunt');
    final playback = scope.playback;
    playback.setSleepTimer(null);
    unawaited(_ended?.cancel());
    _ended = playback.notices.listen((notice) {
      // The gold is over: the rooms as they were, for who stays here too.
      if (notice.kind == PlaybackNoticeKind.finished &&
          TreasureHunt.isTreasure(playback.effect)) {
        unawaited(_putBack());
      }
    });
    await playback.switchEffect(TreasureHunt.treasure(l10n.treasureHunt),
        crossfade: PlaybackController.answer);
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    final step = _step;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.treasureHunt)),
      body: scope.bridge.client == null || scope.bridge.home == null
          ? Center(child: Text(l10n.noBridgeConnected))
          : step == null
              ? _setup(context)
              : step >= _chosen.length
                  ? _treasure(context)
                  : _clue(context, step),
    );
  }

  Widget _setup(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final rooms = widget.rooms ??
        AppScope.of(context).bridge.home?.rooms ??
        const <HueGroup>[];
    return ListView(
      padding: context.pageInsets(),
      children: [
        const PageBanner(LightMotif.island,
            [Color(0xFFFFC46B), Color(0xFF3FD0C9), Color(0xFFFF8A5C)]),
        Text(l10n.treasureHuntDescription, style: theme.textTheme.bodyMedium),
        HealthNote(l10n.healthNoteDark),
        const SizedBox(height: 16),
        Text(l10n.treasureRooms, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final room in rooms)
              FilterChip(
                avatar: _chosen.contains(room)
                    ? CircleAvatar(
                        child: Text('${_chosen.indexOf(room) + 1}'),
                      )
                    : null,
                showCheckmark: false,
                label: Text(room.name),
                selected: _chosen.contains(room),
                onSelected: (on) => setState(() {
                  if (!on) {
                    _chosen.remove(room);
                  } else if (_chosen.length < TreasureHunt.maxSteps) {
                    _chosen.add(room);
                  }
                }),
              ),
          ],
        ),
        if (_sensors.any((s) => s.isContact)) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<String?>(
            initialValue: _chest,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.treasureChest,
              helperText: l10n.treasureChestHint,
              helperMaxLines: 3,
            ),
            items: [
              DropdownMenuItem(child: Text(l10n.treasureChestNone)),
              for (final sensor in _sensors)
                if (sensor.isContact)
                  DropdownMenuItem(value: sensor.id, child: Text(sensor.name)),
            ],
            onChanged: (id) => setState(() => _chest = id),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed:
              _chosen.length >= TreasureHunt.minSteps ? () => _start() : null,
          icon: const Icon(Icons.explore_outlined),
          label: Text(l10n.treasureStart),
        ),
      ],
    );
  }

  Widget _clue(BuildContext context, int step) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final room = _chosen[step];
    final riddle = _atChest
        ? l10n.treasureOpenChest
        : TreasureHuntScreen.riddle(l10n, room);
    return ListView(
      padding: context.pageInsets(),
      children: [
        if (_atChest)
          const PageBanner(LightMotif.chest, Look.party, tall: true)
        else
          Text(l10n.treasureStep(step + 1, _chosen.length),
              textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Announced(
              spoken: AppScope.of(context).preferences.soundOn,
              child: Text(riddle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _say(riddle),
              icon: const Icon(Icons.replay),
              label: Text(l10n.treasureReadAgain),
            ),
            OutlinedButton.icon(
              onPressed: () => _light(room, TreasureHunt.gold),
              icon: const Icon(Icons.flashlight_on_outlined),
              label: Text(l10n.treasureHint),
            ),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
          onPressed: _pause == null ? _found : null,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(_atChest ? l10n.treasureOpened : l10n.treasureFound),
        ),
      ],
    );
  }

  Widget _treasure(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      padding: context.pageInsets(),
      children: [
        const PageBanner(LightMotif.treasure, Look.party, tall: true),
        Announced(
          spoken: AppScope.of(context).preferences.soundOn,
          child: Text(l10n.treasureTreasure,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _step = null),
            icon: const Icon(Icons.replay),
            label: Text(l10n.treasureStart),
          ),
        ),
      ],
    );
  }
}
