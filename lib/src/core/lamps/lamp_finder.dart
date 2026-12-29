import 'dart:async';
import 'dart:io';

import '../net/home_page_server.dart';
import '../net/nsd_services.dart';
import 'lamp.dart';
import 'lifx.dart';
import 'nanoleaf.dart';
import 'udp_talk.dart';
import 'wiz.dart';

/// Looks for the lamps of the other makers on the home network.
abstract interface class LampFinder {
  /// Each lamp once, as it answers; closes after [timeout].
  Stream<Lamp> find({Duration timeout = const Duration(seconds: 5)});
}

class NoLampFinder implements LampFinder {
  const NoLampFinder();

  @override
  Stream<Lamp> find({Duration timeout = const Duration(seconds: 5)}) =>
      const Stream.empty();
}

/// Asks every address of the home network in turn: an iPhone does not let
/// an app call to all of them at once without a permit from Apple.
/// (Nanoleaf is found by the phone's own service browser.)
class NetworkLampFinder implements LampFinder {
  const NetworkLampFinder({
    this.addresses = addressesAround,
    this.services = servicesOf,
    this.pause = const Duration(milliseconds: 20),
  });

  final Future<List<String>> Function() addresses;
  final Stream<NetworkService> Function(String type, {Duration timeout})
      services;

  /// Between one handful of addresses and the next: a phone drops what it
  /// is given all at once.
  final Duration pause;

  static const _handful = 16;

  /// The addresses of the home network as most routers give them out: those
  /// that differ from the phone's in the last number.
  static Future<List<String>> addressesAround() async {
    final own = await HomePageServer.lanAddress();
    return own == null ? const [] : neighboursOf(own);
  }

  static List<String> neighboursOf(InternetAddress own) {
    final parts = own.address.split('.');
    final start = parts.take(3).join('.');
    return [
      for (var i = 1; i < 255; i++)
        if ('$i' != parts.last) '$start.$i',
    ];
  }

  @override
  Stream<Lamp> find({Duration timeout = const Duration(seconds: 5)}) {
    final talk = UdpTalk();
    final seen = <String>{};
    late final StreamController<Lamp> found;
    StreamSubscription<Datagram>? hearing;
    StreamSubscription<NetworkService>? browsing;
    Timer? end;
    var over = false;

    void add(Lamp? lamp) {
      if (lamp != null && !over && seen.add(lamp.id)) {
        found.add(lamp);
      }
    }

    Future<void> finish() async {
      if (over) {
        return;
      }
      over = true;
      end?.cancel();
      await hearing?.cancel();
      talk.close();
      // Closing the browser may take a while: nobody waits for it.
      unawaited(browsing?.cancel());
      unawaited(found.close());
    }

    final asked = <String>{};
    Future<void> meetLifx(String host, LifxMessage message, int port) async {
      final serial = message.serial;
      if (!asked.add(serial)) {
        return;
      }
      final lamp = Lamp(
        brand: LampBrand.lifx,
        serial: serial,
        host: host,
        port: port,
        name: '${LampBrand.lifx.label} ${serial.substring(8).toUpperCase()}',
      );
      try {
        final label = (await LifxLink(lamp, talk).look()).label;
        add(label.isEmpty ? lamp : lamp.named(label));
      } on Object {
        // It has gone again, or it is a LIFX switch with no light: a later
        // answer tries once more.
        asked.remove(serial);
      }
    }

    void hear(Datagram datagram) {
      final host = datagram.address.address;
      final message = LifxMessage.read(datagram.data);
      if (message == null) {
        add(Wiz.lampOf(host, datagram.data));
      } else if (Lifx.readService(message) case final port?) {
        unawaited(meetLifx(host, message, port));
      }
    }

    Future<void> ask() async {
      final hosts = await addresses();
      final wiz = Wiz.message('getSystemConfig');
      final lifx =
          const LifxMessage(Lifx.getService, source: Lifx.source).bytes;
      // Three times over: packets get lost, and on an iPhone the first
      // round waits for the user to let the app on the network.
      for (var round = 0; round < 3 && !over; round++) {
        for (final (i, host) in hosts.indexed) {
          if (over) {
            return;
          }
          try {
            await talk.tell(host, Wiz.port, wiz);
            await talk.tell(host, Lifx.port, lifx);
          } on Object {
            // Not let on the network yet, or nobody at that address.
          }
          if (i % _handful == _handful - 1) {
            await Future<void>.delayed(pause);
          }
        }
        if (!over) {
          await Future<void>.delayed(timeout * 0.2);
        }
      }
    }

    found = StreamController<Lamp>(
      onListen: () {
        end = Timer(timeout, finish);
        hearing = talk.heard.listen(hear);
        browsing = services(Nanoleaf.service, timeout: timeout).listen(
            (service) => add(Nanoleaf.lampOf(service)),
            onError: (Object _) {});
        unawaited(ask());
      },
      onCancel: finish,
    );
    return found.stream;
  }
}
