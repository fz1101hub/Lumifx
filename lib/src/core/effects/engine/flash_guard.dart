import 'dart:math' as math;

import 'light_frame.dart';

/// The fewest milliseconds between two flashes: never more than three in
/// any one second, the limit for photosensitive eyes (WCAG 2.3.1).
const flashSpacing = Duration(milliseconds: 400);

/// What the eye takes for a flash in one light (or in the whole room, as
/// the average of its lights): how bright it is set, how bright its colour
/// looks, and how red it is.
typedef _Sight = List<double>;

_Sight _sightOf(LightFrame frame) {
  final c = frame.color;
  double linear(double v) => v <= 0 ? 0 : math.pow(v, 2.2).toDouble();
  final seen = math
      .sqrt(0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b));
  return [
    frame.brightness,
    frame.brightness * seen,
    // Red alone troubles more people: its swings count by themselves, but
    // only the large ones.
    frame.brightness * math.max(0.0, c.r - c.g - c.b) / 2,
  ];
}

/// Follows the swings of one light and tells when a flash begins: a rise of
/// a tenth or more after a fall of as much.
class _Swing {
  static const _least = 0.1;

  final _extreme = List<double?>.filled(3, null);
  final _rising = List<bool>.filled(3, false);
  final _roseAt = List<Duration?>.filled(3, null);

  /// The parts of [sight] that would begin a flash too soon after the last.
  List<int> tooSoon(_Sight sight, Duration now) => [
        for (var i = 0; i < sight.length; i++)
          if (_extreme[i] case final low?
              when !_rising[i] &&
                  sight[i] >= low + _least &&
                  _roseAt[i] != null &&
                  now - _roseAt[i]! < flashSpacing)
            i,
      ];

  /// Takes note of what is shown at [now].
  void show(_Sight sight, Duration now) {
    for (var i = 0; i < sight.length; i++) {
      final value = sight[i];
      final extreme = _extreme[i];
      if (extreme == null) {
        _extreme[i] = value;
      } else if (_rising[i]) {
        if (value > extreme) {
          _extreme[i] = value;
        } else if (value <= extreme - _least) {
          _rising[i] = false;
          _extreme[i] = value;
        }
      } else if (value < extreme) {
        _extreme[i] = value;
      } else if (value >= extreme + _least) {
        _rising[i] = true;
        _extreme[i] = value;
        _roseAt[i] = now;
      }
    }
  }
}

/// Keeps lights from flashing more than three times a second, however fast
/// the effect is played: a rise that comes too soon after the last one
/// waits, and the light keeps what it shows until then.
class FlashGuard {
  Duration _now = Duration.zero;
  List<LightFrame>? _shown;
  List<_Swing> _lights = const [];
  _Swing _room = _Swing();

  /// The frames to show in place of [frames], [elapsed] after the last.
  List<LightFrame> apply(List<LightFrame> frames, Duration elapsed) {
    _now += elapsed;
    if (_lights.length != frames.length) {
      _lights = [for (var i = 0; i < frames.length; i++) _Swing()];
      _room = _Swing();
      _shown = null;
    }
    final before = _shown;
    final sights = [for (final frame in frames) _sightOf(frame)];
    if (before != null) {
      final result = [...frames];
      void hold(int i) {
        result[i] = before[i];
        sights[i] = _sightOf(before[i]);
      }

      for (var i = 0; i < frames.length; i++) {
        if (_lights[i].tooSoon(sights[i], _now).isNotEmpty) {
          hold(i);
        }
      }
      for (final part in _room.tooSoon(_average(sights), _now)) {
        for (var i = 0; i < frames.length; i++) {
          if (sights[i][part] > _sightOf(before[i])[part]) {
            hold(i);
          }
        }
      }
      frames = result;
    }
    _room.show(_average(sights), _now);
    for (var i = 0; i < frames.length; i++) {
      _lights[i].show(sights[i], _now);
    }
    return _shown = frames;
  }

  static _Sight _average(List<_Sight> sights) => [
        for (var part = 0; part < 3; part++)
          sights.fold(0.0, (sum, sight) => sum + sight[part]) / sights.length,
      ];
}
