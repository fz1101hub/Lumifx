import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'hue_exceptions.dart';

/// The app as registered with Philips Hue (developers.meethue.com), which
/// is what lets it reach a bridge over the internet. Given at build time
/// and never in the source: see docs/REMOTE.md. Without it the app works
/// at home only, and does not mention the rest.
class HueRemoteApp {
  const HueRemoteApp({
    required this.clientId,
    this.clientSecret = '',
    this.tokenUrl = '',
  });

  static const fromBuild = HueRemoteApp(
    clientId: String.fromEnvironment('HUE_CLIENT_ID'),
    clientSecret: String.fromEnvironment('HUE_CLIENT_SECRET'),
    tokenUrl: String.fromEnvironment('HUE_TOKEN_URL'),
  );

  final String clientId;

  /// Empty when a server of ours adds it (see [tokenUrl]).
  final String clientSecret;

  /// Where codes become tokens, if not at Philips Hue: a server of ours that
  /// adds the secret and passes the request on.
  final String tokenUrl;

  bool get isConfigured =>
      clientId.isNotEmpty && (clientSecret.isNotEmpty || tokenUrl.isNotEmpty);
}

/// What lets the app speak for the user, until they take it back.
class HueRemoteTokens {
  const HueRemoteTokens({
    required this.access,
    required this.refresh,
    required this.expires,
  });

  final String access;
  final String refresh;
  final DateTime expires;

  Map<String, Object> toJson() => {
        'access': access,
        'refresh': refresh,
        'expires': expires.toUtc().toIso8601String(),
      };

  static HueRemoteTokens? fromJson(Object? json) => switch (json) {
        {
          'access': final String access,
          'refresh': final String refresh,
          'expires': final String expires,
        } =>
          HueRemoteTokens(
            access: access,
            refresh: refresh,
            expires: DateTime.tryParse(expires) ?? DateTime.utc(2000),
          ),
        _ => null,
      };
}

/// One bridge the user's Hue account reaches from anywhere.
class HueRemoteLink {
  const HueRemoteLink({
    required this.bridgeId,
    required this.applicationKey,
    required this.tokens,
  });

  final String bridgeId;

  /// The key made for the app through the internet.
  final String applicationKey;
  final HueRemoteTokens tokens;

  HueRemoteLink withTokens(HueRemoteTokens tokens) => HueRemoteLink(
        bridgeId: bridgeId,
        applicationKey: applicationKey,
        tokens: tokens,
      );

  Map<String, Object> toJson() => {
        'bridge': bridgeId,
        'key': applicationKey,
        'tokens': tokens.toJson(),
      };

  static HueRemoteLink? fromJson(Object? json) {
    if (json
        case {
          'bridge': final String bridgeId,
          'key': final String key,
          'tokens': final Object tokens,
        }) {
      final parsed = HueRemoteTokens.fromJson(tokens);
      return parsed == null
          ? null
          : HueRemoteLink(
              bridgeId: bridgeId, applicationKey: key, tokens: parsed);
    }
    return null;
  }
}

/// A sign-in under way on the Hue page: what it must bring back, for which
/// bridge, and until when it is waited for.
typedef HueSignIn = ({String state, String bridgeId, DateTime until});

/// The user took the permission back, or it ran out: they sign in again.
class RemoteAccessEndedException extends HueException {
  const RemoteAccessEndedException() : super('Remote access has ended');
}

/// Signing in with a Hue account, and what follows.
class HueRemoteApi {
  HueRemoteApi({
    required this.app,
    http.Client? client,
    this.now = DateTime.now,
  }) : _client = client ?? http.Client();

  static const host = 'api.meethue.com';

  /// Where a bridge's own paths start on [host].
  static const route = '/route';
  static const _timeout = Duration(seconds: 15);

  final HueRemoteApp app;
  final DateTime Function() now;
  final http.Client _client;

  /// The page where the user signs in and allows LumiFX. It ends on the
  /// address registered for the app (`lumifx://app/remote`), with a code
  /// and [state].
  Uri authorizePage(String state) => Uri.https(host, '/v2/oauth2/authorize', {
        'client_id': app.clientId,
        'response_type': 'code',
        'state': state,
      });

  Future<HueRemoteTokens> tokensFor(String code) =>
      _tokens({'grant_type': 'authorization_code', 'code': code});

  Future<HueRemoteTokens> renew(HueRemoteTokens tokens) => _tokens({
        'grant_type': 'refresh_token',
        'refresh_token': tokens.refresh,
      }, tokens.refresh);

