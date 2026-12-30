import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_contact.dart';

String _change(String id, {required bool open}) => jsonEncode([
      {
        'type': 'update',
        'data': [
          {
            'id': id,
            'type': 'contact',
            'contact_report': {
              'changed': '2026-06-15T18:00:00Z',
              'state': open ? 'no_contact' : 'contact',
            },
          },
          {
            'id': 'x',
            'type': 'motion',
            'id_v1': '/sensors/7',
            'motion': {
              'motion_report': {'motion': true},
            },
          },
        ],
      },
    ]);

void main() {
  test('contact sensors are read, with the name of their device', () {
    final sensors = contactSensorsOf([
      {
        'id': 'c1',
        'owner': {'rid': 'd1', 'rtype': 'device'},
      },
      {
        'id': 'c2',
        'owner': {'rid': 'd2', 'rtype': 'device'},
      },
      {
        'id': 'c3',
        'owner': {'rid': 'd3', 'rtype': 'device'},
      },
    ], [
      {
        'id': 'd1',
        'metadata': {'name': 'Treasure chest'},
      },
      {
        'id': 'd2',
        'metadata': {'name': 'Front door'},
      },
    ]);
    expect([for (final s in sensors) (s.id, s.name)],
        [('c2', 'Front door'), ('c3', 'Hue sensor'), ('c1', 'Treasure chest')]);
    expect(sensors.every((s) => s.isContact), isTrue);
  });

  test('openings are read from the event stream', () {
    expect(contactEventsOf(_change('c1', open: true)).single.motion, isTrue);
    expect(contactEventsOf(_change('c1', open: false)).single.motion, isFalse);
    expect(contactEventsOf('nothing'), isEmpty);
    expect(contactEventsOf('[{"data": [{"type": "contact", "id": "c1"}]}]'),
        isEmpty);
  });

  test('all who listen share one connection to the bridge', () async {
    var opened = 0;
    var closed = 0;
    late StreamController<List<int>> line;
    final client = HueBridgeClient(
      host: '10.0.0.5',
      applicationKey: 'key',
      client: MockClient.streaming((request, _) async {
        opened++;
        line = StreamController(onCancel: () => closed++);
        return http.StreamedResponse(line.stream, 200);
      }),
    );
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 10));
    final passages = <String>[];
    final a = client.buttonEvents().listen((_) {});
    final b = client.passageEvents().listen((e) => passages.add(e.sensorId));
    await settle();
    line.add(utf8.encode('data: ${_change('c1', open: true)}\n\n'));
    await settle();
    expect(opened, 1);
    expect(passages, ['7', 'c1'], reason: 'someone goes by, or opens a door');
    await a.cancel();
    expect(closed, 0);
    await b.cancel();
    await settle();
    expect(closed, 1);

    // Cut off: everyone is told, and the next to listen connects again.
    final ended = client.passageEvents().toList();
    await settle();
    await line.close();
    expect(await ended, isEmpty);
    final again = client.passageEvents().listen((_) {});
    await settle();
    expect(opened, 3);
    await again.cancel();
  });

  test('nobody listens any more as the connection fails: no error', () async {
    final failing = Completer<http.StreamedResponse>();
    final client = HueBridgeClient(
      host: 'bridge',
      applicationKey: 'key',
      client: MockClient.streaming((_, __) => failing.future),
    );
    final listener = client.passageEvents().listen((_) {});
    await pumpEventQueue();
    await listener.cancel();
    failing.completeError(http.ClientException('gone'));
    await pumpEventQueue();
  });
}
