import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'cast.dart';

class CastException implements Exception {
  const CastException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One message of the Cast protocol: JSON for one of its channels, between
/// two of its ends.
typedef CastMessage = ({String from, String to, String channel, String text});

/// Pictures on a television with Google Cast. Its own picture viewer (the
/// "default media receiver") is started, then told the address of each
/// picture, which it fetches from this phone.
class CastSession {
  CastSession._(this._socket) {
    // Said by the end of what it reads as well.
    _socket.done.ignore();
    _socket.listen(
      _onData,
      onError: (Object _) => _close(),
      onDone: _close,
      cancelOnError: true,
    );
    _alive = Timer.periodic(const Duration(seconds: 5), (_) {
      if (++_unanswered > 3) {
        // Switched off, or out of the Wi-Fi.
        _close();
        return;
      }
      _send(_heartbeat, {'type': 'PING'});
    });
  }

  static const viewer = 'CC1AD845';

  static const _us = 'sender-0';
  static const _platform = 'receiver-0';
  static const _connection = 'urn:x-cast:com.google.cast.tp.connection';
  static const _heartbeat = 'urn:x-cast:com.google.cast.tp.heartbeat';
  static const _receiver = 'urn:x-cast:com.google.cast.receiver';
  static const _media = 'urn:x-cast:com.google.cast.media';

  final Socket _socket;
  late final Timer _alive;
  var _unanswered = 0;
  var _request = 0;
  final _closed = Completer<void>();
  final _started = Completer<void>();
  final _reader = CastReader();

  /// The viewer's session and the end to talk to it at.
  String? _session;
  String? _transport;

  /// Completes when the television is no longer ours: it was switched off,
  /// something else was put on it, or [stop] was called.
  Future<void> get closed => _closed.future;
  bool get isClosed => _closed.isCompleted;

  /// Connects to [device] and starts its viewer. Throws a [CastException]
  /// when it does not come up in time.
  static Future<CastSession> start(
    CastDevice device, {
    Duration patience = const Duration(seconds: 12),
    Future<Socket> Function(CastDevice device) connect = _connectTo,
  }) async {
    final Socket socket;
    try {
      socket = await connect(device);
    } on Object catch (error) {
      throw CastException('$error');
    }
    final session = CastSession._(socket);
    try {
      session
        .._send(_connection, {'type': 'CONNECT'})
        .._send(_receiver, {'type': 'LAUNCH', 'appId': viewer}, asks: true);
      await Future.any([session._started.future, session.closed])
          .timeout(patience);
    } on TimeoutException {
      session._close();
    }
    if (session.isClosed) {
      throw const CastException('The television did not answer');
    }
    return session;
  }

  static Future<Socket> _connectTo(CastDevice device) => SecureSocket.connect(
        device.host,
        device.port,
        timeout: const Duration(seconds: 5),
        // A Cast device makes its own certificate, which no authority
        // signs. What goes through is the address of a picture in the
        // house, never anything of the user's.
        onBadCertificate: (_) => true,
      );

  /// Puts the picture at [address] on the television.
  void show(Uri address, {String title = ''}) {
    if (_session == null || _transport == null) {
      return;
    }
    _send(
      _media,
      {
        'type': 'LOAD',
        'sessionId': _session,
        'autoplay': true,
        'media': {
          'contentId': '$address',
          'contentType': 'image/png',
          'streamType': 'NONE',
          'metadata': {'metadataType': 0, 'title': title},
        },
      },
      to: _transport!,
      asks: true,
    );
  }

  /// Closes the viewer: the television goes back to its own home page.
  Future<void> stop() async {
    if (isClosed) {
      return;
    }
    if (_session case final session?) {
      _send(_receiver, {'type': 'STOP', 'sessionId': session}, asks: true);
    }
    _send(_connection, {'type': 'CLOSE'});
    try {
      await _socket.flush().timeout(const Duration(seconds: 1));
    } on Object {
      // It is going anyway.
    }
    _close();
  }

  void _send(
    String channel,
    Map<String, Object?> message, {
    String to = _platform,
    bool asks = false,
  }) {
    if (isClosed) {
      return;
    }
    try {
      _socket.add(encodeCast((
        from: _us,
        to: to,
        channel: channel,
        text: jsonEncode({if (asks) 'requestId': ++_request, ...message}),
      )));
    } on Object {
      _close();
    }
  }

  void _onData(Uint8List data) {
    _unanswered = 0;
    final List<CastMessage> messages;
    try {
      messages = _reader.add(data);
    } on FormatException {
      _close();
      return;
    }
    messages.forEach(_onMessage);
  }

