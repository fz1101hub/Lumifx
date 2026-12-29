import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../common/light_art.dart';
import '../home/feature_art.dart';

/// One effect on the home-screen widget: a tap opens LumiFX on [link].
class WidgetEffect {
  const WidgetEffect({
    required this.id,
    required this.name,
    required this.colors,
    required this.link,
  });

  final String id;

  /// Already in the phone's language.
  final String name;

  /// ARGB colours for the tile's background, first to last.
  final List<int> colors;
  final String link;

  Map<String, Object> toJson() =>
      {'id': id, 'name': name, 'colors': colors, 'link': link};
}

/// A day waited for on the home-screen widget. The phone counts the sleeps
/// itself: LumiFX may not be opened until the day comes.
class WidgetCountdown {
  const WidgetCountdown({
    required this.id,
    required this.name,
    required this.date,
    required this.link,
    required this.art,
  });

  final String id;
  final String name;

  /// `2026-12-25`.
  final String date;
  final String link;
  final FeatureArt art;

  Map<String, Object> toJson() =>
      {'id': id, 'name': name, 'date': date, 'link': link};
}

/// The words around the figure of a [WidgetCountdown].
typedef CountdownWords = ({
  String empty,
  String one,
  String other,
  String today,
});

/// The home-screen widgets of the favourites and of the days waited for
/// (Android; iOS once its widget extension is added, see
/// docs/IOS_WIDGET.md).
abstract interface class HomeWidgets {
  Future<void> update({
    required String title,
    required String empty,
    required List<WidgetEffect> effects,
  });

  /// [countdowns] from the next one on.
  Future<void> updateCountdowns(
      CountdownWords words, List<WidgetCountdown> countdowns);

  /// Whether the app can offer to put a widget on the home screen.
  Future<bool> canPin();

  /// Asks the system to put the countdown on the home screen: it asks the
  /// user where.
  Future<void> pinCountdown();
}

/// Hands the widget's content to the platform: Android stores it and
/// redraws its widgets; iOS writes it to the app group the widget reads
/// and reloads the widget timelines.
class ChannelHomeWidgets implements HomeWidgets {
  const ChannelHomeWidgets();

  static const _channel = MethodChannel('com.lumifx/widgets');

  @override
  Future<void> update({
    required String title,
    required String empty,
    required List<WidgetEffect> effects,
  }) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'title': title,
        'empty': empty,
        'effects': [for (final e in effects) e.toJson()],
      });
    } on PlatformException {
      // No widget support on this platform: nothing to update.
    } on MissingPluginException {
      // Same, e.g. desktop or tests.
    }
  }

  @override
  Future<void> updateCountdowns(
      CountdownWords words, List<WidgetCountdown> countdowns) async {
    try {
      final pictures = <String, Uint8List>{
        for (final countdown in countdowns)
          countdown.id: await pictureOf(countdown.art),
      };
      await _channel.invokeMethod<void>('updateCountdowns', {
        // Kept as it is, for days on which LumiFX is not opened.
        'content': jsonEncode({
          'empty': words.empty,
          'one': words.one,
          'other': words.other,
          'today': words.today,
          'countdowns': [for (final c in countdowns) c.toJson()],
        }),
        'pictures': pictures,
      });
    } on PlatformException {
      // As above.
    } on MissingPluginException {
      // As above.
    }
  }

  @override
  Future<bool> canPin() async {
    try {
      return await _channel.invokeMethod<bool>('canPin') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> pinCountdown() async {
    try {
      await _channel.invokeMethod<void>('pinCountdown');
    } on PlatformException {
      // The home screen has changed its mind.
    } on MissingPluginException {
      // As above.
    }
  }

  /// [art] as a PNG, for the phone to show without LumiFX.
  static Future<Uint8List> pictureOf(FeatureArt art) async {
    const size = ui.Size(300, 225);
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    LightArtPainter(motif: art.motif, lights: art.lights, seed: 3)
        .paint(ui.Canvas(recorder)..scale(scale), size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
        (size.width * scale).round(), (size.height * scale).round());
    picture.dispose();
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

class NoHomeWidgets implements HomeWidgets {
  const NoHomeWidgets();

  @override
  Future<void> update({
    required String title,
    required String empty,
    required List<WidgetEffect> effects,
  }) async {}

  @override
  Future<void> updateCountdowns(
      CountdownWords words, List<WidgetCountdown> countdowns) async {}

  @override
  Future<bool> canPin() async => false;

  @override
  Future<void> pinCountdown() async {}
}
