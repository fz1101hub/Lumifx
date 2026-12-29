import 'dart:async';

import '../effects/playback_controller.dart';
import '../library/preferences_controller.dart';
import 'stickers.dart';

/// Gives a sticker to who follows a story, a show or a game of lights to
/// its end: counted by the time it was really on, so that starting it and
/// coming back later is not enough.
class StickerWatch {
  StickerWatch({required this.playback, required this.preferences});

  final PlaybackController playback;
  final PreferencesController preferences;

  static const _every = Duration(seconds: 2);

  /// How much of it must have been followed.
  static const _enough = 0.9;

  Timer? _timer;
  String? _effect;
  Duration _last = Duration.zero;
  Duration _followed = Duration.zero;
  var _given = false;

  void start() => playback.addListener(_update);

  void dispose() {
    playback.removeListener(_update);
    _timer?.cancel();
  }

  void _update() {
    final playing = playback.status == PlaybackStatus.playing &&
        playback.player != null &&
        Sticker.ofEffect(playback.effect) != null;
    if (playback.status == PlaybackStatus.idle ||
        playback.effect.id != _effect) {
      // The last moments of one that ended by itself.
      _look();
      _effect = playing ? playback.effect.id : null;
      _last = Duration.zero;
      _followed = Duration.zero;
      _given = false;
    }
    if (playing) {
      _timer ??= Timer.periodic(_every, (_) => _look());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _look() {
    final player = playback.player;
    if (_given || _effect == null || playback.effect.id != _effect) {
      return;
    }
    final now = player?.position ?? _last;
    final step = now - _last;
    // A jump, forwards or back, is not following it.
    if (step > Duration.zero && step < _every * 4) {
      _followed += step;
    }
    _last = now;
    final whole = playback.effect.cycleLength;
    if (whole > Duration.zero && _followed >= whole * _enough) {
      _given = true;
      preferences.earnSticker(Sticker.ofEffect(playback.effect)!);
    }
  }
}
