import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/features/fun/family_quiz.dart';
import 'package:lumifx/src/features/fun/family_quiz_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/learn/colour_words.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('players join, buzz and win from their own phones',
      (tester) async {
    await pumpLumiFx(tester);
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(
            builder: (_) => FamilyQuizScreen(
                seed: 3, address: InternetAddress.loopbackIPv4)));
    await tester.pumpAndSettle();
    // Real sockets: they answer outside the test's own time.
    Future<void> settle() async {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    await scrollTo(tester, find.text('Everyone on their own phone'));
    await tester.tap(find.text('Everyone on their own phone'));
    await tester.pumpAndSettle();
    expect(find.text('Teams'), findsNothing);
    await tester.runAsync(() async {
      await tester.tap(find.text('Next'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(find.text('Waiting for the players…'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);

    final state = tester.state(find.byType(FamilyQuizScreen));
    final link = (state as dynamic).playersLink as Uri;
    final shown = <String, Map<String, Object?>>{};
    final sockets = <String, WebSocket>{};
    for (final name in ['Anna', 'Leo']) {
      await tester.runAsync(() async {
        final socket = sockets[name] = await WebSocket.connect(
            link.replace(scheme: 'ws', path: '/play').toString());
        socket
          ..listen((data) {
            final message = jsonDecode(data as String) as Map<String, Object?>;
            if (message['t'] == 'show') {
              shown[name] = message;
            }
          })
          ..add(jsonEncode({'t': 'join', 'name': name, 'key': 'key-$name-1'}));
      });
      await settle();
    }
    expect(find.text('Anna'), findsOneWidget);
    expect(shown['Leo']!['big'], "You're in! We start soon");
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await scrollTo(tester, find.text('Start the quiz'));
    await tester.tap(find.text('Start the quiz'));
    await settle();
    expect(find.text('Question 1 of 10'), findsOneWidget);
    expect(shown['Anna'], containsPair('big', 'I know it!'));
    expect(shown['Anna'], containsPair('buzz', true));

    sockets['Leo']!.add('{"t":"buzz"}');
    await settle();
    expect(shown['Leo'], containsPair('turn', true));
    expect(shown['Anna'], containsPair('big', 'Leo is answering'));
    expect(find.textContaining('Answer: '), findsOneWidget);
    await tester.ensureVisible(find.text('Wrong'));
    await tester.tap(find.text('Wrong'));
    await settle();
    expect(shown['Leo'], containsPair('buzz', false));
    expect(shown['Anna'], containsPair('buzz', true));

    // A small child without a phone taps this one.
    await tester.tap(find.bySemanticsLabel('Anna').last);
    await settle();
    expect(shown['Anna'], containsPair('turn', true));
    await tester.ensureVisible(find.text('Right'));
    await tester.tap(find.text('Right'));
    await settle();
    expect(shown['Leo']!['big'], startsWith('Answer: '));
    expect(find.text('Anna  1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('Question 2 of 10'), findsOneWidget);

    for (var i = 2; i <= 10; i++) {
      await tester.ensureVisible(find.text('Next question'));
      await tester.tap(find.text('Next question'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle();
    expect(find.text('Anna wins!'), findsOneWidget);
    expect(shown['Leo']!['big'], 'Anna wins!');
    expect((shown['Leo']!['scores'] as List).first,
        {'n': 'Anna', 'c': LearnColour.red.hex, 's': 1});
    final playback =
        AppScope.of(tester.element(find.byType(FamilyQuizScreen))).playback;
    expect(playback.effect.id, FamilyQuiz.winner('', LearnColour.red).id);

    // The same players again.
    await tester.ensureVisible(find.text('Play again'));
    await tester.tap(find.text('Play again'));
    await settle();
    expect(find.text('Leo'), findsOneWidget);
    expect(shown['Leo']!['big'], "You're in! We start soon");

    await tester.runAsync(() => playback.stop(restore: false));
    await tester.pageBack();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await expectLater(
        tester.runAsync(() => Socket.connect(link.host, link.port)
            .then((s) => 'open', onError: (_) => 'closed')),
        completion('closed'));
    // The sockets give their goodbyes five seconds.
    await tester.pump(const Duration(seconds: 6));
  });
}
