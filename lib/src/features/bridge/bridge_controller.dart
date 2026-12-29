import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/hue/bridge_http_client.dart';
import '../../core/hue/entertainment/entertainment_session.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_discovery.dart';
import '../../core/hue/hue_exceptions.dart';
import '../../core/hue/hue_models.dart';
import '../../core/problems.dart';
import 'credential_store.dart';
import 'remote_access.dart';

enum BridgeStatus {
  /// Reading saved credentials.
  initializing,

  /// No bridge paired yet.
  unpaired,

  /// Waiting for the user to press the bridge's link button.
  pairing,

  /// Paired; [BridgeController.home] holds the latest snapshot.
  connected,

  /// Paired, but the bridge could not be reached or rejected us.
  unreachable,
}

/// Why the bridge is unreachable, or why pairing failed. The UI turns it
/// into a localised sentence.
enum BridgeProblem {
  /// Secure storage could not be read at launch; the pairing may be intact.
  storageUnavailable,

  /// The bridge accepted the app but the credentials could not be saved.
  storageWriteFailed,

  /// The link button was not pressed before the pairing timed out.
  linkButtonTimeout,

  /// The application key was rejected: pair again.
  unauthorized,

  /// Nothing we trust answered at the bridge's address.
  unreachable,

  /// Same bridge id, different TLS certificate from the pinned one.
  certificateMismatch,

  /// The bridge has no CLIP v2 API (old firmware or first-generation).
  unsupportedBridge,

  /// The bridge rate-limited us.
  bridgeBusy,

  other,
}

typedef BridgeClientFactory = HueBridgeClient Function(
  BridgeCertificatePin pin,
  String? applicationKey,
);

HueBridgeClient _defaultClientFactory(
  BridgeCertificatePin pin,
  String? applicationKey,
) {
  return HueBridgeClient(
    host: pin.host,
    client: createBridgeHttpClient(pin),
    applicationKey: applicationKey,
  );
}

/// Owns the connection to the user's Hue Bridge.
class BridgeController extends ChangeNotifier {
  BridgeController({
    required CredentialStore store,
    BridgeClientFactory clientFactory = _defaultClientFactory,
    BridgeDiscovery? discovery,
    this.remote,
    DateTime Function() now = DateTime.now,
  })  : _store = store,
        _now = now,
        _clientFactory = clientFactory,
        _discovery = discovery;

  final CredentialStore _store;
  final BridgeClientFactory _clientFactory;

  /// Used to find the bridge again when its IP address changes.
  final BridgeDiscovery? _discovery;
  bool _relocating = false;

  /// Reaches the bridge over the internet when the phone is not at home.
  final RemoteAccess? remote;
  final DateTime Function() _now;

  /// [remote]'s client while it is the one that works.
  HueBridgeClient? _away;
  DateTime? _lookedHome;

  /// How many times the bridge has answered at home.
  int _answeredAtHome = 0;

  /// An effect plays on the lamps, or is about to: whoever plays it is at
  /// home, and a bridge that takes its time is only busy.
  bool patient = false;

  BridgeStatus _status = BridgeStatus.initializing;
  HueCredentials? _credentials;
  HueBridgeClient? _client;

  /// Trust policy of [_client], consulted to tell a moved bridge from a
  /// changed certificate.
  BridgeCertificatePin? _pin;
  HueHome? _home;
  BridgeProblem? _problem;
  bool _pairingCancelled = false;
  var _others = <HueCredentials>[];

  BridgeStatus get status => _status;
  HueCredentials? get credentials => _credentials;
  HueHome? get home => _home;
  BridgeProblem? get problem => _problem;

  /// Client for the paired bridge, or null when not paired.
  HueBridgeClient? get client => _away ?? _client;

  /// Reached over the internet: the phone is not at home.
  bool get isAway => _away != null;

  /// The other bridges paired (a second home), to switch to.
  List<HueCredentials> get otherBridges => List.unmodifiable(_others);

  bool get isConnected => _status == BridgeStatus.connected;

  Future<void> initialize() async {
    HueCredentials? saved;
    await remote?.load();
    var allRead = true;
    try {
      _others = [...await _store.loadOthers()];
    } on Object {
      allRead = false;
      // The others can wait for the next launch.
    }
    try {
      saved = await _store.load();
    } on CredentialStoreException {
      // Storage is unavailable right now; keep the pairing and let the user
      // retry instead of showing the app as unpaired.
      _problem = BridgeProblem.storageUnavailable;
      _setStatus(BridgeStatus.unreachable);
      return;
    } on Object {
      // Never leave the app on the loading state because storage failed.
      saved = null;
      allRead = false;
    }
    if (allRead) {
      await remote?.keepOnly({
        if (saved != null) saved.bridge.id,
        for (final other in _others) other.bridge.id,
      });
    }
    if (saved == null) {
      _setStatus(BridgeStatus.unpaired);
      return;
    }
    _useCredentials(saved);
    await refresh();
  }

