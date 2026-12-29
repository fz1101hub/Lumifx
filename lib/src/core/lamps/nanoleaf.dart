import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../color/light_color.dart';
import '../effects/engine/light_frame.dart';
import '../net/nsd_services.dart';
import 'lamp.dart';
import 'udp_talk.dart';

/// The panels of Nanoleaf (their OpenAPI): JSON over HTTP for what they are
/// and what they show, short UDP packets for colours that move.
abstract final class Nanoleaf {
  static const port = 16021;

  /// Where they listen for colours once told to.
  static const streamPort = 60222;

  static const service = '_nanoleafapi._tcp';

  /// Shapes that do not light up: the microphone, the controllers and the
  /// joints between the lines.
  static const _unlit = {1, 12, 16, 19, 20};

  static Lamp? lampOf(NetworkService service) {
    final serial = service.about['id'] ?? service.name;
    if (serial == null || serial.isEmpty) {
      return null;
    }
    final name = service.name;
    return Lamp(
      brand: LampBrand.nanoleaf,
      serial: serial.toLowerCase(),
      host: service.host,
      port: service.port ?? port,
      name: name == null || name.isEmpty ? LampBrand.nanoleaf.label : name,
    );
  }

  /// The panels that light up, from left to right.
  static List<int> panelsOf(Map<Object?, Object?> info) {
    final layout = switch (info['panelLayout']) {
      {'layout': {'positionData': final List<Object?> panels}} => panels,
      _ => const <Object?>[],
    };
    final placed = [
      for (final panel in layout)
        if (panel case {'panelId': final int id, 'x': final num x}
            when id != 0 && !_unlit.contains(panel['shapeType']))
          (id: id, x: x, y: (panel['y'] as num?) ?? 0),
    ]..sort((a, b) {
        final across = a.x.compareTo(b.x);
        return across != 0 ? across : a.y.compareTo(b.y);
      });
    return [for (final panel in placed) panel.id];
  }

  static int zonesOf(List<int> panels) => panels.length.clamp(1, Lamp.maxZones);

  static LampState stateOf(Map<Object?, Object?> info) {
    final state = info['state'];
    num? value(String key) => switch (state) {
          {'brightness': {'value': final num v}} when key == 'brightness' => v,
          {'hue': {'value': final num v}} when key == 'hue' => v,
          {'sat': {'value': final num v}} when key == 'sat' => v,
          {'ct': {'value': final num v}} when key == 'ct' => v,
          _ => null,
        };
    final on = switch (state) {
      {'on': {'value': final bool on}} => on,
      _ => true,
    };
    final mode = state is Map ? state['colorMode'] : null;
    final effect = switch (info['effects']) {
      {'select': final String name} => name,
      _ => null,
    };
    // Names between stars stand for no effect: "*Solid*", "*ExtControl*".
    final playing = effect != null && !effect.startsWith('*') ? effect : null;
    final hue = value('hue'), saturation = value('sat'), white = value('ct');
    final brightness = value('brightness') ?? 100;
    final byWhite = mode == 'ct' && white != null && white > 0;
    return LampState(
      isOn: on,
      frame: LightFrame(
        byWhite
            ? LightColor.fromMirek((1e6 / white).round())
            : colorOfHue((hue ?? 30) / 360, (saturation ?? 30) / 100),
        brightness / 100,
      ),
      own: {
        'brightness': brightness,
        if (playing != null)
          'effect': playing
        else if (byWhite)
          'ct': white
        else if (hue != null && saturation != null) ...{
          'hue': hue,
          'sat': saturation,
        },
      },
    );
  }

  /// A packet with a colour for each of [panels], reached in tenths of a
  /// second.
  static Uint8List packet(
      List<int> panels, List<LightFrame> zones, Duration transition) {
    final data = ByteData(2 + panels.length * 8)..setUint16(0, panels.length);
    final tenths = (transition.inMilliseconds / 100).round().clamp(1, 600);
    for (final (i, panel) in panels.indexed) {
      final frame = zones[i * zones.length ~/ panels.length];
      final color = fullColor(frame.color);
      final level = frame.isOff ? 0.0 : frame.brightness.clamp(0.0, 1.0);
      final at = 2 + i * 8;
      data
        ..setUint16(at, panel)
        ..setUint8(at + 2, (color.r * level * 255).round())
        ..setUint8(at + 3, (color.g * level * 255).round())
        ..setUint8(at + 4, (color.b * level * 255).round())
        ..setUint8(at + 5, 0)
        ..setUint16(at + 6, tenths);
    }
    return data.buffer.asUint8List();
  }
}

