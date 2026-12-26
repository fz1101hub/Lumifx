import 'hue_buttons.dart';

/// A Hue contact sensor on a door, a window or a box.
class HueContactSensor {
  const HueContactSensor({
    required this.id,
    required this.name,
    this.isOpen,
    this.since,
  });

  /// The `contact` resource's id: what the event stream reports.
  final String id;
  final String name;

  /// Null when the bridge does not know (switched off, or not heard yet).
  final bool? isOpen;

  /// When it was opened or closed.
  final DateTime? since;

  HueContactSensor changed({required bool isOpen, required DateTime since}) =>
      HueContactSensor(id: id, name: name, isOpen: isOpen, since: since);
}

/// A door opened or closed, as the event stream tells it.
class HueContactEvent {
  const HueContactEvent({required this.sensorId, required this.isOpen});

  final String sensorId;
  final bool isOpen;
}

/// The contact sensors, from the bridge's `contact` and `device`
/// resources, by name.
List<HueContactSensor> contactSensorsOf(
  List<Map<String, Object?>> contacts,
  List<Map<String, Object?>> devices,
) {
  final names = <String, String>{
    for (final device in devices)
      if ((device['id'], device['metadata'])
          case (final String id, {'name': final String name}))
        id: name,
  };
  return [
    for (final contact in contacts)
      if (contact['id'] case final String id)
        HueContactSensor(
          id: id,
          name: switch (contact['owner']) {
                {'rid': final String device} => names[device],
                _ => null,
              } ??
              'Hue sensor',
          isOpen: contact['enabled'] == false ? null : _openIn(contact),
          since: switch (contact['contact_report']) {
            {'changed': final String changed} =>
              DateTime.tryParse(changed)?.toLocal(),
            _ => null,
          },
        ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// The openings and closings in one `data:` line of the event stream.
List<HueContactEvent> contactEventsOf(String data) => [
      for (final change in changesOf(data, 'contact'))
        if ((change['id'], _openIn(change))
            case (final String id, final bool open))
          HueContactEvent(sensorId: id, isOpen: open),
    ];

/// The magnet beside the sensor is contact: closed.
bool? _openIn(Map<Object?, Object?> contact) =>
    switch (contact['contact_report']) {
      {'state': 'no_contact'} => true,
      {'state': 'contact'} => false,
      _ => null,
    };
