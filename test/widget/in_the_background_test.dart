import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/core/background_playback.dart';
import 'package:lumifx/src/core/live_activity.dart';
import 'package:lumifx/src/core/screen_wake.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/night_light_screen.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/effects/player_route.dart';
import 'package:lumifx/src/features/home/home_screen.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/scene_editor.dart';
import 'package:lumifx/src/features/library/story_editor.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/playlists/playlist.dart';
import 'package:lumifx/src/features/playlists/playlist_editor.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_background_playback.dart';
import '../support/fake_bridge.dart';
import '../support/fake_sound_player.dart';
import '../support/flash_count.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

class _LockScreen implements LiveActivity {
  @override
  bool get isSupported => true;

  @override
  Future<bool> update(LiveActivityState state) async => true;

  @override
  Future<void> end() async {}
}

/// Android 12 and later, for an app that is not on the screen.
class _Refused extends FakeBackgroundPlayback {
  @override
  Future<bool> show({
    required String title,
    required String text,
    required String stopLabel,
    required bool microphone,
    String? favouriteLabel,
    String? bedtimeLabel,
  }) async =>
      false;
}

Future<(PlaybackController, PreferencesController, List<String>)> _pump(
  WidgetTester tester, {
  LiveActivity live = const NoLiveActivity(),
  BackgroundPlayback background = const NoBackgroundPlayback(),
  FakeSoundPlayer? sound,
  DateTime Function()? clock,
  KeyValueStore? store,
}) async {
  final sent = <String>[];
  final bridge = await connectedBridge(tester, sent: sent);
  final preferences =
      PreferencesController(store: store ?? InMemoryKeyValueStore());
  await preferences.load();
  await preferences.setOnboardingDone();
  await preferences.setHealthRead();
  await preferences.setLastTarget('group:r1');
  await tester.pumpWidget(LumiFxApp(
    bridge: bridge,
    discovery: const NoDiscovery(),
    preferences: preferences,
    audioInput: FakeAudioInput(),
    liveActivity: live,
    background: background,
    sound: sound ?? FakeSoundPlayer(),
    clock: clock ?? () => DateTime(2026, 6, 15, 12),
  ));
  await tester.pumpAndSettle();
  return (
    AppScope.of(tester.element(find.byType(HomeScreen))).playback,
    preferences,
    sent,
  );
}

