import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/languages/two_languages_screen.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('a second language is chosen and shows under each line',
      (tester) async {
    final preferences = await pumpLumiFx(tester);
    final context = tester.element(find.byType(HomeScreen));
    Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TwoLanguagesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsNothing, reason: 'the app speaks it');
    await scrollTo(tester, find.text('Italiano'));
    await tester.tap(find.text('Italiano'));
    await tester.pumpAndSettle();
    expect(preferences.secondLanguage, 'it');
    await scrollTo(tester, find.text('Turn on'));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(preferences.readAloud, isTrue);
    // No voice on this phone.
    expect(find.textContaining('no voice for Italiano'), findsOneWidget);

    await scrollTo(tester, find.text('Choose a story'));
    await tester.tap(find.text('Choose a story'));
    await tester.pumpAndSettle();
    final story = find.text('The Three Little Pigs');
    await scrollTo(tester, story);
    await tester.tap(story);
    await tester.pumpAndSettle();
    expect(find.byType(SecondLanguageText), findsOneWidget);
    expect(find.textContaining('porcellini'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
