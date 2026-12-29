import 'dart:async';
import 'dart:math' as math;

import '../effects/engine/gradient_light_output.dart';
import '../effects/engine/held_frames.dart';
import '../effects/engine/light_frame.dart';
import '../effects/engine/light_output.dart';
import 'ble_radio.dart';
import 'lamp.dart';

/// One lamp while an effect plays on it.
class _Player {
  _Player(this.lamp, this.link);

  Lamp lamp;
  LampLink link;

  /// As it was before; null until it has said so.
  LampState? before;
  Future<LampState>? _meeting;
  Future<void>? _preparing;
  bool _ready = false;

  /// The phone's Bluetooth could not be used the last time.
  BleState? closed;
  int failures = 0;
  DateTime? lookedForAt;

  /// How many times in a row it was looked for in vain.
  int searches = 0;
  late final LightOutput output;
  late final held = HeldFrames(output);
  final segments = <String, Map<String, LightFrame>>{};

  /// Asks what it shows before anything changes it.
  Future<LampState> meet() => switch (before) {
        final before? => Future.value(before),
        // Asked once at a time: an answer that comes late must not take the
        // effect's colours for the lamp's own.
        null => _meeting ??= () async {
            try {
              closed = null;
              return before = await link.state();
            } on BluetoothClosed catch (error) {
              closed = error.state;
              rethrow;
            } finally {
              _meeting = null;
            }
          }(),
      };

  Future<void> prepare() => _ready
      ? Future.value()
      : _preparing ??= () async {
          try {
            await meet();
            await link.begin();
            _ready = true;
          } finally {
            _preparing = null;
          }
        }();

  void startOver() => _ready = false;

  /// Whether it plays, and is waited for by the others.
  bool get isHere => before != null && failures == 0;
}

/// The lamps with no bridge an effect plays on, from before it starts
/// until they are as they were. Each has a budget of commands of its own,
/// since no bridge stands between them and the phone.
///
/// A lamp that does not answer (switched off at the wall) holds up nobody:
/// it is tried again now and then, looked for at a new address, and joins
/// in when it is back.
class LampSession implements LightOutput {
  LampSession({
    required List<Lamp> lamps,
    required LampLink Function(Lamp lamp) link,
    Future<Lamp?> Function(Lamp lamp)? locate,
    void Function()? onClosed,
    DateTime Function()? clock,
  })  : _link = link,
        _locate = locate,
        _onClosed = onClosed,
        _clock = clock ?? DateTime.now,
        _players = [for (final lamp in lamps) _Player(lamp, link(lamp))] {
    for (final player in _players) {
      player.output = GradientLightOutput(
        RateLimitedLightOutput(
          commandsPerSecond: 10,
          burst: 3,
          reserve: 1,
          // Over Bluetooth a lamp takes one command at a time: the next is
          // the newest there is when its turn comes.
          maxInFlight: player.lamp.isBluetooth ? 1 : 2,
          lampDelay: const Duration(milliseconds: 15),
          // One that was off at the wall comes back with a light of its own,
          // and nobody says so.
          refresh: const Duration(seconds: 8),
          closeTimeout: const Duration(seconds: 2),
          send: (id, frame, transition) => _send(player, frame, transition),
          clock: clock,
        ),
        player.segments,
      );
    }
  }

  final List<_Player> _players;
  final LampLink Function(Lamp lamp) _link;

  /// Finds a lamp again that has got another address.
  final Future<Lamp?> Function(Lamp lamp)? _locate;
  final void Function()? _onClosed;
  final DateTime Function() _clock;
  bool _closed = false;

  /// Looking for a lamp asks the whole network: one that is off at the
  /// wall is looked for less and less.
  static Duration _lookAgain(int searches) =>
      Duration(minutes: math.min(1 << math.min(searches, 4), 15));

  List<Lamp> get lamps => [for (final player in _players) player.lamp];

  List<String> get slots => [for (final lamp in lamps) ...lamp.slots];

  List<String> get slotNames => [for (final lamp in lamps) ...lamp.slotNames];

  /// Why the lamps with Bluetooth do not answer, when it is because the
  /// phone's own cannot be used.
  BleState? get bluetoothClosed =>
      _players.map((player) => player.closed).nonNulls.firstOrNull;

  /// What each slot showed before, as far as it is known.
  List<LightFrame> get before => [
        for (final player in _players)
          for (var i = 0; i < player.lamp.zones; i++)
            player.before?.shown ?? LightFrame.off,
      ];

  /// Asks every lamp what it shows, for at most [within]; how many have
  /// answered.
  Future<int> meet(
      {Duration within = const Duration(milliseconds: 700)}) async {
    await Future.wait([
      for (final player in _players)
        player.meet().then((_) {}, onError: (Object _) {}),
    ]).timeout(within, onTimeout: () => const []);
    return _players.where((p) => p.before != null).length;
  }