class NanoleafLink implements LampLink {
  NanoleafLink(
    this.lamp,
    this._talk, {
    this.token,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Lamp lamp;
  final UdpTalk _talk;

  /// What the panels gave when they were joined; without one they answer
  /// nothing.
  final String? token;
  final DateTime Function() _clock;

  final _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 2)
    ..idleTimeout = const Duration(seconds: 5);
  List<int> _panels = const [];
  DateTime? _seenAt;

  /// The packets go unanswered, so now and then the panels are asked
  /// whether they are still there.
  static const _lookAgain = Duration(seconds: 15);

  Future<Object?> _call(String method, String path, [Object? body]) async {
    final int status;
    final String text;
    try {
      final request = await _http
          .open(method, lamp.host, lamp.port, '/api/v1/$path')
          .timeout(const Duration(seconds: 3));
      if (body != null) {
        final bytes = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response =
          await request.close().timeout(const Duration(seconds: 3));
      status = response.statusCode;
      text = await _read(response);
    } on Object {
      throw const LampSilent(LampBrand.nanoleaf);
    }
    if (status == 401 || status == 403) {
      throw const LampRefused(LampBrand.nanoleaf);
    }
    if (status >= 400) {
      throw const LampSilent(LampBrand.nanoleaf);
    }
    if (text.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  /// All they say of themselves is some kilobytes.
  static const _longest = 1 << 20;

  static Future<String> _read(HttpClientResponse response) async {
    final bytes = BytesBuilder(copy: false);
    final watch = Stopwatch()..start();
    // Given up on, the loop lets go of the connection.
    await for (final part in response.timeout(const Duration(seconds: 3))) {
      bytes.add(part);
      if (bytes.length > _longest || watch.elapsed.inSeconds >= 5) {
        throw const LampSilent(LampBrand.nanoleaf);
      }
    }
    return utf8.decode(bytes.takeBytes());
  }

  String get _key {
    final token = this.token;
    if (token == null || token.isEmpty) {
      throw const LampRefused(LampBrand.nanoleaf);
    }
    return Uri.encodeComponent(token);
  }

  /// Asks for a key: given only for half a minute after their power button
  /// was held; [LampRefused] otherwise.
  Future<String> join() async {
    final answer = await _call('POST', 'new');
    return switch (answer) {
      {'auth_token': final String token} when token.isNotEmpty => token,
      _ => throw const LampRefused(LampBrand.nanoleaf),
    };
  }

  /// All they say of themselves.
  Future<Map<Object?, Object?>> look() async {
    final info = await _call('GET', '$_key/');
    if (info is! Map) {
      throw const LampSilent(LampBrand.nanoleaf);
    }
    _panels = Nanoleaf.panelsOf(info);
    return info;
  }

  @override
  Future<LampState> state() async => Nanoleaf.stateOf(await look());

  @override
  Future<void> check() => look();

  @override
  Future<void> begin() async {
    if (_panels.isEmpty) {
      await look();
    }
    await _call('PUT', '$_key/state', {
      'on': {'value': true},
      'brightness': {'value': 100},
    });
    await _call('PUT', '$_key/effects', {
      'write': {
        'command': 'display',
        'animType': 'extControl',
        'extControlVersion': 'v2',
      },
    });
    _seenAt = _clock();
  }

  @override
  Future<void> show(List<LightFrame> zones, Duration transition) async {
    final now = _clock();
    if (_seenAt case final seen? when now.difference(seen) > _lookAgain) {
      _seenAt = now;
      final playing = await _call('GET', '$_key/effects/select');
      if (playing is String && !playing.startsWith('*')) {
        // Switched off at the plug and on again: back to its own effect.
        await begin();
      }
    }
    await _talk.tell(lamp.host, Nanoleaf.streamPort,
        Nanoleaf.packet(_panels, zones, transition));
  }

  @override
  Future<void> putBack(LampState state) async {
    final own = state.own;
    if (own['effect'] case final effect?) {
      await _call('PUT', '$_key/effects', {'select': effect});
    }
    await _call('PUT', '$_key/state', {
      for (final key in const ['ct', 'hue', 'sat', 'brightness'])
        if (own[key] case final value?) key: {'value': value},
    });
    if (!state.isOn) {
      await off();
    }
  }

  @override
  Future<void> off() => _call('PUT', '$_key/state', {
        'on': {'value': false},
      });

  @override
  void close() => _http.close(force: true);
}
