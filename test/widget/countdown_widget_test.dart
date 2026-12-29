import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/common/light_art.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/countdowns_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/shortcuts/home_widgets.dart';

import '../support/fake_home_widgets.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('the days still to come go to the home screen', (tester) async {
    final widgets = FakeHomeWidgets()..pinnable = true;
    final preferences = await pumpLumiFx(tester, widgets: widgets);
    expect(widgets.countdowns, isEmpty);
    expect(widgets.words!.empty, startsWith('Add a special day'));

    // Today is 15 June 2026.
    for (final (id, name, date) in [
      ('c3', 'Christmas', DateTime(2026, 12, 25)),
      ('c1', 'School play', DateTime(2026, 6, 14)),
      ('c2', 'Anna\'s birthday', DateTime(2026, 6, 15)),
    ]) {
      await preferences
          .saveCountdown(Countdown(id: id, name: name, date: date));
    }
    await tester.pump();
    expect(widgets.countdowns.map((c) => c.id), ['c2', 'c3'],
        reason: 'in order, without the past ones');
    expect(widgets.countdowns.last.toJson(), {
      'id': 'c3',
      'name': 'Christmas',
      'date': '2026-12-25',
      'link': 'lumifx://app/go/countdowns',
    });
    expect(widgets.countdowns.first.art.motif, LightMotif.cake);

    // Other changes do not draw the pictures again.
    final updates = widgets.countdownUpdates;
    await preferences.toggleFavorite('ocean');
    await tester.pump();
    expect(widgets.countdownUpdates, updates);

    Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const CountdownsScreen()));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Put it on the home screen'));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.text('Put it on the home screen'));
    expect(widgets.pins, 1);
  });

  testWidgets('no button where the phone does not let an app ask',
      (tester) async {
    final preferences = await pumpLumiFx(tester, widgets: FakeHomeWidgets());
    await preferences.saveCountdown(
        Countdown(id: 'c1', name: 'Trip', date: DateTime(2026, 7)));
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(builder: (_) => const CountdownsScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('home screen'), findsNothing);
  });

  testWidgets('the phone gets the dates, the words and the pictures',
      (tester) async {
    MethodCall? sent;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.lumifx/widgets'), (call) async {
      sent = call;
      return null;
    });
    await tester.runAsync(() => const ChannelHomeWidgets().updateCountdowns(
          (empty: 'e', one: 'sleep', other: 'sleeps', today: 'Today!'),
          [
            const WidgetCountdown(
              id: 'c1',
              name: 'Trip',
              date: '2026-07-01',
              link: 'lumifx://app/go/countdowns',
              art: (motif: LightMotif.rocket, lights: [Colors.orange]),
            ),
          ],
        ));
    expect(sent!.method, 'updateCountdowns');
    final arguments = sent!.arguments as Map;
    final content = jsonDecode(arguments['content'] as String) as Map;
    expect(content['other'], 'sleeps');
    expect(
        (content['countdowns'] as List)
            .cast<Map<String, Object?>>()
            .single['date'],
        '2026-07-01');
    final png = (arguments['pictures'] as Map)['c1'] as Uint8List;
    final image = await tester.runAsync(() async =>
        (await (await ui.instantiateImageCodec(png)).getNextFrame()).image);
    expect((image!.width, image.height), (600, 450));
    image.dispose();
  });
}
