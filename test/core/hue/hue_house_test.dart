import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_exceptions.dart';
import 'package:lumifx/src/core/hue/hue_house.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/hue/hue_reminders.dart';

/// A bridge that keeps what it is sent: schedules and rules (older API),
/// scenes and smart scenes (newer API), and lists two sensors.
class _Bridge {
  final requests = <(String, String, Object?)>[];
  final schedules = <String, Object?>{};
  final rules = <String, Object?>{};
  final scenes = <String, Map<String, Object?>>{};
  final smartScenes = <String, Map<String, Object?>>{};
  var next = 10;

  /// Requests that fail: to test the clean-up, or a bridge that refuses.
  final failing = <String>{};

  /// Too many requests: nothing is done.
  final busy = <String>{};

  late final client = HueBridgeClient(
    host: '10.0.0.5',
    applicationKey: 'key',
    client: MockClient((request) async {
      final body = request.body.isEmpty ? null : jsonDecode(request.body);
      final path = request.url.path;
      requests.add((request.method, path, body));
      http.Response ok(Object json) => http.Response(jsonEncode(json), 200);
      List<Object> created(String id) => [
            {
              'success': {'id': id},
            },
          ];
      if (busy.contains('${request.method} $path')) {
        return http.Response('', 429);
      }
      if (failing.contains('${request.method} $path')) {
        return ok([
          {
            'error': {'type': 7, 'description': 'invalid value'},
          },
        ]);
      }
      switch ((request.method, path)) {
        case ('GET', '/api/key/schedules'):
          return ok(schedules);
        case ('POST', '/api/key/schedules'):
          final id = '${next++}';
          schedules[id] = {...body as Map, 'status': 'enabled'};
          return ok(created(id));
        case ('GET', '/api/key/rules'):
          return ok(rules);
        case ('POST', '/api/key/rules'):
          final id = '${next++}';
          rules[id] = {...body as Map, 'status': 'enabled'};
          return ok(created(id));
        case ('GET', '/api/key/sensors'):
          return ok({
            '2': {'type': 'ZLLPresence', 'name': 'Hallway sensor'},
            '3': {'type': 'ZLLLightLevel', 'name': 'Hallway light level'},
            '1': {'type': 'Daylight', 'name': 'Daylight'},
          });
        case ('POST', '/clip/v2/resource/scene'):
          final id = 'scene-${next++}';
          scenes[id] = (body as Map).cast<String, Object?>();
          return ok({
            'data': [
              {'rid': id, 'rtype': 'scene'},
            ],
          });
        case ('POST', '/clip/v2/resource/smart_scene'):
          final id = 'smart-${next++}';
          smartScenes[id] = {
            ...(body as Map).cast<String, Object?>(),
            'id': id,
            'state': 'inactive',
          };
          return ok({
            'data': [
              {'rid': id, 'rtype': 'smart_scene'},
            ],
          });
        case ('GET', '/clip/v2/resource/smart_scene'):
          return ok(
              {'data': smartScenes.values.toList(), 'errors': <Object?>[]});
      }
      if (request.method == 'DELETE' && path.startsWith('/clip/v2/')) {
        scenes.remove(path.split('/').last);
        smartScenes.remove(path.split('/').last);
        return ok({'data': <Object?>[], 'errors': <Object?>[]});
      }
      if (request.method == 'PUT' && path.startsWith('/clip/v2/')) {
        return ok({'data': <Object?>[], 'errors': <Object?>[]});
      }
      if (request.method == 'DELETE' &&
          !schedules.containsKey(path.split('/').last) &&
          !rules.containsKey(path.split('/').last)) {
        return ok([
          {
            'error': {'type': 3, 'description': 'resource not available'},
          },
        ]);
      }
      if (request.method == 'DELETE') {
        schedules.remove(path.split('/').last);
        rules.remove(path.split('/').last);
      }
      return ok([
        {'success': path},
      ]);
    }),
  );

  List<Map<Object?, Object?>> posted(String path) => [
        for (final (method, p, body) in requests)
          if (method == 'POST' && p == path) body! as Map,
      ];
}

