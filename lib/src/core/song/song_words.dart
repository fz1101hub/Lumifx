import '../text_fold.dart';
import 'words/dutch.dart';
import 'words/english.dart';
import 'words/french.dart';
import 'words/german.dart';
import 'words/italian.dart';
import 'words/japanese.dart';
import 'words/portuguese.dart';
import 'words/spanish.dart';

/// What a song can speak of that lights can show.
enum SongThing {
  fire(3),
  candle(3),
  storm(3),
  rain(3),
  snow(3),
  sunrise(2),
  sun(3),
  sunset(2),
  moon(3),
  stars(3),
  space(3),
  rainbow(3),
  cloud(2),
  smoke(2),
  wind(2),
  sky(2),
  heaven(2),
  hell(2),
  sea(3),
  water(2),
  forest(2),
  flowers(2),
  autumn(3),
  desert(3),
  summer(2),
  night(2),
  light(2),
  city(1),
  road(1),
  home(1),
  world(1),
  eyes(1),
  fireworks(4),
  explosion(3),
  electric(3),
  siren(3),
  photo(3),
  diamond(3),
  crown(2),
  money(2),
  magic(3),
  ghost(3),
  poison(3),
  christmas(4),
  bell(3),
  clock(2),
  music(1),
  dance(2),
  jump(2),
  clap(4),
  walk(1),
  run(1),
  fly(2),
  fall(1),
  rise(1),
  spin(2),
  shiver(2),
  breath(1),
  phone(2),
  beast(2),
  fight(2),
  heart(1),
  heartbeat(2),
  kiss(2),
  tears(2),
  smile(2),
  dream(1),
  silence(2),
  sweet(2),
  wine(2),
  red(3),
  yellow(3),
  orange(3),
  green(3),
  blue(3),
  pink(3),
  purple(3),
  white(3),
  silver(3),
  gold(3);

  const SongThing(this.weight);

  /// How much it says: love is in every song, fireworks in few.
  final int weight;

  bool get isColour => index >= red.index;
}

/// How a part of a song feels, as far as its words tell.
enum SongFeeling { joy, sorrow, love, energy }

/// What one language calls things. Words are in lower case and without
/// accents (as [foldForSearch] leaves them), parted by spaces. A star
/// stands for any ending; `a+b` is said in that order.
///
/// Words that mean something else as often as not (the German "weiß", the
/// Spanish "llama") are left out: better no light than a wrong one.
class SongLanguage {
  const SongLanguage({
    required this.telling,
    required this.things,
    required this.feelings,
    this.other = '',
    required this.not,
    this.notAfter = '',
    this.undo = '',
    this.undoNext = '',
    required this.turn,
  });

  /// Small words it has and the others do not, to tell a song is in it.
  final String telling;

  final Map<SongThing, String> things;

  /// Words of a feeling that are not already one of the [things].
  final Map<SongFeeling, String> feelings;

  /// Ways to say something else altogether: "what the hell".
  final String other;

  /// Words that deny what follows: "no fire".
  final String not;

  /// And what comes before: "es regnet nicht".
  final String notAfter;

  /// Words that deny the denial: "don't *stop* dancing".
  final String undo;

  /// The same, only right after the denial: "no *para* de llover".
  final String undoNext;

  /// Words that start another thought, where a denial ends: "but".
  final String turn;
}

/// By the code of the language. Japanese, whose words are not parted by
/// spaces, is read apart.
const songLanguages = <String, SongLanguage>{
  'en': english,
  'it': italian,
  'de': german,
  'fr': french,
  'es': spanish,
  'nl': dutch,
  'pt': portuguese,
};

