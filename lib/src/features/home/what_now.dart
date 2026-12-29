import 'dart:math' as math;

import 'seasons.dart';

/// Who is in the room.
enum WhoPlays { little, kids, family, grownUps }

/// What they feel like doing.
enum Mood { calm, play, party }

/// What was asked of "What shall we do now?".
class WhatNowChoice {
  const WhatNowChoice({
    this.who = WhoPlays.kids,
    this.minutes = 15,
    this.mood = Mood.play,
  });

  final WhoPlays who;
  final int minutes;
  final Mood mood;

  static const minuteChoices = [5, 15, 30];

  WhatNowChoice copyWith({WhoPlays? who, int? minutes, Mood? mood}) =>
      WhatNowChoice(
        who: who ?? this.who,
        minutes: minutes ?? this.minutes,
        mood: mood ?? this.mood,
      );

  String encode() => '${who.name}|$minutes|${mood.name}';

  static WhatNowChoice decode(String? text) {
    final parts = (text ?? '').split('|');
    if (parts.length != 3) {
      return const WhatNowChoice();
    }
    final who = WhoPlays.values.asNameMap()[parts[0]];
    final minutes = int.tryParse(parts[1]);
    final mood = Mood.values.asNameMap()[parts[2]];
    return who == null || mood == null || !minuteChoices.contains(minutes)
        ? const WhatNowChoice()
        : WhatNowChoice(who: who, minutes: minutes!, mood: mood);
  }

  @override
  bool operator ==(Object other) =>
      other is WhatNowChoice &&
      other.who == who &&
      other.minutes == minutes &&
      other.mood == mood;

  @override
  int get hashCode => Object.hash(who, minutes, mood);
}

/// Something to do with the lights: a feature or an effect of the app.
class Idea {
  const Idea.feature(
    this.id,
    this.who,
    this.moods,
    this.minutes, {
    this.hours,
    this.season,
  }) : isEffect = false;

  const Idea.effect(
    this.id,
    this.who,
    this.moods,
    this.minutes, {
    this.hours,
    this.season,
  }) : isEffect = true;

  /// Of an `AppFeature`, or of an effect when [isEffect].
  final String id;
  final bool isEffect;
  final Set<WhoPlays> who;
  final Set<Mood> moods;

  /// How long it takes, at the least.
  final int minutes;

  /// The hours it makes sense in, from the first to before the second.
  final (int, int)? hours;

  /// The time of year it is for, if not for all of it.
  final Season? season;

  bool fits(WhatNowChoice choice, DateTime now) {
    final hours = this.hours;
    return who.contains(choice.who) &&
        moods.contains(choice.mood) &&
        minutes <= choice.minutes &&
        (hours == null || (now.hour >= hours.$1 && now.hour < hours.$2)) &&
        (season == null || season == seasonOf(now));
  }
}

const _little = {WhoPlays.little};
const _children = {WhoPlays.little, WhoPlays.kids};
const _young = {WhoPlays.kids, WhoPlays.family};
const _families = {WhoPlays.little, WhoPlays.kids, WhoPlays.family};
const _older = {WhoPlays.kids, WhoPlays.family, WhoPlays.grownUps};
const _together = {WhoPlays.family, WhoPlays.grownUps};
const _grownUps = {WhoPlays.grownUps};
const _everyone = {...WhoPlays.values};

const _calm = {Mood.calm};
const _play = {Mood.play};
const _party = {Mood.party};

/// From late afternoon to bedtime.
const _evening = (17, 24);

