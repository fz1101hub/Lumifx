import 'dart:collection';

import 'light_frame.dart';
import 'light_output.dart';

/// Lights of several kinds play one effect, and each kind takes a time of
/// its own to show what it is told. The player aims ahead by the slowest;
/// what goes to [output] waits here for the difference, so that a flash of
/// lightning is one flash in the whole room.
class HeldFrames {
  HeldFrames(this.output);

  final LightOutput output;

  /// More than this and one kind is in trouble: the others do not wait.
  static const longest = Duration(milliseconds: 250);

  final _waiting = Queue<({Duration since, Map<String, LightFrame> frames})>();
  Map<String, LightFrame>? _shown;
  Duration _now = Duration.zero;

  /// Takes [frames] in and passes on those whose time has come, where the
  /// slowest lights take [slowest].
  void update(Map<String, LightFrame> frames, Duration tick, Duration slowest) {
    _now += tick;
    _waiting.add((since: _now, frames: frames));
    var wait = slowest - output.latency;
    if (wait.isNegative) {
      wait = Duration.zero;
    } else if (wait > longest) {
      wait = longest;
    }
    // Times come in ticks: the nearest one.
    final due = _now + tick ~/ 2 - wait;
    while (_waiting.isNotEmpty && _waiting.first.since <= due) {
      _shown = _waiting.removeFirst().frames;
    }
    if (_shown case final shown?) {
      output.update(shown, tick);
    }
  }
}
