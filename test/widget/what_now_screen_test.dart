import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/home/what_now.dart';
import 'package:lumifx/src/features/home/what_now_screen.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  List<String> suggested(WidgetTester tester) => [
        for (final element in find
            .descendant(
                of: find.byType(WhatNowScreen),
                matching: find.textContaining(RegExp(r'^from \d+ min$')))
            .evaluate())
          (((element.findAncestorWidgetOfExactType<Column>()!).children.first)
                  as Text)
              .data!,
      ];

  testWidgets('the home asks what to do, and answers with three things',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final preferences = await pumpLumiFx(tester);
    // At noon it is on top of the home, and only there.
    expect(find.text('What shall we do now?'), findsOneWidget);
    await tester.tap(find.text('What shall we do now?'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Little ones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calm'));
    await tester.pumpAndSettle();
    expect(preferences.whatNow,
        const WhatNowChoice(who: WhoPlays.little, minutes: 5, mood: Mood.calm));
    await scrollTo(tester, find.text('Other ideas'));
    final first = suggested(tester);
    expect(first, hasLength(3));

    await tester.tap(find.text('Other ideas'));
    await tester.pumpAndSettle();
    final second = suggested(tester);
    expect(second, hasLength(3));
    expect(second.toSet().intersection(first.toSet()), isEmpty);

    // One tap away from it.
    await tester.tap(find.text(second.first));
    await tester.pumpAndSettle();
    expect(find.byType(WhatNowScreen), findsNothing);
    expect(find.text(second.first), findsWidgets);
    expect(find.byType(BackButton), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hidden from the home, it does not ask', (tester) async {
    final preferences = await pumpLumiFx(tester);
    await preferences.setHidden('whatNow', true);
    await tester.pumpAndSettle();
    expect(find.text('What shall we do now?'), findsNothing);
  });
}