/// What a thing makes one feel, when it is named: how much of each.
const feelingsOfThings = <SongThing, Map<SongFeeling, double>>{
  SongThing.fire: {SongFeeling.energy: 0.5},
  SongThing.storm: {SongFeeling.energy: 0.7},
  SongThing.rain: {SongFeeling.sorrow: 0.5},
  SongThing.snow: {SongFeeling.sorrow: 0.3},
  SongThing.sun: {SongFeeling.joy: 0.6},
  SongThing.moon: {SongFeeling.love: 0.3},
  SongThing.stars: {SongFeeling.love: 0.2},
  SongThing.rainbow: {SongFeeling.joy: 0.8},
  SongThing.cloud: {SongFeeling.sorrow: 0.4},
  SongThing.heaven: {SongFeeling.love: 0.4},
  SongThing.hell: {SongFeeling.energy: 0.7},
  SongThing.flowers: {SongFeeling.love: 0.5},
  SongThing.autumn: {SongFeeling.sorrow: 0.6},
  SongThing.summer: {SongFeeling.joy: 0.6},
  SongThing.night: {SongFeeling.sorrow: 0.2},
  SongThing.eyes: {SongFeeling.love: 0.4},
  SongThing.fireworks: {SongFeeling.joy: 1},
  SongThing.explosion: {SongFeeling.energy: 1},
  SongThing.electric: {SongFeeling.energy: 1},
  SongThing.siren: {SongFeeling.energy: 0.8},
  SongThing.ghost: {SongFeeling.sorrow: 0.3},
  SongThing.christmas: {SongFeeling.joy: 1},
  SongThing.music: {SongFeeling.joy: 0.4},
  SongThing.dance: {SongFeeling.joy: 1},
  SongThing.jump: {SongFeeling.joy: 0.5, SongFeeling.energy: 0.5},
  SongThing.clap: {SongFeeling.joy: 1, SongFeeling.energy: 0.5},
  SongThing.run: {SongFeeling.energy: 0.5},
  SongThing.fly: {SongFeeling.joy: 0.3},
  SongThing.fall: {SongFeeling.sorrow: 0.3},
  SongThing.rise: {SongFeeling.joy: 0.3, SongFeeling.energy: 0.3},
  SongThing.spin: {SongFeeling.joy: 0.4},
  SongThing.shiver: {SongFeeling.love: 0.3},
  SongThing.breath: {SongFeeling.love: 0.2},
  SongThing.beast: {SongFeeling.energy: 0.8},
  SongThing.fight: {SongFeeling.energy: 1.2},
  SongThing.heart: {SongFeeling.love: 1},
  SongThing.heartbeat: {SongFeeling.love: 0.8},
  SongThing.kiss: {SongFeeling.love: 1.5},
  SongThing.tears: {SongFeeling.sorrow: 1.5},
  SongThing.smile: {SongFeeling.joy: 1.2},
  SongThing.dream: {SongFeeling.love: 0.3},
  SongThing.silence: {SongFeeling.sorrow: 0.5},
  SongThing.sweet: {SongFeeling.love: 0.5},
};

/// What a line says.
class LineReading {
  LineReading._(this.things, this.feelings);

  /// Each thing it speaks of, with the place of its word in the line.
  final List<(int, SongThing)> things;

  /// How much of each feeling is in it.
  final Map<SongFeeling, double> feelings;
}

final _token = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
final _kana = RegExp('[぀-ヿ]');

final _telling = {
  for (final MapEntry(:key, :value) in songLanguages.entries)
    key: value.telling.split(' ').toSet(),
};

