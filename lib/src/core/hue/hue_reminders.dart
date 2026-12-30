/// At night, chosen rooms fade out and switch off, in case a light was
/// left on: every night at a set time, kept on the bridge. A room already
/// off stays off.
class HueNightOff {
  const HueNightOff({
    required this.token,
    required this.groupIds,
    required this.hour,
    required this.minute,
    required this.fadeMinutes,
    required this.enabled,
    required this.scheduleIds,
  });

  final String token;
  final List<String> groupIds;
  final int hour;
  final int minute;
  final int fadeMinutes;
  final bool enabled;
  final List<String> scheduleIds;
}

class HueNightOffDraft {
  const HueNightOffDraft({
    required this.groupIds,
    required this.hour,
    required this.minute,
    this.fadeMinutes = 5,
  });

  final List<String> groupIds;
  final int hour;
  final int minute;
  final int fadeMinutes;

  static const fadeChoices = [1, 5, 10];
  static const maxRooms = 8;
}
