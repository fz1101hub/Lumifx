import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/color/light_color.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_contact.dart';
import '../../core/hue/hue_models.dart';
import '../../core/problems.dart';
import '../bridge/bridge_controller.dart';
import '../effects/playback_controller.dart';
import '../library/preferences_controller.dart';

/// Watches the doors and windows with a Hue contact sensor while LumiFX is
/// open and has something to do about them, or a screen shows them: a room
/// lights up as its door opens, and the lamps tell of one left open.
class DoorWatch extends ChangeNotifier {
  DoorWatch({
    required this.bridge,
    required this.preferences,
    required this.playback,
    this.clock = DateTime.now,
    this.onLeftOpen,
    this.retry = const Duration(seconds: 5),
  });

  final BridgeController bridge;
  final PreferencesController preferences;
  final PlaybackController playback;
  final DateTime Function() clock;

  /// A door has been open too long (to say so on screen).
  final void Function(HueContactSensor door)? onLeftOpen;

  /// The first wait before reconnecting; it grows with each failure.
  final Duration retry;

  /// The welcome: bright and warm.
  static const welcomeLight =
      HueLightCommand(on: true, brightness: 80, mirek: 370);
  static const amber = LightColor(1, 0.6, 0.1);

  final _doors = <String, HueContactSensor>{};
  final _leftOpen = <String>{};
  final _hushed = <String>{};

  /// By name; empty until the bridge has answered (see [isKnown]).
  List<HueContactSensor> get doors => List.unmodifiable(_doors.values);

  /// Those open now.
  List<HueContactSensor> get open => [
        for (final door in _doors.values)
          if (door.isOpen ?? false) door
      ];

  /// Whether [door] has been open too long, and nobody said they know.
  bool isLeftOpen(HueContactSensor door) =>
      _leftOpen.contains(door.id) && !_hushed.contains(door.id);

  /// The bridge has told which doors there are.
  bool get isKnown => _known;
  bool _known = false;
  String? _bridgeId;

  StreamSubscription<HueContactEvent>? _events;
  HueBridgeClient? _watching;
  Timer? _retryTimer;
  Timer? _due;
  int _failures = 0;

