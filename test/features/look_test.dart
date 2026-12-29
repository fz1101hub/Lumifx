import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/features/common/font_licences.dart';
import 'package:lumifx/src/features/common/lamp_row.dart';
import 'package:lumifx/src/features/common/light_art.dart';
import 'package:lumifx/src/features/common/look.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/effect_palette.dart';
import 'package:lumifx/src/features/home/home_sky.dart';

double _contrast(Color a, Color b) {
  final light = a.computeLuminance() + 0.05;
  final dark = b.computeLuminance() + 0.05;
  return light > dark ? light / dark : dark / light;
}

/// The average brightness of what [painter] paints over black, from 0 to 1.
Future<double> _brightness(CustomPainter painter, Size size) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = Colors.black);
  painter.paint(canvas, size);
  final image = await recorder
      .endRecording()
      .toImage(size.width.toInt(), size.height.toInt());
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  var sum = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    sum += bytes[i] + bytes[i + 1] + bytes[i + 2];
  }
  return sum / (bytes.length / 4 * 3 * 255);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every text of the theme can be read on what it stands on', () {
    final scheme = Look.theme().colorScheme;
    for (final (text, ground, what) in [
      for (final ground in [
        Look.night,
        Look.wall,
        Look.shelf,
        Look.lifted
      ]) ...[
        (scheme.onSurface, ground, 'text'),
        (scheme.onSurfaceVariant, ground, 'small text'),
        (scheme.primary, ground, 'a link'),
        (scheme.tertiary, ground, 'an icon'),
      ],
      (scheme.onPrimary, scheme.primary, 'a button'),
      (scheme.onPrimaryContainer, scheme.primaryContainer, 'a chosen chip'),
      (scheme.onSecondaryContainer, scheme.secondaryContainer, 'a soft button'),
      (scheme.onTertiaryContainer, scheme.tertiaryContainer, 'a notice'),
      (scheme.onError, scheme.error, 'Stop'),
      (scheme.onErrorContainer, scheme.errorContainer, 'a warning'),
    ]) {
      expect(_contrast(text, ground), greaterThanOrEqualTo(4.5),
          reason: '$what: $text on $ground');
    }
  });

  test('the lights of a palette leave out the dark and the alike', () {
    const green = Color(0xFF2BF0A0);
    expect(
      lightsOf(const [
        Color(0xFF02160E),
        green,
        Color(0xFF2CEFA2),
        Color(0xFF9B6BFF),
      ]),
      hasLength(2),
    );
    expect(lightsOf(const []), [Look.lamp]);
    expect(lightsOf(const [Color(0xFF100000)]), hasLength(1));
    final many = [
      for (var hue = 0; hue < 360; hue += 30)
        HSVColor.fromAHSV(1, hue.toDouble(), 1, 1).toColor(),
    ];
    expect(lightsOf(many), hasLength(5));
    expect(lightsOf(many, most: 3), hasLength(3));
  });

  test('every effect has a lit picture, at any size', () async {
    for (final effect in effectCatalog) {
      final painter = LightArtPainter(
        motif: LightMotif.of(effect),
        lights: lightsOf(effectPalette(effect)),
        seed: effect.id.length,
      );
      for (final size in const [Size(44, 44), Size(150, 170), Size(420, 180)]) {
        expect(await _brightness(painter, size), greaterThan(0.03),
            reason: '${effect.id} at $size is all dark');
      }
    }
  });

  test('every motif can be painted, and none in no space at all', () async {
    for (final motif in LightMotif.values) {
      final painter =
          LightArtPainter(motif: motif, lights: const [Look.lamp], seed: 1);
      expect(
          await _brightness(painter, const Size(300, 160)), greaterThan(0.03),
          reason: motif.name);
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), Size.zero);
      recorder.endRecording().dispose();
    }
  });

  test('stories and shows do not all look alike', () {
    expect({for (final e in effectCatalog) LightMotif.of(e)}.length,
        greaterThan(35));
  });

  test('the lamps light the wall as much as they are lit', () async {
    LightFrame lamp(double level) =>
        LightFrame(LightColor.fromHex('#FFB347'), level);
    const size = Size(390, 260);
    Future<double> wall(double level) => _brightness(
        LampRowPainter([for (var i = 0; i < 4; i++) lamp(level)], floor: 34),
        size);
    final off = await wall(0);
    final low = await wall(0.2);
    final full = await wall(1);
    expect(low, greaterThan(off));
    expect(full, greaterThan(low * 1.5));
    expect(await _brightness(const LampRowPainter([]), size), 0);
  });

  testWidgets('the sky over the home can be painted at every hour',
      (tester) async {
    for (var hour = 0; hour < 24; hour++) {
      for (final minute in [0, 59]) {
        await tester.pumpWidget(Center(
          child: SizedBox(
            width: 390,
            height: 236,
            child: HomeSky(now: DateTime(2026, 6, 15, hour, minute)),
          ),
        ));
        expect(tester.takeException(), isNull, reason: '$hour:$minute');
      }
    }
  });

  testWidgets('the licences of the typefaces are in the licence page',
      (tester) async {
    registerFontLicences();
    final fonts = <String>{};
    await tester.runAsync(() async {
      await for (final licence in LicenseRegistry.licenses) {
        if (licence.paragraphs.any((p) => p.text.contains('SIL OPEN FONT'))) {
          fonts.addAll(licence.packages);
        }
      }
    });
    expect(fonts, containsAll(['Gabarito', 'Figtree']));
  });
}