  /// Confirms that [host] is a Hue Bridge; used for manual entry.
  Future<HueBridgeInfo> probe(String host) async {
    final client = _clientFactory(
      BridgeCertificatePin(host: host.trim().toLowerCase()),
      null,
    );
    try {
      return await client.fetchInfo();
    } finally {
      client.close();
    }
  }

  /// Polls the bridge until the link button is pressed, [timeout] passes or
  /// [cancelPairing] is called. Returns true when paired.
  Future<bool> pair(
    HueBridgeInfo bridge, {
    Duration timeout = const Duration(seconds: 30),
    Duration interval = const Duration(seconds: 1),
  }) async {
    if (_status == BridgeStatus.pairing) {
      return false; // already pairing (e.g. a double tap)
    }
    final previousStatus = _status;
    _pairingCancelled = false;
    _problem = null;
    _setStatus(BridgeStatus.pairing);

    final pin = BridgeCertificatePin(host: bridge.host, bridgeId: bridge.id);
    final client = _clientFactory(pin, null);
    final deadline = DateTime.now().add(timeout);
    var unanswered = 0;

    while (!_pairingCancelled && DateTime.now().isBefore(deadline)) {
      try {
        final keys = await client.pair(deviceName: deviceName());
        final credentials = HueCredentials(
          bridge: bridge,
          applicationKey: keys.applicationKey,
          clientKey: keys.clientKey,
          certificateFingerprint: pin.fingerprint,
        );
        try {
          await _store.save(credentials);
        } on Object {
          _problem = BridgeProblem.storageWriteFailed;
          break;
        }
        client.close();
        // A second bridge: the first one is kept, to switch back to.
        await _keepOthers([
          if (_credentials case final previous?) previous,
          ..._others,
        ], without: credentials.bridge.id);
        _useCredentials(credentials);
        // Leave the pairing state so refresh() (which ignores refreshes
        // while pairing) can report connected/unreachable.
        _status = BridgeStatus.initializing;
        await refresh();
        return true;
      } on LinkButtonNotPressedException {
        unanswered = 0;
        await Future<void>.delayed(interval);
      } on Object catch (error) {
        // An answer lost on the way is no reason to give up while someone
        // is walking to the bridge.
        if (++unanswered < 3 &&
            (error is BridgeBusyException ||
                error is! TlsException && _isNetworkError(error, pin))) {
          await Future<void>.delayed(interval);
          continue;
        }
        noteProblem('Pairing', error);
        _problem = _classify(error, pin);
        break;
      }
    }
    client.close();

    if (_pairingCancelled) {
      _problem = null;
    } else {
      _problem ??= BridgeProblem.linkButtonTimeout;
    }
    _setStatus(_credentials == null ? BridgeStatus.unpaired : previousStatus);
    return false;
  }

  void cancelPairing() => _pairingCancelled = true;

  /// Reloads lights, rooms and zones. If the bridge cannot be reached at
  /// its saved address (routers hand out new ones), looks for it on the
  /// network by id and retries at the new address; or goes through
  /// [remote]. Away from home, [lookHome] asks at home again at once
  /// instead of now and then.
  Future<void> refresh({bool lookHome = false}) async {
    final client = _client;
    final pin = _pin;
    if (client == null) {
      if (_credentials == null && _status == BridgeStatus.unreachable) {
        // Storage was unavailable at launch: try loading again.
        return initialize();
      }
      return;
    }
    if (_status == BridgeStatus.pairing) {
      return; // pair() reloads when it is done
    }
    final id = _credentials?.bridge.id;
    final reachable = remote?.reaches(id) ?? false;
    if (reachable &&
        isAway &&
        !lookHome &&
        _now().difference(_lookedHome ?? DateTime(2000)) < _lookHomeEvery &&
        await _reachFromAway(client)) {
      return;
    }
    pin?.reset();
    _lookedHome = _now();
    final asked = client.fetchHome();
    try {
      _atHome(client,
          await (reachable && !patient ? asked.timeout(_homeAnswers) : asked));
    } on Object catch (error) {
      if (_client != client) {
        return;
      }
      if (_isNetworkError(error, pin)) {
        if (error is TimeoutException) {
          // Perhaps only slow: at home after all as soon as it answers.
          unawaited(asked.then((home) => _atHome(client, home),
              onError: (Object _) {}));
        }
        if (reachable && await _reachFromAway(client)) {
          // Or at home, with the bridge at a new address.
          unawaited(_relocate().then((moved) => moved ? refresh() : null));
          return;
        }
        _away = null;
        if (await _relocate()) {
          return refresh();
        }
      }
      if (_client != client) {
        return;
      }
      noteProblem('Bridge', error);
      _problem = _classify(error, pin);
      _setStatus(BridgeStatus.unreachable);
    }
  }

