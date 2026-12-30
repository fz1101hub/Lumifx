import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/app.dart';
import 'package:lumifx/src/core/hue/hue_discovery.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/speech/voice_recordings.dart';
import 'package:lumifx/src/app_scope.dart';
import 'package:lumifx/src/features/bedtime/dream_diary.dart';
import 'package:lumifx/src/features/bedtime/dream_diary_screen.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/library/family_voices_screen.dart';
import 'package:lumifx/src/features/library/story_editor.dart';
import 'package:lumifx/src/features/common/app_text.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/player_route.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/features/library/user_story.dart';
import 'package:lumifx/src/features/library/voice_recording_screen.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_voices.dart';
import '../support/phone_window.dart';

class _NoDiscovery implements BridgeDiscovery {
  @override
  Stream<HueBridgeInfo> discover({Duration timeout = Duration.zero}) =>
      const Stream.empty();
}

final _story = UserStory(
  id: 'story:7',
  name: 'Grandma tells',
  colors: const ['#000033', '#112266'],
  motion: SceneMotion.calm,
  length: 30,
  moments: const [
    StoryMoment(at: 5, kind: StoryMomentKind.spark, words: 'a time'),
    StoryMoment(at: 0, kind: StoryMomentKind.wordsOnly, words: 'Once upon'),
    StoryMoment(at: 9, kind: StoryMomentKind.darkness),
  ],
);

Future<void> _open(
  WidgetTester tester,
  VoiceRecordings voices,
  VoiceRecorder recorder,
  VoicePlayer player,
) async {
  final bridge = BridgeController(store: InMemoryCredentialStore());
  await tester.runAsync(bridge.initialize);
  final preferences = PreferencesController(store: InMemoryKeyValueStore());
  await preferences.setOnboardingDone();
  await preferences.setHealthRead();
  await preferences.load();
  await preferences.saveUserStory(_story);
  await tester.pumpWidget(LumiFxApp(
    clock: () => DateTime(2026, 6, 15, 12),
    bridge: bridge,
    discovery: _NoDiscovery(),
    preferences: preferences,
    audioInput: FakeAudioInput(),
    voices: voices,
    voiceRecorder: recorder,
    voicePlayer: player,
  ));
  await tester.pumpAndSettle();
  // ignore: unawaited_futures
  tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(
            builder: (_) => VoiceRecordingScreen(
                storyId: _story.id, lines: _story.narration)),
      );
  await tester.pumpAndSettle();
}

void main() {
  usePhoneWindow();
  dreamTests();
  familyTests();

  testWidgets('each line with words can be recorded, heard and removed',
      (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    final player = FakeVoicePlayer();
    await _open(tester, voices, recorder, player);
    // In story order; the moment without words is left out.
    expect(find.text('Once upon'), findsOneWidget);
    expect(find.text('a time'), findsOneWidget);
    expect(find.text('Record'), findsNWidgets(2));

    await tester.tap(find.text('Record').first);
    await tester.pumpAndSettle();
    expect(recorder.started, ['/voices/story:7/0.m4a']);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(recorder.stops, 1);
    expect(find.text('Recorded'), findsOneWidget);
    expect(voices.hasAny('story:7'), isTrue);

    await tester.tap(find.byTooltip('Listen'));
    await tester.pump();
    expect(player.played, ['/voices/story:7/0.m4a']);
    await tester.tap(find.byTooltip('Delete recording'));
    await tester.pumpAndSettle();
    expect(find.text('Recorded'), findsNothing);
  });

  testWidgets('going back while recording keeps what was said', (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    await _open(tester, voices, recorder, FakeVoicePlayer());
    await tester.tap(find.text('Record').first);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(recorder.stops, 1);
    expect(voices.recorded, {('story:7', 0)});
  });

  testWidgets('a line moved in the editor keeps its recording', (tester) async {
    final voices = MemoryVoices()
      ..recorded.addAll({('story:7', 0), ('story:7', 5)});
    await _open(tester, voices, FakeVoiceRecorder(), FakeVoicePlayer());
    // ignore: unawaited_futures
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => StoryEditor(story: _story)));
    // The editor's preview animates, so the screen never settles.
    Future<void> step() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await step();
    await step();
    final line = find.descendant(
        of: find.byType(StoryEditor), matching: find.text('a time'));
    await tester.scrollUntilVisible(line, 300,
        scrollable: find
            .descendant(
                of: find.byType(StoryEditor), matching: find.byType(Scrollable))
            .first);
    await tester.ensureVisible(line);
    await tester.pump();
    await tester.tap(line);
    await step();
    final slider = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(Slider));
    tester.widget<Slider>(slider).onChanged!(12);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await step();
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await step();
    await tester.pumpAndSettle();
    expect(voices.recorded, {('story:7', 0), ('story:7', 12)});
  });

  testWidgets('a double tap on Record is one recording', (tester) async {
    final recorder = FakeVoiceRecorder();
    await _open(tester, MemoryVoices(), recorder, FakeVoicePlayer());
    await tester.tap(find.text('Record').first);
    await tester.tap(find.text('Record').first);
    await tester.pumpAndSettle();
    expect(recorder.started, hasLength(1));
    // The next one has its thirty seconds.
    await tester.pump(const Duration(seconds: 20));
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 20));
    expect(recorder.stops, 1);
    await tester.pump(const Duration(seconds: 11));
    expect(recorder.stops, 2);
  });

  testWidgets('a line stops by itself after 30 seconds', (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    await _open(tester, voices, recorder, FakeVoicePlayer());
    await tester.tap(find.text('Record').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(recorder.stops, 1);
    expect(voices.recorded, {('story:7', 5)});
  });

  testWidgets('without the microphone it says so', (tester) async {
    final recorder = FakeVoiceRecorder(granted: false);
    await _open(tester, MemoryVoices(), recorder, FakeVoicePlayer());
    await tester.tap(find.text('Record').first);
    await tester.pump();
    expect(find.textContaining('needs the microphone'), findsOneWidget);
    expect(recorder.started, isEmpty);
  });
}

