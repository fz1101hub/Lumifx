import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/lamps/lamp.dart';
import 'package:lumifx/src/features/automations/automation_editor.dart';
import 'package:lumifx/src/features/automations/ok_to_wake_editor.dart';
import 'package:lumifx/src/features/bedtime/dream_diary.dart';
import 'package:lumifx/src/features/bedtime/dream_diary_screen.dart';
import 'package:lumifx/src/features/bridge/bridge_setup_screen.dart';
import 'package:lumifx/src/features/common/limits.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/effect_list_screen.dart';
import 'package:lumifx/src/features/effects/effect_player_screen.dart';
import 'package:lumifx/src/features/entertainment/entertainment_area_editor.dart';
import 'package:lumifx/src/features/entertainment/entertainment_areas_screen.dart';
import 'package:lumifx/src/features/fun/countdown.dart';
import 'package:lumifx/src/features/fun/surprises.dart';
import 'package:lumifx/src/features/fun/surprise_editor_screen.dart';
import 'package:lumifx/src/features/home/app_features.dart';
import 'package:lumifx/src/features/home/home_customize_screen.dart';
import 'package:lumifx/src/features/house/house_screen.dart';
import 'package:lumifx/src/features/house/reminder_editors.dart';
import 'package:lumifx/src/features/kids/kids_mode.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/scene_editor.dart';
import 'package:lumifx/src/features/library/story_editor.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/library/voice_recording_screen.dart';
import 'package:lumifx/src/features/listening/listening_story.dart';
import 'package:lumifx/src/features/listening/listening_story_screen.dart';
import 'package:lumifx/src/features/onboarding/onboarding_screen.dart';
import 'package:lumifx/src/features/paths/path_story.dart';
import 'package:lumifx/src/features/paths/path_story_screen.dart';
import 'package:lumifx/src/features/playlists/playlist.dart';
import 'package:lumifx/src/features/playlists/playlist_editor.dart';
import 'package:lumifx/src/features/routines/kid_routine.dart';
import 'package:lumifx/src/features/routines/routines_screen.dart';
import 'package:lumifx/src/features/search/effect_search.dart';
import 'package:lumifx/src/features/settings/privacy_screen.dart';
import 'package:lumifx/src/features/settings/voice_screen.dart';

import '../support/fake_bridge.dart';
import '../support/pump_app.dart';

/// A home with several rooms, some with long names, and a lamp in each.
Map<String, List<Object>> _bigHome() {
  const rooms = [
    'Living room',
    'Schlafzimmer der Großeltern im Dachgeschoss',
    'Küche',
    'Kinderzimmer',
  ];
  return {
    'light': [
      for (final (i, room) in rooms.indexed)
        {
          'id': 'l$i',
          'owner': {'rid': 'd$i', 'rtype': 'device'},
          'metadata': {'name': 'Stehlampe $room'},
          'on': {'on': i.isEven},
          'dimming': {'brightness': 50.0},
        },
    ],
    'room': [
      for (final (i, room) in rooms.indexed)
        {
          'id': 'r$i',
          'id_v1': '/groups/${i + 1}',
          'metadata': {'name': room},
          'children': [
            {'rid': 'd$i', 'rtype': 'device'},
          ],
          'services': [
            {'rid': 'g$i', 'rtype': 'grouped_light'},
          ],
        },
    ],
  };
}

const _scene = UserScene(
  id: '${UserScene.idPrefix}1',
  name: 'Sonnenuntergang über dem Wattenmeer',
  colors: ['#FF8A2B', '#7A3FD0', '#2B6CFF'],
);

/// Two children, stars, rewards, dreams, countdowns, lamps: what a family
/// has after some months.
Future<void> _livedIn(PreferencesController preferences) async {
  final today = DateTime(2026, 6, 15);
  final child = await preferences.addChild('Maximilian-Alexander');
  await preferences.addChild('Zoe');
  await preferences.setActiveChild(child);
  for (var day = 0; day < 7; day++) {
    final date = today.subtract(Duration(days: day));
    for (final routine in KidRoutine.values) {
      preferences.earnStar(routineDayKey(routine, date));
    }
    preferences.recordBedtime(DateTime(date.year, date.month, date.day, 21));
  }
  for (final feature in appFeatures) {
    preferences.earnSticker(feature.id);
  }
  await preferences.addReward('Ein Nachmittag im Schwimmbad', 12, 0);
  await preferences.addReward('Kino', 90, 1);
  await preferences.saveDream(Dream.told(
      id: 'dream1',
      child: child,
      date: today,
      words: 'Ein blauer Drache flog über das Meer und sang ein Lied'));
  await preferences.saveCountdown(Countdown(
      id: 'c1', name: 'Geburtstag von Oma Hildegard', date: DateTime(2026, 7)));
  await preferences.saveUserScene(_scene);
  await preferences.savePlaylist(Playlist(
      id: 'p1',
      name: 'Gute-Nacht-Geschichten für das Wochenende',
      effectIds: [_scene.id, 'thunderstorm', 'ocean']));
  await preferences.toggleFavorite('ocean');
  await preferences.toggleFavorite('thunderstorm');
  await preferences.recordPlayed('ocean');
  await preferences.setLamps([
    for (final (i, brand) in LampBrand.values.indexed)
      Lamp(
        brand: brand,
        serial: 'serial$i',
        host: '192.0.2.$i',
        port: 1,
        name: 'Nachttischlampe $i mit einem langen Namen',
      ),
  ]);
}

