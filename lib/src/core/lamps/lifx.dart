import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../effects/engine/light_frame.dart';
import 'lamp.dart';
import 'udp_talk.dart';

/// A message of the LIFX LAN protocol (lan.developer.lifx.com): 36 bytes of
/// header, then what it says, all little-endian.
class LifxMessage {
  const LifxMessage(
    this.type, {
    this.serial = '',
    this.source = 0,
    this.sequence = 0,
    this.payload = const [],
    this.wantsAcknowledgement = false,
  });

  /// Null for what is not one.
  static LifxMessage? read(Uint8List data) {
    if (data.length < _header) {
      return null;
    }
    final view = ByteData.sublistView(data);
    if (view.getUint16(0, Endian.little) != data.length ||
        view.getUint16(2, Endian.little) & 0xFFF != 1024) {
      return null;
    }
    return LifxMessage(
      view.getUint16(32, Endian.little),
      serial: [
        for (var i = 8; i < 14; i++) data[i].toRadixString(16).padLeft(2, '0'),
      ].join(),
      source: view.getUint32(4, Endian.little),
      sequence: data[23],
      payload: Uint8List.sublistView(data, _header),
    );
  }

  static const _header = 36;

  final int type;

  /// Whom it is for, or from: twelve hexadecimal digits; empty for all.
  final String serial;
  final int source;
  final int sequence;
  final List<int> payload;
  final bool wantsAcknowledgement;

  Uint8List get bytes {
    final data = Uint8List(_header + payload.length);
    final view = ByteData.sublistView(data)
      ..setUint16(0, data.length, Endian.little)
      // Protocol 1024, with an address, and for everyone when it has none.
      ..setUint16(
          2, 1024 | 1 << 12 | (serial.isEmpty ? 1 << 13 : 0), Endian.little)
      ..setUint32(4, source, Endian.little)
      ..setUint16(32, type, Endian.little);
    for (var i = 0; i * 2 < serial.length; i++) {
      view.setUint8(
          8 + i, int.parse(serial.substring(i * 2, i * 2 + 2), radix: 16));
    }
    view
      ..setUint8(22, wantsAcknowledgement ? 2 : 0)
      ..setUint8(23, sequence);
    data.setAll(_header, payload);
    return data;
  }
}

/// Hue, saturation, brightness (0..65535 each) and kelvin.
typedef Hsbk = ({int hue, int saturation, int brightness, int kelvin});

abstract final class Lifx {
  static const port = 56700;

  static const getService = 2, stateService = 3;
  static const acknowledgement = 45;
  static const getColor = 101, setColor = 102, lightState = 107;
  static const setLightPower = 117;

  /// Any number but 0 and 1, which old lamps answer in ways of their own.
  static const source = 0x4C756D69;

  static Hsbk hsbkOf(LightFrame frame) {
    final hue = hueOf(frame.color);
    final white = isWhite(frame.color);
    return (
      hue: (hue.hue * 65535).round() & 0xFFFF,
      saturation: white ? 0 : (hue.saturation * 65535).round(),
      brightness:
          frame.isOff ? 0 : (frame.brightness.clamp(0.0, 1.0) * 65535).round(),
      kelvin: white ? kelvinOf(frame.color, min: 2500) : 3500,
    );
  }

  static List<int> colorPayload(Hsbk color, Duration duration) {
    final data = ByteData(13)
      ..setUint16(1, color.hue, Endian.little)
      ..setUint16(3, color.saturation, Endian.little)
      ..setUint16(5, color.brightness, Endian.little)
      ..setUint16(7, color.kelvin, Endian.little)
      ..setUint32(9, duration.inMilliseconds, Endian.little);
    return data.buffer.asUint8List();
  }

  static List<int> powerPayload(bool on, Duration duration) {
    final data = ByteData(6)
      ..setUint16(0, on ? 65535 : 0, Endian.little)
      ..setUint32(2, duration.inMilliseconds, Endian.little);
    return data.buffer.asUint8List();
  }

