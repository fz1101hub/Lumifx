import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/effects/light_color_ui.dart';

void main() {
  test('large words can be read on any colour the lights take', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
    }

    for (var hue = 0; hue < 360; hue += 5) {
      for (var value = 0; value <= 10; value++) {
        for (final saturation in [0.0, 0.5, 1.0]) {
          final color =
              HSVColor.fromAHSV(1, hue.toDouble(), saturation, value / 10)
                  .toColor();
          final ink = Color.alphaBlend(inkOn(color), color);
          expect(contrast(ink, color), greaterThanOrEqualTo(3),
              reason: '$color');
        }
      }
    }
  });
}
