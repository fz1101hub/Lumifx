import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/l10n/generated/app_localizations.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/features/bedtime/dream_diary_screen.dart';
import 'package:lumifx/src/features/bedtime/monster_spray.dart';
import 'package:lumifx/src/features/bedtime/monster_spray_screen.dart';
import 'package:lumifx/src/features/bedtime/ritual.dart';
import 'package:lumifx/src/features/bedtime/ritual_screen.dart';
import 'package:lumifx/src/features/bedtime/tooth_fairy_screen.dart';
import 'package:lumifx/src/features/board/light_board_screen.dart';
import 'package:lumifx/src/features/calm/breathing_screen.dart';
import 'package:lumifx/src/features/calm/feelings_screen.dart';
import 'package:lumifx/src/features/effects/mini_player.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/fun/birthday_screen.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/surprise_boxes_screen.dart';
import 'package:lumifx/src/features/fun/treasure_hunt_screen.dart';
import 'package:lumifx/src/features/kids/kids_mode.dart';
import 'package:lumifx/src/features/listening/listening_story_screen.dart';
import 'package:lumifx/src/features/music_box/light_piano.dart';
import 'package:lumifx/src/features/music_box/light_piano_screen.dart';
import 'package:lumifx/src/features/music_box/my_tune.dart';
import 'package:lumifx/src/features/timers/timers_screen.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_bridge.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

