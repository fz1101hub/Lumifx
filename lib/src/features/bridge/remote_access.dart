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

  /// The phone could not erase the permission.
  notErased,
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

  /// How long the user may take on the page.
  static const _patience = Duration(hours: 1);

  Future<void>? _loading;
  bool _loaded = false;
  Future<void>? _recalling;

  /// The sign-in finished last had begun before the app was closed: the
  /// screen that asked for it is gone.
  bool get resumed => _resumed;
  bool _resumed = false;
  bool _recalled = false;

  /// This build was registered with Philips Hue.
  bool get isAvailable => app.isConfigured;
  RemoteStep get step => _step;
  RemoteProblem? get problem => _problem;

  bool reaches(String? bridgeId) =>
      isAvailable && _links.any((l) => l.bridgeId == bridgeId);

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    if (!isAvailable) {
      return;
    }
    try {
      _links = [...await _store.loadRemote()];
      notifyListeners();
      _loaded = true;
    } on Object catch (error) {
      noteProblem('Remote access', error);
      _loading = null; // asked again next time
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
    _recalled = false;
    _recalling = Future.value(); // nothing older counts any more
    _set(RemoteStep.signingIn);
    // The phone may close the app while the page is open.
    await _note((
      state: state,
      bridgeId: bridgeId,
      until: _now().add(_patience),
    ));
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
      unawaited(_note(null));
    }
  }

  Future<void> _note(HueSignIn? signIn) async {
    try {
      await _store.saveSignIn(signIn);
    } on Object catch (error) {
      // Good for as long as the app is open.
      noteProblem('Remote access', error);
    }
  }

  /// The sign-in begun before the app was closed, if any.
  Future<void> _recall() async {
    try {
      final begun = await _store.loadSignIn();
      if (begun != null && _state == null && _now().isBefore(begun.until)) {
        _state = begun.state;
        _wanted = begun.bridgeId;
        _recalled = true;
      }
    } on Object catch (error) {
      noteProblem('Remote access', error);
    }
  }

  /// The page sent the user back with [answer]. False when nobody asked
  /// for it. True once the bridge can be reached.
  Future<bool> finish(Map<String, String> answer,
      {String deviceName = 'app'}) async {
    if (!isAvailable) {
      return false;
    }
    _resumed = false;
    if (_state == null) {
      await (_recalling ??= _recall());
    }
    final wanted = _wanted;
    if (_state == null || answer['state'] != _state || wanted == null) {
      return false;
    }
    _state = null; // good for one time only
    _resumed = _recalled;
    _recalled = false;
    await _note(null);
    if (!_loaded) {
      await load();
    }
    final code = answer['code'];
    if (code == null) {
      _fail(RemoteProblem.refused);
      return false;
    }
    _set(RemoteStep.finishing);
    try {
      final link =
          await _api.open(await _api.tokensFor(code), deviceName: deviceName);
      if (_wanted != wanted) {
        return false; // forgotten meanwhile
      }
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
      if (_wanted == wanted) {
        _fail(RemoteProblem.failed);
      }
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

  /// Forgets the permission, or the one about to be given. (The user takes
  /// it back for good in their Hue account.) Still there, and
  /// [RemoteProblem.notErased], when the phone could not erase it.
  Future<void> disconnect(String bridgeId) async {
    if (_wanted == bridgeId) {
      _state = null;
      _wanted = null;
      _set(RemoteStep.idle);
    }
    await _note(null);
    if (!_links.any((l) => l.bridgeId == bridgeId)) {
      return;
    }
    if (await _erase((link) => link.bridgeId == bridgeId)) {
      _set(RemoteStep.idle);
    } else {
      _fail(RemoteProblem.notErased);
    }
  }

  /// Forgets the permissions of bridges other than [bridgeIds]: those of a
  /// bridge forgotten while the phone could not erase them.
  Future<void> keepOnly(Set<String> bridgeIds) async {
    if (_links.any((l) => !bridgeIds.contains(l.bridgeId))) {
      await _erase((link) => !bridgeIds.contains(link.bridgeId));
    }
  }

  Future<bool> _erase(bool Function(HueRemoteLink link) gone) async {
    final erased = [..._links.where(gone)];
    // At once here: a renewal under way must not bring them back.
    _links = [..._links.where((link) => !gone(link))];
    for (var attempt = 0;; attempt++) {
      try {
        await _store.saveRemote(_links);
      } on Object catch (error) {
        noteProblem('Remote access', error);
        if (attempt == 2) {
          _links = [..._links, ...erased];
          return false;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
        continue;
      }
      for (final id in [..._clients.keys]) {
        if (!_links.any((l) => l.bridgeId == id)) {
          _clients.remove(id)?.close();
        }
      }
      return true;
    }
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
