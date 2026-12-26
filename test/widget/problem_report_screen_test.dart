import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/problems.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/settings/problem_report_screen.dart';

import '../support/fake_bridge.dart';
import '../support/fake_phone_files.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('the report is read first, then sent as it was read',
      (tester) async {
    final bridge = await connectedBridge(tester);
    final files = FakePhoneFiles(Directory.systemTemp);
    await pumpLumiFx(tester, bridge: bridge, files: files);
    problemLog.add('Sofa', StateError('Living room'));
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const ProblemReportScreen()));
    await tester.pumpAndSettle();

    final shown =
        tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(shown, contains('Hue Bridge: connected'));
    expect(shown, contains('Lamps: 1'));
    expect(shown, contains('Sofa: StateError'));
    for (final private in ['Living room', '127.0.0.1', '001788', 'key"']) {
      expect(shown, isNot(contains(private)));
    }

    await tester.enterText(find.byType(TextField), 'No thunder. ');
    await scrollTo(tester, find.text('Choose how to send it'));
    expect(files.shared, isEmpty);
    await tester.tap(find.text('Choose how to send it'));
    await tester.pump();
    expect(files.shared, ['No thunder.\n\n$shown']);
  });
}
