import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/settings/settings_screen.dart';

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
