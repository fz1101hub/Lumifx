import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../net/nsd_services.dart';
import 'hue_models.dart';

/// Finds Hue Bridges on the local network.
abstract interface class BridgeDiscovery {
  /// Emits each bridge once as it is found, and closes after [timeout].
  Stream<HueBridgeInfo> discover({Duration timeout});
}

/// Bonjour / NSD discovery of `_hue._tcp`, using the platform's native
/// service browser (no raw multicast sockets, so no special iOS entitlement).
class MdnsBridgeDiscovery implements BridgeDiscovery {
  const MdnsBridgeDiscovery();

  @override
  Stream<HueBridgeInfo> discover({
    Duration timeout = const Duration(seconds: 5),
  }) async* {
    final seen = <String>{};
    await for (final service in servicesOf('_hue._tcp', timeout: timeout)) {
      final bridge = _toBridge(service);
      if (bridge != null && seen.add(bridge.id)) {
        yield bridge;
      }
    }
  }

  static HueBridgeInfo? _toBridge(NetworkService service) {
    final id = service.about['bridgeid']?.trim().toLowerCase();
    if (id == null || !HueBridgeInfo.isValidId(id)) {
      return null;
    }
    return HueBridgeInfo(id: id, host: service.host, name: service.name);
  }
}

/// Philips' discovery endpoint, which lists bridges that registered from
/// the same public IP. Rate limited, so used as a complement to mDNS.
class CloudBridgeDiscovery implements BridgeDiscovery {
  CloudBridgeDiscovery({http.Client? client}) : _client = client;

  static final endpoint = Uri.https('discovery.meethue.com', '/');

  final http.Client? _client;

  @override
  Stream<HueBridgeInfo> discover({
    Duration timeout = const Duration(seconds: 5),
  }) async* {
    final client = _client ?? http.Client();
    try {
      final response = await client.get(endpoint).timeout(timeout);
      if (response.statusCode != 200) {
        return;
      }
      final body = jsonDecode(response.body);
      if (body is! List) {
        return;
      }
      for (final entry in body.whereType<Map<String, Object?>>()) {
        final id = entry['id'];
        final host = entry['internalipaddress'];
        if (id is String &&
            host is String &&
            HueBridgeInfo.isValidId(id.toLowerCase())) {
          yield HueBridgeInfo(id: id.toLowerCase(), host: host);
        }
      }
    } on Object {
      // Offline or rate limited: mDNS and manual entry still work.
      return;
    } finally {
      if (_client == null) {
        client.close();
      }
    }
  }
}

/// Runs several discovery strategies at once, the most trusted first: what
/// one of them says of a bridge gives way to what one before it says. The
/// cloud may still have the address the bridge had last week, and answer
/// before the bridge itself does.
class CompositeBridgeDiscovery implements BridgeDiscovery {
  const CompositeBridgeDiscovery(this.strategies);

  final List<BridgeDiscovery> strategies;

  @override
  Stream<HueBridgeInfo> discover({
    Duration timeout = const Duration(seconds: 5),
  }) {
    final seen = <String, ({int rank, String host})>{};
    final subscriptions = <StreamSubscription<HueBridgeInfo>>[];
    late final StreamController<HueBridgeInfo> controller;
    var pending = strategies.length;
    void done() {
      if (--pending == 0 && !controller.isClosed) {
        controller.close();
      }
    }

    controller = StreamController<HueBridgeInfo>(
      // Cancelling the composite stops the strategies too, so the mDNS
      // browse does not keep running after the setup screen is left.
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    if (pending == 0) {
      controller.close();
    }
    for (final (rank, strategy) in strategies.indexed) {
      final Stream<HueBridgeInfo> stream;
      try {
        stream = strategy.discover(timeout: timeout);
      } on Object {
        done();
        continue;
      }
      subscriptions.add(stream.listen(
        (bridge) {
          final known = seen[bridge.id];
          if (controller.isClosed ||
              known != null &&
                  (known.rank < rank || known.host == bridge.host)) {
            return;
          }
          seen[bridge.id] = (rank: rank, host: bridge.host);
          controller.add(bridge);
        },
        onError: (Object _) {},
        onDone: done,
      ));
    }
    return controller.stream;
  }
}