  /// Looks for the lamps that have not answered at other addresses, waits
  /// for the first of those on Bluetooth (getting hold of one takes a few
  /// seconds), and asks them all again; how many have answered in all.
  Future<int> seek({Duration? nearby}) async {
    // Each has its turn, and one that is not there takes five seconds.
    final turns = _players.where((p) => p.lamp.isBluetooth).length;
    await Future.wait([
      _firstNearby().timeout(nearby ?? Duration(seconds: 10 + 5 * turns),
          onTimeout: () {}),
      for (final player in _players)
        if (player.before == null) _seek(player),
    ]);
    return meet();
  }

  Future<void> _firstNearby() {
    final waiting = [
      for (final player in _players)
        if (player.before == null && player.lamp.isBluetooth) player,
    ];
    if (waiting.isEmpty) {
      return Future.value();
    }
    final first = Completer<void>();
    var left = waiting.length;
    void done({required bool met}) {
      left--;
      if ((met || left == 0) && !first.isCompleted) {
        first.complete();
      }
    }

    for (final player in waiting) {
      player.meet().then((_) => done(met: true),
          onError: (Object _) => done(met: false));
    }
    return first.future;
  }

  Future<void> _seek(_Player player) async {
    final now = _clock();
    final last = player.lookedForAt;
    if (_locate == null ||
        (last != null &&
            now.difference(last) < _lookAgain(player.searches - 1))) {
      return;
    }
    player
      ..lookedForAt = now
      ..searches += 1;
    try {
      final found = await _locate(player.lamp);
      if (found == null ||
          _closed ||
          found.host == player.lamp.host && found.port == player.lamp.port) {
        return;
      }
      player.link.close();
      player
        ..lamp = found
        ..link = _link(found)
        ..startOver();
    } on Object {
      // Not found this time.
    }
  }

  Future<void> _send(
      _Player player, LightFrame frame, Duration transition) async {
    try {
      await player.prepare();
      final parts = player.segments[player.lamp.id];
      await player.link.show([
        if (parts == null || parts.isEmpty)
          frame
        else
          for (final slot in player.lamp.slots) parts[slot] ?? frame,
      ], transition);
      player
        ..failures = 0
        ..searches = 0;
    } on Object {
      // Off and on again, it must be readied anew.
      if (++player.failures >= 3) {
        player.startOver();
        unawaited(_seek(player));
      }
      rethrow;
    }
  }

  /// How long other lights that play along take to show what they are told.
  Duration alongside = Duration.zero;

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {
    if (_closed) {
      return;
    }
    final own = latency;
    final slowest = own > alongside ? own : alongside;
    for (final player in _players) {
      player.held.update({
        for (final slot in player.lamp.slots)
          if (frames[slot] case final frame?) slot: frame,
      }, tick, slowest);
    }
  }

  /// The slowest lamp's, of those that are here.
  @override
  Duration get latency {
    var slowest = Duration.zero;
    for (final player in _players) {
      if (player.isHere && player.output.latency > slowest) {
        slowest = player.output.latency;
      }
    }
    return slowest;
  }

  @override
  Future<void> close() async {
    _closed = true;
    await Future.wait([for (final player in _players) player.output.close()]);
  }

  /// Puts the lamps back as they were, or switches them off, once [close]d;
  /// each at the same time, and none waits for one that is gone. No longer
  /// than [within], since the next effect waits for it.
  Future<void> putBack(
      {bool off = false, Duration within = const Duration(seconds: 4)}) async {
    Future<void> end(_Player player, LampState before) async {
      for (var tries = 2; tries > 0; tries--) {
        try {
          return await (off ? player.link.off() : player.link.putBack(before));
        } on Object {
          // Best effort, as for the Hue lights: once more, in case it was a
          // hiccup.
        }
      }
    }

    await Future.wait([
      for (final player in _players)
        if (player.before case final before?) end(player, before),
    ]).then((_) {}).timeout(within, onTimeout: () {});
  }

  /// Lets go of the lamps, however they look.
  void letGo() {
    _closed = true;
    for (final player in _players) {
      player.link.close();
    }
    _onClosed?.call();
  }
}

/// The Hue lights of a room and the [lamps] with no bridge in it, as one.
class JoinedLightOutput implements LightOutput {
  JoinedLightOutput(this.hue, this.lamps);

  final LightOutput hue;
  final LampSession lamps;
  late final _held = HeldFrames(hue);

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {
    final others = <String, LightFrame>{};
    final own = <String, LightFrame>{};
    frames.forEach((slot, frame) =>
        (slot.startsWith(Lamp.slotPrefix) ? others : own)[slot] = frame);
    _held.update(own, tick, latency);
    lamps
      ..alongside = hue.latency
      ..update(others, tick);
  }

  /// The slowest one's: the others wait for it.
  @override
  Duration get latency {
    final others = lamps.latency;
    return others > hue.latency ? others : hue.latency;
  }

  @override
  Future<void> close() async {
    try {
      await hue.close();
    } finally {
      await lamps.close();
    }
  }
}
