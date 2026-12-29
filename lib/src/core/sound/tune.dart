import 'dart:typed_data';

/// Music the lights keep time with: a melody of one voice (a lullaby, a
/// carol) or a piece for several (a light show).
abstract interface class Tune {
  String get id;

  /// Once through.
  Duration get length;

  /// The sound, [times] times through, with its last notes ringing out.
  Float32List synthesize({int times});
}
