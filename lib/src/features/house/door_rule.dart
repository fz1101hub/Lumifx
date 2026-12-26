/// What LumiFX does about a door or a window with a Hue contact sensor.
class DoorRule {
  const DoorRule({this.welcome, this.eveningsOnly = true, this.warnAfter});

  /// The room whose lamps come on as the door opens (the group's id).
  final String? welcome;

  /// Welcome only when it is likely dark (see [isEvening]).
  final bool eveningsOnly;

  /// Warn when it has been open this long; null never.
  final Duration? warnAfter;

  static const warnChoices = [5, 10, 20, 30, 60];

  static const eveningFrom = 17;
  static const eveningTo = 8;

  static bool isEvening(DateTime now) =>
      now.hour >= eveningFrom || now.hour < eveningTo;

  /// Nothing to do.
  bool get isEmpty => welcome == null && warnAfter == null;

  bool welcomesAt(DateTime now) =>
      welcome != null && (!eveningsOnly || isEvening(now));

  Map<String, Object> toJson() => {
        if (welcome case final welcome?) 'welcome': welcome,
        'eveningsOnly': eveningsOnly,
        if (warnAfter case final after?) 'warnAfter': after.inMinutes,
      };

  static DoorRule? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final welcome = json['welcome'];
    final minutes = json['warnAfter'];
    final rule = DoorRule(
      welcome: welcome is String && welcome.length <= 80 ? welcome : null,
      eveningsOnly: json['eveningsOnly'] != false,
      warnAfter: minutes is int && minutes > 0 && minutes <= 24 * 60
          ? Duration(minutes: minutes)
          : null,
    );
    return rule.isEmpty ? null : rule;
  }
}