/// Which of the app's languages [text] is in, the first one most: a song
/// may well be in two. `ja` for Japanese. English when nothing tells.
List<String> languagesOf(String text) {
  final counts = <String, int>{};
  for (final m in _token.allMatches(foldForSearch(text))) {
    final word = m[0]!;
    for (final MapEntry(:key, :value) in _telling.entries) {
      if (value.contains(word)) {
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
  }
  final order = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final most = order.isEmpty ? 0 : counts[order.first]!;
  return [
    if (_kana.allMatches(text).length >= 5) 'ja',
    for (final language in order)
      if (counts[language]! >= 3 && counts[language]! * 4 >= most) language,
    if (most < 3 && !_kana.hasMatch(text)) 'en',
  ];
}

/// What a word can be: a [SongThing], a [SongFeeling], or this.
enum _Else { other }

/// A [SongLanguage] ready to be looked into.
class _Lexicon {
  _Lexicon(SongLanguage language)
      : not = _set(language.not),
        notAfter = _set(language.notAfter),
        undo = _set(language.undo),
        undoNext = _set(language.undoNext),
        turn = _set(language.turn) {
    language.things.forEach(_add);
    language.feelings.forEach(_add);
    _add(_Else.other, language.other);
    for (final list in _phrases.values) {
      list.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    }
  }

  static Set<String> _set(String words) =>
      {...words.split(' ')}..removeWhere((word) => word.isEmpty);

  final Set<String> not, notAfter, undo, undoNext, turn;
  final _whole = <String, Enum>{};
  final _starts = <String, Enum>{};

  /// By their first word, the longer ones first.
  final _phrases = <String, List<(List<String>, Enum)>>{};

  /// What is listed twice, which one would silently win.
  final twice = <String>[];

  void _add(Enum meaning, String words) {
    for (final word in _set(words)) {
      if (word.contains('+')) {
        final parts = word.split('+');
        (_phrases[parts.first] ??= []).add((parts, meaning));
      } else {
        final star = word.endsWith('*');
        final bare = star ? word.substring(0, word.length - 1) : word;
        final into = star ? _starts : _whole;
        if (into.containsKey(bare)) {
          twice.add(word);
        }
        into[bare] = meaning;
      }
    }
  }

  /// What the words from [i] mean, and how many of them say it.
  (Enum, int)? at(List<String> words, int i) {
    for (final (phrase, meaning)
        in _phrases[words[i]] ?? const <(List<String>, Enum)>[]) {
      if (i + phrase.length > words.length) {
        continue;
      }
      var same = true;
      for (var k = 1; k < phrase.length && same; k++) {
        final part = phrase[k];
        same = part.endsWith('*')
            ? words[i + k].startsWith(part.substring(0, part.length - 1))
            : words[i + k] == part;
      }
      if (same) {
        return (meaning, phrase.length);
      }
    }
    final word = words[i];
    if (_whole[word] case final meaning?) {
      return (meaning, 1);
    }
    for (var length = word.length; length >= 2; length--) {
      if (_starts[word.substring(0, length)] case final meaning?) {
        return (meaning, 1);
      }
    }
    return null;
  }
}

final _lexicons = <String, _Lexicon>{};

_Lexicon? _lexiconOf(String language) {
  final words = songLanguages[language];
  return words == null ? null : _lexicons[language] ??= _Lexicon(words);
}

/// The words of [language] listed under two meanings: none, or one of the
/// two would be lost.
List<String> listedTwice(String language) =>
    _lexiconOf(language)?.twice ?? const [];

/// Where a sentence ends: a "no" before it denies nothing after it.
final _stop = RegExp(r'[.,;:!?()"“”«»¡¿…–—/\n]| - ');

/// The English "don't", "won't"… in two pieces, as the apostrophe leaves
/// them.
const _beforeT = {
  'don',
  'isn',
  'ain',
  'can',
  'won',
  'doesn',
  'didn',
  'wasn',
  'aren',
  'weren',
  'couldn',
  'wouldn',
  'shouldn',
  'haven',
  'hasn',
  'hadn',
};

/// "And" in the languages that deny after the word.
const _and = {'und', 'en', 'et'};

/// Whether the "t" at [i] is of a question that wants a yes: "won't you
/// stay", "don't you wanna dance". "Don't you cry" is none.
bool _isAsked(List<String> words, int i) {
  if (i + 1 >= words.length || words[i + 1] != 'you') {
    return false;
  }
  final verb = i + 2 < words.length ? words[i + 2] : '';
  return switch (words[i - 1]) {
    'don' || 'didn' => _wanted.contains(verb),
    _ => true,
  };
}

const _wanted = {
  'wanna',
  'want',
  'know',
  'see',
  'feel',
  'think',
  'wish',
  'hear',
  'just',
  'remember',
  'love',
};

/// Reads [line] in [languages].
LineReading readLine(String line, Iterable<String> languages) {
  final things = <(int, SongThing)>[];
  final feelings = <SongFeeling, double>{};
  void feel(SongFeeling feeling, double much) =>
      feelings[feeling] = (feelings[feeling] ?? 0) + much;

  void found(int place, Enum meaning, {required bool denied}) {
    switch (meaning) {
      case final SongThing thing when !denied:
        things.add((place, thing));
        feelingsOfThings[thing]?.forEach(feel);
      case final SongThing thing:
        // No love, no smile, no dancing: sad. No tears: neither.
        final lost = (feelingsOfThings[thing]?[SongFeeling.joy] ?? 0) +
            (feelingsOfThings[thing]?[SongFeeling.love] ?? 0);
        if (lost > 0) {
          feel(SongFeeling.sorrow, lost * 0.7);
        }
      case final SongFeeling feeling when !denied:
        feel(feeling, 1);
      case SongFeeling.joy || SongFeeling.love:
        feel(SongFeeling.sorrow, 0.7);
      default:
        break;
    }
  }

  final folded = foldForSearch(line);
  final tokens = _token.allMatches(folded).toList();
  final words = [for (final token in tokens) token[0]!];
  final taken = List.filled(words.length, false);

  /// Whether a sentence ends between two words that follow each other.
  bool parted(int i) =>
      folded.substring(tokens[i].end, tokens[i + 1].start).contains(_stop);

  for (final language in languages) {
    if (language == 'ja') {
      readJapanese(line, found);
      continue;
    }
    final lexicon = _lexiconOf(language);
    if (lexicon == null) {
      continue;
    }

    bool isNot(int i) => language == 'en' && words[i] == 't'
        ? i > 0 && _beforeT.contains(words[i - 1]) && !_isAsked(words, i)
        : lexicon.not.contains(words[i]);

    /// Up to two words of some length may stand in between: "I don't
    /// wanna see the rain", "non c'è più il sole".
    bool denied(int from, int to) {
      if (to - from > 1 && isNot(from)) {
        // "Without you" says it all, whatever comes before.
        return false;
      }
      var between = 0;
      var undone = false;
      for (var i = from - 1; i >= 0 && between <= 2; i--) {
        final word = words[i];
        if (parted(i) || lexicon.turn.contains(word)) {
          break;
        }
        if (isNot(i)) {
          return !undone && !lexicon.undoNext.contains(words[i + 1]);
        }
        undone = undone || lexicon.undo.contains(word);
        if (word.length > 3) {
          between++;
        }
      }
      between = 0;
      for (var i = to; i < words.length && between <= 1; i++) {
        final word = words[i];
        if (parted(i - 1) ||
            lexicon.turn.contains(word) ||
            _and.contains(word)) {
          break;
        }
        if (lexicon.notAfter.contains(word)) {
          return true;
        }
        between++;
      }
      return false;
    }

    for (var i = 0; i < words.length; i++) {
      if (taken[i]) {
        continue;
      }
      if (lexicon.at(words, i) case (final meaning, final length)?) {
        if (taken.getRange(i, i + length).contains(true)) {
          continue;
        }
        taken.fillRange(i, i + length, true);
        if (meaning != _Else.other) {
          found(tokens[i].start, meaning, denied: denied(i, i + length));
        }
        i += length - 1;
      }
    }
  }
  things.sort((a, b) => a.$1.compareTo(b.$1));
  return LineReading._(things, feelings);
}
