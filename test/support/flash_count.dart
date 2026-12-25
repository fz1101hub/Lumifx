import 'dart:math' as math;

import 'package:lumifx/src/core/effects/engine/light_frame.dart';

/// The most flashes in any one second of [shown] (frames [step] apart), in
/// the light that has most or in the room as a whole. A flash is a rise of
/// a tenth or more, in how bright a light is set or in how bright its
/// colour looks, after a fall of as much.
int flashesPerSecond(List<List<LightFrame>> shown, Duration step) {
  double set(LightFrame f) => f.brightness;
  double seen(LightFrame f) {
    double linear(double v) => math.pow(math.max(0, v), 2.2).toDouble();
    return f.brightness *
        math.sqrt(0.2126 * linear(f.color.r) +
            0.7152 * linear(f.color.g) +
            0.0722 * linear(f.color.b));
  }

  var most = 0;
  for (final of in [set, seen]) {
    for (var light = 0; light < shown.first.length; light++) {
      most = math.max(
          most, _most([for (final frames in shown) of(frames[light])], step));
    }
    most = math.max(
        most,
        _most([
          for (final frames in shown)
            frames.fold(0.0, (sum, f) => sum + of(f)) / frames.length,
        ], step));
  }
  return most;
}

int _most(List<double> values, Duration step) {
  final begun = <int>[];
  var rising = true;
  var extreme = values.first;
  for (final (i, value) in values.indexed) {
    if (rising) {
      extreme = math.max(extreme, value);
      if (value <= extreme - 0.1) {
        rising = false;
        extreme = value;
      }
    } else {
      extreme = math.min(extreme, value);
      if (value >= extreme + 0.1) {
        rising = true;
        extreme = value;
        begun.add(i * step.inMilliseconds);
      }
    }
  }
  var most = 0;
  for (var i = 0; i < begun.length; i++) {
    most = math.max(
        most, begun.skip(i).takeWhile((at) => at < begun[i] + 1000).length);
  }
  return most;
}