  void _onMessage(CastMessage message) {
    final Object? json;
    try {
      json = jsonDecode(message.text);
    } on FormatException {
      return;
    }
    if (json is! Map<String, Object?>) {
      return;
    }
    switch ((message.channel, json['type'])) {
      case (_heartbeat, 'PING'):
        _send(_heartbeat, {'type': 'PONG'}, to: message.from);
      case (_connection, 'CLOSE'):
        _close();
      case (_receiver, 'LAUNCH_ERROR'):
        _close();
      case (_receiver, 'RECEIVER_STATUS'):
        _onStatus(json);
    }
  }

  void _onStatus(Map<String, Object?> json) {
    final status = json['status'];
    final running = status is Map ? status['applications'] : null;
    Map<Object?, Object?>? ours;
    for (final app in running is List ? running : const []) {
      if (app is Map && app['appId'] == viewer) {
        ours = app;
      }
    }
    if (_session != null) {
      if (ours?['sessionId'] != _session) {
        // Something else was put on.
        _close();
      }
      return;
    }
    if (ours
        case {
          'sessionId': final String session,
          'transportId': final String transport,
        }) {
      _session = session;
      _transport = transport;
      _send(_connection, {'type': 'CONNECT'}, to: transport);
      _started.complete();
    }
  }

  void _close() {
    if (isClosed) {
      return;
    }
    _closed.complete();
    _alive.cancel();
    _socket.destroy();
  }
}

/// [message] as it goes on the wire: its length, then a protocol buffer.
Uint8List encodeCast(CastMessage message) {
  final body = BytesBuilder()
    // The version (0), and further on: the content is text (0).
    ..add(const [0x08, 0]);
  void text(int field, String value) {
    final bytes = utf8.encode(value);
    body
      ..addByte(field << 3 | 2)
      ..add(_varint(bytes.length))
      ..add(bytes);
  }

  text(2, message.from);
  text(3, message.to);
  text(4, message.channel);
  body.add(const [0x28, 0]);
  text(6, message.text);
  final length = ByteData(4)..setUint32(0, body.length);
  return (BytesBuilder()
        ..add(length.buffer.asUint8List())
        ..add(body.takeBytes()))
      .takeBytes();
}

List<int> _varint(int value) {
  final bytes = <int>[];
  var rest = value;
  while (rest > 0x7F) {
    bytes.add(rest & 0x7F | 0x80);
    rest >>= 7;
  }
  return bytes..add(rest);
}

/// Puts the messages back together from the pieces they arrive in.
class CastReader {
  /// Longer than any the protocol allows.
  static const longest = 128 * 1024;

  var _rest = Uint8List(0);

  /// The messages complete with [data]. Throws a [FormatException] for
  /// what is not the protocol.
  List<CastMessage> add(List<int> data) {
    var bytes = Uint8List.fromList([..._rest, ...data]);
    final messages = <CastMessage>[];
    while (bytes.length >= 4) {
      final length = ByteData.sublistView(bytes).getUint32(0);
      if (length > longest) {
        throw const FormatException('Not a Cast message');
      }
      if (bytes.length < 4 + length) {
        break;
      }
      messages.add(_decode(Uint8List.sublistView(bytes, 4, 4 + length)));
      bytes = Uint8List.sublistView(bytes, 4 + length);
    }
    _rest = Uint8List.fromList(bytes);
    return messages;
  }

  static CastMessage _decode(Uint8List bytes) {
    var at = 0;
    int varint() {
      var value = 0;
      for (var shift = 0; shift < 35; shift += 7) {
        if (at >= bytes.length) {
          break;
        }
        final byte = bytes[at++];
        value |= (byte & 0x7F) << shift;
        if (byte < 0x80) {
          return value;
        }
      }
      throw const FormatException('Not a number');
    }

    final texts = <int, String>{};
    while (at < bytes.length) {
      final tag = varint();
      switch (tag & 7) {
        case 0:
          varint();
        case 2:
          final length = varint();
          if (at + length > bytes.length) {
            throw const FormatException('Cut short');
          }
          texts[tag >> 3] = utf8.decode(
              Uint8List.sublistView(bytes, at, at + length),
              allowMalformed: true);
          at += length;
        default:
          throw const FormatException('Not a Cast message');
      }
    }
    return (
      from: texts[2] ?? '',
      to: texts[3] ?? '',
      channel: texts[4] ?? '',
      text: texts[6] ?? '',
    );
  }
}
