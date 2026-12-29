import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../../effects/engine/light_frame.dart';
import '../../effects/engine/light_output.dart';
import '../hue_bridge_client.dart';
import '../hue_exceptions.dart';
import '../hue_models.dart';
import 'dtls/dtls_client.dart';
import 'hue_stream_message.dart';

/// UDP port of the Hue Entertainment DTLS server.
const hueEntertainmentPort = 2100;

typedef DatagramTransportFactory = Future<DatagramTransport> Function(
  String host,
  int port,
);

/// A live streaming connection to one entertainment area.
///
/// Opening it reserves the area on the bridge (`action: start`) and performs
/// the DTLS handshake; closing it releases the area. While open, the bridge
/// ignores other control of those lights, and stops the stream on its own if
/// it receives nothing for about 10 seconds.
class EntertainmentSession {
  EntertainmentSession._(
    this._client,
    this._us,
    this.area,
    this._dtls, {
    required Duration statusInterval,
  }) {
    _done.future.ignore();
    unawaited(_dtls.done.then(
      (_) => _end(null),
      onError: (Object error) => _end(error),
    ));
    // We never read application data, so a bridge that silently drops the
    // stream (another app took the area, a reboot) would go unnoticed.
    // Its REST status is the only liveness signal.
    if (statusInterval > Duration.zero) {
      _statusTimer = Timer.periodic(statusInterval, (_) => _checkStatus());
    }
  }

  static Future<EntertainmentSession> open({
    required HueBridgeClient client,
    required HueCredentials credentials,
    required HueEntertainmentArea area,
    DatagramTransportFactory transportFactory = UdpDatagramTransport.connect,
    Duration statusInterval = const Duration(seconds: 5),
  }) async {
    final clientKey = credentials.clientKey;
    final psk = clientKey == null ? null : _hexDecode(clientKey);
    if (psk == null || psk.length != 16) {
      throw const StreamingKeyMissingException();
    }
    if (area.channels.isEmpty) {
      throw const EmptyEntertainmentAreaException();
    }

    final us = await client.fetchApplicationId();
    // Starting would not take it from another app, and nobody would answer.
    if (await _isOthers(client, us, area.id)) {
      throw const EntertainmentInUseException();
    }
    await client.startEntertainment(area.id);
    try {
      final dtls = await DtlsPskClient.connect(
        transport: await transportFactory(
            credentials.bridge.host, hueEntertainmentPort),
        identity: utf8.encode(us ?? credentials.applicationKey),
        psk: psk,
      );
      return EntertainmentSession._(client, us, area, dtls,
          statusInterval: statusInterval);
    } on Object {
      await _release(client, us, area.id);
      rethrow;
    }
  }

  /// Whether another app streams to the area now; false when it cannot be
  /// told. [us] is this app's id on the bridge.
  static Future<bool> _isOthers(
      HueBridgeClient client, String? us, String areaId) async {
    try {
      final now = await client.fetchEntertainmentStatus(areaId);
      return now.active == true &&
          us != null &&
          now.streamer != null &&
          now.streamer != us;
    } on HueException {
      return false;
    }
  }

  /// Frees the area, unless another app has taken it meanwhile.
  static Future<void> _release(
      HueBridgeClient client, String? us, String areaId) async {
    try {
      if (!await _isOthers(client, us, areaId)) {
        await client.stopEntertainment(areaId);
      }
    } on Object {
      // The bridge also stops the stream by itself after a timeout.
    }
  }

  final HueBridgeClient _client;

  /// This app's id on the bridge, if it told.
  final String? _us;
  final HueEntertainmentArea area;
  final DtlsPskClient _dtls;
  final _done = Completer<void>();
  Timer? _statusTimer;
  bool _checkingStatus = false;
  int _sequence = 0;
  bool _closed = false;

  /// Completes when the stream ends: normally after [close] or a
  /// close_notify, with an error when the bridge dropped it (another app
  /// took the area, a reboot) or the connection was lost.
  Future<void> get done => _done.future;

  bool get isClosed => _closed || _dtls.isClosed;

  Future<void> _checkStatus() async {
    if (_closed || _checkingStatus) {
      return;
    }
    _checkingStatus = true;
    try {
      final now = await _client.fetchEntertainmentStatus(area.id);
      final taken = _us != null && now.streamer != null && now.streamer != _us;
      if ((now.active == false || taken) && !_closed) {
        _end(const EntertainmentStoppedException());
      }
    } on Object {
      // A failed status read says nothing about the stream.
    } finally {
      _checkingStatus = false;
    }
  }

  void _end(Object? error) {
    _statusTimer?.cancel();
    if (_done.isCompleted) {
      return;
    }
    if (error == null || _closed) {
      _done.complete();
    } else {
      _done.completeError(error);
    }
  }

  /// Sends one state for every given channel id.
  void send(Map<int, LightFrame> channels) {
    if (isClosed) {
      return;
    }
    final entries = channels.entries.toList();
    for (var i = 0; i < entries.length; i += hueStreamMaxChannels) {
      final end = i + hueStreamMaxChannels;
      _dtls.send(encodeHueStreamMessage(
        areaId: area.id,
        channels: Map.fromEntries(
            entries.sublist(i, end < entries.length ? end : entries.length)),
        sequence: _sequence++,
      ));
    }
  }

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    _statusTimer?.cancel();
    await _dtls.close();
    _end(null);
    await _release(_client, _us, area.id);
  }

  /// Decodes a hex string, or returns null when it is not one.
  static Uint8List? _hexDecode(String hex) {
    if (hex.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
      return null;
    }
    return Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }
}

/// Streams effect frames to an entertainment area.
///
/// Light ids given to the player are channel ids as strings (see
/// [entertainmentSlotIds]). Every update is sent immediately; while playback
/// is paused the last state is repeated so the bridge keeps the stream open.
class EntertainmentLightOutput implements LightOutput {
  EntertainmentLightOutput(
    this.session, {
    Duration keepAlive = const Duration(milliseconds: 500),
  }) {
    _keepAlive = Timer.periodic(keepAlive, (_) {
      final last = _last;
      if (last != null && DateTime.now().difference(_lastSentAt) >= keepAlive) {
        _send(last);
      }
    });
  }

  final EntertainmentSession session;
  late final Timer _keepAlive;
  Map<int, LightFrame>? _last;
  DateTime _lastSentAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The bridge passes frames on to the lamps at 25 Hz, over Zigbee.
  @override
  Duration get latency => const Duration(milliseconds: 50);

  @override
  void update(Map<String, LightFrame> frames, Duration tick) {
    _send({
      for (final entry in frames.entries) int.parse(entry.key): entry.value,
    });
  }

  void _send(Map<int, LightFrame> channels) {
    _last = channels;
    _lastSentAt = DateTime.now();
    session.send(channels);
  }

  @override
  Future<void> close() async {
    _keepAlive.cancel();
    await session.close();
  }
}

/// Player light ids for an area: its channel ids, ordered through space.
List<String> entertainmentSlotIds(HueEntertainmentArea area) =>
    [for (final channel in area.spatialChannels) '${channel.id}'];
