import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_discovery.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/hue/hue_remote.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/bridge/remote_access.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_scenes.dart';
import 'package:lumifx/src/features/effects/catalog/effect_catalog.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/house/door_rule.dart';
import 'package:lumifx/src/features/house/door_watch.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/links/app_link.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_bridge.dart';
import '../support/fake_hue_cloud.dart';

const _id = '001788fffe000001';
const _credentials = HueCredentials(
  bridge: HueBridgeInfo(id: _id, host: '10.0.0.2'),
  applicationKey: 'near-key',
);

/// Secure storage that does not answer while [locked].
class _LockedStore extends InMemoryCredentialStore {
  _LockedStore(super.credentials);

  bool locked = false;

  @override
  Future<List<HueRemoteLink>> loadRemote() =>
      locked ? Future.error(StateError('keychain locked')) : super.loadRemote();

  @override
  Future<void> saveRemote(List<HueRemoteLink> links) => locked
      ? Future.error(StateError('keychain locked'))
      : super.saveRemote(links);
}

void main() {
  late FakeHueCloud cloud;
  late InMemoryCredentialStore store;
  late RemoteAccess remote;
  late List<Uri> pages;
  late DateTime now;

  RemoteAccess access({HueRemoteApp app = FakeHueCloud.app}) => RemoteAccess(
        store: store,
        app: app,
        openBrowser: (page) async {
          pages.add(page);
          return true;
        },
        httpClient: cloud.client,
        now: () => now,
      );

  setUp(() {
    cloud = FakeHueCloud();
    store = InMemoryCredentialStore(_credentials);
    pages = [];
    now = DateTime(2026, 6, 15, 12);
    remote = access();
  });

  Future<bool> signIn() async {
    await remote.connect(_id);
    return remote.finish(
        {'code': 'good', 'state': pages.last.queryParameters['state']!});
  }

  group('signing in', () {
    test('on the Hue page, then a key made on the bridge', () async {
      expect(await signIn(), isTrue);
      final page = pages.single;
      expect(page.host, 'api.meethue.com');
      expect(page.path, '/v2/oauth2/authorize');
      expect(page.queryParameters['client_id'], 'lumi');
      expect('$page', isNot(contains('shh')));
      expect(cloud.asked, [
        'POST /v2/oauth2/token',
        'GET /route/api/0/config',
        'PUT /route/api/0/config',
        'POST /route/api',
      ]);
      expect(remote.reaches(_id), isTrue);
      expect(remote.reaches('another'), isFalse);

      // It is still so after a restart.
      final again = access();
      await again.load();
      expect(again.reaches(_id), isTrue);
    });

    test('an answer nobody asked for is not listened to', () async {
      expect(await remote.finish({'code': 'good', 'state': ''}), isFalse);
      await remote.connect(_id);
      expect(await remote.finish({'code': 'good', 'state': 'x'}), isFalse);
      expect(await remote.finish({'code': 'good'}), isFalse);
      expect(cloud.asked, isEmpty);
      expect(remote.step, RemoteStep.signingIn, reason: 'the user still may');

      // And the right one only once.
      final state = pages.single.queryParameters['state']!;
      expect(await remote.finish({'code': 'good', 'state': state}), isTrue);
      expect(await remote.finish({'code': 'good', 'state': state}), isFalse);
      await remote.connect(_id);
      expect(pages.last.queryParameters['state'], isNot(state));
    });

    test('no, another bridge, or no answer: each says so', () async {
      await remote.connect(_id);
      String state() => pages.last.queryParameters['state']!;
      expect(await remote.finish({'error': 'access_denied', 'state': state()}),
          isFalse);
      expect(remote.problem, RemoteProblem.refused);

      await remote.connect('00178800000000ff');
      expect(remote.problem, isNull);
      expect(await remote.finish({'code': 'good', 'state': state()}), isFalse);
      expect(remote.problem, RemoteProblem.otherBridge);
      expect(remote.reaches(_id), isFalse);

      await remote.connect(_id);
      expect(await remote.finish({'code': 'bad', 'state': state()}), isFalse);
      expect(remote.problem, RemoteProblem.failed);
      expect(remote.step, RemoteStep.idle);
    });

    test('a build without the registration does not offer it', () async {
      await signIn();
      remote = access(app: const HueRemoteApp(clientId: ''));
      await remote.load();
      expect(remote.isAvailable, isFalse);
      expect(remote.reaches(_id), isFalse);
      expect(HueRemoteApp.fromBuild.isConfigured, isFalse,
          reason: 'nothing of it is in the source');
    });

    test('with a server of ours the app holds no secret', () async {
      late http.Request sent;
      final api = HueRemoteApi(
        app: const HueRemoteApp(
            clientId: 'lumi', tokenUrl: 'https://example.org/token'),
        client: MockClient((request) async {
          sent = request;
          return http.Response(
              jsonEncode({
                'access_token': 'a',
                'refresh_token': 'r',
                'expires_in': '60',
              }),
              200);
        }),
        now: () => now,
      );
      final tokens = await api.tokensFor('good');
      expect('${sent.url}', 'https://example.org/token');
      expect(sent.headers, isNot(contains('authorization')));
      expect(sent.bodyFields['client_id'], 'lumi');
      expect(tokens.expires, now.add(const Duration(minutes: 1)));
    });
  });

  test('begun before the phone closed the app, it is finished by the next one',
      () async {
    await remote.connect(_id);
    final answer = {
      'code': 'good',
      'state': pages.last.queryParameters['state']!,
    };
    expect(await access().finish({...answer, 'state': 'x'}), isFalse);
    final next = access();
    expect(await next.finish(answer), isTrue);
    expect(next.resumed, isTrue);
    expect(next.reaches(_id), isTrue);
    expect(await next.finish(answer), isFalse);
    expect(next.resumed, isFalse);
    expect(await access().finish(answer), isFalse, reason: 'one time only');

    await next.connect(_id);
    now = now.add(const Duration(hours: 2));
    expect(
        await access().finish({
          'code': 'good',
          'state': pages.last.queryParameters['state']!,
        }),
        isFalse,
        reason: 'too long ago');
  });

  test('forgotten while it is being given, the permission is not kept',
      () async {
    cloud.takes = const Duration(milliseconds: 5);
    final finishing = signIn();
    while (remote.step != RemoteStep.finishing) {
      await Future<void>.delayed(Duration.zero);
    }
    await remote.disconnect(_id);
    expect(await finishing, isFalse);
    expect(remote.reaches(_id), isFalse);
    expect(remote.step, RemoteStep.idle);
    expect(remote.problem, isNull);
    expect(await store.loadRemote(), isEmpty);
  });

  test('a permission the phone cannot erase is still there, and says so',
      () async {
    final locked = store = _LockedStore(_credentials);
    remote = access();
    await signIn();
    locked.locked = true;
    await remote.disconnect(_id);
    expect(remote.reaches(_id), isTrue);
    expect(remote.problem, RemoteProblem.notErased);
    locked.locked = false;
    await remote.disconnect(_id);
    expect(remote.reaches(_id), isFalse);
    expect(remote.problem, isNull);
    expect(await store.loadRemote(), isEmpty);

    // Unread at launch, it is asked for again.
    await signIn();
    locked.locked = true;
    final later = access();
    await later.load();
    expect(later.reaches(_id), isFalse);
    locked.locked = false;
    await later.load();
    expect(later.reaches(_id), isTrue);

    // Its bridge forgotten meanwhile, it goes at the next launch.
    await store.clear();
    final next = access();
    await BridgeController(store: store, remote: next).initialize();
    expect(next.reaches(_id), isFalse);
    expect(await store.loadRemote(), isEmpty);
  });

  group('the permission', () {
    test('is renewed once for all who wait, before it runs out', () async {
      await signIn();
      final client = remote.clientFor(_id)!;
      await client.fetchHome();
      expect(cloud.renewals, 0);
      now = now.add(const Duration(days: 7) - const Duration(minutes: 2));
      final home = await client.fetchHome();
      expect(home.rooms.single.name, 'Living room');
      expect(cloud.renewals, 1);
      final kept = (await store.loadRemote()).single;
      expect(kept.tokens.refresh, 'refresh-1');
      expect(kept.applicationKey, 'far-key');
    });

    test('ended early is renewed, and the request made again', () async {
      await signIn();
      cloud.access = 'something else';
      final client = remote.clientFor(_id)!;
      expect((await client.fetchHome()).rooms, hasLength(1));
      expect(cloud.renewals, 1);
    });

    test('forgotten while it is being renewed, it does not come back',
        () async {
      await signIn();
      final client = remote.clientFor(_id)!;
      now = now.add(const Duration(days: 7));
      final asking =
          client.fetchHome().then<void>((_) {}, onError: (Object _) {});
      await remote.disconnect(_id);
      await asking;
      expect(cloud.renewals, 1);
      expect(remote.reaches(_id), isFalse);
      expect(await store.loadRemote(), isEmpty);
    });

    test('goes to Philips Hue only', () async {
      await signIn();
      final client = HueRemoteHttpClient(
        api: HueRemoteApi(app: FakeHueCloud.app, client: cloud.client()),
        tokens: (await store.loadRemote()).single.tokens,
        client: cloud.client(),
        onRenewed: (_) async {},
      );
      cloud.asked.clear();
      for (final url in [
        'https://example.org/api',
        'http://api.meethue.com/api',
      ]) {
        await expectLater(
            client.get(Uri.parse(url)), throwsA(isA<http.ClientException>()));
      }
      expect(cloud.asked, isEmpty);
    });
  });

  group('the bridge', () {
    var atHome = true;
    var homeTakes = Duration.zero;
    late int askedAtHome;
    late BridgeController bridge;

    Future<void> connect({BridgeDiscovery? discovery}) async {
      atHome = true;
      homeTakes = Duration.zero;
      askedAtHome = 0;
      bridge = BridgeController(
        store: store,
        remote: remote,
        discovery: discovery,
        now: () => now,
        clientFactory: (pin, key) => HueBridgeClient(
          host: pin.host,
          applicationKey: key,
          client: MockClient((request) async {
            if (request.url.path.endsWith('/light')) {
              askedAtHome++;
            }
            if (homeTakes > Duration.zero) {
              await Future<void>.delayed(homeTakes);
            }
            if (!atHome && pin.host == '10.0.0.2') {
              throw http.ClientException('no route');
            }
            final type = request.url.pathSegments.last;
            return http.Response(
                jsonEncode(
                    {'data': bridgeOfOneRoom()[type] ?? const <Object>[]}),
                200);
          }),
        ),
      );
      await bridge.initialize();
    }

    test('is reached at home first, and from away when it is not near',
        () async {
      await signIn();
      await connect();
      cloud.asked.clear();
      await bridge.refresh();
      expect(bridge.isAway, isFalse);
      expect(cloud.asked, isEmpty, reason: 'at home nothing goes out');

      atHome = false;
      await bridge.refresh();
      expect(bridge.isConnected, isTrue);
      expect(bridge.isAway, isTrue);
      expect(bridge.client!.isRemote, isTrue);
      expect(cloud.asked, contains('GET /route/clip/v2/resource/room'));

      // Asked at home again now and then only, or when told to.
      askedAtHome = 0;
      await bridge.refresh();
      expect(askedAtHome, 0);
      now = now.add(const Duration(minutes: 2));
      await bridge.refresh();
      expect(askedAtHome, 1);
      expect(bridge.isAway, isTrue);
      atHome = true;
      await bridge.refresh(lookHome: true);
      expect(bridge.isAway, isFalse);
      expect(bridge.client!.isRemote, isFalse);
    });

    testWidgets('slow at home, it is at home as soon as it answers',
        (tester) async {
      await signIn();
      await connect();
      homeTakes = const Duration(seconds: 4);
      cloud.asked.clear();
      unawaited(bridge.refresh());
      await tester.pump(const Duration(milliseconds: 3100));
      expect(bridge.isAway, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(bridge.isAway, isFalse);

      // While an effect plays nobody has gone out: it is only busy.
      cloud.asked.clear();
      bridge.patient = true;
      unawaited(bridge.refresh());
      await tester.pump(const Duration(seconds: 5));
      expect(bridge.isConnected, isTrue);
      expect(cloud.asked, isEmpty);
    });

    testWidgets('home again, an answer from away that comes late is ignored',
        (tester) async {
      await signIn();
      await connect();
      atHome = false;
      await bridge.refresh();
      expect(bridge.isAway, isTrue);
      atHome = true;
      homeTakes = const Duration(milliseconds: 200);
      cloud.takes = const Duration(seconds: 1);
      unawaited(bridge.refresh(lookHome: true));
      unawaited(bridge.refresh());
      await tester.pump(const Duration(milliseconds: 300));
      expect(bridge.isAway, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(bridge.isAway, isFalse);
    });

    test('from away, a door is asked about before it is said to be open',
        () async {
      Map<String, Object> door({required bool open}) => {
            'id': 'c1',
            'owner': {'rid': 'd1', 'rtype': 'device'},
            'enabled': true,
            'contact_report': {
              'changed': now
                  .subtract(const Duration(minutes: 10))
                  .add(const Duration(milliseconds: 100))
                  .toUtc()
                  .toIso8601String(),
              'state': open ? 'no_contact' : 'contact',
            },
          };
      final resources = {
        ...bridgeOfOneRoom(),
        'device': [
          {
            'id': 'd1',
            'metadata': {'name': 'Front door'},
          },
        ],
      };
      for (final closed in [true, false]) {
        resources['contact'] = [door(open: true)];
        cloud = FakeHueCloud(resources: resources);
        store = InMemoryCredentialStore(_credentials);
        remote = access();
        await signIn();
        await connect();
        atHome = false;
        await bridge.refresh();
        expect(bridge.isAway, isTrue);
        final preferences =
            PreferencesController(store: InMemoryKeyValueStore());
        await preferences.setDoorRule(
            'c1', const DoorRule(warnAfter: Duration(minutes: 10)));
        final playback = PlaybackController(
          effect: ocean,
          bridge: bridge,
          preferences: preferences,
          audioInput: FakeAudioInput(),
          resolveEffect: effectById,
        );
        final told = <String>[];
        final watch = DoorWatch(
          bridge: bridge,
          preferences: preferences,
          playback: playback,
          clock: () => now,
          onLeftOpen: (door) => told.add(door.name),
        )..start();
        await pumpEventQueue();
        expect(watch.doors.single.isOpen, isTrue);
        if (closed) {
          resources['contact'] = [door(open: false)];
        }
        final before = now;
        now = now.add(const Duration(seconds: 1));
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await pumpEventQueue();
        expect(told, closed ? isEmpty : ['Front door']);
        expect(watch.doors.single.isOpen, !closed);
        now = before;
        watch.dispose();
        playback.dispose();
      }
    });

    test('at home with a new address is found there', () async {
      await signIn();
      await connect(discovery: _FoundAt('10.0.0.9'));
      atHome = false;
      await bridge.refresh();
      await pumpEventQueue();
      expect(bridge.isAway, isFalse);
      expect(bridge.credentials!.bridge.host, '10.0.0.9');
    });

    test('a permission taken back leaves it unreachable, and says so',
        () async {
      await signIn();
      await connect();
      atHome = false;
      cloud
        ..revoked = true
        ..access = null;
      await bridge.refresh();
      expect(bridge.status, BridgeStatus.unreachable);
      expect(remote.problem, RemoteProblem.ended);
    });

    test('forgotten, the permission goes with it', () async {
      await signIn();
      await connect();
      atHome = false;
      await bridge.refresh();
      expect(bridge.isAway, isTrue);
      await bridge.forget();
      expect(bridge.client, isNull);
      expect(await store.loadRemote(), isEmpty);
      expect(remote.reaches(_id), isFalse);
    });

    test('no effect plays from away, and one playing stops', () async {
      await signIn();
      await connect();
      final notices = <PlaybackNoticeKind>[];
      final playback = PlaybackController(
        effect: ocean,
        bridge: bridge,
        preferences: PreferencesController(store: InMemoryKeyValueStore()),
        audioInput: FakeAudioInput(),
        resolveEffect: effectById,
      );
      addTearDown(playback.dispose);
      playback.notices.listen((n) => notices.add(n.kind));
      await playback.changeTarget('group:r1');
      await playback.start();
      expect(playback.status, PlaybackStatus.playing);

      atHome = false;
      await bridge.refresh();
      await pumpEventQueue();
      expect(playback.status, PlaybackStatus.idle);
      expect(notices, [PlaybackNoticeKind.awayFromHome]);

      await playback.start();
      await pumpEventQueue();
      expect(playback.status, PlaybackStatus.idle);
      expect(notices, hasLength(2));
      // The lamps went back as they were, once; no stream of colours.
      expect(cloud.asked.where((a) => a.startsWith('PUT /route/clip')).length,
          lessThanOrEqualTo(1));
    });
  });

  test('the link back is read as the phone reports it', () {
    for (final link in [
      'lumifx://app/remote?code=c&state=s',
      '/remote?code=c&state=s',
    ]) {
      expect(
          AppLink.parse(link),
          isA<RemoteLink>()
              .having((l) => l.answer, 'answer', {'code': 'c', 'state': 's'}));
    }
  });
}

class _FoundAt implements BridgeDiscovery {
  _FoundAt(this.host);

  final String host;

  @override
  Stream<HueBridgeInfo> discover({Duration? timeout}) =>
      Stream.value(HueBridgeInfo(id: _id, host: host));
}
