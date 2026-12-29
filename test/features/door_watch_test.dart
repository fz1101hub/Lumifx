import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_contact.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_scenes.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/house/door_rule.dart';
import 'package:lumifx/src/features/house/door_watch.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_bridge.dart';

String contactChange(String id, {required bool open}) => jsonEncode([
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

Map<String, Object> contact(String id, String device, DateTime changed,
        {bool open = false}) =>
    {
      'id': id,
      'type': 'contact',
      'owner': {'rid': device, 'rtype': 'device'},
      'enabled': true,
      'contact_report': {
        'changed': changed.toUtc().toIso8601String(),
        'state': open ? 'no_contact' : 'contact',
      },
    };

void main() {
  test('contact sensors are read, with the name of their device', () {
    final doors = contactSensorsOf([
      {
        'id': 'c1',
        'owner': {'rid': 'd1', 'rtype': 'device'},
        'enabled': true,
        'contact_report': {
          'changed': '2026-06-15T10:00:00Z',
          'state': 'no_contact',
        },
      },
      {
        'id': 'c2',
        'owner': {'rid': 'd2', 'rtype': 'device'},
        'enabled': true,
        'contact_report': {'state': 'contact'},
      },
      {
        'id': 'c3',
        'owner': {'rid': 'd3', 'rtype': 'device'},
        'enabled': false,
        'contact_report': {'state': 'contact'},
      },
    ], [
      {
        'id': 'd1',
        'metadata': {'name': 'Kitchen window'},
      },
      {
        'id': 'd2',
        'metadata': {'name': 'Front door'},
      },
    ]);
    expect([
      for (final d in doors) (d.name, d.isOpen)
    ], [
      ('Front door', false),
      ('Hue sensor', null),
      ('Kitchen window', true)
    ]);
    expect(doors.last.since, DateTime.utc(2026, 6, 15, 10).toLocal());
  });

  test('openings are read from the event stream', () {
    expect(
        contactEventsOf(contactChange('c1', open: true)).single.isOpen, isTrue);
    expect(contactEventsOf(contactChange('c1', open: false)).single.isOpen,
        isFalse);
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
    final doors = <bool>[];
    final passages = <String>[];
    final a = client.contactEvents().listen((e) => doors.add(e.isOpen));
    final b = client.passageEvents().listen((e) => passages.add(e.sensorId));
    await settle();
    line.add(utf8.encode('data: ${contactChange('c1', open: true)}\n\n'));
    await settle();
    expect(opened, 1);
    expect(doors, [true]);
    expect(passages, ['7', 'c1'], reason: 'someone goes by, or opens a door');
    await a.cancel();
    expect(closed, 0);
    await b.cancel();
    await settle();
    expect(closed, 1);

    // Cut off: everyone is told, and the next to listen connects again.
    final ended = client.contactEvents().toList();
    await settle();
    await line.close();
    expect(await ended, isEmpty);
    final again = client.contactEvents().listen((_) {});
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
    final listener = client.contactEvents().listen((_) {});
    await pumpEventQueue();
    await listener.cancel();
    failing.completeError(http.ClientException('gone'));
    await pumpEventQueue();
  });

  test('a rule goes to the disk and back, and an empty one is none', () {
    const rule = DoorRule(
        welcome: 'r1', eveningsOnly: false, warnAfter: Duration(minutes: 10));
    final back = DoorRule.fromJson(jsonDecode(jsonEncode(rule.toJson())))!;
    expect((back.welcome, back.eveningsOnly, back.warnAfter),
        (rule.welcome, rule.eveningsOnly, rule.warnAfter));
    expect(DoorRule.fromJson(const {'eveningsOnly': true}), isNull);
    expect(DoorRule.fromJson(const {'welcome': 3, 'warnAfter': -1}), isNull);
    expect(DoorRule.fromJson('x'), isNull);
    expect(DoorRule.isEvening(DateTime(2026, 1, 1, 7, 59)), isTrue);
    expect(DoorRule.isEvening(DateTime(2026, 1, 1, 12)), isFalse);
    expect(DoorRule.isEvening(DateTime(2026, 1, 1, 17)), isTrue);
  });

  group('while LumiFX is open', () {
    late PreferencesController preferences;
    late PlaybackController playback;
    late DoorWatch watch;
    late StreamController<String> events;
    late DateTime start;
    late Duration elapsed;
    final sent = <String>[];
    final told = <String>[];
    var connections = 0;

    /// A test that stops listening at its end: a connection that is
    /// listened to has a timer of its own.
    void testDoors(String name, Future<void> Function(WidgetTester) body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          watch.pause();
          await tester.pump();
        });

    /// Time goes by, for the timers and the clock alike.
    Future<void> wait(WidgetTester tester, Duration time) async {
      elapsed += time;
      await tester.pump(time);
      await tester.pump();
    }

    Future<void> open(
      WidgetTester tester, {
      DateTime? at,
      bool lit = false,
      bool windowOpen = false,
      Map<String, DoorRule> rules = const {},
    }) async {
      start = at ?? DateTime(2026, 6, 15, 21);
      elapsed = Duration.zero;
      sent.clear();
      told.clear();
      connections = 0;
      final bridge = await connectedBridge(
        tester,
        sent: sent,
        events: () {
          connections++;
          return (events = StreamController<String>()).stream;
        },
        resources: {
          ...bridgeOfOneRoom(),
          'grouped_light': [
            {
              'id': 'g1',
              'on': {'on': lit},
            },
          ],
          'contact': [
            contact('c1', 'd8', start.subtract(const Duration(hours: 3))),
            contact('c2', 'd9', start.subtract(const Duration(minutes: 4)),
                open: windowOpen),
          ],
          'device': [
            {
              'id': 'd8',
              'metadata': {'name': 'Front door'},
            },
            {
              'id': 'd9',
              'metadata': {'name': 'Window'},
            },
          ],
        },
      );
      preferences = PreferencesController(store: InMemoryKeyValueStore());
      for (final MapEntry(:key, :value) in rules.entries) {
        await preferences.setDoorRule(key, value);
      }
      playback = PlaybackController(
        effect: ocean,
        bridge: bridge,
        preferences: preferences,
        audioInput: FakeAudioInput(),
        resolveEffect: effectById,
      );
      watch = DoorWatch(
        bridge: bridge,
        preferences: preferences,
        playback: playback,
        clock: () => start.add(elapsed),
        onLeftOpen: (door) => told.add(door.name),
      )..start();
      addTearDown(() {
        watch.dispose();
        playback.dispose();
      });
      await tester.pump();
      await tester.pump();
    }

    Future<void> change(WidgetTester tester, String id,
        {required bool open}) async {
      events.add(contactChange(id, open: open));
      await tester.pump();
      await tester.pump();
    }

    testDoors('a dark room lights up as its door opens, in the evening',
        (tester) async {
      await open(tester, rules: {'c1': const DoorRule(welcome: 'r1')});
      expect(watch.doors.map((d) => d.name), ['Front door', 'Window']);
      await change(tester, 'c2', open: true);
      expect(sent, isEmpty, reason: 'another door');
      await change(tester, 'c1', open: true);
      expect(sent.single, startsWith('PUT /clip/v2/resource/grouped_light/g1'));
      expect(sent.single, contains('"on":{"on":true}'));
      await change(tester, 'c1', open: true);
      expect(sent, hasLength(1), reason: 'still open');
      await change(tester, 'c1', open: false);
      expect(sent, hasLength(1));
    });

    testDoors('not at noon, nor when a lamp is already on', (tester) async {
      await open(tester,
          at: DateTime(2026, 6, 15, 12),
          rules: {'c1': const DoorRule(welcome: 'r1')});
      await change(tester, 'c1', open: true);
      expect(sent, isEmpty);
    });

    testDoors('a lit room is left as it is', (tester) async {
      await open(tester,
          lit: true, rules: {'c1': const DoorRule(welcome: 'r1')});
      await change(tester, 'c1', open: true);
      expect(sent, isEmpty);
    });

    testDoors('a window left open is told of once, by the lamps that are on',
        (tester) async {
      await open(tester, lit: true, windowOpen: true, rules: {
        'c2': const DoorRule(warnAfter: Duration(minutes: 10)),
      });
      final window = watch.open.single;
      // It was open for four minutes already.
      await wait(tester, const Duration(minutes: 5));
      expect(told, isEmpty);
      await wait(tester, const Duration(minutes: 1, seconds: 1));
      expect(told, ['Window']);
      expect(watch.isLeftOpen(window), isTrue);
      expect(sent.single, contains('"breathe"'));
      await wait(tester, const Duration(hours: 1));
      expect(told, hasLength(1));

      watch.hush(window);
      expect(watch.isLeftOpen(window), isFalse);
      // Closed and opened again: counted afresh.
      await change(tester, 'c2', open: false);
      expect(watch.open, isEmpty);
      await change(tester, 'c2', open: true);
      await wait(tester, const Duration(minutes: 9));
      expect(told, hasLength(1));
      await wait(tester, const Duration(minutes: 1, seconds: 1));
      expect(told, ['Window', 'Window']);
    });

    testDoors('in the dark no lamp tells of it: someone may be asleep',
        (tester) async {
      await open(tester, windowOpen: true, rules: {
        'c2': const DoorRule(warnAfter: Duration(minutes: 10)),
      });
      await wait(tester, const Duration(minutes: 7));
      expect(told, ['Window']);
      expect(sent, isEmpty);
    });

    testDoors('nobody asks the bridge when nothing is to be done',
        (tester) async {
      await open(tester);
      expect(connections, 0);
      expect(watch.isKnown, isFalse);
      watch.look();
      await tester.pump();
      await tester.pump();
      expect(connections, 1);
      expect(watch.isKnown, isTrue);
      watch.lookAway();
      await tester.pump();
      expect(events.hasListener, isFalse);
    });

    testDoors('cut off, it connects again and asks what is open',
        (tester) async {
      await open(tester, rules: {'c1': const DoorRule(welcome: 'r1')});
      expect(connections, 1);
      await events.close();
      await tester.pump();
      await wait(tester, const Duration(seconds: 6));
      expect(connections, 2);
      await change(tester, 'c1', open: true);
      expect(sent, hasLength(1));

      watch.pause();
      await tester.pump();
      expect(events.hasListener, isFalse);
      watch.resume();
      await tester.pump();
      expect(connections, 3);
    });
  });
}
