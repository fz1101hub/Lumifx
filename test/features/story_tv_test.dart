import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/common/app_text.dart';
import 'package:lumifx/src/features/common/light_art.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_stories.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/effects/read_along.dart';
import 'package:lumifx/src/features/library/effect_library.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/story_tv/story_pictures.dart';
import 'package:lumifx/src/features/story_tv/story_tv.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_camera_input.dart';
import '../support/fake_cast_tv.dart';
import '../support/fake_sound_player.dart';

/// The television's browser.
class _Screen {
  _Screen(this._socket) {
    _socket.listen((data) {
      final message = jsonDecode(data as String) as Map<String, Object?>;
      if (message['l'] case final List<Object?> lit) {
        lamps.add(lit);
      } else {
        scenes.add(message);
      }
    }, onDone: () => isClosed = true);
  }

  static Future<_Screen> open(Uri link) async =>
      _Screen(await WebSocket.connect(
          link.replace(scheme: 'ws', path: '/live').toString()));

  final WebSocket _socket;
  final scenes = <Map<String, Object?>>[];
  final lamps = <List<Object?>>[];
  bool isClosed = false;
}

Future<(int, String, List<int>)> _get(Uri address) async {
  final client = HttpClient();
  try {
    final response = await (await client.getUrl(address)).close();
    return (
      response.statusCode,
      '${response.headers.contentType}',
      [await for (final part in response) ...part],
    );
  } finally {
    client.close(force: true);
  }
}

