import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/hue/hue_buttons.dart';
import 'package:lumifx/src/core/hue/hue_house.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/features/fun/treasure_hunt_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/home/wall_panel_screen.dart';
import 'package:lumifx/src/features/house/door_rule.dart';
import 'package:lumifx/src/features/house/doors_screen.dart';
import 'package:lumifx/src/core/screen_wake.dart';

import '../support/fake_bridge.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

class _NoWake implements ScreenWake {
  const _NoWake();

  @override
  Future<void> keepOn(bool on) async {}
}

void main() {
  usePhoneWindow();

  /// A front door closed at eleven, a window open since then.
  Map<String, List<Object>> resources() => {
        ...bridgeOfOneRoom(),
        'contact': [
          for (final (id, state) in [('c1', 'contact'), ('c2', 'no_contact')])
            {
              'id': id,
              'owner': {'rid': 'd$id', 'rtype': 'device'},
              'enabled': true,
              'contact_report': {
                'changed': DateTime(2026, 6, 15, 11).toUtc().toIso8601String(),
                'state': state,
              },
            },
        ],
        'device': [
          {
            'id': 'dc1',
            'metadata': {'name': 'Front door'},
          },
          {
            'id': 'dc2',
            'metadata': {'name': 'Kitchen window'},
          },
        ],
      };

  void push(WidgetTester tester, Widget screen) =>
      unawaited(Navigator.of(tester.element(find.byType(HomeScreen)))
          .push(MaterialPageRoute<void>(builder: (_) => screen)));

  testWidgets('each door says whether it is open, and what to do about it',
      (tester) async {
    final events = StreamController<String>();
    final bridge = await connectedBridge(tester,
        resources: resources(), events: () => events.stream);
    final preferences = await pumpLumiFx(tester, bridge: bridge);
    push(tester, const DoorsScreen());
    await tester.pumpAndSettle();
    expect(find.text('Front door'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Open since 11:00 AM'), findsOneWidget);

    await tester.tap(find.text('None').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Living room').last);
    await tester.pumpAndSettle();
    final evenings = find.text('Only from 5:00 PM to 8:00 AM');
    expect(evenings, findsOneWidget);
    await tester.tap(evenings);
    await tester.pumpAndSettle();
    expect(preferences.doorRules['c1']?.welcome, 'r1');
    expect(preferences.doorRules['c1']?.eveningsOnly, isFalse);

    // Someone opens it meanwhile.
    events.add(jsonEncode([
      {
        'data': [
          {
            'id': 'c1',
            'type': 'contact',
            'contact_report': {'state': 'no_contact'},
          },
        ],
      },
    ]));
    await tester.pumpAndSettle();
    expect(find.text('Open since 12:00 PM'), findsOneWidget);
    expect(find.text('Closed'), findsNothing);
  });

  testWidgets('the wall panel shows what is open, until someone knows',
      (tester) async {
    final bridge = await connectedBridge(tester,
        resources: resources(),
        events: () => StreamController<String>().stream);
    final preferences = await pumpLumiFx(tester, bridge: bridge);
    push(tester, const WallPanelScreen(screenWake: _NoWake()));
    await tester.pumpAndSettle();
    final chip = find.text('Kitchen window · Open since 11:00 AM');
    expect(chip, findsOneWidget);
    expect(find.textContaining('Front door'), findsNothing);

    // Open for an hour: the rule finds it at once.
    await preferences.setDoorRule(
        'c2', const DoorRule(warnAfter: Duration(minutes: 30)));
    await tester.pumpAndSettle();
    expect(find.text('Kitchen window: still open'), findsOneWidget);
    final warning = find.ancestor(of: chip, matching: find.byType(ActionChip));
    expect(tester.widget<ActionChip>(warning).backgroundColor, isNotNull);
    await tester.tap(find.text('I know'));
    await tester.pumpAndSettle();
    // Still open, but nothing to press any more: not a button that does
    // nothing.
    expect(chip, findsOneWidget);
    expect(warning, findsNothing);
  });

  testWidgets('the treasure is in a real box, found by opening it',
      (tester) async {
    final bridge = await connectedBridge(tester);
    final preferences = await pumpLumiFx(tester, bridge: bridge);
    final events = StreamController<HueMotionEvent>.broadcast();
    HueGroup room(String name) => HueGroup(
        id: name, name: name, kind: HueGroupKind.room, lightIds: const []);
    push(
        tester,
        TreasureHuntScreen(
          motion: () => events.stream,
          sensors: const [
            HueMotionSensor(id: 'c1', name: 'Attic box', isContact: true),
            HueMotionSensor(id: '5', name: 'Kitchen sensor'),
          ],
          rooms: [room('Kitchen'), room('Attic')],
        ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kitchen'));
    await tester.tap(find.text('Attic'));
    await tester.pump();
    await tester.tap(find.text('No chest'));
    await tester.pumpAndSettle();
    expect(find.text('Kitchen sensor'), findsNothing);
    await tester.tap(find.text('Attic box').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start the hunt'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Found it!'));
    await tester.pumpAndSettle();
    expect(find.text('Clue 2 of 2'), findsOneWidget);
    // The box is in the attic, but finding the attic is not opening it.
    await tester.pump(const Duration(milliseconds: 2100));
    events.add(const HueMotionEvent(sensorId: 'c1', motion: true));
    await tester.pumpAndSettle();
    expect(find.text('Clue 2 of 2'), findsOneWidget);

    await tester.tap(find.text('Found it!'));
    await tester.pumpAndSettle();
    expect(find.textContaining('look for the treasure chest'), findsOneWidget);
    expect(preferences.stars, isEmpty);
    await tester.pump(const Duration(milliseconds: 2100));
    events.add(const HueMotionEvent(sensorId: 'c1', motion: true));
    // The treasure sparkles: the screen never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('You found the treasure!'), findsOneWidget);
    expect(preferences.stars, contains('2026-06-15:treasure'));
    // It plays once, and ends.
    await tester.pump(const Duration(seconds: 40));
    await tester.pumpAndSettle();
  });
}