void familyTests() {
  Future<LightingEffect> open(WidgetTester tester, MemoryVoices voices,
      FakeVoiceRecorder recorder, FakeVoicePlayer player) async {
    await _open(tester, voices, recorder, player);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // ignore: unawaited_futures
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const FamilyVoicesScreen()));
    await tester.pumpAndSettle();
    return effectById('goblin_mine')!;
  }

  testWidgets('a story of the app is recorded in one go, line after line',
      (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    final goblins = await open(tester, voices, recorder, FakeVoicePlayer());
    final l10n = lookupAppLocalizations(const Locale('en'));
    final tile = find.text(l10n.effectName(goblins));
    await tester.scrollUntilVisible(tile, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    final lines = spokenLinesOf(goblins, [
      for (final (at, text) in storyNarration['goblin_mine']!) (at, text(l10n)),
    ]);
    // A sentence with lights of its own is recorded by itself.
    expect(lines.length, greaterThan(storyNarration['goblin_mine']!.length));
    expect(find.text('0 of ${lines.length} lines recorded'), findsOneWidget);

    await tester.tap(find.text('Record').first);
    await tester.pumpAndSettle();
    for (var i = 1; i < lines.length; i++) {
      await tester.tap(find.text('Next line'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Next line'), findsNothing);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(voices.recorded, {for (final (at, _) in lines) ('goblin_mine', at)});
    expect(recorder.stops, lines.length);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 9000));
    await tester.pumpAndSettle();
    // The one begun comes first.
    expect(tester.getTopLeft(find.text(l10n.effectName(goblins))).dy,
        lessThan(tester.getTopLeft(find.text('Grandma tells')).dy));
    await tester.tap(find.text(l10n.effectName(goblins)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete all the recordings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(voices.recorded, isEmpty);
  });

  testWidgets('a story the family tells is known by its microphone',
      (tester) async {
    final voices = MemoryVoices()..saved('goblin_mine', 0);
    await open(tester, voices, FakeVoiceRecorder(), FakeVoicePlayer());
    final context = tester.element(find.byType(FamilyVoicesScreen));
    unawaited(openPlayer(context, effectById('goblin_mine')!));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final tile = find.text('Record your voice');
    await tester.scrollUntilVisible(tile, 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('1 of '), findsWidgets);
  });
}

void dreamTests() {
  testWidgets('a dream is told, recorded, shown in the room and deleted',
      (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    final player = FakeVoicePlayer();
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.setHealthRead();
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      clock: () => DateTime(2026, 6, 16, 7, 30),
      bridge: bridge,
      discovery: _NoDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      voices: voices,
      voiceRecorder: recorder,
      voicePlayer: player,
    ));
    await tester.pumpAndSettle();
    // ignore: unawaited_futures
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const DreamDiaryScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('No dreams yet'), findsOneWidget);

    await tester.tap(find.text('Tell a dream'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), 'I was flying over the sea at night');
    await tester.pump();
    await tester.tap(find.text('Record my voice'));
    await tester.pump();
    expect(recorder.started, hasLength(1));
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Listen'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final dream = preferences.dreamsOf('').single;
    expect(dream.words, 'I was flying over the sea at night');
    expect(dream.colors, contains('#00B3FF'), reason: 'the sea');
    expect(dream.date, DateTime(2026, 6, 16, 7, 30));
    expect(voices.recorded, {(dream.recordingKey, 0)});
    final playback =
        AppScope.of(tester.element(find.byType(DreamDiaryScreen))).playback;
    expect(Dream.isDream(playback.effect), isTrue);
    await playback.stop(restore: false);
    await tester.pumpAndSettle();

    expect(find.text('I was flying over the sea at night'), findsOneWidget);
    await tester.tap(find.text('Listen'));
    await tester.pump();
    expect(player.played, ['/voices/${dream.recordingKey}/0.m4a']);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(preferences.dreamsOf(''), isEmpty);
    expect(voices.recorded, isEmpty);
  });

  testWidgets('a dream told but not kept leaves no recording behind',
      (tester) async {
    final voices = MemoryVoices();
    final recorder = FakeVoiceRecorder();
    final bridge = BridgeController(store: InMemoryCredentialStore());
    await tester.runAsync(bridge.initialize);
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.setOnboardingDone();
    await preferences.setHealthRead();
    await preferences.load();
    await tester.pumpWidget(LumiFxApp(
      bridge: bridge,
      discovery: _NoDiscovery(),
      preferences: preferences,
      audioInput: FakeAudioInput(),
      voices: voices,
      voiceRecorder: recorder,
      voicePlayer: FakeVoicePlayer(),
    ));
    await tester.pumpAndSettle();
    // ignore: unawaited_futures
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute<void>(builder: (_) => const DreamEditorScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record my voice'));
    await tester.pump();
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(voices.recorded, hasLength(1));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(voices.recorded, isEmpty);
    expect(preferences.dreamsOf(''), isEmpty);
  });
}