  /// [client], the bridge at home, answered with [home].
  void _atHome(HueBridgeClient client, HueHome home) {
    if (_client != client) {
      return; // forgotten or re-paired meanwhile
    }
    _answeredAtHome++;
    _away = null;
    _home = home;
    _problem = null;
    _setStatus(BridgeStatus.connected);
  }

  /// Away from home, how often to see whether the bridge is near again.
  static const _lookHomeEvery = Duration(minutes: 1);

  /// How long the bridge may take at home before trying from away.
  static const _homeAnswers = Duration(seconds: 3);

  /// Loads the home over the internet; false when that fails too.
  Future<bool> _reachFromAway(HueBridgeClient local) async {
    final id = _credentials?.bridge.id;
    final client = id == null ? null : remote?.clientFor(id);
    if (client == null) {
      return false;
    }
    final before = _answeredAtHome;
    try {
      final home = await client.fetchHome();
      if (_client != local || _answeredAtHome != before) {
        // Forgotten or re-paired meanwhile, or near after all: not ours to
        // say.
        return true;
      }
      _away = client;
      _home = home;
      _problem = null;
      remote?.tried(null);
      _setStatus(BridgeStatus.connected);
      return true;
    } on Object catch (error) {
      noteProblem('Remote access', error);
      remote?.tried(error);
      return false;
    }
  }

  /// Finds the paired bridge at a new address. Returns true when the
  /// address changed and the client now points at it.
  Future<bool> _relocate() async {
    final discovery = _discovery;
    final credentials = _credentials;
    if (discovery == null || credentials == null || _relocating) {
      return false;
    }
    _relocating = true;
    try {
      final found = await discovery
          .discover(timeout: const Duration(seconds: 4))
          .cast<HueBridgeInfo?>()
          .firstWhere(
            (bridge) =>
                bridge?.id == credentials.bridge.id &&
                bridge?.host != credentials.bridge.host,
            orElse: () => null,
          )
          .timeout(const Duration(seconds: 6), onTimeout: () => null);
      if (found == null) {
        return false;
      }
      final moved = credentials.copyWith(
        bridge: HueBridgeInfo(
          id: credentials.bridge.id,
          host: found.host,
          name: found.name ?? credentials.bridge.name,
        ),
      );
      // Forgotten or re-paired while searching: never write the old key
      // back.
      if (!identical(_credentials, credentials)) {
        return false;
      }
      await _store.save(moved);
      if (!identical(_credentials, credentials)) {
        return false;
      }
      _useCredentials(moved);
      return true;
    } on Object {
      return false;
    } finally {
      _relocating = false;
    }
  }

  /// Failures that mean "nothing we trust answered at that address": worth
  /// looking for the bridge elsewhere. A certificate that differs from the
  /// pinned one for the same bridge id is not one of them.
  static bool _isNetworkError(Object error, BridgeCertificatePin? pin) {
    if (error is HandshakeException || error is TlsException) {
      return pin?.mismatch != CertificateMismatch.differentCertificate;
    }
    return error is TimeoutException ||
        error is SocketException ||
        error is HttpException ||
        error is http.ClientException;
  }

  /// Starts streaming to [area]. The returned output releases the area
  /// when closed.
  Future<EntertainmentLightOutput> openEntertainment(
    HueEntertainmentArea area,
  ) async {
    final client = _client;
    final credentials = _credentials;
    if (client == null || credentials == null) {
      throw const HueException('No bridge connected.');
    }
    final session = await EntertainmentSession.open(
      client: client,
      credentials: credentials,
      area: area,
    );
    return EntertainmentLightOutput(session);
  }