  Future<HueRemoteTokens> _tokens(Map<String, String> form,
      [String? refresh]) async {
    final secret = app.clientSecret;
    final request = http.Request(
        'POST',
        app.tokenUrl.isEmpty
            ? Uri.https(host, '/v2/oauth2/token')
            : Uri.parse(app.tokenUrl))
      ..followRedirects = false
      ..headers['accept'] = 'application/json';
    if (secret.isEmpty) {
      form = {...form, 'client_id': app.clientId};
    } else {
      request.headers['authorization'] =
          'Basic ${base64Encode(utf8.encode('${app.clientId}:$secret'))}';
    }
    request.bodyFields = form;
    final response = await _send(request);
    if (response.statusCode == 400 || response.statusCode == 401) {
      throw const RemoteAccessEndedException();
    }
    if (_json(response)
        case {
              'access_token': final String access,
              'expires_in': final Object seconds,
            } &&
            final Map<Object?, Object?> body when response.statusCode == 200) {
      // The same one goes on when no new one is given.
      final next = body['refresh_token'] ?? refresh;
      if (next is String) {
        return HueRemoteTokens(
          access: access,
          refresh: next,
          expires:
              now().add(Duration(seconds: int.tryParse('$seconds') ?? 3600)),
        );
      }
    }
    throw HueException('Unexpected answer from Philips Hue',
        statusCode: response.statusCode);
  }

  /// Which bridge the account has, and a key for LumiFX on it.
  Future<HueRemoteLink> open(HueRemoteTokens tokens,
      {required String deviceName}) async {
    final config = _json(await _authorized('GET', '/api/0/config', tokens));
    final id = config is Map ? config['bridgeid'] : null;
    if (id is! String) {
      throw const HueException('No bridge on this Hue account');
    }
    // The button on the bridge, pressed from afar.
    await _authorized('PUT', '/api/0/config', tokens, {'linkbutton': true});
    final made = _json(await _authorized('POST', '/api', tokens, {
      'devicetype': 'lumifx#${deviceName.length > 19 ? //
          deviceName.substring(0, 19) : deviceName}',
    }));
    if (made
        case [
          {
            'success': {'username': final String key},
          },
          ...,
        ]) {
      return HueRemoteLink(
          bridgeId: id.toLowerCase(), applicationKey: key, tokens: tokens);
    }
    throw const HueException('The bridge gave no key');
  }

  Future<http.Response> _authorized(
      String method, String path, HueRemoteTokens tokens,
      [Map<String, Object>? body]) async {
    final request = http.Request(method, Uri.https(host, '$route$path'))
      ..followRedirects = false
      ..headers['authorization'] = 'Bearer ${tokens.access}';
    if (body != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final response = await _send(request);
    if (response.statusCode != 200) {
      throw HueException('Philips Hue refused (${response.statusCode})',
          statusCode: response.statusCode);
    }
    return response;
  }

  Future<http.Response> _send(http.Request request) async =>
      http.Response.fromStream(await _client.send(request).timeout(_timeout))
          .timeout(_timeout);

  static Object? _json(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }
}

/// Carries a bridge's requests over the internet: the same paths under
/// [HueRemoteApi.route], with the user's permission, renewed when it is
/// about to run out.
class HueRemoteHttpClient extends http.BaseClient {
  HueRemoteHttpClient({
    required this.api,
    required HueRemoteTokens tokens,
    required this.onRenewed,
    http.Client? client,
  })  : _tokens = tokens,
        _inner = client ?? http.Client();

  final HueRemoteApi api;

  /// Keeps the new tokens: the old ones may be worth nothing now.
  final Future<void> Function(HueRemoteTokens tokens) onRenewed;

  final http.Client _inner;
  HueRemoteTokens _tokens;
  Future<void>? _renewing;

  static const _margin = Duration(minutes: 5);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    // The permission goes nowhere else, whatever the request says.
    if (request.url.host != HueRemoteApi.host ||
        !request.url.isScheme('https')) {
      throw http.ClientException('Not a bridge request', request.url);
    }
    final body = await request.finalize().toBytes();
    Future<http.StreamedResponse> once() => _inner.send(
          http.Request(
            request.method,
            request.url
                .replace(path: '${HueRemoteApi.route}${request.url.path}'),
          )
            ..followRedirects = false
            ..headers.addAll(request.headers)
            ..headers['authorization'] = 'Bearer ${_tokens.access}'
            ..bodyBytes = body,
        );

    if (!api.now().isBefore(_tokens.expires.subtract(_margin))) {
      await _renew(_tokens);
    }
    final used = _tokens;
    final response = await once();
    if (response.statusCode != 401) {
      return response;
    }
    // Ended before its time: once more with a new one.
    await response.stream.drain<void>();
    await _renew(used);
    return once();
  }

  /// One renewal for all the requests waiting for it.
  Future<void> _renew(HueRemoteTokens used) {
    if (!identical(used, _tokens)) {
      return Future.value(); // renewed meanwhile
    }
    return _renewing ??= () async {
      try {
        final tokens = await api.renew(used);
        _tokens = tokens;
        await onRenewed(tokens);
      } finally {
        _renewing = null;
      }
    }();
  }

  @override
  void close() => _inner.close();
}