/// Everything "What shall we do now?" can answer.
const ideas = [
  // Calm.
  Idea.feature('breathe', _everyone, _calm, 5),
  Idea.feature('moon', _everyone, _calm, 5, hours: _evening),
  Idea.feature('feelings', _children, _calm, 5),
  Idea.feature('stickers', _children, _calm, 5),
  Idea.feature('lullabies', _children, _calm, 5),
  Idea.feature('storyMaker', _families, _calm, 5),
  Idea.feature('listeningStories', _families, {Mood.calm, Mood.play}, 5),
  Idea.feature('dreamDiary', _young, _calm, 5, hours: (5, 12)),
  Idea.feature('ritual', _children, _calm, 15, hours: _evening),
  Idea.feature('monsterSpray', _children, {Mood.calm, Mood.play}, 5,
      hours: _evening),
  Idea.feature('napLight', _little, _calm, 30, hours: (11, 17)),
  Idea.feature('lightBoard', _older, {Mood.calm, Mood.play}, 5),
  Idea.feature('cinema', _together, _calm, 30, hours: _evening),
  Idea.effect('counting_sheep', _children, _calm, 5, hours: _evening),
  Idea.effect('sleepy_train', _children, _calm, 5),
  Idea.effect('lighthouse_keeper', _families, _calm, 5),
  Idea.effect('sleeping_dragon', _families, _calm, 5),
  Idea.effect('toy_box', _children, {Mood.calm, Mood.play}, 5),
  Idea.effect('world_aurora', _older, _calm, 5),
  Idea.effect('world_cherry', _older, _calm, 5),
  Idea.effect('world_savanna', _families, _calm, 5),
  Idea.effect('show_gymnopedie', _together, _calm, 5),
  Idea.effect('fireplace', _everyone, _calm, 15, hours: _evening),
  Idea.effect('aurora', _older, _calm, 15),
  Idea.effect('candlelit_dinner', _grownUps, _calm, 30, hours: _evening),
  Idea.effect('reading_light', _older, _calm, 15),
  Idea.effect('silent_snowfall', _everyone, _calm, 5, season: Season.christmas),

  // Playing.
  Idea.feature('piano', _everyone, _play, 5),
  Idea.feature('rhythm', _everyone, {Mood.play, Mood.party}, 5),
  Idea.feature('gameSimon', _older, _play, 5),
  Idea.feature('countLights', _little, _play, 5),
  Idea.feature('farm', _little, _play, 5),
  Idea.feature('colourMixing', _children, _play, 5),
  Idea.feature('colourWords', _young, _play, 5),
  Idea.feature('hotCold', _families, _play, 5),
  Idea.feature('sing', _everyone, {Mood.play, Mood.party}, 5),
  Idea.feature('redLightGreenLight', _families, _play, 5),
  Idea.feature('colourHunt', _families, _play, 5),
  Idea.feature('hideSeek', _families, _play, 15),
  Idea.feature('morse', _older, _play, 15),
  Idea.feature('familyQuiz', _families, _play, 15),
  Idea.feature('treasureHunt', _young, _play, 30),
  Idea.feature('boardGame', _older, _play, 30),
  Idea.effect('game_night', _together, _play, 30, hours: _evening),
  Idea.effect('hidden_treasure', _families, _play, 5),
  Idea.effect('rocket_to_the_moon', _families, _play, 5),
  Idea.effect('show_bumblebee', _older, _play, 5),
  Idea.effect('easter_egg_hunt', _families, _play, 5, season: Season.easter),
  Idea.effect('trick_or_treat', _families, _play, 5, season: Season.halloween),

  // A party.
  Idea.feature('statues', _families, {Mood.play, Mood.party}, 5),
  Idea.feature('goal', _everyone, _party, 5),
  Idea.feature('birthday', _everyone, _party, 15),
  Idea.feature('haunted', _older, _party, 15, season: Season.halloween),
  Idea.feature('christmasShow', _everyone, _party, 5, season: Season.christmas),
  Idea.effect('show_can_can', _everyone, _party, 5),
  Idea.effect('show_russian_dance', _everyone, _party, 5),
  Idea.effect('show_mountain_king', _everyone, _party, 5),
  Idea.effect('show_radetzky_march', _families, _party, 5),
  Idea.effect('carnival_parade', _families, _party, 5),
  Idea.effect('disco', _everyone, _party, 15),
  Idea.effect('aperitivo', _grownUps, _party, 30, hours: _evening),
  Idea.effect('show_neon', _older, _party, 5),
  Idea.effect('new_year_countdown', _everyone, _party, 5,
      season: Season.newYear),
];

/// Up to [count] ideas for [choice] at [now], the best first: those that
/// fill the time, those of the season and of the evening come before.
///
/// [allowed] leaves out what this home cannot do or has hidden; [skip],
/// what was suggested already. When too few are left, what was skipped
/// comes back. [seed] changes the answer from one time to the next.
List<Idea> suggest(
  WhatNowChoice choice,
  DateTime now, {
  bool Function(Idea idea)? allowed,
  Set<String> skip = const {},
  int seed = 0,
  int count = 3,
}) {
  final fitting = [
    for (final idea in ideas)
      if (idea.fits(choice, now) && (allowed?.call(idea) ?? true)) idea,
  ];
  final random = math.Random(seed);
  final scores = {
    for (final idea in fitting)
      idea.id: random.nextDouble() +
          0.8 * (idea.minutes / choice.minutes) +
          (idea.season != null ? 1.2 : 0) +
          (idea.hours != null ? 0.4 : 0) -
          // Last of all, but there when nothing else is.
          (skip.contains(idea.id) ? 10 : 0),
  };
  fitting.sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
  // Not three effects to watch, when there is something to do as well.
  final chosen = <Idea>[];
  final put = <Idea>[];
  for (final idea in fitting) {
    final effects = chosen.where((i) => i.isEffect).length;
    (idea.isEffect && effects >= count - 1 ? put : chosen).add(idea);
  }
  return [...chosen, ...put].take(count).toList();
}
