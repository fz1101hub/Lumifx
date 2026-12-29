import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/features/rooms/rooms_screen.dart';

import '../support/fake_bridge.dart';

void main() {
  testWidgets('a switch the bridge refused goes back to how the room is',
      (tester) async {
    final home = (await connectedBridge(tester)).home!;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: GroupTile(
          group: home.rooms.first,
          home: home,
          client: HueBridgeClient(
              host: '10.0.0.2',
              applicationKey: 'k',
              client: MockClient((_) async => http.Response('', 503))),
          onChanged: () async {},
        ),
      ),
    ));
    bool isOn() => tester.widget<Switch>(find.byType(Switch)).value;
    expect(isOn(), isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(isOn(), isTrue);
  });
}