Future<void> _soon([int ms = 60]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The binding answers every request itself otherwise.
  HttpOverrides.global = null;
  final italian = lookupAppLocalizations(const Locale('it'));

  test('a story with pictures of its own has one for each line', () {
    for (final MapEntry(key: id, value: count)
        in StoryPictures.counts.entries) {
      expect(storyNarration[id], hasLength(count), reason: id);
    }
  });

  test('every line of every story has a picture and its lights', () {
    for (final story in effectCatalog
        .where((effect) => storyNarration.containsKey(effect.id))) {
      final times = [
        for (final (at, _) in storyNarration[story.id]!) at,
      ];
      for (final index in [null, ...List.generate(times.length, (i) => i)]) {
        final art = StoryPictures.of(story, times, index);
        expect(art.lights, isNotEmpty, reason: '${story.id} $index');
      }
    }
    // The picture goes where the words go, and the lights with it.
    final times = [
      for (final (at, _) in storyNarration['haunted_manor']!) at,
    ];
    const manor = hauntedManor;
    expect(StoryPictures.of(manor, times, 1).motif, LightMotif.storm);
    expect(StoryPictures.of(manor, times, 5).motif, LightMotif.eyes);
    expect(StoryPictures.of(manor, times, null).motif, LightMotif.manor);
  });

  group('on the television', () {
    late PreferencesController preferences;
    late PlaybackController playback;
    late StoryTv tv;
    late FakeCastTv castTv;

    setUp(() async {
      castTv = await FakeCastTv.start();
      final bridge = BridgeController(store: InMemoryCredentialStore());
      await bridge.initialize();
      preferences = PreferencesController(store: InMemoryKeyValueStore());
      await preferences.load();
      playback = PlaybackController(
        effect: emeraldTrickster,
        bridge: bridge,
        preferences: preferences,
        audioInput: FakeAudioInput(),
        resolveEffect: effectById,
        sound: FakeSoundPlayer(),
        camera: FakeCameraInput(),
      );
      tv = StoryTv(
        playback: playback,
        preferences: preferences,
        library: EffectLibrary(preferences),
        locale: () => const Locale('it'),
        address: InternetAddress.loopbackIPv4,
        startCast: FakeCastTv.cast,
      );
      expect(await tv.open(), isTrue);
    });

    tearDown(() async {
      tv.dispose();
      await playback.stop(restore: false);
      playback.dispose();
      await castTv.close();
    });

    test('asks for the code first, and again if it is wrong', () async {
      final link = tv.link!;
      final (status, _, body) = await _get(link.replace(queryParameters: {}));
      expect(status, 200);
      expect(utf8.decode(body), contains(italian.storyTvTypeCode));
      final wrong = await _get(link.replace(queryParameters: {'c': '1'}));
      expect(wrong.$1, 403);
      expect(utf8.decode(wrong.$3), contains(italian.storyTvWrongCode));
      final right = await _get(link);
      expect(right.$1, 200);
      expect(utf8.decode(right.$3), contains('/live?c='));
      expect(
          (await _get(link.replace(
                  path: '/picture/hearth.png', queryParameters: {'c': '1'})))
              .$1,
          403);
    });

    test('a page left open since last time does not lock the television out',
        () async {
      final link = tv.link!;
      Future<int> live(String code) async => (await _get(
              link.replace(path: '/live', queryParameters: {'c': code})))
          .$1;
      for (var i = 0; i < 30; i++) {
        expect(await live('123'), 403);
      }
      expect((await _get(link)).$1, 200);
      for (var i = 0; i < 20; i++) {
        await live('guess $i');
      }
      expect((await _get(link)).$1, 429, reason: 'someone is guessing');
    });

    test('turned on twice at once it is on once', () async {
      await tv.close();
      final ports = <int>{};
      tv.addListener(() {
        if (tv.link case final link?) {
          ports.add(link.port);
        }
      });
      expect(await Future.wait([tv.open(), tv.open()]), [true, true]);
      expect(ports, hasLength(1));
    });

    test('shows each line as it is told, and what the lamps show', () async {
      final screen = await _Screen.open(tv.link!);
      await _soon();
      expect(tv.screens, 1);
      expect(screen.scenes.single['t'], italian.storyTvWaiting);

      await playback.start();
      await _soon();
      expect(screen.scenes.last['t'], italian.narrationEmeraldTrickster1);
      expect(screen.scenes.last['n'], italian.effectName(emeraldTrickster));
      expect(screen.lamps, isNotEmpty);
      expect(screen.lamps.last, hasLength(playback.lightNames.length));
      expect(screen.lamps.last, everyElement(matches(r'^#[0-9A-F]{6}$')));

      await preferences.setSecondLanguage('en');
      playback.player!.advance(const Duration(milliseconds: 8100));
      await _soon();
      expect(screen.scenes.last['t'], italian.narrationEmeraldTrickster2);
      expect(
          screen.scenes.last['o'],
          lookupAppLocalizations(const Locale('en'))
              .narrationEmeraldTrickster2);

      final picture = await _get(
          tv.link!.replace(path: '/picture/${screen.scenes.last['p']}.png'));
      expect(picture.$1, 200);
      expect(picture.$2, 'image/png');
      expect(picture.$3.take(4), [0x89, 0x50, 0x4E, 0x47]);
      expect((await _get(tv.link!.replace(path: '/picture/none.png'))).$1, 404);

      await playback.stop(restore: false);
      await _soon();
      expect(screen.scenes.last['t'], italian.storyTvWaiting);
      await tv.close();
      await _soon();
      expect(screen.isClosed, isTrue);
      expect(tv.link, isNull);
    });

    test('a scene has a picture and its name', () async {
      final screen = await _Screen.open(tv.link!);
      await playback.switchEffect(effectById('ocean')!);
      await playback.start();
      await _soon();
      expect(screen.scenes.last['t'], '');
      expect(screen.scenes.last['n'], italian.effectName(effectById('ocean')!));
      expect(screen.scenes.last['p'], startsWith('sea-'));
    });

    test('sends the pictures to a television with Google Cast', () async {
      expect(await tv.castTo(castTv.device), isTrue);
      expect(tv.castingTo?.name, 'Living room TV');
      await playback.start();
      await _soon();
      final address = castTv.pictures.last;
      expect(address.queryParameters['w0'], italian.narrationEmeraldTrickster1);
      final (status, type, bytes) = await _get(address);
      expect((status, type), (200, 'image/png'));
      expect(bytes.take(4), [0x89, 0x50, 0x4E, 0x47]);

      // Switched to a film with its own remote control.
      castTv.status(['FILMS']);
      await _soon();
      expect(tv.castingTo, isNull);
      expect(tv.isOn, isTrue, reason: 'a browser may still show it');
    });

    test('a television that does not answer is not shown as connected',
        () async {
      castTv.isStuck = true;
      expect(await tv.castTo(castTv.device), isFalse);
      expect(tv.castingTo, isNull);
      expect(tv.castStarting, isFalse);
    });
  });
}
