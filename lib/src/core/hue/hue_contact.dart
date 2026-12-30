import 'hue_buttons.dart';
import 'hue_house.dart';

/// The contact sensors (on a door, or on the box with the treasure), from
/// the bridge's `contact` and `device` resources, by name: the games take
/// an opening for someone going by. Only their `contact` id tells them in
/// the event stream.
List<HueMotionSensor> contactSensorsOf(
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
        HueMotionSensor(
          id: id,
          name: switch (contact['owner']) {
                {'rid': final String device} => names[device],
                _ => null,
              } ??
              'Hue sensor',
          isContact: true,
        ),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// The openings and closings in one `data:` line of the event stream.
List<HueMotionEvent> contactEventsOf(String data) => [
      for (final change in changesOf(data, 'contact'))
        if ((change['id'], _openIn(change))
            case (final String id, final bool open))
          HueMotionEvent(sensorId: id, motion: open),
    ];

/// The magnet beside the sensor is contact: closed.
bool? _openIn(Map<Object?, Object?> contact) =>
    switch (contact['contact_report']) {
      {'state': 'no_contact'} => true,
      {'state': 'contact'} => false,
      _ => null,
    };
