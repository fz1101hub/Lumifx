import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/bridge/remote_access.dart';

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
          'services': [
            {'rid': 'g1', 'rtype': 'grouped_light'},
          ],
        },
      ],
    };

/// A controller connected to a bridge with [resources] (of the v2 API, by
/// their type). What is written to it goes to [sent] as `PUT path body`;
/// each connection to its event stream gets what [events] gives; the
/// [schedules] made and deleted (v1 API) are remembered.
Future<BridgeController> connectedBridge(
  WidgetTester tester, {
  Map<String, List<Object>>? resources,
  List<String>? sent,
  Stream<String> Function()? events,
  RemoteAccess? remote,
  Duration Function()? takes,
  Map<String, Object?>? schedules,
}) async {
  final data = resources ?? bridgeOfOneRoom();
  final kept = schedules ?? <String, Object?>{};
  final bridge = BridgeController(
    remote: remote,
    store: InMemoryCredentialStore(const HueCredentials(
      bridge: HueBridgeInfo(id: '001788fffe123456', host: '127.0.0.1'),
      applicationKey: 'key',
    )),
    clientFactory: (pin, key) => HueBridgeClient(
      host: pin.host,
      applicationKey: key,
      client: MockClient.streaming((request, body) async {
        const v2 = '/clip/v2/resource/';
        final path = request.url.path;
        if (path == '/eventstream/clip/v2') {
          return http.StreamedResponse(
              (events?.call() ?? const Stream<String>.empty())
                  .map((data) => utf8.encode('data: $data\n\n')),
              200);
        }
        if (takes?.call() case final time? when time > Duration.zero) {
          await Future<void>.delayed(time);
        }
        final written =
            request.method == 'GET' ? '' : await body.bytesToString();
        if (request.method != 'GET') {
          sent?.add('${request.method} $path $written');
        }
        if (path.startsWith('/api/key/schedules')) {
          final id = path.split('/').last;
          final Object answer;
          switch (request.method) {
            case 'POST':
              final made = '${kept.length + 1}';
              kept[made] = jsonDecode(written);
              answer = [
                {
                  'success': {'id': made},
                },
              ];
            case 'DELETE':
              kept.remove(id);
              answer = [
                {'success': '/schedules/$id deleted'},
              ];
            default:
              answer = kept;
          }
          return http.StreamedResponse(
              Stream.value(utf8.encode(jsonEncode(answer))), 200);
        }
        final found = request.method == 'GET' && path.startsWith(v2)
            ? data[path.substring(v2.length)]
            : null;
        return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode(path.startsWith('/api/')
                ? <String, Object>{}
                : {'data': found ?? const <Object>[]}))),
            200);
      }),
    ),
  );
  await tester.runAsync(bridge.initialize);
  return bridge;
}
