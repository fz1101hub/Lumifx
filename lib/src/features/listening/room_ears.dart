import 'dart:math' as math;
import 'dart:typed_data';

/// What a story asks for.
enum Ask { blow, clap, hush, roar, sing, whisper }

/// Hears whether someone does what a story asks for: blows, claps, keeps
/// quiet, roars, sings or whispers. Only how loud each moment is gets worked
/// out, on the phone; nothing is kept.
///
/// It is kind: what counts is measured against how loud the room is by
/// itself, and what has been done is not taken back.
class RoomEars {
  RoomEars({required this.sampleRate});

  final int sampleRate;

  /// Claps asked for.
  static const claps = 3;

  static const _window = 1024;
  double get _step => _window / sampleRate;

  final _samples = <double>[];
  double? _floor;
  Ask? _ask;
  double _done = 0;
  int _claps = 0;

  /// How loud it is now, 0 to 1 as the ear takes it, smoothed.
  double get level => _level;
  double _level = 0;

  /// How much of what was asked is done, 0 to 1.
  double get progress => switch (_ask) {
        null => 0,
        Ask.clap => _claps / claps,
        final ask => (_done / _needed(ask)).clamp(0.0, 1.0),
      };

  int get clapsHeard => _claps;

  bool get isDone => progress >= 1;

  /// Starts listening for [ask]; null only gets to know the room.
  void listenFor(Ask? ask) {
    _ask = ask;
    _done = 0;
    _claps = 0;
    _clapFor = null;
    _armed = true;
    _before.clear();
  }

  /// Seconds of it that are enough.
  static double _needed(Ask ask) => switch (ask) {
        Ask.blow => 0.9,
        Ask.roar => 0.7,
        Ask.sing => 1.6,
        Ask.whisper => 0.8,
        Ask.hush => 3.5,
        Ask.clap => 1,
      };

  /// Feeds mono 16-bit little-endian PCM.
  void add(Uint8List pcm) {
    final data = ByteData.sublistView(pcm);
    for (var i = 0; i + 1 < pcm.length; i += 2) {
      _samples.add(data.getInt16(i, Endian.little) / 32768);
    }
    var from = 0;
    for (; from + _window <= _samples.length; from += _window) {
      var sum = 0.0;
      for (var i = from; i < from + _window; i++) {
        sum += _samples[i] * _samples[i];
      }
      _moment(math.sqrt(sum / _window));
    }
    _samples.removeRange(0, from);
  }

  void _moment(double loud) {
    // The room by itself: the quietest it gets, slowly forgotten.
    final floor = _floor = switch (_floor) {
      null => math.min(loud, 0.02),
      final was when loud < was => was + (loud - was) * 0.3,
      final was => math.min(was + (loud - was) * 0.0015, 0.03),
    };
    final heard = ((20 * math.log(math.max(loud, 1e-5)) / math.ln10 + 52) / 46)
        .clamp(0.0, 1.0);
    _level += (heard - _level) * (heard > _level ? 0.55 : 0.12);

    final ask = _ask;
    if (ask == null || isDone) {
      return;
    }
    switch (ask) {
      case Ask.clap:
        _clap(loud, floor);
      case Ask.hush:
        // A noise takes some of the quiet away.
        _done = loud < math.max(0.012, floor * 2.2)
            ? _done + _step
            : math.max(0, _done - _step * 1.5);
      case Ask.whisper:
        if (loud > math.max(0.004, floor * 1.7) && loud < 0.07) {
          _done += _step;
        }
      case Ask.blow:
        if (loud > math.max(0.07, floor * 5)) {
          _done += _step;
        }
      case Ask.roar:
        if (loud > math.max(0.08, floor * 5)) {
          _done += _step;
        }
      case Ask.sing:
        if (loud > math.max(0.02, floor * 3)) {
          _done += _step;
        }
    }
  }

  /// The last few moments, to tell a clap from a voice that swells.
  final _before = <double>[];
  double? _clapFor;
  double _peak = 0;
  bool _armed = true;

  void _clap(double loud, double floor) {
    final least = math.max(0.03, floor * 5);
    if (_clapFor case final since?) {
      _peak = math.max(_peak, loud);
      if (loud < _peak * 0.45) {
        // Loud and gone at once.
        _claps++;
        _clapFor = null;
        _armed = loud < least;
      } else if (since > 0.18) {
        // It goes on: a voice, not a clap.
        _clapFor = null;
        _armed = false;
      } else {
        _clapFor = since + _step;
      }
    } else if (!_armed) {
      _armed = loud < math.max(least, _peak * 0.35);
    } else if (loud > least &&
        (_before.isEmpty || loud > _before.reduce(math.min) * 2.6)) {
      _clapFor = 0;
      _peak = loud;
    }
    _before.add(loud);
    if (_before.length > 4) {
      _before.removeAt(0);
    }
  }
}
