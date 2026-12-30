import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/features/home/app_features.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/search/effect_search.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final fr = lookupAppLocalizations(const Locale('fr'));
  final library =
      EffectLibrary(PreferencesController(store: InMemoryKeyValueStore()));

  test('accents and case do not matter', () {
    expect(foldForSearch('Noël À LA Plage'), 'noel a la plage');
  });

  test('finds by name, description and collection, in the app language', () {
    expect(searchEffects(en, library, 'aurora').map((e) => e.id), ['aurora']);
    expect(
      searchEffects(en, library, 'dragon').map((e) => e.id),
      contains('sleeping_dragon'),
    );
    final halloween = searchEffects(en, library, 'halloween');
    expect(halloween.length, greaterThanOrEqualTo(4));
    // Every word has to match.
    expect(searchEffects(en, library, 'pumpkin castle'), isEmpty);
    // French names: "Feu de cheminée" or similar for Fireplace.
    final fireplace = searchEffects(fr, library, fr.effectNameFireplace);
    expect(fireplace.map((e) => e.id), contains('fireplace'));
  });

  test('the features of the app are found by name and contents', () {
    List<String> ids(AppLocalizations l10n, String query) =>
        [for (final f in searchFeatures(l10n, query)) f.id];
    expect(ids(en, 'star shop'), contains('starShop'));
    expect(ids(en, 'night switch-off'), contains('house'));
    expect(ids(fr, fr.nightOff), contains('house'));
    expect(ids(en, en.treasureHunt), contains('treasureHunt'));
    expect(ids(en, ''), isEmpty, reason: 'only the effects are browsed');
    expect(ids(en, 'zzzz'), isEmpty);
  });

  test('every feature has its own id and words in every language', () {
    expect({for (final f in appFeatures) f.id}, hasLength(appFeatures.length));
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final feature in appFeatures) {
        expect(feature.id.length, lessThanOrEqualTo(40));
        expect(feature.title(l10n), isNotEmpty);
        expect(feature.subtitle(l10n), isNotEmpty);
      }
    }
  });

  test('narrows by kind and collection', () {
    final scenes = searchEffects(en, library, '', kind: EffectKind.scene);
    expect(scenes.every((e) => e.kind == EffectKind.scene), isTrue);
    final relax = searchEffects(en, library, '', collection: 'Relax');
    expect(relax.map((e) => e.id), containsAll(['fireplace', 'sunset']));
    expect(relax.map((e) => e.id), isNot(contains('ocean')));
  });

  test('the user scenes are found too', () async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.saveUserScene(const UserScene(
      id: 'user:1',
      name: 'Reading corner',
      colors: ['#FFAA00', '#FFFFFF'],
    ));
    final mine = EffectLibrary(preferences);
    expect(searchEffects(en, mine, 'corner').single.id, 'user:1');
    expect(searchEffects(en, mine, '', collection: 'My scenes').single.id,
        'user:1');
  });
}
