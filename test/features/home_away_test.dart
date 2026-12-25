import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/home_away_platform.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/house/home_away.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';

/// A bridge with this phone's sensor (5), another family phone's (6),
/// a Hue app geofence (7), a motion sensor and the daylight sensor.
class _Bridge {
  _Bridge(
      {this.otherHome = false, this.geofenceHome = false, this.dark = true});

  final bool otherHome;
  final bool geofenceHome;
  final bool dark;
  final requests = <(String, String, Object?)>[];

  late final client = HueBridgeClient(
    host: '10.0.0.5',
    applicationKey: 'key',
    client: MockClient((request) async {
      final body = request.body.isEmpty ? null : jsonDecode(request.body);
      requests.add((request.method, request.url.path, body));
      http.Response ok(Object json) => http.Response(jsonEncode(json), 200);
      if (request.method == 'GET' && request.url.path == '/api/key/sensors') {
        return ok({
          '1': {
            'type': 'Daylight',
            'state': {'daylight': !dark}
          },
          '2': {
            'type': 'ZLLPresence',
            'state': {'presence': true}
          },
          '5': {
            'type': 'CLIPPresence',
            'modelid': 'LumiFXPresence',
            'state': {'presence': true},
          },
          '6': {
            'type': 'CLIPPresence',
            'modelid': 'LumiFXPresence',
            'state': {'presence': otherHome},
          },
          '7': {
            'type': 'Geofence',
            'state': {'presence': geofenceHome}
          },
          '8': {
            'type': 'CLIPPresence',
            'state': {'presence': true}
          },
        });
      }
      if (request.method == 'POST') {
        return ok([
          {
            'success': {'id': '9'},
          },
        ]);
      }
      return ok([
        {'success': request.url.path},
      ]);
    }),
  );

  List<String> get writes => [
        for (final (method, path, body) in requests)
          if (method != 'GET') '$method $path ${jsonEncode(body)}',
      ];
}

class _Platform implements HomeAwayPlatform {
  final configs = <Map<String, Object?>?>[];

  @override
  bool get isSupported => true;

  @override
  Future<bool> requestAccess() async => true;

  @override
  Future<({double latitude, double longitude})?> currentLocation() async =>
      null;

  @override
  Future<void> configure(Map<String, Object?>? config) async =>
      configs.add(config);
}

/// A phone not unlocked yet: its secure storage does not answer.
class _LockedStore extends InMemoryCredentialStore {
  _LockedStore() : super(null);

  @override
  Future<HueCredentials?> load() async =>
      throw const CredentialStoreException('locked');
}

const _settings = HomeAwaySettings(
  latitude: 45.07,
  longitude: 7.69,
  sensorId: '5',
  hallGroupId: '3',
);