  /// When the connection now open was made, and how long one lasts to
  /// count as good.
  DateTime _since = DateTime(2000);
  static const _lasted = Duration(minutes: 1);
  int _looking = 0;
  bool _started = false;
  bool _paused = false;
  bool _disposed = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    bridge.addListener(_update);
    preferences.addListener(_update);
    _update();
  }

  /// A screen shows the doors, until [lookAway].
  void look() {
    _looking++;
    _update();
  }

  void lookAway() {
    _looking--;
    _update();
  }

  /// The app went to the background: the connection would be cut anyway.
  void pause() {
    _paused = true;
    _update();
  }

  void resume() {
    _paused = false;
    _update();
  }

  /// Asks the bridge again (a sensor may have been added).
  void refresh() {
    _close();
    _update();
  }

  /// Someone knows it is open: no more about it until it closes.
  void hush(HueContactSensor door) {
    _hushed.add(door.id);
    _tell();
  }

  @override
  void dispose() {
    _disposed = true;
    bridge.removeListener(_update);
    preferences.removeListener(_update);
    _close();
    super.dispose();
  }

  void _tell() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _update() {
    final client = bridge.client;
    if (!_started ||
        _disposed ||
        _paused ||
        client == null ||
        !bridge.isConnected ||
        (preferences.doorRules.isEmpty && _looking == 0)) {
      _close();
      return;
    }
    if (identical(client, _watching)) {
      // A rule may have changed.
      _checkOpen(fresh: !client.isRemote);
      return;
    }
    _close();
    final id = bridge.credentials?.bridge.id;
    if (id != _bridgeId) {
      // Another bridge has other doors; the same one is asked again.
      _bridgeId = id;
      _known = false;
      _doors.clear();
      _leftOpen.clear();
      _hushed.clear();
    }
    unawaited(_watch(client));
  }

  Future<void> _watch(HueBridgeClient client) async {
    _watching = client;
    _since = clock();
    // Listening first: nothing that happens while asking is missed. (Over
    // the internet there is nothing to listen to.)
    _events = client.isRemote
        ? null
        : client.contactEvents().listen(
              _onEvent,
              onError: (Object error) => _again(client, error),
              onDone: () => _again(client),
              cancelOnError: true,
            );
    try {
      final doors = await client.fetchContactSensors();
      if (!identical(client, _watching)) {
        return;
      }
      _doors
        ..clear()
        ..addAll({for (final door in doors) door.id: door});
      _known = true;
      _checkOpen();
      _tell();
      if (doors.isEmpty) {
        // Nothing to listen for.
        await _events?.cancel();
        _events = null;
      }
    } on Object catch (error) {
      if (identical(client, _watching)) {
        _again(client, error);
      }
    }
  }

  /// The stream ended or failed: again after a while, longer each time it
  /// fails in a row, asking anew what is open.
  void _again(HueBridgeClient client, [Object? error]) {
    if (!identical(client, _watching)) {
      return;
    }
    if (error != null) {
      noteProblem('Doors', error);
    }
    unawaited(_events?.cancel());
    _events = null;
    if (clock().difference(_since) > _lasted) {
      _failures = 0; // it had been well for a while
    }
    _failures++;
    _retryTimer?.cancel();
    _retryTimer = Timer(retry * math.min(_failures, 12), () {
      if (identical(client, _watching)) {
        unawaited(_watch(client));
      }
    });
  }

  void _close() {
    _retryTimer?.cancel();
    _due?.cancel();
    unawaited(_events?.cancel());
    _events = null;
    _watching = null;
  }

  void _onEvent(HueContactEvent event) {
    final door = _doors[event.sensorId];
    // One not known yet is about to be asked for.
    if (door == null || door.isOpen == event.isOpen) {
      return;
    }
    _doors[door.id] = door.changed(isOpen: event.isOpen, since: clock());
    final rule = preferences.doorRules[door.id];
    if (event.isOpen && rule != null && rule.welcomesAt(clock())) {
      unawaited(_welcome(rule.welcome!));
    }
    _checkOpen();
    _tell();
  }

  /// Lights the room, unless someone already has.
  Future<void> _welcome(String room) async {
    final client = _watching;
    final light = bridge.home?.groups
        .where((g) => g.id == room)
        .firstOrNull
        ?.groupedLightId;
    if (client == null || light == null) {
      return;
    }
    try {
      if (!(await client.fetchLitGroups()).contains(light)) {
        await client.setGroupedLight(light, welcomeLight);
      }
    } on Object catch (error) {
      noteProblem('Welcome light', error);
    }
  }

  /// Time to look at the doors again. Over the internet nothing says that
  /// one has closed: the bridge is asked first.
  Future<void> _look() async {
    final client = _watching;
    if (client != null && client.isRemote) {
      try {
        final doors = await client.fetchContactSensors();
        if (!identical(client, _watching)) {
          return;
        }
        _doors
          ..clear()
          ..addAll({for (final door in doors) door.id: door});
      } on Object catch (error) {
        noteProblem('Doors', error);
        if (identical(client, _watching)) {
          _due?.cancel();
          _due = Timer(const Duration(minutes: 1), _look);
        }
        return;
      }
      _tell();
    }
    _checkOpen();
  }

  /// Finds the doors open too long, and when to look again; at once when
  /// what is known of them is not [fresh].
  void _checkOpen({bool fresh = true}) {
    _due?.cancel();
    final now = clock();
    Duration? next;
    final tooLong = <HueContactSensor>[];
    for (final door in _doors.values) {
      if (door.isOpen != true) {
        _leftOpen.remove(door.id);
        _hushed.remove(door.id);
        continue;
      }
      final after = preferences.doorRules[door.id]?.warnAfter;
      if (after == null) {
        _leftOpen.remove(door.id);
        continue;
      }
      final left = after - now.difference(door.since ?? now);
      if (left > Duration.zero) {
        _leftOpen.remove(door.id);
        next = next == null || left < next ? left : next;
      } else if (!fresh && !_leftOpen.contains(door.id)) {
        next = Duration.zero;
      } else if (_leftOpen.add(door.id) && !_hushed.contains(door.id)) {
        tooLong.add(door);
      }
    }
    if (next != null) {
      _due = Timer(next + const Duration(milliseconds: 100), _look);
    }
    if (tooLong.isNotEmpty) {
      _tell();
      unawaited(_warn());
      tooLong.forEach(onLeftOpen ?? (_) {});
    }
  }

  /// The lamps that are on tell of it, once: an amber glow over what
  /// plays, or a slow blink. Where it is dark, someone may be asleep.
  Future<void> _warn() async {
    final client = _watching;
    if (playback.status == PlaybackStatus.playing) {
      playback.flash(amber, length: const Duration(milliseconds: 1800));
      return;
    }
    if (client == null) {
      return;
    }
    try {
      final lit = await client.fetchLitGroups();
      for (final room in bridge.home?.rooms ?? const <HueGroup>[]) {
        if (room.groupedLightId case final light? when lit.contains(light)) {
          await client.breathe(light);
        }
      }
    } on Object catch (error) {
      noteProblem('Door left open', error);
    }
  }
}
