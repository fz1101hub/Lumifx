import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../problems.dart';
import 'song.dart';

/// Knows what the phone's music apps are playing.
///
/// Android tells an app with notification access about every player on the
/// phone; an iPhone only about Apple's Music app, and only if allowed.
abstract interface class NowPlayingSource {
  bool get isSupported;

  /// Whether the phone lets LumiFX know.
  Future<bool> hasAccess();

  /// Asks for it: a question on an iPhone, a page of the settings on
  /// Android (then ask [hasAccess] again when the app is back).
  Future<void> requestAccess();

  /// What plays, as it changes; null for nothing. The phone is asked only
  /// while someone listens.
  Stream<NowPlaying?> watch();
}

class NoNowPlaying implements NowPlayingSource {
  const NoNowPlaying();

  @override
  bool get isSupported => false;

  @override
  Future<bool> hasAccess() async => false;

  @override
  Future<void> requestAccess() async {}

  @override
  Stream<NowPlaying?> watch() => const Stream.empty();
}

/// NowPlayingChannel.kt on Android, `NowPlayingBridge` in Songs.swift on
/// iOS.
class ChannelNowPlaying implements NowPlayingSource {
  ChannelNowPlaying({
    @visibleForTesting bool? supported,
    DateTime Function()? clock,
  })  : isSupported = supported ?? (Platform.isAndroid || Platform.isIOS),
        _clock = clock ?? DateTime.now;

  static const _methods = MethodChannel('com.lumifx/now_playing');
  static const _events = EventChannel('com.lumifx/now_playing/events');

  final DateTime Function() _clock;

  @override
  final bool isSupported;

  @override
  Future<bool> hasAccess() async {
    if (!isSupported) {
      return false;
    }
    try {
      return await _methods.invokeMethod<bool>('hasAccess') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> requestAccess() async {
    if (!isSupported) {
      return;
    }
    try {
      await _methods.invokeMethod<void>('requestAccess');
    } on PlatformException catch (error) {
      noteProblem('Now playing', error);
    } on MissingPluginException {
      // An older build of the native side.
    }
  }

  @override
  Stream<NowPlaying?> watch() {
    if (!isSupported) {
      return const Stream.empty();
    }
    Uint8List? cover;
    Song? of;
    return _events.receiveBroadcastStream().map((event) {
      if (event is! Map) {
        return null;
      }
      final song = songFrom(event);
      if (song == null) {
        return null;
      }
      // Its length may come a moment later: it is the same song.
      if (song.title != of?.title || song.artist != of?.artist) {
        cover = null;
      }
      of = song;
      // Sent once for each song, not on every pause.
      cover = switch (event['cover']) {
        final Uint8List bytes when bytes.isNotEmpty => bytes,
        _ => cover,
      };
      return NowPlaying(
        song: song,
        position: Duration(
            milliseconds:
                (event['positionMs'] as num? ?? 0).round().clamp(0, 86400000)),
        at: _clock(),
        playing: event['playing'] == true,
        speed: switch (event['speed']) {
          final num speed when speed > 0.1 && speed < 5 => speed.toDouble(),
          _ => 1,
        },
        cover: cover,
      );
    });
  }

  @visibleForTesting
  static Song? songFrom(Map<Object?, Object?> event) {
    final title = event['title'];
    final artist = event['artist'];
    if (title is! String || title.trim().isEmpty) {
      return null; // an advert, or an app that does not say
    }
    final ms = event['durationMs'];
    return Song(
      title: title.trim(),
      artist: artist is String ? artist.trim() : '',
      album: event['album'] is String ? event['album'] as String : '',
      duration: ms is num && ms > 0 ? Duration(milliseconds: ms.round()) : null,
    );
  }
}
