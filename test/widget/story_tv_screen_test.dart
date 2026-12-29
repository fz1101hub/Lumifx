import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/cast/cast.dart';
import 'package:lumifx/src/features/effects/effect_list_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/story_tv/story_tv_screen.dart';

import '../support/pump_app.dart';

class _OneTv implements CastDiscovery {
  const _OneTv();

  @override
  Stream<CastDevice> discover() => Stream.value(const CastDevice(
      id: 'tv', name: 'Living room TV', host: '127.0.0.1', port: 1));
}

/// What the page does over the network happens in real time.
Future<void> _really(WidgetTester tester, Future<void> Function() act) async {
  await tester.runAsync(() async {
    await act();
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('the television is turned on, then a story is chosen',
      (tester) async {
    await pumpLumiFx(tester,
        castDiscovery: const _OneTv(), tvAddress: InternetAddress.loopbackIPv4);
    Navigator.of(tester.element(find.byType(HomeScreen)))
        .push(MaterialPageRoute<void>(builder: (_) => const StoryTvScreen()));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Show on TV'));
    await _really(tester, () => tester.tap(find.text('Show on TV')));

    // The address and the code to type on the television.
    await scrollTo(tester, find.textContaining('127.0.0.1:'));
    final address =
        tester.widget<Text>(find.textContaining('127.0.0.1:')).data!;
    await scrollTo(tester, find.textContaining(RegExp(r'^\d{3} \d{3}$')));
    final code = tester
        .widget<Text>(find.textContaining(RegExp(r'^\d{3} \d{3}$')))
        .data!
        .replaceAll(' ', '');
    expect(find.text('The television is ready'), findsNothing);

    // One with Cast that is not really there.
    await tester.dragUntilVisible(find.text('Living room TV'),
        find.byType(ListView).last, const Offset(0, 120));
    await tester.pumpAndSettle();
    await _really(tester, () => tester.tap(find.text('Living room TV')));
    expect(
        find.text('Living room TV did not answer. Try again.'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(StoryTvScreen)))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();

    // The television's browser opens the page.
    late WebSocket screen;
    final scenes = <Object?>[];
    await _really(tester, () async {
      screen = await WebSocket.connect('ws://$address/live?c=$code');
      screen.listen(scenes.add);
    });
    expect(find.text('The television is ready'), findsOneWidget);
    expect(scenes.single, contains('Choose a story on the phone'));

    // It stays on while a story is chosen.
    await tester.ensureVisible(find.text('Choose a story'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Choose a story'));
    await tester.pumpAndSettle();
    expect(find.byType(EffectListScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Turn off the TV pictures'));
    await _really(
        tester, () => tester.tap(find.text('Turn off the TV pictures')));
    await _really(tester, () async {});
    expect(screen.closeCode, isNotNull);
    expect(find.text('Show on TV'), findsOneWidget);
    // The sockets give their goodbyes a few seconds.
    await tester.pump(const Duration(seconds: 6));
  });
}
