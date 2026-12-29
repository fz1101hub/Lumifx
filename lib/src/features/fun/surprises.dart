/// What a family hides behind the days of a calendar: words, a photo or a
/// voice of their own. The words are kept here; photos and voices are files
/// beside the recordings, under [filesOf] and the day.
class SurpriseCalendar {
  const SurpriseCalendar({
    this.days = 7,
    this.opened = const {},
    this.notes = const {},
  });

  /// How many days before the big day there is something to open (for a
  /// countdown; the advent calendar has its own 24).
  final int days;

  /// The days opened already, as nights left to the big day (the advent
  /// calendar keeps its own).
  final Set<int> opened;

  /// The days prepared, and their words: empty for one with only a photo
  /// or a voice.
  final Map<int, String> notes;

  /// The id of the advent calendar's; a countdown's is that of the
  /// countdown.
  static const adventId = 'advent';

  static const dayChoices = [7, 10, 14, 24];
  static const maxDays = 24;
  static const maxText = 240;

  /// Where the photos and voices of calendar [id] are kept.
  static String filesOf(String id) => 'surprise_$id';

  SurpriseCalendar copyWith({
    int? days,
    Set<int>? opened,
    Map<int, String>? notes,
  }) =>
      SurpriseCalendar(
        days: days ?? this.days,
        opened: opened ?? this.opened,
        notes: notes ?? this.notes,
      );

  Map<String, Object?> toJson() => {
        'days': days,
        'opened': [...opened],
        'notes': {
          for (final MapEntry(:key, :value) in notes.entries) '$key': value,
        },
      };

  static SurpriseCalendar? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final days = json['days'];
    final opened = json['opened'];
    final notes = json['notes'];
    bool isDay(int? day) => day != null && day >= 0 && day <= maxDays;
    return SurpriseCalendar(
      days: days is int && days >= 1 && days <= maxDays ? days : 7,
      opened: {
        if (opened is List)
          for (final day in opened)
            if (day is int && isDay(day)) day,
      },
      notes: {
        if (notes is Map)
          for (final MapEntry(:key, :value) in notes.entries)
            if (key is String && isDay(int.tryParse(key)) && value is String)
              int.parse(key): cut(value),
      },
    );
  }

  /// [text] no longer than it may be, never through the middle of an emoji.
  static String cut(String text) => text.runes.length <= maxText
      ? text
      : String.fromCharCodes(text.runes.take(maxText));
}
