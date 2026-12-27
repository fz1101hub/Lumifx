import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_exceptions.dart';
import '../../core/hue/hue_remote.dart';
import '../../core/problems.dart';
import 'credential_store.dart';

enum RemoteStep {
  idle,

  /// The browser is open on the Hue account's page.
  signingIn,

  /// Back from it: asking for the key.
  finishing,
}

enum RemoteProblem {
  /// The page could not be opened.
  noBrowser,

  /// The user said no on the Hue page.
  refused,

  /// The account's bridge is another one.
  otherBridge,

  /// Philips Hue could not be reached, or answered something else.
  failed,

  /// It worked once; the user has to sign in again.
  ended,
}

/// The bridges reached over the internet with the user's Hue account, when
/// the phone is not at home. Nothing is asked of Philips Hue until the user
/// connects it.
class RemoteAccess extends ChangeNotifier {
  RemoteAccess({
    required CredentialStore store,
    required Future<bool> Function(Uri page) openBrowser,
    this.app = HueRemoteApp.fromBuild,
    http.Client Function() httpClient = http.Client.new,
    DateTime Function() now = DateTime.now,
  })  : _store = store,
        _openBrowser = openBrowser,
        _httpClient = httpClient,
        _now = now;

  final HueRemoteApp app;
  final CredentialStore _store;
  final Future<bool> Function(Uri page) _openBrowser;
  final http.Client Function() _httpClient;
  final DateTime Function() _now;

  late final _api = HueRemoteApi(app: app, client: _httpClient(), now: _now);

  var _links = <HueRemoteLink>[];
  final _clients = <String, HueBridgeClient>{};
  RemoteStep _step = RemoteStep.idle;
  RemoteProblem? _problem;

  /// What the page must bring back: a link made by someone else, to
  /// connect the app to their account, does not have it.
  String? _state;
  String? _wanted;

  /// This build was registered with Philips Hue.
  bool get isAvailable => app.isConfigured;
  RemoteStep get step => _step;
  RemoteProblem? get problem => _problem;

  bool reaches(String? bridgeId) =>
      isAvailable && _links.any((l) => l.bridgeId == bridgeId);

  Future<void> load() async {
    if (!isAvailable) {
      return;
    }
    try {
      _links = [...await _store.loadRemote()];
      notifyListeners();
    } on Object catch (error) {
      noteProblem('Remote access', error);
    }
  }

  /// Speaks to [bridgeId] over the internet; null when not connected.
  HueBridgeClient? clientFor(String bridgeId) {
    final link = _links.where((l) => l.bridgeId == bridgeId).firstOrNull;
    if (!isAvailable || link == null) {
      return null;
    }
    return _clients[bridgeId] ??= HueBridgeClient(
      host: HueRemoteApi.host,
      applicationKey: link.applicationKey,
      isRemote: true,
      client: HueRemoteHttpClient(
        api: _api,
        tokens: link.tokens,
        client: _httpClient(),
        // Unless it was forgotten meanwhile.
        onRenewed: (tokens) async {
          if (_links.any((l) => l.applicationKey == link.applicationKey)) {
            await _keep(link.withTokens(tokens));
          }
        },
      ),
    );
  }

  /// Opens the Hue account's page, to reach [bridgeId] from anywhere.
  Future<void> connect(String bridgeId) async {
    final random = Random.secure();
    final state = _state =
        base64Url.encode([for (var i = 0; i < 24; i++) random.nextInt(256)]);
    _wanted = bridgeId;
    _set(RemoteStep.signingIn);
    var opened = false;
    try {
      opened = await _openBrowser(_api.authorizePage(state));
    } on Object catch (error) {
      noteProblem('Remote access', error);
    }
    if (!opened && _state == state) {
      _fail(RemoteProblem.noBrowser);
    }
  }

  /// The user came back without finishing, and says so.
  void cancel() {
    if (_step == RemoteStep.signingIn) {
      _state = null;
      _set(RemoteStep.idle);
    }
  }

  /// The page sent the user back with [answer]. False when nobody asked
  /// for it. True once the bridge can be reached.
  Future<bool> finish(Map<String, String> answer,
      {String deviceName = 'app'}) async {
    final wanted = _wanted;
    if (_state == null || answer['state'] != _state || wanted == null) {
      return false;
    }
    _state = null; // good for one time only
    final code = answer['code'];
    if (code == null) {
      _fail(RemoteProblem.refused);
      return false;
    }
    _set(RemoteStep.finishing);
    try {
      final link =
          await _api.open(await _api.tokensFor(code), deviceName: deviceName);
      if (link.bridgeId != wanted) {
        _fail(RemoteProblem.otherBridge);
        return false;
      }
      _clients.remove(wanted)?.close();
      await _keep(link);
      _set(RemoteStep.idle);
      return true;
    } on Object catch (error) {
      noteProblem('Remote access', error);
      _fail(RemoteProblem.failed);
      return false;
    }
  }

  /// What came of the last try to reach a bridge: null when it answered.
  void tried(Object? error) {
    final problem = switch (error) {
      null => null,
      RemoteAccessEndedException() ||
      UnauthorizedException() =>
        RemoteProblem.ended,
      _ => RemoteProblem.failed,
    };
    if (_step == RemoteStep.idle && problem != _problem) {
      _problem = problem;
      notifyListeners();
    }
  }

  /// Forgets the permission. (The user takes it back for good in their Hue
  /// account.)
  Future<void> disconnect(String bridgeId) async {
    _clients.remove(bridgeId)?.close();
    _links = [
      for (final link in _links)
        if (link.bridgeId != bridgeId) link,
    ];
    await _store.saveRemote(_links);
    _set(RemoteStep.idle);
  }

  Future<void> _keep(HueRemoteLink link) async {
    _links = [
      for (final other in _links)
        if (other.bridgeId != link.bridgeId) other,
      link,
    ];
    try {
      await _store.saveRemote(_links);
    } on Object catch (error) {
      // Good until the app closes; then the user signs in again.
      noteProblem('Remote access', error);
    }
  }

  void _set(RemoteStep step) {
    _step = step;
    _problem = null;
    notifyListeners();
  }

  void _fail(RemoteProblem problem) {
    _step = RemoteStep.idle;
    _problem = problem;
    notifyListeners();
  }
}
