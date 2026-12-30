/// What an earlier version of LumiFX left on the bridge and this one no
/// longer makes. It goes on by itself, with the phone away and the app
/// gone, until someone deletes it.
enum HueLeftoverKind {
  /// Rooms lit in the evening while away.
  awayMode('away-'),

  /// A room lit at night by a motion sensor.
  nightPath('path-'),

  /// A room taking a colour at set times.
  lightReminder('remind-');

  const HueLeftoverKind(this._role);

  /// How the parts are marked: `lumifx:<token>:<role>`.
  final String _role;

  static HueLeftoverKind? ofRole(String role) =>
      values.where((kind) => role.startsWith(kind._role)).firstOrNull;
}

class HueLeftover {
  const HueLeftover(
      {required this.kind, required this.name, required this.paths});

  final HueLeftoverKind kind;

  /// The name it was given; empty if it had none.
  final String name;

  /// Its schedules and rules, all deleted together.
  final List<String> paths;
}

/// A Hue motion sensor (its presence part), by its older-API id; or a
/// contact sensor, where someone going by is a door opening.
class HueMotionSensor {
  const HueMotionSensor({
    required this.id,
    required this.name,
    this.isContact = false,
  });

  final String id;
  final String name;
  final bool isContact;
}

/// One part of the day for natural light.
class NaturalLightSlot {
  const NaturalLightSlot(this.hour, this.minute, this.mirek, this.brightness);

  final int hour;
  final int minute;

  /// Colour temperature: high is warm.
  final int mirek;

  /// 0..100.
  final double brightness;

  /// From a fresh morning to a warm, dim night.
  static const day = [
    NaturalLightSlot(6, 30, 250, 60), // 4000 K
    NaturalLightSlot(9, 0, 200, 100), // 5000 K
    NaturalLightSlot(17, 0, 286, 90), // 3500 K
    NaturalLightSlot(19, 30, 370, 70), // 2700 K
    NaturalLightSlot(21, 30, 454, 35), // 2200 K
  ];
}

/// Whites that follow the day in a room: a smart scene on the bridge
/// that moves from one part of the day to the next while active.
class HueNaturalLight {
  const HueNaturalLight({
    required this.id,
    required this.name,
    required this.groupId,
    required this.sceneIds,
    required this.active,
  });

  final String id;
  final String name;

  /// The v2 id of the room or zone.
  final String groupId;

  /// The scenes of the parts of the day.
  final List<String> sceneIds;
  final bool active;
}
