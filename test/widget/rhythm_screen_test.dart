import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/fun/rhythm.dart';
import 'package:lumifx/src/features/fun/rhythm_art.dart';
import 'package:lumifx/src/features/fun/rhythm_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('a piece is played, tap by tap, to its stars', (tester) async {
    final semantics = tester.ensureSemantics();
    final preferences = await pumpLumiFx(tester);
    final context = tester.element(find.byType(HomeScreen));
    final playback = AppScope.of(context).playback;
    var now = Duration.zero;
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => RhythmScreen(position: () => now)));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Every beat'));
    await tester.pumpAndSettle();
    expect(preferences.rhythmLevel, 'rhythm');

    final piece = find.text('Ode to Joy');
    await tester.ensureVisible(piece);
    await tester.pumpAndSettle();
    await tester.tap(piece);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(playback.status, PlaybackStatus.playing);
    expect(Rhythm.of(playback.effect), Rhythm.pieces.first);
    final road = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is RhythmPainter);
    expect(road, findsOneWidget);
    expect(find.bySemanticsLabel('Tap in time'), findsOneWidget);

    final notes = Rhythm.notesOf(Rhythm.pieces.first.score, RhythmLevel.rhythm);
    for (final (i, note) in notes.indexed) {
      now = note.at + const Duration(milliseconds: 20);
      if (i != 5) {
        await tester.tap(road);
      }
      await tester.pump(const Duration(milliseconds: 16));
      if (i == 4) {
        expect(find.text('Perfect!'), findsOneWidget);
        expect(find.text('×5'), findsOneWidget);
      }
      if (i == 6) {
        expect(find.text('×7'), findsNothing);
      }
    }
    now += const Duration(seconds: 2);
    await tester.pump(const Duration(milliseconds: 16));
    await playback.stop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('What rhythm! The lamps danced for you.'), findsOneWidget);
    expect(find.text('99% in time · ${notes.length - 6} in a row'),
        findsOneWidget);
    expect(preferences.rhythmBest('rhythm:ode_to_joy'), 99);
    // The lamps join in.
    expect(playback.effect.id, '${LightingEffect.generatedPrefix}bravo');
    playback.player!.advance(const Duration(seconds: 7));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(playback.status, PlaybackStatus.idle);
    expect(find.byType(SnackBar), findsNothing);
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.tap(find.text('Another piece'));
    await tester.pumpAndSettle();
    expect(find.text('★★★  99%'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('leaving halfway stops the music and keeps no score',
      (tester) async {
    final preferences = await pumpLumiFx(tester);
    final context = tester.element(find.byType(HomeScreen));
    final playback = AppScope.of(context).playback;
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RhythmScreen()));
    await tester.pumpAndSettle();
    final piece = find.text('Ode to Joy');
    await tester.ensureVisible(piece);
    await tester.pumpAndSettle();
    await tester.tap(piece);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(playback.isPlaying, isTrue);
    await tester.tap(find.byType(BackButton));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(playback.status, PlaybackStatus.idle);
    expect(find.text('Every beat'), findsOneWidget);
    expect(preferences.rhythmBest('beat:ode_to_joy'), 0);
  });
}
