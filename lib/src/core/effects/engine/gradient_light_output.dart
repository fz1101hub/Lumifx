import 'dart:math' as math;

import '../../color/light_color.dart';
import 'light_frame.dart';
import 'light_output.dart';

/// The light a slot belongs to: slots of gradient lights are named
/// `<light id>#<segment>`.
String lightOfSlot(String slot) {
  final hash = slot.indexOf('#');
  return hash < 0 ? slot : slot.substring(0, hash);
}

/// Folds the segment slots of gradient lights into one frame per light for
/// the rate limiter (so a strip costs one command, not three), keeping the
/// segments in [segments] for the command itself.
class GradientLightOutput implements LightOutput {
  GradientLightOutput(this._inner, this.segments);

  final LightOutput _inner;
  final Map<String, Map<String, LightFrame>> segments;

  @override
  Duration get latency => _inner.latency;

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {
    final perLight = <String, LightFrame>{};
    final grouped = <String, Map<String, LightFrame>>{};
    frames.forEach((slot, frame) {
      final light = lightOfSlot(slot);
      if (light == slot) {
        perLight[slot] = frame;
      } else {
        (grouped[light] ??= {})[slot] = frame;
      }
    });
    grouped.forEach((light, parts) {
      segments[light] = parts;
      perLight[light] = _summary(parts.values.toList());
    });
    _inner.update(perLight, tick);
  }

  /// A frame that changes whenever any segment changes noticeably: the
  /// segments' colours side by side would be ideal, but one frame is all
  /// the limiter compares, so it gets their sum (and the peak brightness).
  /// Each colour counts as much as its segment is bright, so one segment
  /// dimming under a brighter one still registers.
  static LightFrame _summary(List<LightFrame> parts) {
    var r = 0.0, g = 0.0, b = 0.0, peak = 0.0;
    for (final (i, frame) in parts.indexed) {
      // Weighted by position, so colours trading places still register.
      final weight = (i + 1) / parts.length * frame.brightness;
      r += frame.color.r * weight;
      g += frame.color.g * weight;
      b += frame.color.b * weight;
      peak = math.max(peak, frame.brightness);
    }
    final n = parts.isEmpty ? 1 : parts.length;
    return LightFrame(LightColor(r / n, g / n, b / n), peak);
  }

  @override
  Future<void> close() => _inner.close();
}