void main() {
  final evening = DateTime(2026, 10, 16, 18, 30);

  test('the motion sensors are found among the others', () async {
    final sensors = await _Bridge().client.fetchMotionSensors();
    expect(sensors.map((s) => (s.id, s.name)), [('2', 'Hallway sensor')]);
  });

  test('what earlier versions left on the bridge is found and deleted',
      () async {
    final bridge = _Bridge();
    Map<String, Object> schedule(String role, String name) => {
          'name': name,
          'description': 'lumifx:$role',
          'command': {'address': '/api/key/groups/1/action'},
          'localtime': 'W127/T19:00:00A00:30:00',
          'status': 'enabled',
        };
    bridge.schedules.addAll({
      '1': schedule('aa:away-on', 'Holidays'),
      '2': schedule('aa:away-off', 'Holidays'),
      '3': schedule('bb:remind-on:FFD23F', 'Plastic out'),
      '4': schedule('bb:remind-off', 'Plastic out'),
      '5': {...schedule('x', 'Someone else'), 'description': 'My alarm'},
    });
    bridge.rules.addAll({
      '6': {'name': 'lumifx:cc:path-on', 'status': 'enabled'},
      '7': {'name': 'lumifx:cc:path-off', 'status': 'enabled'},
      '8': {'name': 'Dimmer switch', 'status': 'enabled'},
    });
    // What LumiFX still makes is not a leftover.
    await bridge.client.setNightOff(
        const HueNightOffDraft(groupIds: ['1'], hour: 1, minute: 0),
        now: evening);
    await bridge.client
        .createFairyVisit(groupId: '2', hour: 6, minute: 0, now: evening);
    final mine = bridge.schedules.length;

    final leftovers = await bridge.client.fetchLeftovers();
    expect([
      for (final l in leftovers) '${l.kind.name} ${l.name} ${l.paths}'
    ], [
      'awayMode Holidays [/schedules/1, /schedules/2]',
      'lightReminder Plastic out [/schedules/3, /schedules/4]',
      'nightPath  [/rules/6, /rules/7]',
    ]);

    for (final leftover in leftovers) {
      await bridge.client.deleteLeftover(leftover);
    }
    expect(await bridge.client.fetchLeftovers(), isEmpty);
    expect(bridge.schedules, hasLength(mine - 4));
    expect(bridge.schedules.keys, contains('5'));
    expect(bridge.rules.keys, ['8']);
  });

  group('natural light', () {
    const color = HueLight(
      id: 'color',
      name: 'Color',
      deviceId: 'd1',
      isOn: true,
      brightness: 50,
      supportsColor: true,
      supportsColorTemperature: true,
      mirekMin: 153,
      mirekMax: 500,
    );
    const ambiance = HueLight(
      id: 'white',
      name: 'Ambiance',
      deviceId: 'd2',
      isOn: true,
      brightness: 50,
      supportsColorTemperature: true,
      mirekMin: 153,
      mirekMax: 454,
    );
    const plain = HueLight(
      id: 'plain',
      name: 'Plain',
      deviceId: 'd3',
      isOn: true,
      brightness: 50,
    );
    const elsewhere = HueLight(
      id: 'other',
      name: 'Other room',
      deviceId: 'd4',
      isOn: true,
      brightness: 50,
    );
    const room = HueGroup(
      id: 'room-1',
      name: 'Living room',
      kind: HueGroupKind.room,
      lightIds: ['color', 'white', 'plain'],
    );

    test('a scene for each part of the day and a smart scene between them',
        () async {
      final bridge = _Bridge();
      final id = await bridge.client.createNaturalLight(
        name: 'Natural light Living room',
        group: room,
        lights: [color, ambiance, plain, elsewhere],
        slotNames: ['Morning', 'Day', 'Afternoon', 'Evening', 'Night'],
      );
      expect(bridge.scenes, hasLength(NaturalLightSlot.day.length));
      final night = bridge.scenes.values.last;
      expect((night['metadata'] as Map)['name'], 'Night');
      final actions = {
        for (final a in night['actions']! as List)
          ((a as Map)['target'] as Map)['rid']: a['action'] as Map,
      };
      expect(actions.keys, ['color', 'white', 'plain'],
          reason: 'only the lights of the room');
      expect(actions['color']!['color_temperature'], {'mirek': 454});
      expect(actions['white']!['color_temperature'], {'mirek': 454});
      expect(actions['plain']!.containsKey('color_temperature'), isFalse);
      expect(actions['plain']!['dimming'], {'brightness': 35.0});

      final smart = bridge.smartScenes[id]!;
      expect(smart['group'], {'rid': 'room-1', 'rtype': 'room'});
      final slots = ((smart['week_timeslots'] as List).single
          as Map)['timeslots'] as List;
      expect(slots, hasLength(NaturalLightSlot.day.length));
      expect((slots.first as Map)['start_time'], {
        'kind': 'time',
        'time': {'hour': 6, 'minute': 30, 'second': 0},
      });

      final found = await bridge.client.fetchNaturalLights({id});
      expect(found.single.sceneIds, bridge.scenes.keys.toList());
      expect(found.single.active, isFalse);
      expect(await bridge.client.fetchNaturalLights({'someone-else'}), isEmpty);

      bridge.requests.clear();
      await bridge.client.setNaturalLightActive(found.single, true);
      expect(bridge.requests.single.$3, {
        'recall': {'action': 'activate'},
      });
      await bridge.client.deleteNaturalLight(found.single);
      expect(bridge.smartScenes, isEmpty);
      expect(bridge.scenes, isEmpty);
    });

    test('a room without dimmable lights is refused', () async {
      final bridge = _Bridge();
      await expectLater(
        bridge.client.createNaturalLight(
          name: 'x',
          group: room,
          lights: const [elsewhere],
          slotNames: List.filled(5, 'x'),
        ),
        throwsA(isA<HueException>()),
      );
      expect(bridge.scenes, isEmpty);
    });
  });

  group('night switch-off', () {
    test('every night each room fades out, and a new one replaces it',
        () async {
      final bridge = _Bridge();
      expect(await bridge.client.fetchNightOff(), isNull);
      await bridge.client.setNightOff(
        const HueNightOffDraft(
            groupIds: ['1', '2'], hour: 1, minute: 0, fadeMinutes: 10),
        now: evening,
      );
      final posts = bridge.posted('/api/key/schedules');
      expect(posts, hasLength(2));
      expect(posts.first['localtime'], 'W127/T01:00:00');
      expect(((posts.first['command'] as Map)['body'] as Map),
          {'on': false, 'transitiontime': 6000});
      final first = (await bridge.client.fetchNightOff())!;
      expect(first.groupIds, unorderedEquals(['1', '2']));
      expect((first.hour, first.minute, first.fadeMinutes), (1, 0, 10));

      await bridge.client.setNightOff(
        const HueNightOffDraft(groupIds: ['4'], hour: 0, minute: 30),
        replacing: first,
        now: evening.add(const Duration(seconds: 1)),
      );
      final second = (await bridge.client.fetchNightOff())!;
      expect(second.groupIds, ['4']);
      expect(bridge.schedules, hasLength(1), reason: 'the old one is gone');

      await bridge.client.setSchedulesEnabled(second.scheduleIds, false);
      expect(bridge.requests.last.$3, {'status': 'disabled'});
    });
  });

  test('a refused deletion is told, one already gone is not', () async {
    final bridge = _Bridge();
    for (final hour in [22, 23]) {
      await bridge.client.setNightOff(
        HueNightOffDraft(groupIds: const ['1', '2'], hour: hour, minute: 0),
        now: evening.add(Duration(seconds: hour)),
      );
    }
    final ids = bridge.schedules.keys.toList();
    bridge.schedules.remove(ids.first);
    bridge.busy.add('DELETE /api/key/schedules/${ids[1]}');
    await expectLater(
        bridge.client.deleteSchedules(ids), throwsA(isA<HueException>()));
    expect(bridge.schedules.keys, [ids[1]], reason: 'the others are gone');

    bridge.busy.clear();
    await bridge.client.deleteSchedules(ids);
    expect(bridge.schedules, isEmpty);
  });

  test('the tooth fairy planned just after her hour comes and goes tomorrow',
      () async {
    final bridge = _Bridge();
    await bridge.client.createFairyVisit(
        groupId: '2', hour: 6, minute: 0, now: DateTime(2026, 10, 16, 6, 5));
    final [on, off] = bridge.posted('/api/key/schedules');
    expect(on['localtime'], '2026-10-17T06:00:00');
    expect(off['localtime'], '2026-10-17T06:15:00');
  });

  test('the tooth fairy glows once near dawn, and can be cancelled', () async {
    final bridge = _Bridge();
    await bridge.client
        .createFairyVisit(groupId: '2', hour: 6, minute: 0, now: evening);
    final [on, off] = bridge.posted('/api/key/schedules');
    // Tomorrow morning, once.
    expect(on['localtime'], '2026-10-17T06:00:00');
    expect(on['autodelete'], isTrue);
    final body = (on['command'] as Map)['body'] as Map;
    expect(body['bri'], lessThanOrEqualTo(60), reason: 'not enough to wake');
    expect(off['localtime'], '2026-10-17T06:15:00');
    await bridge.client.cancelFairyVisits();
    expect(bridge.schedules, isEmpty);
  });
}
