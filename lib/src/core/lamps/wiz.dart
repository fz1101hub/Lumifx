import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../color/light_color.dart';
import '../effects/engine/light_frame.dart';
import 'lamp.dart';
import 'udp_talk.dart';

/// The words of the WiZ lamps: short JSON messages over UDP. The maker does
/// not publish them; they are those its own app uses on the home network.
abstract final class Wiz {
  static const port = 38899;

  /// The least a lamp's own dimmer does, in percent; dimmer colours are
  /// mixed darker instead.
  static const _leastDimming = 10;

  /// [method] with its [params]; signed with [key] (the hexadecimal one of
  /// the maker's app) for the lamps that ask for it, at [now].
  static List<int> message(
    String method, {
    Map<String, Object?> params = const {},
    String? key,
    DateTime? now,
  }) {
    if (key == null) {
      return utf8.encode(jsonEncode({'method': method, 'params': params}));
    }
    final signed = {
      ...params,
      'sigTs': (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000,
    };
    final mac = Hmac(sha256, bytesOfKey(key) ?? const [])
        .convert(utf8.encode(jsonEncode(signed)));
    return utf8.encode(jsonEncode({
      'method': method,
      'env': 'pro',
      'params': signed,
      'hmac': base64Encode(mac.bytes),
    }));
  }

  /// The bytes of a key as the maker's app writes it; null for what is not
  /// one.
  static List<int>? bytesOfKey(String key) {
    final text = key.replaceAll(RegExp(r'[\s:-]'), '');
    if (text.length < 16 ||
        text.length.isOdd ||
        !RegExp(r'^[0-9a-fA-F]+$').hasMatch(text)) {
      return null;
    }
    return [
      for (var i = 0; i < text.length; i += 2)
        int.parse(text.substring(i, i + 2), radix: 16),
    ];
  }

  static Map<String, Object?>? read(Uint8List data) {
    try {
      final json = jsonDecode(utf8.decode(data));
      return json is Map ? json.cast<String, Object?>() : null;
    } on Object {
      return null;
    }
  }

  static bool isAnswerTo(String method, Uint8List data) {
    final json = read(data);
    return json != null &&
        json['method'] == method &&
        (json.containsKey('result') || json.containsKey('error'));
  }

  /// The lamp that says [data] of itself from [host]; null for a plug, or
  /// for what is not a WiZ lamp.
  static Lamp? lampOf(String host, Uint8List data) {
    final json = read(data);
    final result = json?['result'];
    if (json?['method'] != 'getSystemConfig' || result is! Map) {
      return null;
    }
    final mac = result['mac'];
    if (mac is! String || mac.isEmpty) {
      return null;
    }
    // Such as "ESP01_SHRGB_03"; the oldest lamps, all colours, do not say.
    final module = result['moduleName'];
    final kind = module is String ? module.toUpperCase() : 'RGB';
    if (kind.contains('SOCKET') || kind.contains('FAN')) {
      return null;
    }
    final end = mac.length > 4 ? mac.substring(mac.length - 4) : mac;
    return Lamp(
      brand: LampBrand.wiz,
      serial: mac.toLowerCase(),
      host: host,
      port: port,
      name: '${LampBrand.wiz.label} ${end.toUpperCase()}',
      colours: kind.contains('RGB')
          ? LampColours.all
          : kind.contains('TW')
              ? LampColours.whites
              : LampColours.one,
    );
  }

  /// What to tell a lamp so that it shows [frame].
  static Map<String, Object?> pilotOf(LightFrame frame, LampColours colours) {
    if (frame.isOff) {
      return const {'state': false};
    }
    final percent = frame.brightness * 100;
    final dimming = percent.round().clamp(_leastDimming, 100);
    final faint = percent < _leastDimming;
    return switch (colours) {
      LampColours.one => {'state': true, 'dimming': dimming},
      LampColours.whites => {
          'state': true,
          'temp': kelvinOf(frame.color, min: 2700),
          'dimming': dimming,
        },
      LampColours.all when !faint && isWhite(frame.color) => {
          'state': true,
          'temp': kelvinOf(frame.color),
          'dimming': dimming,
        },
      LampColours.all => () {
          final color = fullColor(frame.color);
          final darker = faint ? percent / _leastDimming : 1.0;
          int channel(double value) =>
              (value * darker * 255).round().clamp(0, 255);
          return {
            'state': true,
            'r': channel(color.r),
            'g': channel(color.g),
            'b': channel(color.b),
            'dimming': dimming,
          };
        }(),
    };
  }

  static LampState stateOf(Map<Object?, Object?> pilot) {
    int? number(String key) => (pilot[key] as num?)?.toInt();
    final red = number('r'), green = number('g'), blue = number('b');
    final temperature = number('temp') ?? 0;
    final scene = number('sceneId') ?? 0;
    final brightness = (number('dimming') ?? 100) / 100;
    final color = red != null && green != null && blue != null
        ? fullColor(LightColor(red / 255, green / 255, blue / 255))
        : LightColor.fromMirek(
            temperature > 0 ? (1e6 / temperature).round() : 370);
    return LampState(
      isOn: pilot['state'] == true,
      frame: LightFrame(color, brightness),
      own: {
        if (scene > 0) ...{
          'sceneId': scene,
          if (number('speed') case final speed?) 'speed': speed,
        } else if (temperature > 0)
          'temp': temperature
        else
          for (final key in const ['r', 'g', 'b', 'c', 'w'])
            if (number(key) case final value?) key: value,
        if (number('dimming') case final dimming?)
          'dimming': dimming < _leastDimming ? _leastDimming : dimming,
      },
    );
  }
}

class WizLink implements LampLink {
  WizLink(this.lamp, this._talk, {this.key});

  final Lamp lamp;
  final UdpTalk _talk;

  /// For the lamps that only take signed commands.
  final String? key;

  Future<Map<Object?, Object?>> _ask(String method,
      {Map<String, Object?> params = const {}, int times = 1}) async {
    final Uint8List answer;
    try {
      answer = await _talk.ask(
        lamp.host,
        lamp.port,
        Wiz.message(method, params: params, key: key),
        (data) => Wiz.isAnswerTo(method, data),
        times: times,
      );
    } on TimeoutException {
      throw const LampSilent(LampBrand.wiz);
    }
    final json = Wiz.read(answer)!;
    if (json['error'] != null) {
      throw const LampRefused(LampBrand.wiz);
    }
    final result = json['result'];
    return result is Map ? result : const {};
  }

  @override
  Future<LampState> state() async =>
      Wiz.stateOf(await _ask('getPilot', times: 2));

  @override
  Future<void> check() async {
    final now = await state();
    // As it is: only a lamp that wants a key minds.
    await _ask('setPilot', params: {'state': now.isOn}, times: 2);
  }

  @override
  Future<void> begin() async {}

  @override
  Future<void> show(List<LightFrame> zones, Duration transition) =>
      _ask('setPilot', params: Wiz.pilotOf(zones.first, lamp.colours));

  @override
  Future<void> putBack(LampState state) async {
    if (state.own.isNotEmpty) {
      await _ask('setPilot', params: {'state': true, ...state.own}, times: 2);
    }
    if (!state.isOn) {
      await off();
    }
  }

  @override
  Future<void> off() =>
      _ask('setPilot', params: const {'state': false}, times: 3);

  @override
  void close() {}
}
