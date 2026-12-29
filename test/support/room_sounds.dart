import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:lumifx/src/core/audio/audio_input.dart';

/// Sounds as a microphone hears them, 16-bit PCM at 44.1 kHz.
abstract final class RoomSounds {
  static const rate = 44100;
  static final _random = math.Random(7);

  static Uint8List _pcm(double seconds, double Function(double t) at) {
    final count = (seconds * rate).round();
    final bytes = ByteData(count * 2);
    for (var i = 0; i < count; i++) {
      bytes.setInt16(i * 2, (at(i / rate).clamp(-1.0, 1.0) * 32767).round(),
          Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  static double _noise() => _random.nextDouble() * 2 - 1;

  /// A room where nobody says anything.
  static Uint8List quiet(double seconds, {double hum = 0.004}) =>
      _pcm(seconds, (_) => _noise() * hum);

  static Uint8List clap({double loud = 0.7}) =>
      _pcm(0.35, (t) => _noise() * (0.004 + loud * math.exp(-t * 45)));

  static Uint8List blow(double seconds) => _pcm(seconds, (_) => _noise() * 0.5);

  /// A voice: a tone with its harmonics, swelling at the start.
  static Uint8List voice(double seconds, {double loud = 0.25}) => _pcm(
      seconds,
      (t) =>
          loud *
          math.min(1, t * 8) *
          (math.sin(2 * math.pi * 260 * t) +
              0.5 * math.sin(2 * math.pi * 520 * t)));

  static Uint8List whisper(double seconds) =>
      _pcm(seconds, (_) => _noise() * 0.03);
}

/// A microphone that hears what the test plays to it.
class RoomMicrophone implements AudioInput {
  RoomMicrophone({this.granted = true});

  final bool granted;
  StreamController<Uint8List>? _controller;
  int starts = 0;

  bool get isOpen => _controller != null;

  void hear(Uint8List pcm) {
    for (var i = 0; i < pcm.length; i += 4096) {
      _controller
          ?.add(Uint8List.sublistView(pcm, i, math.min(i + 4096, pcm.length)));
    }
  }

  @override
  int get sampleRate => RoomSounds.rate;

  @override
  Stream<bool> get capturing => const Stream.empty();

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<Stream<Uint8List>> start() async {
    starts++;
    return (_controller = StreamController<Uint8List>()).stream;
  }

  @override
  Future<void> stop() async {
    final controller = _controller;
    _controller = null;
    unawaited(controller?.close());
  }
}
