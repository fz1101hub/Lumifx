import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/alerts/sound_alerts_screen.dart';
import 'package:lumifx/src/features/common/limits.dart';
import 'package:lumifx/src/features/house/doors_screen.dart';
import 'package:lumifx/src/features/house/house_screen.dart';
import 'package:lumifx/src/features/house/reminder_editors.dart';
import 'package:lumifx/src/features/notifications/notification_lights_screen.dart';
import 'package:lumifx/src/features/settings/settings_screen.dart';

import '../support/fake_bridge.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  Future<void> open(WidgetTester tester, Widget screen) async {
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  // docs/ARCHITECTURE.md, "What LumiFX never does".
  for (final (screen, words) in <(Widget, String)>[
    (const SoundAlertsScreen(), 'It is not a baby monitor'),
    (const DoorsScreen(), 'Not a burglar alarm'),
    (const AwayModeEditor(), 'it is not a burglar alarm'),
    (const NightPathEditor(sensors: []), 'the sensor can miss someone'),
    (const LightReminderEditor(), "Don't use it for medicines"),
    (const NotificationLightsScreen(), "Don't rely on it for alarms"),
  ]) {
    testWidgets('${screen.runtimeType} says what it is not for',
        (tester) async {
      await pumpLumiFx(tester, bridge: await connectedBridge(tester));
      await open(tester, screen);
      final note = find.descendant(
          of: find.byType(LimitsNote), matching: find.textContaining(words));
      expect(note, findsOneWidget);
      // In sight as the page opens, with nothing to scroll or to open.
      expect(note.hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Settings has the safety and limits of the whole app',
      (tester) async {
    await pumpLumiFx(tester);
    await open(tester, const SettingsScreen());
    await tester.scrollUntilVisible(find.text('Safety and limits'), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Safety and limits'));
    await tester.pumpAndSettle();
    for (final words in [
      'It is not a smoke or gas alarm',
      'late, by mistake or not at all',
      'Never rely on it',
      'ask a doctor first',
    ]) {
      expect(find.textContaining(words), findsOneWidget);
    }
  });
}
