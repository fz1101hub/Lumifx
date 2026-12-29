import 'dart:math' as math;

import '../text_fold.dart';
import 'song_words.dart';
import 'timed_lyrics.dart';

/// A word that lights can show, when it is sung and for how long it stays.
class SongMoment {
  const SongMoment(this.at, this.length, this.thing);

  final Duration at;
  final Duration length;
  final SongThing thing;

  Duration get end => at + length;

  @override
  String toString() => 'SongMoment($at, ${thing.name}, $length)';
}

enum SongPart {
  verse,

  /// Words that come back: brighter.
  chorus,

  /// No one sings for a while.
  instrumental,
}

/// What the lights of a song need of its words: moments, parts and
/// feelings, none of the words themselves.
class SongMap {
  const SongMap({
    this.moments = const [],
    this.parts = const [],
    this.feelings = const [],
  });

  /// Reads the [lyrics] of a song that lasts [duration].
  factory SongMap.of(TimedLyrics lyrics, {Duration? duration}) {
    final lines = _timed(lyrics.lines, duration);
    if (lines.isEmpty) {
      return empty;
    }
    final all = [for (final line in lines) line.text].join('\n');
    final languages = {
      if (lyrics.language case final said?) said,
      ...languagesOf(all),
    };
    final readings = [for (final line in lines) readLine(line.text, languages)];
    final parts = _partsOf(lines, duration);
    return SongMap(
      moments: _momentsOf([
        for (final (i, line) in lines.indexed)
          for (final (place, thing) in readings[i].things)
            (line.timeAt(place), thing),
      ]),
      parts: parts,
      feelings:
          _feelingsOf(lines, [for (final r in readings) r.feelings], parts),
    );
  }

  static const empty = SongMap();

  /// In order of time, one at a time.
  final List<SongMoment> moments;

  /// Where each part starts, in order; the first at zero.
  final List<(Duration, SongPart)> parts;

  /// Where the song starts to feel some way, in order; the first at zero.
  /// Null where its words do not tell.
  final List<(Duration, SongFeeling?)> feelings;

  /// The part being sung at [position].
  SongPart partAt(Duration position) => _at(parts, position) ?? SongPart.verse;

  /// Whether any of a chorus is sung from [from] to [to].
  bool hasChorusBetween(Duration from, Duration to) {
    for (final (i, (at, part)) in parts.indexed) {
      if (at > to) {
        break;
      }
      if (part == SongPart.chorus &&
          (i + 1 == parts.length || parts[i + 1].$1 > from)) {
        return true;
      }
    }
    return false;
  }

  /// How the song feels at [position].
  SongFeeling? feelingAt(Duration position) =>
      _at<SongFeeling?>(feelings, position);

  static T? _at<T>(List<(Duration, T)> starts, Duration position) {
    T? value;
    for (final (at, next) in starts) {
      if (at > position) {
        break;
      }
      value = next;
    }
    return value;
  }

  /// Without words for this long, a part is played and not sung.
  static const _silence = Duration(seconds: 8);

  /// The same words after at least this long are a chorus, and not the same
  /// thing said twice.
  static const _comesBack = Duration(seconds: 20);

  static List<_Line> _timed(List<TimedLine> lines, Duration? duration) {
    // How fast this song is sung: letters a second, where one line follows
    // another closely.
    final paces = <double>[];
    for (var i = 0; i + 1 < lines.length; i++) {
      final gap = (lines[i + 1].at - lines[i].at).inMilliseconds / 1000;
      final letters = lines[i].text.trim().length;
      if (letters >= 8 && gap > 0.4 && gap < 6) {
        paces.add(letters / gap);
      }
    }
    paces.sort();
    final pace =
        paces.isEmpty ? 11.0 : paces[paces.length ~/ 2].clamp(4.0, 30.0);
    final result = <_Line>[];
    for (final (i, line) in lines.indexed) {
      if (line.isBlank) {
        continue;
      }
      final next = i + 1 < lines.length ? lines[i + 1].at : duration;
      var end = line.end;
      if (end == null || end <= line.at) {
        end = line.at +
            Duration(
                milliseconds:
                    math.max(600, line.text.length / pace * 1000).round());
      }
      if (next != null && end > next && next > line.at) {
        end = next;
      }
      result.add(_Line(line.at, end, line.text, line.marks));
    }
    return result;
  }

