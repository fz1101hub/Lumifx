import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/photos/photo_picker.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/gift_art.dart';
import 'package:lumifx/src/features/fun/surprise_boxes_screen.dart';
import 'package:lumifx/src/features/fun/surprises.dart';
import 'package:lumifx/src/features/home/app_features.dart';

import '../support/fake_voices.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

class _Photos implements PhotoPicker {
  final sides = <double>[];

  @override
  Future<Uint8List?> pick(PhotoSource source, {double side = 512}) async {
    sides.add(side);
    return Uint8List.fromList([1, 2, 3]);
  }
}

void main() {
  usePhoneWindow();

  Future<void> show(WidgetTester tester, Widget screen) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen))
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> answerSum(WidgetTester tester) async {
    final sum = tester
        .widgetList<Text>(find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(Text)))
        .map((t) => RegExp(r'(\d+)\D+(\d+)').firstMatch(t.data ?? ''))
        .nonNulls
        .first;
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        '${int.parse(sum[1]!) + int.parse(sum[2]!)}');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  /// Lets the lights play on for [seconds].
  Future<void> run(WidgetTester tester, [int seconds = 1]) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a grown-up hides words, a photo and a voice behind a day',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    final photos = _Photos();
    final preferences = await pumpLumiFx(tester,
        voices: voices, voiceRecorder: recorder, photos: photos);
    final trip =
        Countdown(id: 'c1', name: 'The sea', date: DateTime(2026, 6, 20));
    await preferences.saveCountdown(trip);
    await show(tester, SurpriseBoxesScreen(countdown: trip));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.tap(find.byTooltip('Prepare the surprises'));
    await tester.pumpAndSettle();
    await answerSum(tester);
    // Five nights left: no choice of how many, and six days to prepare.
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('5 sleeps to go'), findsOneWidget);
    expect(find.text('Nothing yet: only the lights'), findsWidgets);
    await tester.tap(find.text('4 sleeps to go'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Pack your bucket! ');
    await tester.tap(find.text('Choose a photo'));
    await tester.pumpAndSettle();
    expect(photos.sides, [1280]);
    expect(voices.photoOf('surprise_c1', 4), isNotNull);
    await scrollTo(tester, find.text('Record a voice'));
    await tester.tap(find.text('Record a voice'));
    await tester.pumpAndSettle();
    expect(recorder.started, ['/voices/surprise_c1/4.m4a']);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(voices.pathOf('surprise_c1', 4), isNotNull);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(preferences.surprisesOf('c1')!.notes, {4: 'Pack your bucket!'});
    expect(find.text('Pack your bucket! · Photo · Voice'), findsOneWidget);

    // All of it away again.
    await tester.tap(find.byTooltip('Delete all the surprises'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(preferences.surprisesOf('c1'), isNull);
    expect(voices.photoOf('surprise_c1', 4), isNull);
    expect(voices.pathOf('surprise_c1', 4), isNull);
    semantics.dispose();
  });

  testWidgets('today\'s box opens with the lights and says what it hides',
      (tester) async {
    final voices = MemoryVoices()..saved('surprise_c1', 5);
    final player = FakeVoicePlayer();
    final preferences =
        await pumpLumiFx(tester, voices: voices, voicePlayer: player);
    final trip =
        Countdown(id: 'c1', name: 'The sea', date: DateTime(2026, 6, 20));
    await preferences.saveCountdown(trip);
    await preferences.setSurpriseNote('c1', 5, 'Grandma says hello');
    await show(tester, SurpriseBoxesScreen(countdown: trip));
    Finder box(int night) => find.byWidgetPredicate((w) =>
        w is CustomPaint &&
        w.painter is GiftPainter &&
        (w.painter! as GiftPainter).number == night);

    // Not yet.
    await tester.tap(box(3));
    await tester.pumpAndSettle();
    expect(find.textContaining('June 17'), findsOneWidget);
    expect(preferences.surprisesOf('c1')!.opened, isEmpty);

    await tester.tap(box(5));
    await run(tester, 2);
    expect(find.text('For you!'), findsOneWidget);
    expect(find.text('Grandma says hello'), findsOneWidget);
    expect(player.played, ['/voices/surprise_c1/5.m4a']);
    expect(preferences.surprisesOf('c1')!.opened, {5});
    await tester.tap(find.text('Close'));
    await run(tester);
    expect(find.text('For you!'), findsNothing);
  });

  testWidgets('a window of the advent calendar brings out its surprise',
      (tester) async {
    final preferences =
        await pumpLumiFx(tester, now: DateTime(2026, 12, 11, 18));
    await preferences.setSurpriseNote(
        SurpriseCalendar.adventId, 11, 'We bake cookies tonight');
    await show(
        tester, appFeatures.firstWhere((f) => f.id == 'advent').screen());
    final window = find.bySemanticsLabel(RegExp(r'\b11\b'));
    await tester.ensureVisible(window.first);
    await tester.tap(window.first);
    await run(tester, 2);
    expect(find.text('We bake cookies tonight'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await run(tester);
  });
}
