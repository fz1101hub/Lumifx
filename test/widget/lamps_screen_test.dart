import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/lamps/lamp_finder.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/lamps/lamps_screen.dart';

import '../support/fake_bridge.dart';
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

void main() {
  Future<BuildContext> open(WidgetTester tester, LampFinder finder,
      {BridgeController? bridge}) async {
    HttpOverrides.global = null;
    await pumpLumiFx(tester, bridge: bridge, lampFinder: finder);
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const LampsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return tester.element(find.byType(LampsScreen));
  }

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