  /// Not every word becomes a light, or the room would not stay still:
  /// what says most comes first, and each has time to be seen.
  static List<SongMoment> _momentsOf(List<(Duration, SongThing)> words) {
    final order = [...words]..sort((a, b) {
        final byWeight = b.$2.weight.compareTo(a.$2.weight);
        return byWeight != 0 ? byWeight : a.$1.compareTo(b.$1);
      });
    final chosen = <(Duration, SongThing)>[];
    for (final word in order) {
      final free = chosen.every((other) {
        final apart = (word.$1 - other.$1).abs();
        final Duration least;
        if (word.$2.isColour && other.$2.isColour && word.$2 != other.$2) {
          // "Red and yellow and pink and green": one after the other.
          least = const Duration(milliseconds: 500);
        } else {
          // Love, a street, a song: what is in every verse waits longer.
          final same = word.$2 == other.$2;
          least = Duration(
              seconds: switch (word.$2.weight) {
            1 => same ? 30 : 12,
            2 => same ? 12 : 7,
            _ => same ? 8 : 5,
          });
        }
        return apart >= least;
      });
      if (free) {
        chosen.add(word);
      }
    }
    chosen.sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final (i, (at, thing)) in chosen.indexed)
        SongMoment(
          at,
          i + 1 < chosen.length && chosen[i + 1].$1 - at < _stay
              ? chosen[i + 1].$1 - at
              : _stay,
          thing,
        ),
    ];
  }

  static const _stay = Duration(seconds: 6);

  /// Verse by verse, for a word alone tells little. What is around it
  /// counts too, and the whole song: a cheerful word in a sad song does not
  /// turn the lights around.
  static List<(Duration, SongFeeling?)> _feelingsOf(
    List<_Line> lines,
    List<Map<SongFeeling, double>> read,
    List<(Duration, SongPart)> parts,
  ) {
    final verses = <_Verse>[];
    final song = _Feelings();
    final chorus = _Feelings();
    var choruses = 0;
    for (final (i, line) in lines.indexed) {
      final isChorus = _at(parts, line.at) == SongPart.chorus;
      if (verses.isEmpty ||
          isChorus != verses.last.isChorus ||
          line.at - verses.last.at >= _longest ||
          (line.at - lines[i - 1].end >= _breath &&
              line.at - verses.last.at >= _shortest)) {
        verses.add(_Verse(line.at, isChorus: isChorus));
        choruses += isChorus ? 1 : 0;
      }
      verses.last.feelings.addAll(read[i]);
      song.addAll(read[i]);
      if (isChorus) {
        chorus.addAll(read[i]);
      }
    }

    // How a verse of this song feels, more or less.
    final usual = _Feelings()..add(song, 1 / verses.length);
    final result = <(Duration, SongFeeling?)>[];
    for (final (i, verse) in verses.indexed) {
      final sum = _Feelings()..add(usual, 0.5);
      if (verse.isChorus) {
        // Sung again, it feels as it did.
        sum.add(chorus, 1 / choruses);
      } else {
        sum.add(verse.feelings);
        for (final near in [i - 1, i + 1]) {
          if (near >= 0 && near < verses.length) {
            sum.add(verses[near].feelings, 0.25);
          }
        }
      }
      // Songs speak of love whatever they are about.
      sum.of[SongFeeling.love.index] *= 0.7;

      final most = sum.most;
      final before = result.isEmpty ? null : result.last.$2;
      final SongFeeling? feeling;
      if (most < _enough) {
        // It says little: as before, if this is how the song goes.
        final goesOn = before != null && usual.of[before.index] >= _enough / 2;
        feeling = goesOn ? before : null;
      } else if (before != null && sum.of[before.index] >= most * 0.8) {
        feeling = before;
      } else {
        feeling = SongFeeling.values[sum.of.indexOf(most)];
      }
      if (result.isEmpty) {
        result.add((Duration.zero, feeling));
      } else if (feeling != before) {
        if (verse.at - result.last.$1 < _shortest) {
          // Over before it was seen.
          result.removeLast();
        }
        if (result.isEmpty || result.last.$2 != feeling) {
          result.add((result.isEmpty ? Duration.zero : verse.at, feeling));
        }
      }
    }
    return result;
  }

  /// A pause this long parts two verses.
  static const _breath = Duration(seconds: 3);

  /// And no verse is longer, or worth new lights if it is shorter.
  static const _longest = Duration(seconds: 35);
  static const _shortest = Duration(seconds: 10);

  /// Less than this does not tell how a verse feels.
  static const _enough = 1.0;

  static List<(Duration, SongPart)> _partsOf(
      List<_Line> lines, Duration? duration) {
    String bare(String text) => foldForSearch(text)
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
    final keys = [for (final line in lines) bare(line.text)];
    final times = <String, List<Duration>>{};
    for (final (i, key) in keys.indexed) {
      (times[key] ??= []).add(lines[i].at);
    }
    // A line comes back when it is sung again much later.
    final back = [
      for (final key in keys)
        key.length >= 6 && times[key]!.last - times[key]!.first >= _comesBack,
    ];
    // Two such lines at least, or a word said now and then would do.
    bool chorusAt(int i) =>
        back[i] &&
        ((i > 0 && back[i - 1]) || (i + 1 < back.length && back[i + 1]));

    final parts = <(Duration, SongPart)>[];
    void add(Duration at, SongPart part) {
      if (parts.isEmpty || parts.last.$2 != part) {
        parts.add((at, part));
      }
    }

    add(Duration.zero,
        lines.first.at >= _silence ? SongPart.instrumental : SongPart.verse);
    for (final (i, line) in lines.indexed) {
      if (i > 0 && line.at - lines[i - 1].end >= _silence) {
        add(lines[i - 1].end, SongPart.instrumental);
      }
      add(i == 0 && line.at < _silence ? Duration.zero : line.at,
          chorusAt(i) ? SongPart.chorus : SongPart.verse);
    }
    if (duration != null && duration - lines.last.end >= _silence) {
      add(lines.last.end, SongPart.instrumental);
    }
    // The very first may have been put twice at zero.
    return [
      for (final (i, part) in parts.indexed)
        if (i + 1 == parts.length || parts[i + 1].$1 > part.$1) part,
    ];
  }
}

