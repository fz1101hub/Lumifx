import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/home/app_features.dart';
import 'package:lumifx/src/features/home/feature_art.dart';
import 'package:lumifx/src/features/home/what_now.dart';

void main() {
  final noon = DateTime(2026, 6, 15, 12);

  test('every idea is something the app has, once, with a picture', () {
    expect({for (final idea in ideas) idea.id}, hasLength(ideas.length));
    for (final idea in ideas) {
      if (idea.isEffect) {
        expect(effectById(idea.id), isNotNull, reason: idea.id);
      } else {
        expect(AppFeature.byId(idea.id), isNotNull, reason: idea.id);
        expect(featureArt[idea.id], isNotNull, reason: idea.id);
      }
      expect(WhatNowChoice.minuteChoices, contains(idea.minutes));
      expect(idea.who, isNotEmpty);
      expect(idea.moods, isNotEmpty);
    }
  });

  test('whoever is here, there are three ideas at any hour, and three more',
      () {
    for (final who in WhoPlays.values) {
      for (final minutes in WhatNowChoice.minuteChoices) {
        for (final mood in Mood.values) {
          for (final hour in [3, 8, 14, 20]) {
            final choice =
                WhatNowChoice(who: who, minutes: minutes, mood: mood);
            final now = DateTime(2026, 6, 15, hour);
            // Without what needs a bridge.
            bool allowed(Idea idea) => idea.id != 'lightBoard';
            final first = suggest(choice, now, allowed: allowed);
            expect(first, hasLength(3), reason: '$choice $hour');
            for (final idea in first) {
              expect(idea.who, contains(who));
              expect(idea.moods, contains(mood));
              expect(idea.minutes, lessThanOrEqualTo(minutes));
            }
            final more = suggest(choice, now,
                allowed: allowed, skip: {for (final i in first) i.id});
            expect(
                {
                  for (final i in [...first, ...more]) i.id
                }.length,
                greaterThanOrEqualTo(4),
                reason: choice.encode());
          }
        }
      }
    }
  });

  test('the season comes first, and only in its days', () {
    const party = WhatNowChoice(who: WhoPlays.kids, mood: Mood.party);
    final june = {
      for (var seed = 0; seed < 40; seed++)
        for (final idea in suggest(party, noon, seed: seed)) idea.id,
    };
    expect(june, isNot(contains('haunted')));
    expect(june, isNot(contains('christmasShow')));
    for (var seed = 0; seed < 20; seed++) {
      expect(
          suggest(party, DateTime(2026, 10, 30, 16), seed: seed)
              .map((i) => i.id),
          contains('haunted'));
    }
  });

  test('a longer time is filled, and there is always something to do', () {
    const long =
        WhatNowChoice(who: WhoPlays.family, minutes: 30, mood: Mood.play);
    var filled = 0;
    for (var seed = 0; seed < 30; seed++) {
      final three = suggest(long, noon, seed: seed);
      expect(three.where((i) => i.isEffect).length, lessThan(3));
      filled += three.where((i) => i.minutes >= 15).length;
    }
    expect(filled, greaterThan(45));
  });

  test('what was asked is kept, and nonsense is not', () {
    const choice =
        WhatNowChoice(who: WhoPlays.little, minutes: 5, mood: Mood.party);
    expect(WhatNowChoice.decode(choice.encode()), choice);
    for (final bad in [null, '', 'a|b|c', 'kids|7|play', 'kids|15|sleep']) {
      expect(WhatNowChoice.decode(bad), const WhatNowChoice());
    }
  });
}
