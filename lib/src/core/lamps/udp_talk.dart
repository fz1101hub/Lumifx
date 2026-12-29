import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

class _Question {
  _Question(this.host, this.isAnswer);

  final String host;
  final bool Function(Uint8List data) isAnswer;
  final answer = Completer<Uint8List>();
}

/// Questions and answers over UDP, on one socket opened at the first and
/// opened again when the phone has taken it away.
class UdpTalk {
  RawDatagramSocket? _socket;
  Future<RawDatagramSocket>? _opening;
  final _questions = <_Question>[];
  final _heard = StreamController<Datagram>.broadcast();
  bool _closed = false;
  int _unanswered = 0;

  /// Everything that comes in.
  Stream<Datagram> get heard => _heard.stream;

  Future<RawDatagramSocket> _open() async {
    if (_closed) {
      throw const SocketException.closed();
    }
    if (_socket case final socket?) {
      return socket;
    }
    return _opening ??= () async {
      try {
        final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
        if (_closed) {
          socket.close();
          throw const SocketException.closed();
        }
        socket.listen(
          (event) => _onEvent(socket, event),
          onError: (Object _) => _drop(socket),
          onDone: () => _drop(socket),
        );
        return _socket = socket;
      } finally {
        _opening = null;
      }
    }();
  }

  void _drop(RawDatagramSocket socket) {
    if (identical(_socket, socket)) {
      _socket = null;
    }
    socket.close();
  }

  void _onEvent(RawDatagramSocket socket, RawSocketEvent event) {
    if (event != RawSocketEvent.read) {
      return;
    }
    while (true) {
      final Datagram? datagram;
      try {
        datagram = socket.receive();
      } on Object {
        // "Nobody listens there", said of something sent before.
        continue;
      }
      if (datagram == null) {
        return;
      }
      _unanswered = 0;
      final from = datagram.address.address;
      final data = datagram.data;
      final question = _questions
          .where((q) => q.host == from && q.isAnswer(data))
          .firstOrNull;
      if (question != null) {
        _questions.remove(question);
        question.answer.complete(data);
      }
      if (!_heard.isClosed) {
        _heard.add(datagram);
      }
    }
  }

  /// Sends [data] to [host], or to all of the network with [everyone].
  Future<void> tell(String host, int port, List<int> data,
      {bool everyone = false}) async {
    final socket = await _open();
    try {
      if (everyone) {
        socket.broadcastEnabled = true;
      }
      socket.send(data, InternetAddress(host), port);
    } on Object {
      _drop(socket);
      rethrow;
    } finally {
      if (everyone && identical(_socket, socket)) {
        socket.broadcastEnabled = false;
      }
    }
  }

  /// Sends [data] and waits for the packet from [host] that [isAnswer];
  /// asked again up to [times], since a packet may get lost. Throws a
  /// [TimeoutException] when none came [within] each time.
  Future<Uint8List> ask(
    String host,
    int port,
    List<int> data,
    bool Function(Uint8List data) isAnswer, {
    Duration within = const Duration(milliseconds: 600),
    int times = 1,
  }) async {
    final question = _Question(host, isAnswer);
    _questions.add(question);
    try {
      for (var i = 0; i < times; i++) {
        await tell(host, port, data);
        try {
          return await question.answer.future.timeout(within);
        } on TimeoutException {
          if (_closed) {
            break;
          }
        }
      }
      // An iPhone takes the sockets of an app it put to sleep, and does not
      // say so.
      if (++_unanswered >= 6) {
        _unanswered = 0;
        if (_socket case final socket?) {
          _drop(socket);
        }
      }
      throw TimeoutException('No answer', within * times);
    } finally {
      _questions.remove(question);
    }
  }

  void close() {
    _closed = true;
    _socket?.close();
    _socket = null;
    unawaited(_heard.close());
  }
}
