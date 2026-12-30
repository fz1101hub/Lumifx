import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/screen_wake.dart';
import 'package:lumifx/src/features/alerts/sound_alerts_screen.dart';
import 'package:lumifx/src/features/common/announced.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/night_light_screen.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/effects/player_route.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/fun/hide_and_seek_screen.dart';
import 'package:lumifx/src/features/fun/noise_light_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/home/wall_panel_screen.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/library/sharing.dart';
import 'package:lumifx/src/features/links/app_link.dart';
import 'package:lumifx/src/features/listening/listening_story_screen.dart';
import 'package:lumifx/src/features/music/sing_colour_screen.dart';

import '../support/fake_background_playback.dart';
import '../support/fake_bridge.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';
import '../support/room_sounds.dart';

class _Wake implements ScreenWake {
  bool? on;

  @override
  Future<void> keepOn(bool on) async => this.on = on;
}

PlaybackController _playback(WidgetTester tester) => AppScope.of(
        tester.element(find.byType(HomeScreen, skipOffstage: false).first))
    .playback;

Future<void> _open(WidgetTester tester, Widget screen) async {
  unawaited(tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(MaterialPageRoute<void>(builder: (_) => screen)));
  await _seconds(tester, 1);
}

Future<void> _seconds(WidgetTester tester, int count) async {
  for (var i = 0; i < count * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _away(WidgetTester tester) async {
  [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await _seconds(tester, 1);
}

Future<void> _back(WidgetTester tester) async {
  [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await _seconds(tester, 1);
}

Future<void> _tapLink(WidgetTester tester, String link) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      const JSONMethodCodec().encodeMethodCall(
          MethodCall('pushRouteInformation', {'location': link})),
      (_) {});
  await _seconds(tester, 1);
}

List<LightFrame> _glow(WidgetTester tester) => (tester
        .widgetList<CustomPaint>(find.descendant(
            of: find.byType(NightLightScreen),
            matching: find.byType(CustomPaint)))
        .map((p) => p.painter)
        .firstWhere((p) => '${p.runtimeType}' == '_GlowPainter')! as dynamic)
    .frames as List<LightFrame>;

/// On the lights of a room, with a phone that lets the app play on with its
/// screen off: nothing but the page itself closes the microphone then.
Future<RoomMicrophone> _pumpListening(WidgetTester tester) async {
  final microphone = RoomMicrophone();
  final preferences = await pumpLumiFx(tester,
      bridge: await connectedBridge(tester),
      background: FakeBackgroundPlayback(),
      microphone: microphone);
  await preferences.setSoundAlertsUnderstood(true);
  await _playback(tester).changeTarget('group:r1');
  return microphone;
}

void main() {
  usePhoneWindow();

  group('the microphone closes when the app leaves the screen:', () {
    for (final (name, button, screen) in <(String, String, Widget)>[
      (
        'sound alerts',
        'Start listening',
        SoundAlertsScreen(screenWake: _Wake())
      ),
      ('noise light', 'Start listening', const NoiseLightScreen()),
      ('singing', 'Start singing', const SingColourScreen()),
    ]) {
      testWidgets(name, (tester) async {
        final microphone = await _pumpListening(tester);
        await _open(tester, screen);
        await tester.scrollUntilVisible(find.text(button), 200,
            scrollable: find.byType(Scrollable).last);
        await tester.tap(find.text(button));
        await _seconds(tester, 1);
        expect(microphone.isOpen, isTrue);
        await _away(tester);
        expect(microphone.isOpen, isFalse);
        await _back(tester);
        expect(microphone.isOpen, isFalse, reason: 'only when asked again');
        await _playback(tester).stop();
        await _seconds(tester, 2);
      });
    }

    testWidgets('a story that listens, until it is back', (tester) async {
      final microphone = await _pumpListening(tester);
      await _open(tester, const ListeningStoriesScreen());
      await scrollTo(tester, find.text('The dragon with a cold'));
      await tester.tap(find.text('The dragon with a cold'));
      await _seconds(tester, 1);
      await tester.ensureVisible(find.text('Start'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await _seconds(tester, 1);
      expect(microphone.isOpen, isTrue);
      await _away(tester);
      expect(microphone.isOpen, isFalse);
      expect(_playback(tester).status, PlaybackStatus.playing,
          reason: 'the story goes on');
      await _back(tester);
      expect(microphone.isOpen, isTrue);
      await _playback(tester).stop();
      await _seconds(tester, 2);
      expect(microphone.isOpen, isFalse);
    });
  });

  testWidgets('kids mode lets no link add things or meet another phone',
      (tester) async {
    final shared = const SharedBundle(scenes: [
      UserScene(id: 'user:x', name: 'Theirs', colors: ['#FF0000', '#0000FF']),
    ]).link;
    final sync = AppLink.sync('192.168.1.20', 40123, '123456');
    final preferences = await pumpLumiFx(tester);
    // Outside kids mode both ask.
    for (final link in [shared, sync]) {
      await _tapLink(tester, link);
      expect(find.byType(AlertDialog), findsOneWidget, reason: link);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    await preferences.setKidsLocked(true);
    await _seconds(tester, 1);
    for (final link in [shared, sync]) {
      await _tapLink(tester, link);
      expect(find.byType(AlertDialog), findsNothing, reason: link);
    }
  });

  testWidgets('the night light goes dark with the sleep timer', (tester) async {
    await pumpLumiFx(tester);
    final playback = _playback(tester);
    final effect = effectById('ocean')!;
    await playback.switchEffect(effect);
    await playback.start();
    playback.setSleepTimer(const Duration(minutes: 1));
    final wake = _Wake();
    await _open(tester, NightLightScreen(effect: effect, screenWake: wake));
    await _seconds(tester, 5);
    expect(wake.on, isTrue);
    expect(_glow(tester), isNotEmpty);
    await _seconds(tester, 60 + playback.sleepFade.inSeconds + 2);
    expect(playback.status, PlaybackStatus.idle);
    expect(_glow(tester), isEmpty);
    expect(wake.on, isFalse, reason: 'the phone may switch its screen off');
    expect(tester.binding.hasScheduledFrame, isFalse);

    // Played again, it is a lamp again.
    playback.setSleepTimer(null);
    await playback.start();
    await _seconds(tester, 1);
    expect(_glow(tester), isNotEmpty);
    expect(wake.on, isTrue);
    await tester.binding.handlePopRoute();
    await _seconds(tester, 1);
    expect(wake.on, isFalse, reason: 'let go as it closes');
    await playback.stop();
    await _seconds(tester, 1);
  });

  testWidgets('last night\'s timer does not darken tonight\'s light',
      (tester) async {
    await pumpLumiFx(tester);
    final playback = _playback(tester);
    final effect = effectById('ocean')!;
    await playback.switchEffect(effect);
    await playback.start();
    playback.setSleepTimer(const Duration(seconds: 10));
    await _seconds(tester, 12 + playback.sleepFade.inSeconds);
    expect(playback.fellAsleep, isTrue);
    final wake = _Wake();
    await _open(tester, NightLightScreen(effect: effect, screenWake: wake));
    await _seconds(tester, 2);
    expect(_glow(tester), isNotEmpty);
    expect(wake.on, isTrue);
    // Hidden after a while, its button is not there for a hand in the dark.
    await _seconds(tester, 4);
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.close)));
    await _seconds(tester, 1);
    expect(find.byType(NightLightScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await _seconds(tester, 1);
    expect(find.byType(NightLightScreen), findsNothing);
  });

  testWidgets('a screen reader always finds the way out of the night light',
      (tester) async {
    await pumpLumiFx(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester,
        NightLightScreen(effect: effectById('ocean')!, screenWake: _Wake()));
    await _seconds(tester, 6);
    expect(
        tester
            .widget<AnimatedOpacity>(find.descendant(
                of: find.byType(NightLightScreen),
                matching: find.byType(AnimatedOpacity)))
            .opacity,
        1);
    await tester.tap(find.byTooltip('Close'));
    await _seconds(tester, 1);
    expect(find.byType(NightLightScreen), findsNothing);
  });

  testWidgets('the wall panel lets go of the screen as it closes',
      (tester) async {
    await pumpLumiFx(tester);
    final wake = _Wake();
    await _open(tester, WallPanelScreen(screenWake: wake));
    expect(wake.on, isTrue);
    await tester.binding.handlePopRoute();
    await _seconds(tester, 1);
    expect(wake.on, isFalse);
  });

  group('one voice at a time:', () {
    bool announced(WidgetTester tester, Finder words) {
      final around = find.ancestor(of: words, matching: find.byType(Announced));
      expect(around, findsOneWidget);
      return tester
          .widget<Semantics>(find
              .descendant(of: around, matching: find.byType(Semantics))
              .first)
          .properties
          .liveRegion!;
    }

    testWidgets('a story is announced unless it is read aloud', (tester) async {
      final preferences = await pumpLumiFx(tester);
      final playback = _playback(tester);
      final story = effectById('sleeping_dragon')!;
      await playback.switchEffect(story);
      await playback.start();
      unawaited(openPlayer(tester.element(find.byType(HomeScreen)), story));
      await _seconds(tester, 2);
      final caption = find.descendant(
          of: find.byType(ReadAlongCaption), matching: find.byType(Text));
      expect(announced(tester, caption.first), isTrue);
      await preferences.setReadAloud(true);
      await _seconds(tester, 1);
      expect(announced(tester, caption.first), isFalse);
      await playback.stop();
      await _seconds(tester, 1);
    });

    testWidgets('a game is announced only with its sounds off', (tester) async {
      final preferences = await pumpLumiFx(tester);
      for (final sound in [true, false]) {
        await preferences.setSoundOn(sound);
        await _open(tester, const HideAndSeekScreen());
        await tester.scrollUntilVisible(find.text('Start counting'), 200,
            scrollable: find.byType(Scrollable).last);
        await tester.tap(find.text('Start counting'));
        await _seconds(tester, 1);
        expect(announced(tester, find.textContaining('The seeker is counting')),
            !sound);
        await _playback(tester).stop();
        await tester.binding.handlePopRoute();
        await _seconds(tester, 1);
      }
    });
  });
}
