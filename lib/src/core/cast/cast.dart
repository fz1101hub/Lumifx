import '../net/nsd_services.dart';

/// A television (or a stick on one) that takes pictures sent with Google
/// Cast.
class CastDevice {
  const CastDevice({
    required this.id,
    required this.name,
    required this.host,
    this.port = 8009,
  });

  final String id;

  /// As its owner named it: "Living room TV".
  final String name;
  final String host;
  final int port;
}

/// Finds them on the home network.
abstract interface class CastDiscovery {
  /// Gives each once as it is found, and closes after a few seconds.
  Stream<CastDevice> discover();
}

class NoCastDiscovery implements CastDiscovery {
  const NoCastDiscovery();

  @override
  Stream<CastDevice> discover() => const Stream.empty();
}

class NsdCastDiscovery implements CastDiscovery {
  const NsdCastDiscovery();

  @override
  Stream<CastDevice> discover() async* {
    final seen = <String>{};
    await for (final service in servicesOf('_googlecast._tcp')) {
      final device = deviceOf(service);
      if (device != null && seen.add(device.id)) {
        yield device;
      }
    }
  }

  /// Null for a loudspeaker, which has nowhere to show a picture.
  static CastDevice? deviceOf(NetworkService service) {
    final about = service.about;
    // Its abilities, one bit each: the first is a screen.
    final abilities = int.tryParse(about['ca'] ?? '');
    if (abilities != null && abilities & 1 == 0) {
      return null;
    }
    return CastDevice(
      id: about['id'] ?? service.host,
      name: about['fn'] ?? about['md'] ?? service.name ?? service.host,
      host: service.host,
      port: service.port ?? 8009,
    );
  }
}
