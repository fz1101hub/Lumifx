import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/languages/two_languages.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/timers/pomodoro.dart';

void main() {
  final preferences = PreferencesController(store: InMemoryKeyValueStore());
  final library = EffectLibrary(preferences);
  final italian = lookupAppLocalizations(const Locale('it'));

  test('every language of the app can be the second one', () async {
    expect(TwoLanguages.names.keys.toSet(),
        {for (final l in AppLocalizations.supportedLocales) l.languageCode});
    expect(TwoLanguages.chosen(preferences, 'it'), isNull);
    await preferences.setSecondLanguage('en');
    expect(TwoLanguages.chosen(preferences, 'it'), 'en');
    expect(TwoLanguages.chosen(preferences, 'en'), isNull,
        reason: 'the same twice');
    await preferences.setSecondLanguage('xx');
    expect(TwoLanguages.chosen(preferences, 'it'), isNull);
  });

  test('every line of every story has its twin, sentence by sentence', () {
    for (final second in TwoLanguages.names.keys) {
      if (second == 'it') {
        continue;
      }
      final l10n = lookupAppLocalizations(Locale(second));
      for (final id in storyNarration.keys) {
        final effect = effectById(id)!;
        for (final spoken in [false, true]) {
          List<(int, String)> told(AppLocalizations l10n) {
            final lines = narrationOf(effect, l10n, library);
            return spoken ? spokenLinesOf(effect, lines) : lines;
          }

          final lines = told(italian);
          final twins = told(l10n);
          expect([
            for (final (at, _) in twins) at
          ], [
            for (final (at, _) in lines) at
          ], reason: '$id $second');
          expect(
              TwoLanguages.of(effect, lines, second, library, spoken: spoken),
              [
                // "Puff!" is not said twice.
                for (final (i, (_, text)) in twins.indexed)
                  text == lines[i].$2 ? null : text,
              ],
              reason: '$id $second');
        }
      }
    }
  });

  test('the line that only waits has none, nor what keeps time', () {
    final part = sneezyDragon.parts.first;
    final effect = sneezyDragon.effectOf(part, italian);
    final lines = narrationOf(effect, italian, library);
    final other = TwoLanguages.of(effect, lines, 'en', library);
    expect(other.last, isNull);
    expect(other.first, startsWith('In a cold, dark cave'));

    final timer = Pomodoro().effect('Focus');
    expect(
        TwoLanguages.of(
            timer, narrationOf(timer, italian, library), 'en', library),
        isEmpty);
  });

  test('an echo has the lights of its line over the room as it is', () {
    final effect = effectById('haunted_manor')!;
    final strike =
        effect.events.firstWhere((e) => e.type == EffectEventTypes.lightning);
    final at = strike.at.inSeconds;
    final echo = TwoLanguages.echo(effect,
        at: at, until: at + 3, now: Duration(seconds: at + 2))!;
    expect(echo.isGenerated, isTrue);
    expect(echo.events.first.type, EffectEventTypes.ambientPalette);
    final again =
        echo.events.firstWhere((e) => e.type == EffectEventTypes.lightning);
    expect(again.at, strike.at - Duration(seconds: at));
    expect(again.parameters, strike.parameters);
    expect(
        TwoLanguages.echo(effect,
            at: 0, until: 0, now: const Duration(seconds: 1)),
        isNull);
  });
}