  /// Creates an area (when [areaId] is null) or replaces an existing one,
  /// then reloads. Returns the area id.
  Future<String> saveEntertainmentArea(
    HueEntertainmentAreaDraft draft, {
    String? areaId,
  }) async {
    final client = _requireClient();
    final id = areaId ?? await client.createEntertainmentArea(draft);
    if (areaId != null) {
      await client.updateEntertainmentArea(areaId, draft);
    }
    await refresh();
    return id;
  }

  Future<void> deleteEntertainmentArea(String areaId) async {
    await _requireClient().deleteEntertainmentArea(areaId);
    await refresh();
  }

  HueBridgeClient _requireClient() {
    final client = this.client;
    if (client == null) {
      throw const HueException('No bridge connected.');
    }
    return client;
  }

  /// Uses the other bridge [bridgeId] (paired before) instead of this one,
  /// which is kept to switch back to.
  Future<void> switchTo(String bridgeId) async {
    final chosen = _others.where((c) => c.bridge.id == bridgeId).firstOrNull;
    if (chosen == null || _status == BridgeStatus.pairing) {
      return;
    }
    await _store.save(chosen);
    await _keepOthers([
      if (_credentials case final current?) current,
      ..._others,
    ], without: bridgeId);
    _useCredentials(chosen);
    _home = null;
    _problem = null;
    _setStatus(BridgeStatus.initializing);
    await refresh();
  }

  /// No longer reaches [bridgeId] over the internet, nor finishes signing
  /// in for it.
  Future<void> disconnectRemote(String? bridgeId) async {
    if (bridgeId == null) {
      return;
    }
    await remote?.disconnect(bridgeId);
    if (_credentials?.bridge.id == bridgeId &&
        isAway &&
        !(remote?.reaches(bridgeId) ?? false)) {
      _away = null;
      _setStatus(BridgeStatus.unreachable);
    }
  }

  Future<void> _keepOthers(List<HueCredentials> others,
      {required String without}) async {
    final seen = <String>{without};
    _others = [
      for (final c in others)
        if (seen.add(c.bridge.id)) c,
    ];
    try {
      await _store.saveOthers(_others);
    } on Object {
      // Kept for this session; paired again after a restart at worst.
    }
  }

  /// Forgets the bridge in use; another one paired before takes its place.
  Future<void> forget() async {
    final forgotten = _credentials?.bridge.id;
    final next = _others.firstOrNull;
    if (next != null) {
      await _store.save(next);
      await _keepOthers(_others, without: next.bridge.id);
      _useCredentials(next);
      _home = null;
      _problem = null;
      _setStatus(BridgeStatus.initializing);
      await disconnectRemote(forgotten);
      await refresh();
      return;
    }
    await _store.clear();
    _credentials = null;
    _client?.close();
    _client = null;
    _away = null;
    _pin = null;
    _home = null;
    _problem = null;
    _setStatus(BridgeStatus.unpaired);
    await disconnectRemote(forgotten);
  }

  void _useCredentials(HueCredentials credentials) {
    _credentials = credentials;
    final pin = BridgeCertificatePin(
      host: credentials.bridge.host,
      bridgeId: credentials.bridge.id,
      fingerprint: credentials.certificateFingerprint,
    );
    _client?.close();
    _away = null;
    _pin = pin;
    _client = _clientFactory(pin, credentials.applicationKey);
  }

  void _setStatus(BridgeStatus status) {
    _status = status;
    notifyListeners();
  }

  /// The phone's kind, to name the app on the bridge.
  static String deviceName() {
    try {
      return Platform.operatingSystem;
    } on Object {
      return 'app';
    }
  }

  static BridgeProblem _classify(Object error, BridgeCertificatePin? pin) {
    if (error is CertificateMismatchException ||
        pin?.mismatch == CertificateMismatch.differentCertificate) {
      return BridgeProblem.certificateMismatch;
    }
    if (error is UnauthorizedException) {
      return BridgeProblem.unauthorized;
    }
    if (error is UnsupportedBridgeException) {
      return BridgeProblem.unsupportedBridge;
    }
    if (error is HueException) {
      return error.statusCode == 429
          ? BridgeProblem.bridgeBusy
          : BridgeProblem.other;
    }
    if (error is TimeoutException ||
        error is SocketException ||
        error is HttpException ||
        error is TlsException ||
        error is http.ClientException) {
      // A different device at the address, a reboot mid-handshake, a
      // closed connection: all look like "not there" to the user.
      return BridgeProblem.unreachable;
    }
    return BridgeProblem.other;
  }
}
