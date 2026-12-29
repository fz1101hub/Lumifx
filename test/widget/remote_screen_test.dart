import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/hue/hue_remote.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/bridge/remote_access.dart';
import 'package:lumifx/src/features/bridge/remote_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/settings/settings_screen.dart';

import '../support/fake_bridge.dart';
import '../support/fake_hue_cloud.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  Future<void> open(WidgetTester tester, Widget screen) async {
    unawaited(Navigator.of(tester.element(find.byType(HomeScreen)))
        .push(MaterialPageRoute<void>(builder: (_) => screen)));
    await tester.pumpAndSettle();
  }

  testWidgets('the bridge is connected on the Hue page, and disconnected',
      (tester) async {
    final cloud = FakeHueCloud(bridgeId: '001788fffe123456');
    Uri? page;
    final remote = RemoteAccess(
      store: InMemoryCredentialStore(),
      app: FakeHueCloud.app,
      httpClient: cloud.client,
      openBrowser: (uri) async {
        page = uri;
        return true;
      },
    );
    final bridge = await connectedBridge(tester, remote: remote);
    await pumpLumiFx(tester, bridge: bridge);
    await open(tester, const RemoteScreen());
    await tester.tap(find.text('Sign in with Philips Hue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sign in on the page'), findsOneWidget);

    // The browser opens the link the Hue page ends on.
    final state = page!.queryParameters['state'];
    await tester.binding
        .handlePushRoute('lumifx://app/remote?code=good&state=$state');
    await tester.pumpAndSettle();
    expect(find.byType(RemoteScreen), findsOneWidget);
    expect(
        find.text('Your lights also answer when you are out'), findsOneWidget);
    expect(find.text('Sign in with Philips Hue'), findsNothing);

    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with Philips Hue'), findsOneWidget);
    expect(remote.reaches('001788fffe123456'), isFalse);
  });

  testWidgets('closed by the phone meanwhile, the app says how it went',
      (tester) async {
    final cloud = FakeHueCloud(bridgeId: '001788fffe123456');
    final store = InMemoryCredentialStore();
    Uri? page;
    RemoteAccess access() => RemoteAccess(
          store: store,
          app: FakeHueCloud.app,
          httpClient: cloud.client,
          openBrowser: (uri) async {
            page = uri;
            return true;
          },
        );
    await access().connect('001788fffe123456');
    final bridge = await connectedBridge(tester, remote: access());
    await pumpLumiFx(tester, bridge: bridge);
    await tester.binding.handlePushRoute('lumifx://app/remote?code=good&state='
        '${page!.queryParameters['state']}');
    await tester.pumpAndSettle();
    expect(find.byType(RemoteScreen), findsOneWidget);
    expect(
        find.text('Your lights also answer when you are out'), findsOneWidget);
  });

  testWidgets('without the registration nothing speaks of it', (tester) async {
    final remote = RemoteAccess(
      store: InMemoryCredentialStore(),
      app: const HueRemoteApp(clientId: ''),
      openBrowser: (_) async => false,
    );
    final bridge = await connectedBridge(tester, remote: remote);
    await pumpLumiFx(tester, bridge: bridge);
    await open(tester, const SettingsScreen());
    expect(find.text('Forget this bridge'), findsOneWidget);
    expect(find.text('Control from anywhere'), findsNothing);
  });

  testWidgets('with it, the settings lead there', (tester) async {
    final remote = RemoteAccess(
      store: InMemoryCredentialStore(),
      app: FakeHueCloud.app,
      openBrowser: (_) async => false,
    );
    final bridge = await connectedBridge(tester, remote: remote);
    await pumpLumiFx(tester, bridge: bridge);
    await open(tester, const SettingsScreen());
    await tester.tap(find.text('Control from anywhere'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in with Philips Hue'));
    await tester.pumpAndSettle();
    expect(
        find.text('The Philips Hue page could not be opened.'), findsOneWidget);
  });
}
