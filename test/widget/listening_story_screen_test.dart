import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/listening/listening_story_screen.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';
import '../support/room_sounds.dart';

void main() {
  usePhoneWindow();

  Future<PlaybackController> open(
      WidgetTester tester, RoomMicrophone microphone, String story) async {
    await pumpLumiFx(tester, microphone: microphone);
    final context = tester.element(find.byType(HomeScreen));
    final playback = AppScope.of(context).playback;
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const ListeningStoriesScreen()));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await scrollTo(tester, find.text(story));
    await tester.tap(find.text(story));
    await tester.pumpAndSettle();
    expect(microphone.starts, 0);
    await tester.ensureVisible(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await _run(tester);
    return playback;
  }

  /// To the end of the words of the part that plays.
  Future<ListeningPart> ask(
      WidgetTester tester, PlaybackController playback) async {
    final (_, part) = ListeningStory.of(playback.effect)!;
    playback.player!.advance(Duration(seconds: part.seconds));
    await _run(tester);
    return part;
  }

  testWidgets('the story goes on with what is heard', (tester) async {
    final microphone = RoomMicrophone();
    final playback = await open(tester, microphone, 'The dragon with a cold');
    expect(microphone.starts, 1);
    expect(find.textContaining('In a cold, dark cave'), findsOneWidget);
    // Too soon: nothing was asked yet.
    microphone.hear(RoomSounds.blow(1.5));
    await _run(tester);
    expect(find.text('Blow!'), findsNothing);

    var part = await ask(tester, playback);
    expect(part.id, '1');
    expect(find.text('Blow!'), findsOneWidget);
    expect(find.text('Or tap the circle'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    microphone.hear(RoomSounds.blow(1.3));
    await _run(tester, 12);
    expect(find.textContaining('The spark becomes a flame'), findsOneWidget);
    expect(find.text('Blow!'), findsNothing);

    part = await ask(tester, playback);
    expect(find.text('Clap three times!'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      microphone.hear(RoomSounds.clap());
      await _run(tester, 2);
    }
    expect(ListeningStory.of(playback.effect)!.$2.id, '2');
    microphone.hear(RoomSounds.clap());
    await _run(tester, 12);
    expect(find.textContaining('One, two, three torches!'), findsOneWidget);

    await ask(tester, playback);
    microphone.hear(RoomSounds.quiet(5));
    await _run(tester, 12);
    expect(find.textContaining('Not one wing has moved.'), findsOneWidget);

    await ask(tester, playback);
    microphone.hear(RoomSounds.voice(1.2, loud: 0.6));
    await _run(tester, 12);
    expect(find.textContaining('ROAR!'), findsOneWidget);

    // To the end: the microphone is off again.
    playback.player!.advance(const Duration(seconds: 40));
    await _run(tester, 12);
    expect(playback.status, PlaybackStatus.idle);
    expect(microphone.isOpen, isFalse);
    expect(find.text('Tell it again'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('without a microphone a tap does it, and it never gets stuck',
      (tester) async {
    final microphone = RoomMicrophone(granted: false);
    final playback = await open(tester, microphone, 'Night in the wood');
    await ask(tester, playback);
    expect(find.textContaining('The microphone is off'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(ListeningStory.of(playback.effect)!.$2.id, '1');
      await tester.tap(find.bySemanticsLabel('Clap three times!'));
      await _run(tester, 2);
    }
    await _run(tester, 12);
    expect(find.textContaining('Here they are!'), findsOneWidget);

    // Nobody answers: they may have fallen asleep.
    await ask(tester, playback);
    await tester.pump(ListeningStoryScreen.patience);
    await _run(tester, 12);
    expect(ListeningStory.of(playback.effect)!.$2.id, '3');
    await playback.stop();
    await _run(tester, 4);
  });

  testWidgets('leaving the page closes the microphone', (tester) async {
    final microphone = RoomMicrophone();
    final playback = await open(tester, microphone, 'The paper boat');
    expect(microphone.isOpen, isTrue);
    await tester.tap(find.byType(BackButton));
    await _run(tester);
    expect(microphone.isOpen, isFalse);
    await playback.stop();
    await _run(tester, 4);
  });
}

Future<void> _run(WidgetTester tester, [int tenths = 8]) async {
  for (var i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
