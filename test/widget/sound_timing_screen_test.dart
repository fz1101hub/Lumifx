import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/settings/sound_timing.dart';
import 'package:lumifx/src/features/settings/sound_timing_screen.dart';

import '../support/fake_bridge.dart';
import '../support/fake_sound_player.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  /// How far into the tune, or the lights, each tap comes. (What plays
  /// goes by the real clock: a slow machine would tap off the beat.)
  var tapAt = Duration.zero;

  Future<void> open(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(
            builder: (_) => SoundTimingScreen(position: () => tapAt)));
    await tester.pumpAndSettle();
  }

  Future<void> tapAlong(WidgetTester tester) async {
    // Two to get the rhythm, eight that count.
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Tap here'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('tapping along with sound and light sets the delay',
      (tester) async {
    final bridge = await connectedBridge(tester);
    final preferences =
        await pumpLumiFx(tester, bridge: bridge, sound: FakeSoundPlayer());
    await preferences.setLastTarget('group:r1');
    await open(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('hear the tick'), findsOneWidget);
    tapAt = BeatTaps.beat * 2 + const Duration(milliseconds: 250);
    await tapAlong(tester);
    expect(find.textContaining('lamps flash'), findsOneWidget);
    tapAt = BeatTaps.beat * 5 + const Duration(milliseconds: 20);
    await tapAlong(tester);
    expect(find.text('Together'), findsOneWidget);
    final set = preferences.soundDelay.inMilliseconds;
    expect(set, 230);
    expect(find.text('$set ms'), findsOneWidget);

    await tester.tap(find.text('The light comes first'));
    await tester.pump();
    expect(preferences.soundDelay.inMilliseconds, set + 40);
    await tester.tap(find.text('The sound comes first'));
    await tester.pump();
    await tester.tap(find.text('Together'));
    await tester.pumpAndSettle();
    expect(find.textContaining('the lights now wait $set ms'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(SoundTimingScreen), findsNothing);
    expect(preferences.soundDelay.inMilliseconds, set);
  });

  testWidgets('left between two beats, no beat starts after', (tester) async {
    var takes = Duration.zero;
    final bridge = await connectedBridge(tester, takes: () => takes);
    final sound = FakeSoundPlayer();
    final preferences = await pumpLumiFx(tester, bridge: bridge, sound: sound);
    await preferences.setLastTarget('group:r1');
    await open(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 1));
    tapAt = const Duration(milliseconds: 250);
    takes = const Duration(seconds: 2);
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Tap here'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    Navigator.of(tester.element(find.byType(SoundTimingScreen))).pop();
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byType(SoundTimingScreen), findsNothing);
    final scope = AppScope.of(tester.element(find.byType(HomeScreen)));
    expect(scope.playback.status, PlaybackStatus.idle);
    expect(sound.playing, isNull);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('left before the end, the delay is as it was', (tester) async {
    final bridge = await connectedBridge(tester);
    final sound = FakeSoundPlayer();
    final preferences = await pumpLumiFx(tester, bridge: bridge, sound: sound);
    await preferences.setLastTarget('group:r1');
    await preferences.setSoundDelay(const Duration(milliseconds: 60));
    await open(tester);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 1));
    tapAt = const Duration(milliseconds: 250);
    await tapAlong(tester);
    tapAt = Duration.zero;
    await tapAlong(tester);
    expect(preferences.soundDelay.inMilliseconds, 310);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(preferences.soundDelay.inMilliseconds, 60);
    expect(sound.playing, isNull);
    // The lamps are put back as they were.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('without lights to play on it says so', (tester) async {
    await pumpLumiFx(tester);
    await open(tester);
    expect(find.textContaining('First choose where to play'), findsOneWidget);
    final start =
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Start'));
    expect(start.onPressed, isNull);
  });
}