void main() {
  test('the last one out switches every light off', () async {
    final bridge = _Bridge();
    await leftHome(bridge.client, _settings);
    expect(bridge.writes, [
      'PUT /api/key/sensors/5/state {"presence":false}',
      'PUT /api/key/groups/0/action {"on":false,"transitiontime":20}',
    ]);
  });

  test('with someone else home, the lights stay', () async {
    for (final bridge in [
      _Bridge(otherHome: true),
      _Bridge(geofenceHome: true),
    ]) {
      await leftHome(bridge.client, _settings);
      expect(
          bridge.writes, ['PUT /api/key/sensors/5/state {"presence":false}']);
    }
    final noOff = _Bridge();
    await leftHome(noOff.client, _settings.copyWith(offOnLeave: false));
    expect(noOff.writes, hasLength(1), reason: 'only told it is away');
  });

  test('coming home after dark lights the hall, by day nothing', () async {
    final night = _Bridge();
    await cameHome(night.client, _settings);
    expect(night.writes, [
      'PUT /api/key/sensors/5/state {"presence":true}',
      'PUT /api/key/groups/3/action {"on":true,"bri":180,"ct":366}',
    ]);
    final day = _Bridge(dark: false);
    await cameHome(day.client, _settings);
    expect(day.writes, hasLength(1));
  });

  test('the phone gets a presence sensor of its own', () async {
    final bridge = _Bridge();
    expect(await bridge.client.createPresenceSensor('LumiFX phone', 'lumifx-1'),
        '9');
    final (_, path, body) = bridge.requests.single;
    expect(path, '/api/key/sensors');
    final sent = body! as Map;
    expect(sent['modelid'], 'LumiFXPresence');
    expect(sent['type'], 'CLIPPresence');
  });

  test('settings are written and read back; the config needs a pinned bridge',
      () {
    final back = HomeAwaySettings.decode(_settings.encode())!;
    expect((back.latitude, back.longitude, back.radius, back.hallGroupId),
        (45.07, 7.69, 150, '3'));
    expect(HomeAwaySettings.decode('{"lat":200}'), isNull);
    expect(HomeAwaySettings.decode('nonsense'), isNull);
    const pinned = HueCredentials(
      bridge: HueBridgeInfo(id: '001788fffe000001', host: '10.0.0.5'),
      applicationKey: 'key',
      certificateFingerprint: 'ab',
    );
    final config = homeAwayConfig(_settings, pinned)!;
    expect(config['sensor'], '5');
    expect(config['fingerprint'], 'ab');
    expect(homeAwayConfig(null, pinned), isNull);
    expect(
        homeAwayConfig(
            _settings,
            const HueCredentials(
                bridge: HueBridgeInfo(id: '001788fffe000001', host: '10.0.0.5'),
                applicationKey: 'key')),
        isNull,
        reason: 'never without the pinned certificate');
  });

  group('the phone\'s own watching', () {
    const home = HueCredentials(
      bridge: HueBridgeInfo(id: 'home', host: '10.0.0.5'),
      applicationKey: 'key',
      certificateFingerprint: 'ab',
    );
    const beach = HueCredentials(
      bridge: HueBridgeInfo(id: 'beach', host: '10.0.9.9'),
      applicationKey: 'other',
      certificateFingerprint: 'cd',
    );
    Future<(BridgeController, PreferencesController, _Platform)> start(
        HueCredentials? current,
        {List<HueCredentials> others = const [],
        HomeAwaySettings settings = _settings,
        CredentialStore? store}) async {
      final credentials = store ?? InMemoryCredentialStore(current);
      if (store == null) {
        await credentials.saveOthers(others);
      }
      final bridge = BridgeController(
          store: credentials,
          clientFactory: (pin, key) => HueBridgeClient(
              host: pin.host,
              applicationKey: key,
              client: MockClient((_) async => http.Response('', 503))));
      final preferences = PreferencesController(store: InMemoryKeyValueStore());
      await preferences.load();
      await preferences.setHomeAway(settings);
      final platform = _Platform();
      HomeAwaySync(
          platform: platform, preferences: preferences, bridge: bridge);
      await bridge.initialize();
      await Future<void>.delayed(Duration.zero);
      return (bridge, preferences, platform);
    }

    test('settings from before are of the bridge in use', () async {
      final (_, preferences, platform) = await start(home);
      expect(preferences.homeAway?.bridgeId, 'home');
      expect(platform.configs.last?['host'], '10.0.0.5');
    });

    test('with another home\'s bridge in use, home stays home', () async {
      final (_, _, platform) = await start(beach,
          others: [home], settings: _settings.copyWith(bridgeId: 'home'));
      expect(platform.configs.last?['host'], '10.0.0.5');
      expect(platform.configs.last?['key'], 'key');
      expect([for (final c in platform.configs) c?['host']],
          isNot(contains('10.0.9.9')));
    });

    test('of a bridge no longer known there is nothing to watch', () async {
      final (_, _, platform) =
          await start(beach, settings: _settings.copyWith(bridgeId: 'home'));
      expect(platform.configs.last, isNull);
      final (_, _, none) = await start(null);
      expect(none.configs.last, isNull);
    });

    test('while the keys cannot be read the phone keeps what it has', () async {
      final (_, _, platform) = await start(null, store: _LockedStore());
      expect(platform.configs, isEmpty);
    });
  });
}
