import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/calm/breathing_screen.dart';
import 'package:lumifx/src/features/common/health.dart';
import 'package:lumifx/src/features/effects/effect_player_screen.dart';
import 'package:lumifx/src/features/fun/goal_screen.dart';
import 'package:lumifx/src/features/fun/haunted_party_screen.dart';
import 'package:lumifx/src/features/fun/hide_and_seek_screen.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/settings/settings_screen.dart';
import 'package:lumifx/src/features/timers/interval_training_screen.dart';

import '../support/fake_audio_input.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  /// The app as it opens on a phone with [preferences] kept.
  Future<void> opening(
      WidgetTester tester, PreferencesController preferences) async {
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 15, 12),
      bridge: bridge,
      discovery: NoDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    unawaited(tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen)));
    await tester.pumpAndSettle();
  }

  testWidgets('a new phone reads the health warnings before the welcome pages',
      (tester) async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await opening(tester, preferences);
    expect(find.text('Health warnings'), findsOneWidget);
    for (final words in [
      'can trigger a seizure, even in someone who has never had one',
      'migraine',
      'ask a doctor before using LumiFX',
      'stay away from the lamps',
      'do not close your eyes',
      'more than 5 minutes',
      'does not ask about your health',
    ]) {
      await tester.scrollUntilVisible(find.textContaining(words), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.textContaining(words), findsOneWidget);
    }

    // The back button does not go round them.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Health warnings'), findsOneWidget);
    expect(find.text('Light that tells stories'), findsNothing);

    await tester.tap(find.text('I have read this'));
    await tester.pumpAndSettle();
    expect(preferences.healthRead, isTrue);
    expect(find.text('Health warnings'), findsNothing);
    expect(find.text('Light that tells stories'), findsOneWidget);
  });

  testWidgets('who had LumiFX already reads them once, and can soften there',
      (tester) async {
    final store = InMemoryKeyValueStore();
    await PreferencesController(store: store).setOnboardingDone();
    final preferences = PreferencesController(store: store);
    await opening(tester, preferences);
    expect(find.text('Health warnings'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Soften flashes'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soften flashes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have read this'));
    await tester.pumpAndSettle();
    expect(find.text('Light that tells stories'), findsNothing);
    expect(preferences.softFlashes, isTrue);

    final again = PreferencesController(store: store);
    await tester.pumpWidget(const SizedBox());
    await opening(tester, again);
    expect(find.text('Health warnings'), findsNothing);
  });

  testWidgets('a link waits for the warnings before anything plays',
      (tester) async {
    final store = InMemoryKeyValueStore();
    await PreferencesController(store: store).setOnboardingDone();
    await opening(tester, PreferencesController(store: store));
    unawaited(tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall(
          'pushRouteInformation', {'location': 'lumifx://app/play/ocean'})),
      (_) {},
    ));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Health warnings'), findsOneWidget);
    expect(find.byType(EffectPlayerScreen), findsNothing);
    await tester.tap(find.text('I have read this'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EffectPlayerScreen), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    await tester.ensureVisible(find.text('Stop'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
  });

  testWidgets('they are never asked of a child in kids mode', (tester) async {
    final store = InMemoryKeyValueStore();
    final earlier = PreferencesController(store: store);
    await earlier.setOnboardingDone();
    await earlier.setKidsLocked(true);
    final preferences = PreferencesController(store: store);
    await opening(tester, preferences);
    expect(find.text('Health warnings'), findsNothing);
    await preferences.setKidsLocked(false);
    await tester.pumpAndSettle();
    expect(find.text('Health warnings'), findsOneWidget);
  });

  testWidgets('the warning before a flashing effect can leave it unplayed',
      (tester) async {
    final preferences = await pumpLumiFx(tester);
    final storm = EffectLibrary(preferences).byId('thunderstorm')!;
    await open(tester, EffectPlayerScreen(effect: storm));
    expect(find.textContaining('The lamps flash here'), findsOneWidget);
    await tester.ensureVisible(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.textContaining('can trigger a seizure'), findsOneWidget);
    await tester.tap(find.text('Do not play'));
    await tester.pumpAndSettle();
    expect(find.text('Pause'), findsNothing);
    expect(preferences.flashWarningShown, isFalse, reason: 'asked again');
  });

  testWidgets('each function says what its own risk is, a tap from the rest',
      (tester) async {
    await pumpLumiFx(tester);
    for (final (screen, words) in <(Widget, List<String>)>[
      (const BreathingScreen(), ['stop and breathe as you normally do']),
      (const IntervalTrainingScreen(), ['Stop if you feel pain']),
      (const HauntedPartyScreen(), ['whom a fright could harm']),
      (
        const HideAndSeekScreen(),
        ['clear the floor', 'The lamps flash here'],
      ),
      (const GoalScreen(), ['The lamps flash here']),
    ]) {
      await open(tester, screen);
      for (final note in words) {
        await tester.scrollUntilVisible(find.textContaining(note), 200,
            scrollable: find.byType(Scrollable).last);
        expect(find.textContaining(note), findsOneWidget);
      }
      await tester.tap(find.textContaining(words.last));
      await tester.pumpAndSettle();
      expect(find.text('Health warnings'), findsOneWidget);
      expect(find.text('I have read this'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Settings has them to read again', (tester) async {
    await pumpLumiFx(tester);
    await open(tester, const SettingsScreen());
    await tester.scrollUntilVisible(find.text('Health warnings'), 300,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Health warnings'));
    await tester.pumpAndSettle();
    expect(find.text('Flashing lights and epilepsy'), findsOneWidget);
  });

  test('no screen flashes the lamps without saying so', () {
    final silent = [
      for (final file in Directory('lib/src/features')
          .listSync(recursive: true)
          .whereType<File>())
        if (file.path.endsWith('_screen.dart'))
          if (file.readAsStringSync() case final code
              when RegExp(r'playback\.flash\(').hasMatch(code) &&
                  !code.contains('l10n.healthNote'))
            file.path,
    ];
    expect(silent, isEmpty);
  });

  testWidgets('a child in kids mode reads them but changes nothing',
      (tester) async {
    final preferences = await pumpLumiFx(tester);
    await preferences.setKidsLocked(true);
    await tester.pumpAndSettle();
    await open(tester, const HealthScreen());
    await tester.scrollUntilVisible(
        find.textContaining('does not ask about your health'), 300,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Soften flashes'), findsNothing);
  });

  test('every effect that flashes says so', () {
    final library =
        EffectLibrary(PreferencesController(store: InMemoryKeyValueStore()));
    LightingEffect effect(String id) => library.byId(id)!;
    expect(effect('thunderstorm').hasFlashes, isTrue);
    expect(effect('ocean').hasFlashes, isFalse);
    // A single flash in a story, and the lights to music, too.
    expect(library.ofKind(EffectKind.story).where((e) => e.hasFlashes),
        isNotEmpty);
    expect(library.ofKind(EffectKind.show).every((e) => e.hasFlashes), isTrue);
  });

  test('a backup does not answer for another phone', () async {
    final first = PreferencesController(store: InMemoryKeyValueStore());
    await first.load();
    await first.setHealthRead();
    await first.setFlashWarningShown(true);
    final other = PreferencesController(store: InMemoryKeyValueStore());
    await other.load();
    await other.setSoftFlashes(true);
    await other.restoreAll(first.exportAll());
    expect(other.healthRead, isFalse);
    expect(other.flashWarningShown, isFalse);
    expect(other.softFlashes, isTrue, reason: 'never switched off by a file');
  });
}
