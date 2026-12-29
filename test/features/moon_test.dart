import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/features/bedtime/moon.dart';

void main() {
  test('the phase follows the real moon', () {
    expect(Moon.phaseOf(DateTime.utc(2026, 10, 26, 4, 12)), MoonPhase.full);
    expect(Moon.phaseOf(DateTime.utc(2026, 11, 9, 7)), MoonPhase.newMoon);
    expect(
        Moon.phaseOf(DateTime.utc(2026, 11, 17, 12)), MoonPhase.firstQuarter);
    expect(Moon.phaseOf(DateTime.utc(2026, 11, 1, 20)), MoonPhase.lastQuarter);
    expect(Moon.litOf(DateTime.utc(2026, 10, 26, 4, 12)), greaterThan(0.99));
    expect(Moon.litOf(DateTime.utc(2026, 11, 9, 7)), lessThan(0.01));
    expect(Moon.daysToFull(DateTime.utc(2026, 11, 17, 12)), 7);
    expect(Moon.daysToFull(DateTime.utc(2026, 10, 26, 4)), 0);
  });

  test('the lamps show the lit part on the side it is lit from', () {
    // First quarter: lit on the right, so the last lamps are bright.
    final waxing = EffectRenderer(
            Moon.effect('Moon', DateTime.utc(2026, 11, 17, 12)),
            slotCount: 4,
            seed: 1)
        .render(const Duration(minutes: 1));
    expect(waxing.last.brightness, greaterThan(waxing.first.brightness * 2));
    // Last quarter: lit on the left.
    final waning = EffectRenderer(
            Moon.effect('Moon', DateTime.utc(2026, 11, 1, 20)),
            slotCount: 4,
            seed: 1)
        .render(const Duration(minutes: 1));
    expect(waning.first.brightness, greaterThan(waning.last.brightness * 2));
    final effect = Moon.effect('Moon', DateTime.utc(2026, 11, 1, 20));
    expect(effect.hasRapidFlashes, isFalse);
    expect(Moon.of(effect), MoonPhase.lastQuarter);
  });

  test('every full moon has its night', () {
    var day = DateTime(2026, 1, 1, 21);
    var before = Moon.daysToFull(day);
    var months = 0;
    var nights = 0;
    for (var i = 0; i < 730; i++) {
      day = DateTime(day.year, day.month, day.day + 1, 21);
      final now = Moon.daysToFull(day);
      if (now > before) {
        months++;
        expect(before, 0, reason: '$day');
      }
      nights += now == 0 ? 1 : 0;
      before = now;
    }
    expect(months, inInclusiveRange(23, 25));
    expect(nights, months);
  });

  test('south of the equator the moon is lit from the other side', () {
    final waxing = DateTime.utc(2000, 1, 13);
    expect(Moon.isLitOnRight(waxing), isTrue);
    expect(Moon.isLitOnRight(waxing, south: true), isFalse);
    double left({required bool south}) =>
        EffectRenderer(Moon.effect('Moon', waxing, south: south),
                slotCount: 4, seed: 1)
            .render(const Duration(seconds: 5))
            .first
            .brightness;
    expect(left(south: true), greaterThan(left(south: false)));
  });
}