/// Lines sung in one go, which feel the same.
class _Verse {
  _Verse(this.at, {required this.isChorus});

  final Duration at;
  final bool isChorus;
  final feelings = _Feelings();
}

/// How much of each feeling, by its place in [SongFeeling.values].
extension type _Feelings._(List<double> of) {
  _Feelings() : of = List.filled(SongFeeling.values.length, 0);

  void add(_Feelings other, [double times = 1]) {
    for (var i = 0; i < of.length; i++) {
      of[i] += other.of[i] * times;
    }
  }

  void addAll(Map<SongFeeling, double> other) =>
      other.forEach((feeling, much) => of[feeling.index] += much);

  double get most => of.reduce(math.max);
}

/// A sung line, with an end.
class _Line {
  const _Line(this.at, this.end, this.text, this.marks);

  final Duration at;
  final Duration end;
  final String text;
  final List<(int, Duration)> marks;

  /// When the word at [place] is sung: as written down, or as far into the
  /// line as it is into its letters.
  Duration timeAt(int place) {
    if (marks.isNotEmpty) {
      var time = at;
      for (final (from, sung) in marks) {
        if (from > place) {
          break;
        }
        time = sung;
      }
      return time;
    }
    return at + (end - at) * (place / math.max(1, text.length));
  }
}