void _away(WidgetTester tester) => [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

void _back(WidgetTester tester) => [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);

Future<void> _seconds(WidgetTester tester, [int count = 2]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  usePhoneWindow();

  testWidgets('on an iPhone bedtime ends in the dark, with the phone locked',
      (tester) async {
    final sound = FakeSoundPlayer();
    final (playback, preferences, sent) =
        await _pump(tester, live: _LockScreen(), sound: sound);
    unawaited(playback.startBedtime(effectById(preferences.bedtimeStory)!,
        storyFor: const Duration(minutes: 10),
        glowFor: const Duration(minutes: 20)));
    await _seconds(tester);
    _away(tester);
    await _seconds(tester);
    expect(playback.status, PlaybackStatus.playing);
    await tester.pump(const Duration(minutes: 10));
    await _seconds(tester);
    expect(playback.effect.id, PlaybackController.bedtimeGlowId);
    // iOS suspends an app that plays nothing.
    expect(sound.playing, isNotNull);
    expect(playback.keepPlayingInBackground, isTrue);
    sent.clear();
    await tester.pump(const Duration(minutes: 20));
    await _seconds(tester, 25);
    expect(playback.status, PlaybackStatus.idle);
    expect(sent.last, contains('"on":{"on":false}'));
    _back(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('a playlist that comes to music goes no further, locked',
      (tester) async {
    final (playback, _, _) =
        await _pump(tester, live: _LockScreen(), sound: FakeSoundPlayer());
    unawaited(playback.playPlaylist(const Playlist(
      id: 'p',
      name: 'P',
      effectIds: ['fireplace', 'mood_glow'],
      each: Duration(minutes: 1),
    )));
    await _seconds(tester);
    _away(tester);
    await _seconds(tester);
    expect(playback.status, PlaybackStatus.playing);
    await tester.pump(const Duration(minutes: 1));
    await _seconds(tester, 5);
    expect(playback.status, PlaybackStatus.idle,
        reason: 'better than frozen halfway');
    _back(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('on Android a pause goes on with the screen off', (tester) async {
    final background = FakeBackgroundPlayback();
    final (playback, _, _) = await _pump(tester, background: background);
    unawaited(playback.start());
    await _seconds(tester);
    playback.setSleepTimer(const Duration(minutes: 30));
    await playback.pause();
    await tester.pump();
    _away(tester);
    await _seconds(tester);
    expect(background.shown, isTrue);
    expect(playback.status, PlaybackStatus.paused);
    await tester.pump(const Duration(minutes: 30));
    await _seconds(tester, 3);
    expect(playback.status, PlaybackStatus.idle);
    expect(background.shown, isFalse);
    _back(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('where Android refuses to go on, the effect stops cleanly',
      (tester) async {
    final (playback, _, _) = await _pump(tester, background: _Refused());
    unawaited(playback.start());
    await _seconds(tester);
    expect(playback.status, PlaybackStatus.playing);
    _away(tester);
    await _seconds(tester);
    expect(playback.status, PlaybackStatus.idle);
    // Started from there, by a button on the wall.
    unawaited(playback.start());
    await _seconds(tester, 4);
    expect(playback.status, PlaybackStatus.idle);
    _back(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('home left open in the evening says good morning',
      (tester) async {
    var now = DateTime(2026, 6, 15, 21, 30);
    await _pump(tester, clock: () => now);
    expect(find.text('Good evening'), findsOneWidget);
    _away(tester);
    now = DateTime(2026, 6, 16, 7, 30);
    _back(tester);
    await tester.pumpAndSettle();
    expect(find.text('Good morning'), findsOneWidget);
  });

  testWidgets('the lights left on by an app ended halfway are put back',
      (tester) async {
    final store = InMemoryKeyValueStore();
    final kept = PreferencesController(store: store);
    await kept.keepLights('{"bridge":"001788fffe123456",'
        '"at":"${DateTime.now().toUtc().toIso8601String()}",'
        '"lights":{"l1":{"on":{"on":true},"dimming":{"brightness":50}}}}');
    final (_, _, sent) = await _pump(tester, store: store);
    expect(find.textContaining('closed while an effect'), findsOneWidget);
    await tester.tap(find.text('Put lights back'));
    await _seconds(tester);
    expect(sent.single, contains('light/l1'));
    expect(sent.single, contains('50'));
    await tester.pumpAndSettle();
    expect(find.textContaining('closed while an effect'), findsNothing);
  });

  group('going back from something not saved asks first', () {
    Future<void> open(WidgetTester tester, Widget editor) async {
      await _pump(tester);
      unawaited(tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute<void>(builder: (_) => editor)));
      await _seconds(tester);
    }

    for (final (editor, type) in [
      (const StoryEditor(), StoryEditor),
      (
        const SceneEditor(
            scene: UserScene(
                id: 'scene:1', name: 'Mine', colors: ['#FF8800', '#220044'])),
        SceneEditor
      ),
      (const PlaylistEditor(), PlaylistEditor),
    ]) {
      testWidgets('$type', (tester) async {
        await open(tester, editor);
        await tester.enterText(find.byType(TextField).first, 'The lost star');
        await tester.pump();
        await tester.binding.handlePopRoute();
        await _seconds(tester);
        expect(find.text('Leave without saving?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await _seconds(tester);
        expect(find.text('The lost star'), findsWidgets);
        await tester.binding.handlePopRoute();
        await _seconds(tester);
        await tester.tap(find.text('Leave'));
        await _seconds(tester);
        expect(find.byType(type), findsNothing);
      });

      testWidgets('$type: nothing changed, nothing asked', (tester) async {
        await open(tester, editor);
        await tester.binding.handlePopRoute();
        await _seconds(tester);
        expect(find.byType(type), findsNothing);
      });
    }
  });

  testWidgets('a schedule needs a name', (tester) async {
    final (playback, _, _) = await _pump(tester);
    unawaited(playback.start());
    await _seconds(tester);
    unawaited(
        openPlayer(tester.element(find.byType(HomeScreen)), playback.effect));
    await _seconds(tester);
    final schedule = find.text('Schedule');
    await tester.scrollUntilVisible(schedule, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(schedule);
    await tester.pump();
    await tester.tap(schedule);
    await _seconds(tester);
    VoidCallback? save() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
        .onPressed;
    expect(save(), isNotNull);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(save(), isNull);
    await tester.enterText(find.byType(TextField), 'Evening');
    await tester.pump();
    expect(save(), isNotNull);
    await tester.tap(find.text('Cancel'));
    await _seconds(tester);
    await playback.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('left alone, the player lets the screen go off where it can',
      (tester) async {
    for (final background in [
      FakeBackgroundPlayback(),
      const NoBackgroundPlayback(),
    ]) {
      final (playback, _, _) = await _pump(tester, background: background);
      final effect = effectById('fireplace')!;
      await playback.switchEffect(effect);
      unawaited(playback.start());
      unawaited(openPlayer(tester.element(find.byType(HomeScreen)), effect));
      await _seconds(tester);
      expect(playback.status, PlaybackStatus.playing);
      expect(WakelockScreenWake.isHeld, isTrue);
      await tester.pump(const Duration(minutes: 9));
      expect(WakelockScreenWake.isHeld, isTrue);
      await tester.pump(const Duration(minutes: 2));
      expect(WakelockScreenWake.isHeld, !background.isSupported,
          reason: 'on an iPhone the lights would stop with the screen');
      expect(playback.status, PlaybackStatus.playing);
      // A touch, and it is held again.
      await tester.tapAt(const Offset(200, 5));
      await tester.pump();
      expect(WakelockScreenWake.isHeld, isTrue);
      unawaited(playback.stop());
      await _seconds(tester);
      expect(WakelockScreenWake.isHeld, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('a pause with nothing to end it does not keep the phone awake',
      (tester) async {
    final background = FakeBackgroundPlayback();
    final (playback, _, _) = await _pump(tester, background: background);
    await playback.switchEffect(effectById('fireplace')!);
    unawaited(playback.start());
    await _seconds(tester);
    expect(background.shown, isTrue);
    await playback.pause();
    await tester.pump(const Duration(minutes: 29));
    expect(background.shown, isTrue);
    await tester.pump(const Duration(minutes: 2));
    expect(background.shown, isFalse);
    unawaited(playback.resume());
    await _seconds(tester);
    expect(background.shown, isTrue, reason: 'it plays again');

    // With a sleep timer there is something to stay for.
    playback.setSleepTimer(const Duration(hours: 1));
    await playback.pause();
    await tester.pump(const Duration(minutes: 40));
    expect(background.shown, isTrue);
    await tester.pump(const Duration(minutes: 21));
    await _seconds(tester);
    expect(playback.status, PlaybackStatus.idle);
    expect(background.shown, isFalse);
  });

  for (final id in ['meteor_shower', 'haunted_manor']) {
    testWidgets('the night light never flashes: $id', (tester) async {
      final (playback, _, _) = await _pump(tester);
      expect(playback.status, PlaybackStatus.idle);
      unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute<void>(
              builder: (_) => NightLightScreen(
                  effect: effectById(id)!, screenWake: _NoWake()))));
      await _seconds(tester);
      const step = Duration(milliseconds: 50);
      final shown = <List<LightFrame>>[];
      for (var i = 0; i < 60 * 20; i++) {
        await tester.pump(step);
        final painter = tester
            .widgetList<CustomPaint>(find.descendant(
                of: find.byType(NightLightScreen),
                matching: find.byType(CustomPaint)))
            .map((p) => p.painter)
            .firstWhere((p) => '${p.runtimeType}' == '_GlowPainter');
        shown.add((painter! as dynamic).frames as List<LightFrame>);
      }
      expect(flashesPerSecond(shown, step), lessThanOrEqualTo(3));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    });
  }
}

class _NoWake implements ScreenWake {
  @override
  Future<void> keepOn(bool on) async {}
}
