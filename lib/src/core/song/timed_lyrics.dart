import 'package:yaml/yaml.dart';

/// A line of a song, with when it is sung.
class TimedLine {
  const TimedLine(this.at, this.text, {this.end, this.marks = const []});

  final Duration at;

  /// When it is over; null when nobody wrote it down.
  final Duration? end;
  final String text;

  /// When the letter at each place of [text] is sung, for lines timed word
  /// by word.
  final List<(int, Duration)> marks;

  bool get isBlank => text.trim().isEmpty;
}

/// The words of a song with their times, and the language they are in
/// (such as `it`) when somebody said so.
class TimedLyrics {
  const TimedLyrics(this.lines, {this.language});

  static const none = TimedLyrics([]);

  final List<TimedLine> lines;
  final String? language;

  bool get isEmpty => lines.every((line) => line.isBlank);
}

final _tag = RegExp(r'\[(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)\]');
final _word = RegExp(r'<(\d{1,3}):(\d{1,2}(?:[.:]\d{1,3})?)>');

Duration _time(Match m) => Duration(
      minutes: int.parse(m[1]!),
      microseconds: (double.parse(m[2]!.replaceFirst(':', '.')) * 1e6).round(),
    );

/// Reads the usual format of timed words: `[01:23.45] a line`, several
/// times before a line sung again, `<01:23.90>` before a word where known.
/// A line without words says when the one before ends.
TimedLyrics parseLrc(String text) {
  final lines = <TimedLine>[];
  for (final raw in text.split('\n')) {
    final tags = <Duration>[];
    var rest = raw.trim();
    for (var m = _tag.matchAsPrefix(rest);
        m != null;
        m = _tag.matchAsPrefix(rest)) {
      tags.add(_time(m));
      rest = rest.substring(m.end).trimLeft();
    }
    if (tags.isEmpty) {
      continue; // "[ar: ...]", or nothing at all
    }
    final words = StringBuffer();
    final marks = <(int, Duration)>[];
    var from = 0;
    for (final m in _word.allMatches(rest)) {
      words.write(rest.substring(from, m.start));
      marks.add((words.length, _time(m)));
      from = m.end;
    }
    words.write(rest.substring(from));
    for (final at in tags) {
      lines.add(TimedLine(at, words.toString(),
          // Times of its first singing only.
          marks: tags.length == 1 ? marks : const []));
    }
  }
  lines.sort((a, b) => a.at.compareTo(b.at));
  return TimedLyrics(lines);
}

/// Reads a Lyricsfile (YAML): lines with a start and an end, and each word
/// with its own start where [hasWords]. Empty when it is no such thing.
TimedLyrics parseLyricsfile(String text) {
  final Object? file;
  try {
    file = loadYaml(text);
  } on YamlException {
    return TimedLyrics.none;
  }
  if (file is! Map) {
    return TimedLyrics.none;
  }
  Duration? time(Object? ms) =>
      ms is num && ms >= 0 ? Duration(milliseconds: ms.round()) : null;
  final lines = <TimedLine>[];
  if (file['lines'] case final List<Object?> all) {
    for (final line in all) {
      if (line is! Map) {
        continue;
      }
      final at = time(line['start_ms']);
      if (at == null) {
        continue;
      }
      var words = _wordsIn(line['text']);
      final marks = <(int, Duration)>[];
      if (line['words'] case final List<Object?> parts when parts.isNotEmpty) {
        final joined = StringBuffer();
        for (final part in parts) {
          if (part is! Map) {
            continue;
          }
          if (time(part['start_ms']) case final start?) {
            marks.add((joined.length, start));
          }
          joined.write(_wordsIn(part['text']));
        }
        words = joined.toString();
      }
      lines.add(TimedLine(at, words, end: time(line['end_ms']), marks: marks));
    }
  }
  lines.sort((a, b) => a.at.compareTo(b.at));
  final about = file['metadata'];
  final language = about is Map ? about['language'] : null;
  return TimedLyrics(lines,
      language: language is String && language.length >= 2
          ? language.substring(0, 2).toLowerCase()
          : null);
}

/// Words, or a number that is sung. Anything else in their place is no
/// text, and written out could be endless: a small file can hold lists of
/// lists of lists.
String _wordsIn(Object? value) =>
    value is String || value is num || value is bool ? '$value' : '';
