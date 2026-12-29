import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:lumifx/src/core/lamps/lamp_finder.dart';
import 'package:lumifx/src/core/lamps/lifx.dart';
import 'package:lumifx/src/core/lamps/nanoleaf.dart';
import 'package:lumifx/src/core/lamps/wiz.dart';
import 'package:lumifx/src/core/net/nsd_services.dart';

/// Lamps of other makers on this computer, each at an address of its own
/// (127.x.y.z), where they listen on their makers' ports.
abstract class _UdpLamp {
  _UdpLamp(this.host);

  final String host;
  late RawDatagramSocket _socket;

  /// Switched off at the wall: it hears nothing.
  bool unplugged = false;

  int get _port;

  void _onPacket(Uint8List data, void Function(List<int> answer) answer);

  Future<void> plug() async {
    _socket = await RawDatagramSocket.bind(InternetAddress(host), _port);
    _socket.listen((event) {
      if (event != RawSocketEvent.read) {
        return;
      }
      for (var d = _socket.receive(); d != null; d = _socket.receive()) {
        final from = d;
        if (!unplugged) {
          _onPacket(from.data,
              (answer) => _socket.send(answer, from.address, from.port));
        }
      }
    });
  }

  void close() => _socket.close();
}

class FakeWizLamp extends _UdpLamp {
  FakeWizLamp(
    super.host, {
    this.mac = 'a8bb50000001',
    this.module = 'ESP01_SHRGB_03',
    this.key,
  });

  final String mac;
  final String module;

  /// The newest ones take only commands signed with it.
  final String? key;

  Map<String, Object?> pilot = {'state': true, 'temp': 2700, 'dimming': 40};

  /// Every command it took.
  final taken = <Map<String, Object?>>[];

  @override
  int get _port => Wiz.port;

  @override
  void _onPacket(Uint8List data, void Function(List<int>) answer) {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(data));
    } on FormatException {
      return;
    }
    final message = (json! as Map).cast<String, Object?>();
    final method = message['method'];
    void say(String part, Object value) => answer(
        utf8.encode(jsonEncode({'method': method, 'env': 'pro', part: value})));
    switch (method) {
      case 'getSystemConfig':
        say('result', {'mac': mac, 'moduleName': module});
      case 'getPilot':
        say('result', {'mac': mac, 'rssi': -50, ...pilot});
      case 'setPilot':
        final params = (message['params']! as Map).cast<String, Object?>();
        if (key case final key?) {
          if (params['sigTs'] == null) {
            return say('error', {'code': -32602, 'message': 'Invalid params'});
          }
          final mac = Hmac(sha256, Wiz.bytesOfKey(key)!)
              .convert(utf8.encode(jsonEncode(params)));
          if (message['hmac'] != base64Encode(mac.bytes)) {
            return say('error', {'code': -32605, 'message': 'Security error'});
          }
        }
        params.remove('sigTs');
        taken.add(params);
        // A colour takes the place of a white, and the other way round.
        final coloured =
            params.keys.any(const {'r', 'temp', 'sceneId'}.contains);
        pilot = {
          if (!coloured) ...pilot,
          'state': pilot['state'],
          'dimming': pilot['dimming'],
          ...params,
        };
        say('result', {'success': true});
    }
  }
}

class FakeLifxLamp extends _UdpLamp {
  FakeLifxLamp(super.host,
      {this.serial = 'd073d5000001', this.label = 'Desk', this.on = true});

  final String serial;
  final String label;
  bool on;
  Hsbk color = (hue: 100, saturation: 200, brightness: 30000, kelvin: 3000);

  /// What it was told, in order: "color" and "on" or "off".
  final taken = <String>[];

  @override
  int get _port => Lifx.port;

