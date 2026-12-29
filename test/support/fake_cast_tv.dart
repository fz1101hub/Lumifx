import 'dart:convert';
import 'dart:io';

import 'package:lumifx/src/core/cast/cast.dart';
import 'package:lumifx/src/core/cast/cast_session.dart';

/// A television with Google Cast, without its encryption.
class FakeCastTv {
  FakeCastTv._(this._server) {
    _server.listen((socket) {
      _socket = socket;
      final reader = CastReader();
      socket.listen(
        (data) => reader.add(data).forEach(_onMessage),
        onError: (Object _) {},
        onDone: () => isLeft = true,
      );
    });
  }

  static Future<FakeCastTv> start() async =>
      FakeCastTv._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0));

  final ServerSocket _server;
  Socket? _socket;

  /// Everything it was told, and by which channel (its last word).
  final heard = <(String, Map<String, Object?>)>[];
  bool isLeft = false;

  /// Never starts its viewer.
  bool isStuck = false;

  CastDevice get device => CastDevice(
        id: 'tv',
        name: 'Living room TV',
        host: _server.address.address,
        port: _server.port,
      );

  /// The addresses of the pictures it was given.
  List<Uri> get pictures => [
        for (final (_, message) in heard)
          if (message['type'] == 'LOAD')
            Uri.parse((message['media']! as Map<String, Object?>)['contentId']!
                as String),
      ];

  static Future<Socket> connect(CastDevice device) =>
      Socket.connect(device.host, device.port);

  static Future<CastSession> cast(CastDevice device) =>
      CastSession.start(device,
          connect: connect, patience: const Duration(milliseconds: 600));

  void _onMessage(CastMessage message) {
    final json = jsonDecode(message.text) as Map<String, Object?>;
    heard.add((message.channel.split('.').last, json));
    if (json['type'] == 'LAUNCH' && !isStuck) {
      // Two pieces, as a network may deliver it.
      status(['${json['appId']}'], inPieces: true);
    }
  }

  /// Says which apps run on it.
  void status(List<String> apps, {bool inPieces = false}) {
    final bytes = encodeCast((
      from: 'receiver-0',
      to: 'sender-0',
      channel: 'urn:x-cast:com.google.cast.receiver',
      text: jsonEncode({
        'type': 'RECEIVER_STATUS',
        'status': {
          'applications': [
            for (final app in apps)
              {'appId': app, 'sessionId': 'S-$app', 'transportId': 'T-$app'},
          ],
        },
      }),
    ));
    if (!inPieces) {
      _socket!.add(bytes);
      return;
    }
    _socket!.add(bytes.sublist(0, 7));
    _socket!.flush().then((_) => _socket!.add(bytes.sublist(7)));
  }

  void ping() => _socket!.add(encodeCast((
        from: 'receiver-0',
        to: 'sender-0',
        channel: 'urn:x-cast:com.google.cast.tp.heartbeat',
        text: '{"type":"PING"}',
      )));

  Future<void> close() async {
    _socket?.destroy();
    await _server.close();
  }
}