  /// What a light says of itself: how it shines and what it is called.
  static ({LampState state, String label})? readState(LifxMessage message) {
    final payload = message.payload;
    if (message.type != lightState || payload.length < 44) {
      return null;
    }
    final view = ByteData.sublistView(Uint8List.fromList(payload));
    final hue = view.getUint16(0, Endian.little);
    final saturation = view.getUint16(2, Endian.little);
    final brightness = view.getUint16(4, Endian.little);
    final kelvin = view.getUint16(6, Endian.little);
    final label = payload.sublist(12, 44);
    final end = label.indexOf(0);
    return (
      state: LampState(
        isOn: view.getUint16(10, Endian.little) > 0,
        frame: LightFrame(
          colorOfHue(hue / 65535, saturation / 65535),
          brightness / 65535,
        ),
        own: {
          'hue': hue,
          'saturation': saturation,
          'brightness': brightness,
          'kelvin': kelvin,
        },
      ),
      label: utf8
          .decode(end < 0 ? label : label.sublist(0, end), allowMalformed: true)
          .trim(),
    );
  }

  /// The port of a light that answers [getService]; null for another
  /// message.
  static int? readService(LifxMessage message) {
    if (message.type != stateService || message.payload.length < 5) {
      return null;
    }
    final view = ByteData.sublistView(Uint8List.fromList(message.payload));
    return view.getUint8(0) == 1 ? view.getUint32(1, Endian.little) : null;
  }
}

class LifxLink implements LampLink {
  LifxLink(this.lamp, this._talk);

  final Lamp lamp;
  final UdpTalk _talk;
  int _sequence = 0;
  bool _dark = false;

  Future<LifxMessage> _ask(int type, int answer,
      {List<int> payload = const [], int times = 1}) async {
    final sequence = _sequence = (_sequence + 1) & 0xFF;
    final message = LifxMessage(
      type,
      serial: lamp.serial,
      source: Lifx.source,
      sequence: sequence,
      payload: payload,
      wantsAcknowledgement: answer == Lifx.acknowledgement,
    );
    try {
      final data = await _talk.ask(
        lamp.host,
        lamp.port,
        message.bytes,
        (data) {
          final heard = LifxMessage.read(data);
          return heard != null &&
              heard.type == answer &&
              heard.sequence == sequence &&
              heard.serial == lamp.serial;
        },
        times: times,
      );
      return LifxMessage.read(data)!;
    } on TimeoutException {
      throw const LampSilent(LampBrand.lifx);
    }
  }

  Future<({LampState state, String label})> look() async {
    final heard =
        Lifx.readState(await _ask(Lifx.getColor, Lifx.lightState, times: 2));
    if (heard == null) {
      throw const LampSilent(LampBrand.lifx);
    }
    return heard;
  }

  @override
  Future<LampState> state() async {
    final heard = await look();
    _dark = !heard.state.isOn;
    return heard.state;
  }

  @override
  Future<void> check() => state();

  /// Off or on, by now: it may have been unplugged since.
  @override
  Future<void> begin() => state();

  Future<void> _color(Hsbk color, Duration duration, {int times = 1}) =>
      _ask(Lifx.setColor, Lifx.acknowledgement,
          payload: Lifx.colorPayload(color, duration), times: times);

  Future<void> _power(bool on, Duration duration) =>
      _ask(Lifx.setLightPower, Lifx.acknowledgement,
          payload: Lifx.powerPayload(on, duration), times: 3);

  @override
  Future<void> show(List<LightFrame> zones, Duration transition) async {
    final color = Lifx.hsbkOf(zones.first);
    if (!_dark) {
      return _color(color, transition);
    }
    // Switched off: it takes the colour first, so it does not come on in
    // the one it had.
    await _color(color, Duration.zero);
    await _power(true, transition);
    _dark = false;
  }

  @override
  Future<void> putBack(LampState state) async {
    int own(String key) => (state.own[key] as num?)?.toInt() ?? 0;
    final color = (
      hue: own('hue'),
      saturation: own('saturation'),
      brightness: own('brightness'),
      kelvin: own('kelvin'),
    );
    const fade = Duration(milliseconds: 400);
    if (state.isOn) {
      return _color(color, fade, times: 3);
    }
    await _power(false, fade);
    // Dark by then: its colour comes back unseen.
    await Future<void>.delayed(fade + const Duration(milliseconds: 50));
    await _color(color, Duration.zero, times: 3);
  }

  @override
  Future<void> off() => _power(false, const Duration(seconds: 2));

  @override
  void close() {}
}