/// The screens a tap away from those of [appFeatures].
final Map<String, Widget Function()> _others = {
  'player, a scene': () => EffectPlayerScreen(effect: effectById('ocean')!),
  'player, a story': () => EffectPlayerScreen(
      effect: effectCatalog.firstWhere((e) => e.kind == EffectKind.story)),
  'player, a show': () => EffectPlayerScreen(
      effect: effectCatalog.firstWhere((e) => e.kind == EffectKind.show)),
  for (final kind in EffectKind.values)
    'list of ${kind.name}': () => EffectListScreen(kind: kind, title: 'Liste'),
  'search': () => const EffectSearchScreen(features: true),
  'kids, set up': () => const KidsSetupScreen(),
  'kids': () => const KidsModeScreen(),
  'customise': () => const HomeCustomizeScreen(),
  'voices': () => const VoiceScreen(),
  'privacy': () => const PrivacyScreen(),
  'limits': () => const LimitsScreen(),
  'welcome': () => const OnboardingScreen(),
  'bridge': () => const BridgeSetupScreen(),
  'areas': () => const EntertainmentAreasScreen(),
  'dream': () => const DreamEditorScreen(),
  for (final routine in KidRoutine.values)
    'routine ${routine.name}': () => RoutineScreen(routine: routine),
  'path story': () => PathStoryScreen(story: pathStories.first),
  'listening story': () => ListeningStoryScreen(story: listeningStories.first),
  'surprises': () => SurpriseEditorScreen(
        calendar: SurpriseCalendar.adventId,
        days: (_) => [for (var day = 1; day <= 24; day++) day],
        dayName: (l10n, day) => l10n.adventDay(day),
      ),
  'scene editor': () => const SceneEditor(scene: _scene),
  'story editor': () => const StoryEditor(),
  'playlist editor': () => const PlaylistEditor(),
  'voice recording': () => const VoiceRecordingScreen(storyId: 's', lines: []),
  'ok to wake': () => const OkToWakeEditor(),
  'automation': () => const AutomationEditor(),
  'area': () => const EntertainmentAreaEditor(),
  'night path': () => const NightPathEditor(sensors: []),
  'away': () => const AwayModeEditor(),
  'reminder': () => const LightReminderEditor(),
  'night off': () => const NightOffEditor(),
};

void main() {
  /// Opens every screen in a window of [size] with text [scale] times as
  /// large, scrolls each to its end, and says what did not fit.
  Future<List<String>> misfits(
    WidgetTester tester, {
    required Size size,
    required double scale,
    required Locale language,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    tester.platformDispatcher.localesTestValue = [language];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final found = <String>{};
    var where = 'home';
    final report = FlutterError.onError;
    FlutterError.onError = (details) {
      final message = details.exceptionAsString().split('\n').first;
      final line =
          RegExp(r'lib/src/[\w/]+\.dart:\d+').firstMatch(details.toString());
      found.add('$where: $message (${line?.group(0)})');
    };
    try {
      final bridge = await connectedBridge(tester, resources: _bigHome());
      final preferences = await pumpLumiFx(tester, bridge: bridge);
      await _livedIn(preferences);
      // The notices of the stickers just won come and go.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 7));
      await tester.pump(const Duration(seconds: 1));

      Future<void> toTheEnd() async {
        for (var i = 0; i < 60; i++) {
          final page = find
              .byWidgetPredicate((widget) =>
                  widget is Scrollable &&
                  axisDirectionToAxis(widget.axisDirection) == Axis.vertical)
              .hitTestable();
          if (page.evaluate().isEmpty) {
            return;
          }
          final position = tester.state<ScrollableState>(page.first).position;
          if (!position.hasContentDimensions || position.extentAfter < 1) {
            return;
          }
          position.jumpTo((position.pixels + size.height * 0.7)
              .clamp(0, position.maxScrollExtent));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await toTheEnd();
      final navigator =
          tester.state<NavigatorState>(find.byType(Navigator).first);
      final screens = {
        for (final feature in appFeatures) feature.id: feature.screen,
        ..._others,
      };
      for (final MapEntry(key: name, value: screen) in screens.entries) {
        where = name;
        unawaited(
            navigator.push(MaterialPageRoute<void>(builder: (_) => screen())));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        // What did not fit may not be laid out at all: it cannot be
        // scrolled, and what follows would only repeat it.
        final before = found.length;
        try {
          await toTheEnd();
        } on Object {
          if (found.length == before) {
            rethrow;
          }
        }
        if (found.length > before) {
          return [...found];
        }
        navigator.pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      where = 'closing';
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    } finally {
      FlutterError.onError = report;
    }
    return found.toList();
  }

  for (final language in const [Locale('de'), Locale('fr'), Locale('ja')]) {
    testWidgets(
        'every screen fits a small phone with text twice as large, $language',
        (tester) async {
      expect(
          await misfits(tester,
              size: const Size(320, 568), scale: 2, language: language),
          isEmpty);
    });
  }

  testWidgets('the largest text of an iPhone', (tester) async {
    expect(
        await misfits(tester,
            size: const Size(375, 667),
            scale: 3.1,
            language: const Locale('it')),
        isEmpty);
  });

  testWidgets('every screen fits a small phone', (tester) async {
    expect(
        await misfits(tester,
            size: const Size(320, 568), scale: 1, language: const Locale('de')),
        isEmpty);
  });

  testWidgets('every screen fits a phone on its side', (tester) async {
    expect(
        await misfits(tester,
            size: const Size(667, 375),
            scale: 1.3,
            language: const Locale('it')),
        isEmpty);
  });
}