Future<void> _settle(WidgetTester tester, [int quarters = 8]) async {
  for (var i = 0; i < quarters; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

AppScope _scope(WidgetTester tester) =>
    AppScope.of(tester.element(find.byType(Navigator).first));

Future<void> _open(WidgetTester tester, Widget screen) async {
  _navigator(tester).push(MaterialPageRoute<void>(builder: (_) => screen));
  await tester.pumpAndSettle();
}

/// Stops what plays and lets every timer go.
Future<void> _end(WidgetTester tester) async {
  await _scope(tester).playback.stop();
  await tester.pump(const Duration(seconds: 20));
}

/// Rooms with a lamp each, off.
Map<String, List<Object>> _rooms(List<String> names) => {
      'light': [
        for (final (i, _) in names.indexed)
          {
            'id': 'l$i',
            'owner': {'rid': 'd$i', 'rtype': 'device'},
            'metadata': {'name': 'Lamp $i'},
            'on': {'on': false},
            'dimming': {'brightness': 50.0},
            'color': {
              'xy': {'x': 0.3, 'y': 0.3},
            },
          },
      ],
      'room': [
        for (final (i, name) in names.indexed)
          {
            'id': 'r$i',
            'id_v1': '/groups/$i',
            'metadata': {
              'name': name,
              'archetype': name == 'Children' ? 'kids_bedroom' : 'kitchen',
            },
            'children': [
              {'rid': 'd$i', 'rtype': 'device'},
            ],
            'services': [
              {'rid': 'g$i', 'rtype': 'grouped_light'},
            ],
          },
      ],
    };

void main() {
  usePhoneWindow();

  group('kids mode has no way out', () {
    testWidgets('from a story that listens', (tester) async {
      final preferences = await pumpLumiFx(tester);
      await preferences.setKidsLocked(true);
      unawaited(openKidsMode(_navigator(tester)));
      await _settle(tester);
      await tester.tap(find
          .descendant(of: find.byType(GridView), matching: find.byType(InkWell))
          .first);
      await _settle(tester);
      final stories = find.text('Stories that listen');
      await tester.scrollUntilVisible(stories, 200,
          scrollable: find.byType(Scrollable).first);
      await _settle(tester);
      await tester.tap(stories);
      await _settle(tester);
      await tester.tap(find.byType(Card).first);
      await _settle(tester);
      expect(find.byType(ListeningStoryScreen), findsOneWidget);
      expect(_scope(tester).playback.status, isNot(PlaybackStatus.idle));
      expect(find.byType(MiniPlayer), findsNothing);
      await _end(tester);
    });

    testWidgets('from the breathing of a feeling', (tester) async {
      final preferences = await pumpLumiFx(tester);
      await preferences.setKidsLocked(true);
      unawaited(openKidsMode(_navigator(tester)));
      await _settle(tester);
      _navigator(tester).push(MaterialPageRoute<void>(
          settings: const RouteSettings(name: '$kidsModeRouteName/feelings'),
          builder: (_) => const FeelingsScreen()));
      await _settle(tester);
      await tester.tap(find.text('Angry'));
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.spa_outlined));
      await _settle(tester);
      expect(find.byType(BreathingScreen), findsOneWidget);
      expect(find.byType(MiniPlayer), findsNothing);
      await _end(tester);
    });

    testWidgets('and the tunes kept are only for playing', (tester) async {
      final preferences = await pumpLumiFx(tester);
      await preferences.saveTune(const MyTune(
          name: 'Ours',
          notes: [(Duration.zero, 0), (Duration(seconds: 1), 1)]));
      await _open(tester, const LightPianoScreen());
      InputChip tune() => tester.widget<InputChip>(find.byType(InputChip));
      expect(tune().onDeleted, isNotNull);
      await preferences.setKidsLocked(true);
      await tester.pumpAndSettle();
      expect(tune().onDeleted, isNull);
      expect(tune().onPressed, isNotNull);
    });

    testWidgets('by guessing: a new sum and a wait after a wrong answer',
        (tester) async {
      await pumpLumiFx(tester);
      final answer = GrownUpGate.ask(_navigator(tester).context);
      await tester.pumpAndSettle();
      Future<void> say(String number) async {
        await tester.enterText(find.byType(TextField), number);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
      }

      String sum() => tester
          .widgetList<Text>(find.descendant(
              of: find.byType(AlertDialog), matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .firstWhere((t) => RegExp(r'\d+\D+\d+').hasMatch(t));
      int right() => RegExp(r'\d+')
          .allMatches(sum())
          .map((m) => int.parse(m[0]!))
          .reduce((a, b) => a + b);

      await say('1');
      expect(find.byType(GrownUpGate), findsOneWidget);
      // Too soon, though right.
      await say('${right()}');
      expect(find.byType(GrownUpGate), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await say('${right()}');
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
    });
  });

  group('at night', () {
    testWidgets('the monsters go even if the screen is closed at once',
        (tester) async {
      await pumpLumiFx(tester);
      await _open(tester, const MonsterSprayScreen());
      await tester.scrollUntilVisible(find.byType(FilledButton), 100,
          scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tap(find.byType(FilledButton).first);
      await _settle(tester);
      final playback = _scope(tester).playback;
      expect(MonsterHunt.isHunting(playback.effect), isTrue);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.sanitizer_outlined).last);
        await tester.pump(const Duration(milliseconds: 200));
      }
      _navigator(tester).pop();
      await _settle(tester);
      expect(MonsterHunt.isGuardian(playback.effect), isTrue);
      expect(playback.sleepTimer, const Duration(minutes: 30));
      expect(_scope(tester).preferences.stickersOf('')['monsterSpray'], 1);
      // Its timer goes with it: tomorrow's homework is not cut short.
      await playback.stop();
      expect(playback.sleepTimer, isNull);
      await _end(tester);
    });

    testWidgets('a timer is not cut short by a sleep timer left on',
        (tester) async {
      await pumpLumiFx(tester);
      final playback = _scope(tester).playback
        ..setSleepTimer(const Duration(minutes: 15));
      await _open(tester, const TimersScreen());
      await scrollTo(tester, find.text('Homework'));
      await tester.tap(find.descendant(
          of: find.ancestor(
              of: find.text('Homework'), matching: find.byType(Card)),
          matching: find.byType(FilledButton)));
      await _settle(tester);
      expect(playback.status, PlaybackStatus.playing);
      expect(playback.sleepTimer, isNull);
      await _end(tester);
    });

    testWidgets('the ritual counts without the guardian light too',
        (tester) async {
      final preferences =
          await pumpLumiFx(tester, now: DateTime(2026, 6, 15, 20, 30));
      await preferences.setRitual(
          const RitualSettings(steps: [RitualStep.lullaby, RitualStep.story]));
      await _open(tester, const BedtimeRitualScreen(seed: 1));
      await scrollTo(tester, find.byIcon(Icons.nights_stay_outlined));
      await tester.tap(find.byIcon(Icons.nights_stay_outlined));
      await _settle(tester);
      final next = find.byIcon(Icons.skip_next);
      await scrollTo(tester, next);
      // Twice in a row is one step.
      await tester.tap(next);
      await tester.tap(next);
      await _settle(tester);
      expect(preferences.bedtimesOf(''), isEmpty);
      await scrollTo(tester, next);
      await tester.tap(next);
      await _settle(tester);
      expect(preferences.bedtimesOf(''), hasLength(1));
      expect(preferences.stickersOf('')['ritual'], 1);
      await _end(tester);
    });

    testWidgets('a dream half told is not lost, and is kept once',
        (tester) async {
      final preferences = await pumpLumiFx(tester);
      await _open(tester, const DreamDiaryScreen());
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'I flew over the sea');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(DreamEditorScreen), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.byType(DreamEditorScreen), findsNothing);
      expect(find.byType(DreamDiaryScreen), findsOneWidget);
      expect(preferences.stickersOf('')['dreamDiary'], 1);
      await _end(tester);
    });

    testWidgets('the tooth fairy brings a light, to the children first',
        (tester) async {
      final sent = <String>[];
      final bridge = await connectedBridge(tester,
          resources: _rooms(['Kitchen', 'Children']), sent: sent);
      await pumpLumiFx(tester, bridge: bridge);
      await _open(tester, const ToothFairyScreen());
      expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Children'))
              .selected,
          isTrue);
      final plan = find.text('The fairy will come tonight');
      await scrollTo(tester, plan);
      await tester.tap(plan);
      await tester.pumpAndSettle();
      expect(sent.where((s) => s.startsWith('POST')), isNotEmpty);
    });
  });

  group('playing', () {
    testWidgets('a tune learnt gives one sticker, whatever is played after',
        (tester) async {
      final preferences = await pumpLumiFx(tester);
      await _open(tester, const LightPianoScreen());
      await tester.tap(find.text('Learn a song'));
      await _settle(tester, 2);
      Finder key(int i) => find
          .byWidgetPredicate((w) => w.runtimeType.toString() == '_Key')
          .at(i);
      for (final i in PianoLesson(pianoSongs.first).keys) {
        await tester.tap(key(i));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(preferences.stickersOf('')['piano'], 1);
      for (final i in [0, 3, 5]) {
        await tester.tap(key(i));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(preferences.stickersOf('')['piano'], 1);
      await _end(tester);
    });

    testWidgets('nobody is listened to once the candles are out',
        (tester) async {
      final microphone = FakeAudioInput(pcm: Uint8List(4410));
      await pumpLumiFx(tester, microphone: microphone);
      await _open(tester, const BirthdayScreen());
      await scrollTo(tester, find.text('Light the candles'));
      await tester.tap(find.text('Light the candles'));
      await _settle(tester);
      await tester.ensureVisible(find.byIcon(Icons.mic_none));
      await _settle(tester, 2);
      await tester.tap(find.byIcon(Icons.mic_none));
      await _settle(tester, 4);
      expect(microphone.started, isTrue);
      expect(microphone.stopped, isFalse);
      await _scope(tester).playback.stop();
      await _settle(tester);
      expect(microphone.stopped, isTrue);
      await _end(tester);
    });

    testWidgets('a treasure hunt leaves the house as it found it',
        (tester) async {
      final sent = <String>[];
      final bridge = await connectedBridge(tester,
          resources: _rooms(['Kitchen', 'Bathroom', 'Bedroom']), sent: sent);
      await pumpLumiFx(tester, bridge: bridge);
      await _open(tester, const TreasureHuntScreen());
      for (final room in ['Kitchen', 'Bathroom', 'Bedroom']) {
        await tester.tap(find.text(room));
        await tester.pump();
      }
      await tester.ensureVisible(find.byIcon(Icons.explore_outlined));
      await tester.tap(find.byIcon(Icons.explore_outlined));
      await _settle(tester, 2);
      expect(find.text('Clue 1 of 3'), findsOneWidget);
      // Whoever has just heard the riddle has not found it yet.
      await tester.tap(find.byIcon(Icons.check_circle_outline));
      await tester.pump();
      expect(find.text('Clue 1 of 3'), findsOneWidget);
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.flashlight_on_outlined));
      await _settle(tester, 2);
      await tester.tap(find.byIcon(Icons.check_circle_outline));
      await _settle(tester);
      expect(find.text('Clue 2 of 3'), findsOneWidget);
      expect(sent.where((s) => s.contains('grouped_light/g0')), hasLength(2));
      sent.clear();
      _navigator(tester).pop();
      await _settle(tester, 20);
      for (final lamp in ['l0', 'l1', 'l2']) {
        expect(sent.lastWhere((s) => s.contains('light/$lamp')),
            contains('"on":false'));
      }
    });

    testWidgets('the board is painted down too, and by its lamps',
        (tester) async {
      final sent = <String>[];
      final resources = _rooms(['Living room']);
      (resources['light']!).add({
        ...resources['light']!.first as Map<String, Object>,
        'id': 'l9',
        'owner': {'rid': 'd9', 'rtype': 'device'},
        'metadata': {'name': 'Lamp 9'},
      });
      ((resources['room']!.first as Map)['children'] as List)
          .add({'rid': 'd9', 'rtype': 'device'});
      final bridge =
          await connectedBridge(tester, resources: resources, sent: sent);
      await pumpLumiFx(tester, bridge: bridge);
      await _open(tester, const LightBoardScreen());
      Set<String> painted() => {
            for (final s in sent)
              if (RegExp(r'light/(l\d)').firstMatch(s) case final m?) m[1]!,
          };
      final board = tester.getRect(find.byType(AspectRatio).last);
      final from = board.topCenter + Offset(0, board.height * 0.14);
      final gesture = await tester.startGesture(from);
      for (var i = 1; i <= 40; i++) {
        await gesture.moveTo(from + Offset(0, board.height * 0.72 * i / 40));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await _settle(tester);
      expect(painted(), {'l0', 'l9'});
      // The page did not scroll meanwhile.
      expect(tester.getRect(find.byType(AspectRatio).last), board);

      final semantics = tester.ensureSemantics();
      await tester.pump();
      expect(find.bySemanticsLabel('Lamp 9'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a box missed says how many sleeps are really left',
        (tester) async {
      final preferences = await pumpLumiFx(tester);
      final countdown =
          Countdown(id: 'c', name: 'Birthday', date: DateTime(2026, 6, 17));
      await preferences.saveCountdown(countdown);
      await preferences.setSurpriseDays('c', 5);
      await _open(tester, SurpriseBoxesScreen(countdown: countdown));
      final box = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == '4 sleeps to go');
      await tester.scrollUntilVisible(box, 100,
          scrollable: find.byType(Scrollable).first);
      expect(tester.widget<Semantics>(box).properties.value, 'Ready to open');
      await tester.tap(box);
      await _settle(tester);
      expect(_scope(tester).playback.effect.name,
          countdown.sleepsText(2, lookupAppLocalizations(const Locale('en'))));
      await _end(tester);
    });
  });
}
