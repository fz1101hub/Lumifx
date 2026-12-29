import 'dart:async';

import 'light_frame.dart';

/// Where rendered frames go: real Hue lights, a preview, a recording...
abstract interface class LightOutput {
  /// Receives the latest desired state per light id. Called on every player
  /// tick; implementations decide what is actually worth sending.
  void update(Map<String, LightFrame> frames, Duration tick);

  /// How long a frame takes from [update] to the lamps, as far as it is
  /// known: the player sends its frames this much ahead, so the light
  /// arrives with the word or the note it belongs to.
  Duration get latency;

  Future<void> close();
}

/// Discards frames; used when previewing effects without a bridge.
class NullLightOutput implements LightOutput {
  const NullLightOutput();

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {}

  @override
  Duration get latency => Duration.zero;

  @override
  Future<void> close() async {}
}

/// Sends frames through a per-light command function while respecting a
/// command budget, as needed by the Hue REST API (about 10 light commands
/// per second per bridge).
///
/// Each tick, the lights whose desired state differs most from what was last
/// sent (weighted by how long ago that was) get the available budget. Every
/// command uses the time since that light's previous command as its
/// transition, so lights glide between samples instead of stepping; a
/// sudden change (a flash, lightning, a key pressed) goes first and lands
/// at once, so the light answers when the word is said or the key tapped.
/// Slow drifts leave [reserve] commands unspent for that moment: a flash
/// on three or four lamps does not wait its turn behind them.
class RateLimitedLightOutput implements LightOutput {
  RateLimitedLightOutput({
    required this.send,
    this.commandsPerSecond = 10,
    this.burst = 4,
    this.reserve = 2,
    this.maxInFlight = 4,
    this.closeTimeout = const Duration(seconds: 3),
    this.lampDelay = const Duration(milliseconds: 40),
    this.refresh,
    this.onTrouble,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<void> Function(
    String lightId,
    LightFrame frame,
    Duration transition,
  ) send;
  final double commandsPerSecond;
  final double burst;

  /// Commands kept back from slow drifts, for the next sudden change.
  final double reserve;
  final int maxInFlight;

  /// The longest [close] waits for commands on their way: set beyond what
  /// [send] itself may take, a command can never land after the restore.
  final Duration closeTimeout;

  /// How often a light is told again what has not changed, if ever.
  final Duration? refresh;
  final DateTime Function() _clock;

  /// Told when no command has gone through for [troubleAfter] (and every
  /// [troubleAgain] from then on), and when one does again.
  final void Function(bool failing)? onTrouble;

  static const troubleAfter = Duration(seconds: 4);
  static const troubleAgain = Duration(seconds: 30);

  DateTime? _failingSince;
  DateTime? _toldAt;

  /// A light whose command failed is tried again after a wait that doubles
  /// each time, so a bridge in trouble is not flooded.
  static const _firstRetry = Duration(milliseconds: 250);
  static const _longestRetry = Duration(seconds: 5);
  final _retries = <String, ({Duration wait, DateTime at})>{};

  final _lastSent = <String, LightFrame>{};
  final _lastSentAt = <String, DateTime>{};
  final _pending = <Future<void>>{};

  /// A full burst to start with: the first frame goes out at once.
  late double _tokens = burst;
  int _inFlight = 0;
  bool _closed = false;

  /// How long the bridge takes to answer a command, averaged.
  Duration _roundTrip = const Duration(milliseconds: 60);

  /// From the answer to the light: from the Hue bridge to the lamp over
  /// Zigbee, unless said otherwise.
  final Duration lampDelay;

  /// A bridge slower than this is in trouble: aiming further ahead would
  /// put the light before its cause as soon as it recovers.
  static const _maxRoundTrip = Duration(milliseconds: 260);

  @override
  Duration get latency => _roundTrip + lampDelay;

  /// Smallest change worth a command.
  static const _threshold = 0.01;

  /// A change this big is sudden: sent first, with no transition.
  static const _sudden = 0.3;

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {
    if (_closed) {
      return;
    }
    _tokens = (_tokens + commandsPerSecond * tick.inMicroseconds / 1e6)
        .clamp(0, burst);
    final now = _clock();

    final candidates =
        <({String id, double score, bool sudden, bool urgent})>[];
    frames.forEach((id, frame) {
      if (_retries[id] case final retry? when now.isBefore(retry.at)) {
        return;
      }
      final previous = _lastSent[id];
      final difference = previous == null ? 1.0 : _difference(previous, frame);
      final sentAt = _lastSentAt[id];
      final stale = refresh != null &&
          sentAt != null &&
          now.difference(sentAt) >= refresh!;
      if (difference < _threshold && !stale) {
        return;
      }
      final age =
          sentAt == null ? 10.0 : now.difference(sentAt).inMicroseconds / 1e6;
      final sudden = previous != null && difference >= _sudden;
      candidates.add((
        id: id,
        score: difference * (0.5 + age) * (sudden ? 10 : 1),
        sudden: sudden,
        // The effect's first frame does not wait either.
        urgent: sudden || previous == null,
      ));
    });
    candidates.sort((a, b) => b.score.compareTo(a.score));

    for (final candidate in candidates) {
      if (_tokens < 1 || _inFlight >= maxInFlight) {
        break;
      }
      if (!candidate.urgent && _tokens < 1 + reserve) {
        continue;
      }
      _tokens -= 1;
      final frame = frames[candidate.id]!;
      final sentAt = _lastSentAt[candidate.id];
      final transition = candidate.sudden
          ? Duration.zero
          : sentAt == null
              ? const Duration(milliseconds: 400)
              : _clampTransition(now.difference(sentAt));
      _lastSent[candidate.id] = frame;
      _lastSentAt[candidate.id] = now;
      _inFlight++;
      late final Future<void> sending;
      sending = _send(candidate.id, frame, transition)
          .whenComplete(() => _pending.remove(sending));
      _pending.add(sending);
    }
  }

  Future<void> _send(String id, LightFrame frame, Duration transition) async {
    final sentAt = _clock();
    try {
      await send(id, frame, transition);
      _retries.remove(id);
      _failingSince = null;
      if (_toldAt != null) {
        _toldAt = null;
        if (!_closed) {
          onTrouble?.call(false);
        }
      }
      final took = _clock().difference(sentAt);
      if (!took.isNegative) {
        final sample = took > _maxRoundTrip ? _maxRoundTrip : took;
        _roundTrip += (sample - _roundTrip) * 0.2;
      }
    } on Object {
      // Forget what we thought the light showed, so it is sent again even
      // if the desired frame has not moved.
      _lastSent.remove(id);
      _failed(id);
    } finally {
      _inFlight--;
    }
  }

  void _failed(String id) {
    final now = _clock();
    final last = _retries[id]?.wait;
    final wait = last == null
        ? _firstRetry
        : last * 2 > _longestRetry
            ? _longestRetry
            : last * 2;
    _retries[id] = (wait: wait, at: now.add(wait));
    final since = _failingSince ??= now;
    final told = _toldAt;
    if (!_closed &&
        now.difference(since) >= troubleAfter &&
        (told == null || now.difference(told) >= troubleAgain)) {
      _toldAt = now;
      onTrouble?.call(true);
    }
  }

  /// Stops sending and waits (briefly) for commands already on their way,
  /// so that whatever is sent next, e.g. a restore, lands after them.
  @override
  Future<void> close() async {
    _closed = true;
    if (_pending.isNotEmpty) {
      await Future.wait(_pending.toList())
          .timeout(closeTimeout, onTimeout: () => const []);
    }
  }

  static Duration _clampTransition(Duration value) {
    const min = Duration(milliseconds: 100);
    const max = Duration(seconds: 2);
    return value < min ? min : (value > max ? max : value);
  }

  static double _difference(LightFrame a, LightFrame b) {
    if (a.isOff != b.isOff) {
      return 1;
    }
    if (a.isOff) {
      return 0;
    }
    return (a.brightness - b.brightness).abs() +
        ((a.color.r - b.color.r).abs() +
                (a.color.g - b.color.g).abs() +
                (a.color.b - b.color.b).abs()) /
            3;
  }
}
