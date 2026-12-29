import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/lamp_finder.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/lamps/lamps_screen.dart';

import '../support/fake_bridge.dart';
import '../support/fake_hue_ble.dart';
import '../support/fake_lamps.dart';
import '../support/pump_app.dart';

/// Lets the real sockets work, a step at a time: each answer is taken up
/// when the page is pumped, and may send the next question.
Future<void> _really(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
}

/// Lets what was cancelled finish, which it does outside the test's time.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
    await tester.pumpAndSettle();
  }
}

void leave(WidgetTester tester) => const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

void comeBack(WidgetTester tester) => const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

void main() {
  Future<BuildContext> open(WidgetTester tester, LampFinder finder,
      {BridgeController? bridge,
      BleRadio bluetooth = const NoBleRadio()}) async {
    HttpOverrides.global = null;
    await pumpLumiFx(tester,
        bridge: bridge, lampFinder: finder, bluetooth: bluetooth);
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LampsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return tester.element(find.byType(LampsScreen));
  }

  testWidgets('a Hue lamp is looked for over Bluetooth, paired and added',
      (tester) async {
    final lamp = FakeHueLamp('AA', givenName: 'Desk lamp');
    final radio = FakeBleRadio([lamp], now: BleState.refused)
      ..asked = BleState.refused;
    await open(tester, const NoLampFinder(), bluetooth: radio);
    // Nothing is asked before the user wants it.
    expect(find.text('Hue lamps with Bluetooth'), findsOneWidget);
    expect(find.text('Hue color lamp'), findsNothing);
    await tester.tap(find.text('Search for Hue lamps'));
    await _settle(tester);
    expect(find.textContaining('LumiFX may not use Bluetooth'), findsOneWidget);

    radio.asked = BleState.off;
    await tester.tap(find.text('Search for Hue lamps'));
    await _settle(tester);
    expect(find.textContaining('Bluetooth is off'), findsOneWidget);

    // An older Android with its location off.
    radio
      ..asked = BleState.ready
      ..blind = true;
    await tester.tap(find.text('Search for Hue lamps'));
    await _settle(tester);
    expect(find.textContaining("location is off"), findsOneWidget);
    await tester.tap(find.text('Phone settings'));
    expect(radio.opened, [BleState.blind]);
    // Back from there, it looks by itself.
    radio.blind = false;
    leave(tester);
    comeBack(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('Looking for Hue lamps nearby…'), findsOneWidget);
    await _settle(tester);
    expect(find.text('Hue color lamp'), findsOneWidget);
    expect(find.text('Hue Bluetooth'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await _settle(tester);
    expect(find.textContaining('Voice assistants'), findsOneWidget);
    lamp.open = true;
    await tester.tap(find.text('Retry'));
    await _settle(tester);
    // Its name is asked for, while it blinks.
    expect(find.widgetWithText(TextField, 'Desk lamp'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(lamp.taken, isNotEmpty);
    expect((lamp.brightness, lamp.mirek), (100, 366));
    await tester.tap(find.text('Save'));
    await _settle(tester);
    expect(find.text('Your lamps'), findsOneWidget);
    expect(find.text('Desk lamp'), findsOneWidget);
    expect(find.text('Hue color lamp'), findsNothing);
    final connections = lamp.connections;

    // The home page says what the effects play on, with no bridge.
    await tester.pageBack();
    await _settle(tester);
    expect(find.text('Lamps without a bridge (1)'), findsOneWidget);
    expect(find.text('Connect your Hue Bridge'), findsNothing);
    // Held ready for them while the app is looked at.
    await tester.pump(const Duration(minutes: 1));
    expect((lamp.connected, lamp.connections), (true, connections));
    leave(tester);
    await _settle(tester);
    expect(lamp.connected, isFalse);
    comeBack(tester);
    await _settle(tester);
    expect(lamp.connected, isTrue);
  });

  testWidgets('a Hue lamp is not added once the user has given up',
      (tester) async {
    final lamp = FakeHueLamp('AA', givenName: 'Desk lamp')..open = true;
    final radio = FakeBleRadio([lamp])..reach = const Duration(seconds: 2);
    await open(tester, const NoLampFinder(), bluetooth: radio);
    await _settle(tester);
    await tester.tap(find.text('Add'));
    Future<void> wait(Duration step) async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 1)));
        await tester.pump(step);
      }
    }

    await wait(const Duration(milliseconds: 50));
    expect(find.textContaining('Connecting to the lamp'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await wait(const Duration(milliseconds: 500));
    expect(lamp.knowsPhone, isTrue, reason: 'it was too late for that');
    expect(find.byType(LampsScreen), findsOneWidget);
    expect(find.text('Your lamps'), findsNothing);
    expect(find.text('Hue color lamp'), findsOneWidget);

    // Bluetooth is switched off before the next try.
    radio
      ..now = BleState.off
      ..cut(lamp);
    await tester.tap(find.text('Add'));
    await wait(const Duration(milliseconds: 50));
    expect(find.textContaining('Bluetooth is off'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(minutes: 1));
    await _settle(tester);
  });

  testWidgets('a lamp is found, added, named and given a room', (tester) async {
    final wiz = FakeWizLamp('127.0.30.1');
    await tester.runAsync(wiz.plug);
    addTearDown(wiz.close);
    await open(tester, finderOf(() => [wiz.host]),
        bridge: await connectedBridge(tester));
    expect(find.text('Looking for lamps…'), findsOneWidget);
    await _really(tester);
    expect(find.text('WiZ 0001'), findsOneWidget);

    await tester.ensureVisible(find.text('Add'));
    await tester.tap(find.text('Add'));
    await _really(tester);
    await tester.enterText(find.byType(TextField), 'Hall lamp');
    await tester.tap(find.text('None: on its own'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Living room').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Save'));
    await _really(tester);
    expect(find.text('Hall lamp'), findsOneWidget);
    expect(find.text('WiZ · Living room'), findsOneWidget);
    expect(find.text('Your lamps'), findsOneWidget);

    // Taken away again.
    await tester.tap(find.text('Hall lamp'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Remove'));
    await _really(tester);
    expect(find.text('Hall lamp'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('panels wait for their button, a wrong key is said to be',
      (tester) async {
    final panels = FakePanels('127.0.30.2');
    final wiz = FakeWizLamp('127.0.30.3',
        mac: 'a8bb50000009', key: '00112233445566778899aabbccddeeff');
    await tester.runAsync(() async {
      await panels.plug();
      await wiz.plug();
    });
    addTearDown(panels.close);
    addTearDown(wiz.close);
    final context =
        await open(tester, finderOf(() => [wiz.host], panels: [panels]));
    await _really(tester);
    await tester.pump(const Duration(seconds: 7));

    final row = find.widgetWithText(ListTile, 'Shapes 1A2B');
    await tester.ensureVisible(row);
    await tester.tap(find.descendant(of: row, matching: find.text('Add')));
    await _really(tester);
    expect(find.textContaining('Hold the power button'), findsOneWidget);
    panels.held = true;
    // Asked again every other second.
    await tester.pump(const Duration(seconds: 2));
    await _really(tester);
    await _really(tester);
    expect(find.textContaining('Hold the power button'), findsNothing);
    await tester.tap(find.text('Save'));
    await _really(tester);
    // Nothing else to play on: the effects play here from now on.
    expect(AppScope.of(context).playback.selectedTarget,
        PlaybackController.lampsKey);

    final other = find.widgetWithText(ListTile, 'WiZ 0009');
    await tester.ensureVisible(other);
    await tester.tap(find.descendant(of: other, matching: find.text('Add')));
    await _really(tester);
    expect(find.text('This lamp wants a key'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ff' * 16);
    await tester.tap(find.text('Add').last);
    await _really(tester);
    expect(find.text('The lamp does not accept this key.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), wiz.key!);
    await tester.tap(find.text('Add').last);
    await _really(tester);
    expect(find.text('This lamp wants a key'), findsNothing);
    await tester.tap(find.text('Save'));
    await _really(tester);
    expect(find.text('Shapes 1A2B'), findsOneWidget);
    expect(find.text('WiZ 0009'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
}