  @override
  void _onPacket(Uint8List data, void Function(List<int>) answer) {
    final message = LifxMessage.read(data);
    if (message == null ||
        message.serial != '000000000000' && message.serial != serial) {
      return;
    }
    void say(int type, [List<int> payload = const []]) => answer(LifxMessage(
          type,
          serial: serial,
          source: message.source,
          sequence: message.sequence,
          payload: payload,
        ).bytes);
    final view = ByteData.sublistView(Uint8List.fromList(message.payload));
    switch (message.type) {
      case Lifx.getService:
        final service = ByteData(5)
          ..setUint8(0, 1)
          ..setUint32(1, Lifx.port, Endian.little);
        say(Lifx.stateService, service.buffer.asUint8List());
      case Lifx.getColor:
        final state = ByteData(52)
          ..setUint16(0, color.hue, Endian.little)
          ..setUint16(2, color.saturation, Endian.little)
          ..setUint16(4, color.brightness, Endian.little)
          ..setUint16(6, color.kelvin, Endian.little)
          ..setUint16(10, on ? 65535 : 0, Endian.little);
        say(Lifx.lightState,
            state.buffer.asUint8List()..setAll(12, utf8.encode(label)));
      case Lifx.setColor:
        color = (
          hue: view.getUint16(1, Endian.little),
          saturation: view.getUint16(3, Endian.little),
          brightness: view.getUint16(5, Endian.little),
          kelvin: view.getUint16(7, Endian.little),
        );
        taken.add('color');
        say(Lifx.acknowledgement);
      case Lifx.setLightPower:
        on = view.getUint16(0, Endian.little) > 0;
        taken.add(on ? 'on' : 'off');
        say(Lifx.acknowledgement);
    }
  }
}

/// Three Nanoleaf panels and their controller, which does not light up.
class FakePanels {
  FakePanels(this.host);

  final String host;
  late HttpServer _server;
  late RawDatagramSocket _stream;

  /// The power button has been held: a key is given.
  bool held = false;
  static const token = 'tok/en';

  final state = <String, Object?>{
    'on': {'value': true},
    'brightness': {'value': 60},
    'hue': {'value': 0},
    'sat': {'value': 0},
    'ct': {'value': 4000},
    'colorMode': 'effect',
  };
  String effect = 'Northern Lights';

  /// The last colour streamed to each panel.
  final colours = <int, List<int>>{};
  int packets = 0;

  NetworkService get service => (
        name: 'Shapes 1A2B',
        host: host,
        port: Nanoleaf.port,
        about: const {'id': 'AA:BB:CC', 'md': 'NL42'},
      );

  Future<void> plug() async {
    _server = await HttpServer.bind(InternetAddress(host), Nanoleaf.port);
    _server.listen(_onRequest);
    _stream = await RawDatagramSocket.bind(
        InternetAddress(host), Nanoleaf.streamPort);
    _stream.listen((_) {
      for (var d = _stream.receive(); d != null; d = _stream.receive()) {
        final view = ByteData.sublistView(d.data);
        packets++;
        for (var i = 0; i < view.getUint16(0); i++) {
          final at = 2 + i * 8;
          colours[view.getUint16(at)] = d.data.sublist(at + 2, at + 5);
        }
      }
    });
  }

  Future<void> _onRequest(HttpRequest request) async {
    final body = await utf8.decodeStream(request);
    final path = request.uri.pathSegments;
    final response = request.response;
    Object? answer;
    if (request.method == 'POST' && request.uri.path == '/api/v1/new') {
      if (held) {
        answer = {'auth_token': token};
      } else {
        response.statusCode = 403;
      }
    } else if (path.length < 3 || path[2] != token) {
      response.statusCode = 401;
    } else if (request.method == 'GET' && path.last == 'select') {
      answer = effect;
    } else if (request.method == 'GET') {
      answer = {
        'name': 'Shapes 1A2B',
        'state': state,
        'effects': {'select': effect},
        'panelLayout': {
          'layout': {
            'positionData': [
              {'panelId': 0, 'x': 0, 'y': 0, 'shapeType': 12},
              {'panelId': 30, 'x': 200, 'y': 0, 'shapeType': 7},
              {'panelId': 10, 'x': 0, 'y': 0, 'shapeType': 7},
              {'panelId': 20, 'x': 100, 'y': 50, 'shapeType': 7},
            ],
          },
        },
      };
    } else {
      final json = (jsonDecode(body) as Map).cast<String, Object?>();
      if (path.last == 'state') {
        state.addAll(json);
      } else if (json['select'] case final String name) {
        effect = name;
      } else {
        effect = '*ExtControl*';
      }
      response.statusCode = 204;
    }
    if (answer != null) {
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode(answer));
    }
    await response.close();
  }

  Future<void> close() async {
    _stream.close();
    await _server.close(force: true);
  }
}

/// Finds the lamps at [hosts], and [panels].
LampFinder finderOf(List<String> Function() hosts,
        {List<FakePanels> panels = const []}) =>
    NetworkLampFinder(
      addresses: () async => hosts(),
      services: (type, {timeout = Duration.zero}) =>
          Stream.fromIterable([for (final p in panels) p.service]),
    );
