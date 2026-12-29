import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/core/speech/speaker.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_story.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/paths/path_story.dart';
import 'package:lumifx/src/features/tales/tale.dart';

/// What the lamps do is what the words say, when they say it.
void main() {
  final english = lookupAppLocalizations(const Locale('en'));
  final library =
      EffectLibrary(PreferencesController(store: InMemoryKeyValueStore()));

  List<(LightingEffect, Map<int, List<int>>)> told(AppLocalizations l10n) => [
        for (final id in storyNarration.keys)
          (effectById(id)!, storyBeats[id] ?? const {}),
        for (final story in pathStories)
          for (final part in story.parts)
            (story.effectOf(part, l10n), part.beats),
        for (final story in listeningStories)
          for (final part in story.parts)
            (story.effectOf(part, l10n), part.beats),
        for (final quest in TaleQuest.values)
          for (final place in TalePlace.values)
            if (Tale(
                    hero: TaleHero.fox, place: place, quest: quest, name: 'Ada')
                case final tale)
              (tale.effect(l10n), tale.beats),
      ];

  /// The lights that come at [second] every time the story is told.
  Iterable<EffectEvent> lightsAt(LightingEffect effect, int second) =>
      effect.events.where((e) =>
          e.at == Duration(seconds: second) &&
          ((e.parameters['chance'] as num?) ?? 1) >= 1);

  test('the sentences with lights of their own are there in every language',
      () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      for (final (effect, beats) in told(l10n)) {
        final lines = narrationOf(effect, l10n, library);
        for (final MapEntry(key: at, value: later) in beats.entries) {
          final (_, text) = lines.singleWhere((line) => line.$1 == at);
          expect(sentencesOf(text), hasLength(later.length + 1),
              reason: '$locale ${effect.id}: "$text"');
        }
        final spoken = spokenLinesOf(effect, lines);
        for (var i = 1; i < spoken.length; i++) {
          expect(spoken[i].$1, greaterThan(spoken[i - 1].$1),
              reason: '$locale ${effect.id}');
        }
        expect(Duration(seconds: spoken.last.$1), lessThan(effect.cycleLength));
      }
    }
  });

  test('each of those sentences has its light, every time', () {
    // Only a pause in the telling: no light of their own.
    const pauses = {
      'meteor_shower 9', // "Make a wish."
      'dinosaur_valley 24', // "Hide behind the ferns!"
      'dinosaur_valley 28', // "closer…": one of the steps.
    };
    for (final (effect, beats) in told(english)) {
      for (final second in beats.values.expand((later) => later)) {
        if (!pauses.contains('${effect.id} $second')) {
          expect(lightsAt(effect, second), isNotEmpty,
              reason: '${effect.id} at $second s');
        }
      }
    }
  });

  test('no line is told in silence: the lights change with each of them', () {
    // The first line has the background it opens with. Of the others, only
    // these wait: for what comes next, or for the fact at the end.
    const quiet = {
      'mischievous_ghost 17', // "Where did it go?"
      'meteor_shower 13', // "Count them with me…"
      'deep_sea_glow 21', // "Listen…"
      'pumpkin_patch 17', // "Wait…"
      'witches_cauldron 21', // "Oh no, the wrong ingredient!"
      'world_aurora 44',
      'world_cherry 43',
      'world_sahara 51',
      'world_amazon 48',
    };
    final silent = <String>{
      for (final id in storyNarration.keys)
        for (final (at, _) in storyNarration[id]!.skip(1))
          if (lightsAt(effectById(id)!, at).isEmpty) '$id $at',
    };
    expect(silent, quiet);
  });

  test('what is named is what is seen, as it is named', () {
    bool strikes(EffectEvent e) => e.type == EffectEventTypes.lightning;
    final seen = <String, (bool Function(EffectEvent), int)>{
      // The whole room is lit by lightning.
      r'lightning|another flash|^flash': (
        (e) => strikes(e) && e.parameters['target'] == 'all',
        4
      ),
      r'^(boom|clang|crackle)!|fire the cannons': (strikes, 6),
      'footsteps': ((e) => e.type == EffectEventTypes.footsteps, 3),
      r'^a shooting star|^and another': (
        (e) =>
            e.type == EffectEventTypes.travel &&
            e.parameters['pattern'] == 'sweep',
        3
      ),
      r'goes dark|go out|candles flicker|fade into|lights out|blew out': (
        (e) => e.type == EffectEventTypes.dim,
        4
      ),
      r'^gold!|treasure chest|^boo!|^a roar|^roar|^bong|^dong|fireball|lift-off':
          ((e) => e.type == EffectEventTypes.magicFlash, 4),
    };
    for (final MapEntry(key: words, value: (light, least)) in seen.entries) {
      var found = 0;
      for (final id in storyNarration.keys) {
        final effect = effectById(id)!;
        final lines = narrationOf(effect, english, library);
        for (final (at, text) in spokenLinesOf(effect, lines)) {
          if (RegExp(words, caseSensitive: false).hasMatch(text)) {
            found++;
            expect(lightsAt(effect, at).any(light), isTrue,
                reason: '$id at $at s: "$text"');
          }
        }
      }
      expect(found, greaterThanOrEqualTo(least), reason: words);
    }
    // "Closer… closer…": louder with each step, not fading away.
    final closer = lightsAt(effectById('dinosaur_valley')!, 26).single;
    expect(closer.parameters['crescendo'], greaterThan(0));
  });

  test('a hero whose name has a full stop is not cut in two', () {
    const tale = Tale(
      hero: TaleHero.owl,
      place: TalePlace.forest,
      quest: TaleQuest.star,
      name: 'Dr. Owl',
    );
    final lines = tale.narration(english);
    expect(spokenLinesOf(tale.effect(english), lines), lines);
  });

  test('a tale kept among the own stories keeps lights that fit', () {
    StoryMomentKind kindOf(TaleQuest quest, int line) => Tale(
          hero: TaleHero.fox,
          place: TalePlace.space,
          quest: quest,
          name: 'Ada',
        ).toUserStory(english).moments[line].kind;
    expect(kindOf(TaleQuest.star, 1), StoryMomentKind.whoosh);
    expect(kindOf(TaleQuest.dark, 2), StoryMomentKind.darkness);
    expect(kindOf(TaleQuest.star, 2), StoryMomentKind.spark);
    expect(kindOf(TaleQuest.treasure, 3), StoryMomentKind.footsteps);
  });
}
