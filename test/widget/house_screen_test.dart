import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/house/house_screen.dart';

import '../support/fake_bridge.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('what earlier versions left on the bridge is there to delete',
      (tester) async {
    Map<String, Object> part(String role, String name) => {
          'name': name,
          'description': 'lumifx:$role',
          'status': 'enabled',
        };
    final schedules = <String, Object?>{
      '1': part('aa:away-on', 'Away mode'),
      '2': part('aa:away-off', 'Away mode'),
      '3': part('bb:remind-on:FFD23F', 'Plastic out'),
    };
    await pumpLumiFx(tester,
        bridge: await connectedBridge(tester, schedules: schedules));
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => const HouseScreen())));
    await tester.pumpAndSettle();
    expect(find.text('From earlier versions'), findsOneWidget);
    expect(find.text('Away mode'), findsOneWidget);
    expect(find.text('Plastic out'), findsOneWidget);
    expect(find.text('Light reminders'), findsOneWidget);

    Future<void> delete(String answer) async {
      await tester.tap(find.byTooltip('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    await delete('Cancel');
    expect(schedules, hasLength(3), reason: 'only when told to');
    await delete('Delete');
    expect(schedules.keys, ['3'], reason: 'both its parts');
    expect(find.text('Away mode'), findsNothing);
    await delete('Delete');
    expect(schedules, isEmpty);
    expect(find.text('From earlier versions'), findsNothing);
  });
}
