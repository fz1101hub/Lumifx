import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumifx/src/core/hue/hue_remote.dart';

import 'fake_bridge.dart';

/// Philips Hue's servers: one account, with one bridge behind it.
class FakeHueCloud {
  FakeHueCloud({this.bridgeId = '001788fffe000001', this.resources});

  static const app = HueRemoteApp(clientId: 'lumi', clientSecret: 'shh');

  final String bridgeId;
  final Map<String, List<Object>>? resources;

  /// Every request, as `METHOD path`, and the last in full.
  final asked = <String>[];
  final requests = <http.Request>[];

  /// The access token accepted now; each renewal makes a new one.
  String? access;
  int renewals = 0;

  /// The user took the permission back.
  bool revoked = false;
  bool reachable = true;

  /// How long each answer takes.
  Duration takes = Duration.zero;
  Duration expiresIn = const Duration(days: 7);

  http.Client client() => MockClient((request) async {
        if (!reachable) {
          throw http.ClientException('unreachable');
        }
        if (takes > Duration.zero) {
          await Future<void>.delayed(takes);
        }
        asked.add('${request.method} ${request.url.path}');
        requests.add(request);
        http.Response json(Object body, [int status = 200]) =>
            http.Response(jsonEncode(body), status);
        final path = request.url.path;
        if (path == '/v2/oauth2/token') {
          final form = request.bodyFields;
          final renewing = form['grant_type'] == 'refresh_token';
          if (request.headers['authorization'] !=
                  'Basic ${base64Encode(utf8.encode('lumi:shh'))}' ||
              revoked ||
              (renewing
                  ? form['refresh_token'] != 'refresh-$renewals'
                  : form['code'] != 'good')) {
            return json({'error': 'invalid_grant'}, 400);
          }
          if (renewing) {
            renewals++;
          }
          return json({
            'access_token': access = 'access-$renewals',
            'refresh_token': 'refresh-$renewals',
            'expires_in': expiresIn.inSeconds,
            'token_type': 'bearer',
          });
        }
        if (request.headers['authorization'] != 'Bearer $access') {
          return json({'fault': 'no'}, 401);
        }
        switch ((request.method, path)) {
          case ('GET', '/route/api/0/config'):
            return json({'name': 'Hue', 'bridgeid': bridgeId.toUpperCase()});
          case ('PUT', '/route/api/0/config'):
            return json([
              {
                'success': {'/config/linkbutton': true},
              },
            ]);
          case ('POST', '/route/api'):
            return json([
              {
                'success': {'username': 'far-key'},
              },
            ]);
        }
        const v2 = '/route/clip/v2/resource/';
        if (request.headers['hue-application-key'] != 'far-key' ||
            !path.startsWith(v2)) {
          return json({'errors': <Object>[]}, 403);
        }
        return json({
          'data': (resources ?? bridgeOfOneRoom())[path.substring(v2.length)] ??
              const <Object>[],
        });
      });
}
