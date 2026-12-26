import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';

/// What the bridge of the tests has: a living room with one lamp.
Map<String, List<Object>> bridgeOfOneRoom() => {
      'light': [
        {
          'id': 'l1',
          'owner': {'rid': 'd1', 'rtype': 'device'},
          'metadata': {'name': 'Sofa'},
          'on': {'on': true},
          'dimming': {'brightness': 50.0},
        },
      ],
      'room': [
        {
          'id': 'r1',
          'id_v1': '/groups/1',
          'metadata': {'name': 'Living room'},
          'children': [
            {'rid': 'd1', 'rtype': 'device'},
          ],
          'services': <Object>[],
        },
      ],
    };

/// A controller connected to a bridge with [resources] (of the v2 API, by
/// their type). What is written to it goes to [sent] as `PUT path body`.
Future<BridgeController> connectedBridge(
  WidgetTester tester, {
  Map<String, List<Object>>? resources,
  List<String>? sent,
}) async {
  final data = resources ?? bridgeOfOneRoom();
  final bridge = BridgeController(
    store: InMemoryCredentialStore(const HueCredentials(
      bridge: HueBridgeInfo(id: '001788fffe123456', host: '127.0.0.1'),
      applicationKey: 'key',
    )),
    clientFactory: (pin, key) => HueBridgeClient(
      host: pin.host,
      applicationKey: key,
      client: MockClient((request) async {
        const v2 = '/clip/v2/resource/';
        final path = request.url.path;
        if (request.method != 'GET') {
          sent?.add('${request.method} $path ${request.body}');
        }
        final found = request.method == 'GET' && path.startsWith(v2)
            ? data[path.substring(v2.length)]
            : null;
        return http.Response(
            jsonEncode(path.startsWith('/api/')
                ? <String, Object>{}
                : {'data': found ?? const <Object>[]}),
            200);
      }),
    ),
  );
  await tester.runAsync(bridge.initialize);
  return bridge;
}
