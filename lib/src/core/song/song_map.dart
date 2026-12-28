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

/// What the lights of a song need of its words: moments and parts, none of
/// the words themselves.
class SongMap {
  const SongMap({this.moments = const [], this.parts = const []});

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
    return SongMap(
      moments: _momentsOf([
        for (final line in lines)
          for (final (place, thing) in thingsIn(line.text, languages))
            (line.timeAt(place), thing),
      ]),
      parts: _partsOf(lines, duration),
    );
  }

  static const empty = SongMap();

  /// In order of time, one at a time.
  final List<SongMoment> moments;

  /// Where each part starts, in order; the first at zero.
  final List<(Duration, SongPart)> parts;

  /// The part being sung at [position].
  SongPart partAt(Duration position) {
    var part = SongPart.verse;
    for (final (at, next) in parts) {
      if (at > position) {
        break;
      }
      part = next;
    }
    return part;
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
        } else if (word.$2 == other.$2) {
          least = word.$2 == SongThing.heart
              ? const Duration(seconds: 30)
              : const Duration(seconds: 8);
        } else {
          least = const Duration(seconds: 5);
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
