import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:nsd/nsd.dart' as nsd;

/// A service found on the home network.
typedef NetworkService = ({
  String? name,
  String host,
  int? port,
  Map<String, String> about,
});

/// Bonjour / NSD discovery of [type], with the platform's own service
/// browser (no raw multicast sockets, so no special iOS entitlement).
/// Gives each service as it is found and closes after [timeout]; nothing
/// where the platform has no browser.
Stream<NetworkService> servicesOf(
  String type, {
  Duration timeout = const Duration(seconds: 5),
}) async* {
  final nsd.Discovery discovery;
  try {
    discovery = await nsd.startDiscovery(
      type,
      ipLookupType: nsd.IpLookupType.v4,
    );
  } on Object {
    // Unavailable (tests, an unsupported platform): nothing is found.
    return;
  }

  final found = StreamController<NetworkService>();
  void onService(nsd.Service service, nsd.ServiceStatus status) {
    if (status != nsd.ServiceStatus.found || found.isClosed) {
      return;
    }
    // Never throw inside the plugin's callback.
    try {
      if (_read(service) case final read?) {
        found.add(read);
      }
    } on Object {
      // A malformed advertisement.
    }
  }

  discovery.addServiceListener(onService);
  for (final service in discovery.services) {
    onService(service, nsd.ServiceStatus.found);
  }
  final timer = Timer(timeout, found.close);
  try {
    yield* found.stream;
  } finally {
    timer.cancel();
    discovery.removeServiceListener(onService);
    await nsd.stopDiscovery(discovery);
  }
}

NetworkService? _read(nsd.Service service) {
  final address = service.addresses
      ?.where((a) => a.type == InternetAddressType.IPv4)
      .firstOrNull;
  final host = address?.address ?? service.host;
  if (host == null) {
    return null;
  }
  return (
    name: service.name,
    host: host,
    port: service.port,
    about: {
      for (final MapEntry(:key, :value) in (service.txt ?? const {}).entries)
        if (value != null) key: utf8.decode(value, allowMalformed: true),
    },
  );
}
