import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/net/home_page_server.dart';
import '../learn/colour_words.dart';
import 'quiz_phone_page.dart';

/// Someone playing the quiz from a phone of their own.
class QuizPlayer {
  QuizPlayer._(this._key, this.name, this.colour);

  /// Made up by that phone, so it finds its place again when the
  /// connection drops.
  final String _key;
  final String name;
  final LearnColour colour;

  WebSocket? _socket;
  bool get isConnected => _socket != null;

  /// The last times a message took to go to the phone and back.
  final _trips = <Duration>[];
  Duration? _pinged;

  /// How long ago what arrives now left the phone.
  Duration get _delay => _trips.isEmpty
      ? Duration.zero
      : _trips.reduce((a, b) => a < b ? a : b) ~/ 2;
}

/// What a player's phone shows.
class QuizView {
  const QuizView({
    required this.big,
    this.top = '',
    this.canBuzz = false,
    this.isTurn = false,
    this.scores = const [],
  });

  /// The question, or the player's name.
  final String top;

  /// On the player's button.
  final String big;
  final bool canBuzz;

  /// This player answers now: their phone lights up.
  final bool isTurn;

  /// Best first.
  final List<({String name, String hex, int score})> scores;
}

/// The words of the page the players open.
typedef QuizPageText = ({
  String title,
  String name,
  String join,
  String full,
  String lost,
  String wrongCode,
  String language,
});

/// The players' phones in the family quiz: they open a page on the home
/// Wi-Fi (see [HomePageServer]) and buzz from it. Tells who was first, not
/// whose message arrived first.
class QuizPhones extends HomePageServer with ChangeNotifier {
  QuizPhones({
    required this.text,
    required this.onBuzz,
    super.random,
    Duration Function()? elapsed,
  }) : _elapsed = elapsed ?? _stopwatch();

  final QuizPageText text;

  /// The player (an index in [players]) who buzzed first.
  final void Function(int player) onBuzz;

  final Duration Function() _elapsed;

  static Duration Function() _stopwatch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  static const maxPlayers = 8;
  static const maxName = 14;

  /// The players' colours, in the order they join.
  static const colours = [
    LearnColour.red,
    LearnColour.blue,
    LearnColour.green,
    LearnColour.yellow,
    LearnColour.purple,
    LearnColour.orange,
    LearnColour.pink,
    LearnColour.white,
  ];

  /// Another phone's buzz is waited for no longer than this.
  static const _longestWait = Duration(milliseconds: 80);
  static const _pingEvery = Duration(seconds: 2);

  final _players = <QuizPlayer>[];
  List<QuizPlayer> get players => List.unmodifiable(_players);

  /// Every phone connected, also those there was no room for.
  final _sockets = <WebSocket>{};

  Timer? _pings;
  QuizView Function(int player)? _view;
  final _open = <int>{};

  /// Who buzzed so far and when, until it is sure who was first.
  final _buzzes = <int, Duration>{};
  Timer? _deciding;
  bool _disposed = false;

  @override
  String get language => text.language;

  @override
  String get wrongCode => text.wrongCode;

  @override
  Future<void> stop() async {
    _pings?.cancel();
    _pings = null;
    _deciding?.cancel();
    _buzzes.clear();
    for (final player in _players) {
      player._socket = null;
    }
    for (final socket in [..._sockets]) {
      unawaited(socket.close());
    }
    _sockets.clear();
    await super.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(stop());
    super.dispose();
  }

  void _changed() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  Future<bool> respond(HttpRequest request) async {
    switch ((request.method, request.uri.path)) {
      case ('GET', '/'):
        HomePageServer.writePage(request.response, quizPhonePage(code, text));
      case ('GET', '/play') when WebSocketTransformer.isUpgradeRequest(request):
        final socket = await WebSocketTransformer.upgrade(request,
            compression: CompressionOptions.compressionOff);
        _serve(socket);
        return true;
      default:
        request.response.statusCode = HttpStatus.notFound;
    }
    return false;
  }

  void _serve(WebSocket socket) {
    // A phone that went to sleep is noticed.
    socket.pingInterval = const Duration(seconds: 5);
    _sockets.add(socket);
    QuizPlayer? player;
    socket.listen(
      (data) {
        if (data is! String || data.length > 400) {
          return;
        }
        final Object? message;
        try {
          message = jsonDecode(data);
        } on FormatException {
          return;
        }
        switch (message) {
          case {'t': 'join', 'key': final String key, 'name': final String name}
              when player == null:
            player = _join(socket, key, name);
          case {'t': 'buzz'}:
            if (player case final player?) {
              _buzz(player);
            }
          case {'t': 'pong'}:
            if (player case final player?) {
              _pong(player);
            }
        }
      },
      onDone: () {
        _sockets.remove(socket);
        final gone = player;
        if (gone != null && identical(gone._socket, socket)) {
          gone._socket = null;
          _changed();
        }
      },
      onError: (Object _) {},
    );
  }

  QuizPlayer? _join(WebSocket socket, String key, String name) {
    if (key.length < 8 || key.length > 64) {
      return null;
    }
    var player = _players.where((p) => p._key == key).firstOrNull;
    if (player == null) {
      if (_players.length >= maxPlayers) {
        socket.add(jsonEncode({'t': 'full'}));
        return null;
      }
      final colour = colours
          .firstWhere((colour) => _players.every((p) => p.colour != colour));
      player = QuizPlayer._(key, _nameFor(name, colour), colour);
      _players.add(player);
    }
    unawaited(player._socket?.close());
    player
      .._socket = socket
      .._trips.clear();
    _pings ??= Timer.periodic(_pingEvery, (_) => _players.forEach(_ping));
    _ping(player);
    _send(player);
    _changed();
    return player;
  }

  /// [wanted] made short and clean, and not someone else's; the colour's
  /// name when nothing is left of it.
  String _nameFor(String wanted, LearnColour colour) {
    String short(String text, int length) =>
        String.fromCharCodes(text.runes.take(length)).trim();
    final word = colour.word(text.language);
    var name = short(
        wanted.replaceAll(RegExp(r'[\p{C}\s]+', unicode: true), ' ').trim(),
        maxName);
    if (name.isEmpty) {
      name = word[0].toUpperCase() + word.substring(1);
    }
    bool taken(String name) =>
        _players.any((p) => p.name.toLowerCase() == name.toLowerCase());
    final base = short(name, maxName - 2);
    for (var n = 2; taken(name); n++) {
      name = '$base $n';
    }
    return name;
  }

  void _ping(QuizPlayer player) {
    if (player._socket case final socket?) {
      player._pinged = _elapsed();
      socket.add('{"t":"ping"}');
    }
  }

  void _pong(QuizPlayer player) {
    final pinged = player._pinged;
    if (pinged == null) {
      return;
    }
    player
      .._pinged = null
      .._trips.add(_elapsed() - pinged);
    if (player._trips.length > 5) {
      player._trips.removeAt(0);
    }
  }

  /// Shows every phone its [view]; those of [open] may buzz.
  void show(QuizView Function(int player) view, {Set<int> open = const {}}) {
    _view = view;
    _open
      ..clear()
      ..addAll(open);
    _deciding?.cancel();
    _deciding = null;
    _buzzes.clear();
    _players.forEach(_send);
  }

  void _send(QuizPlayer player) {
    final socket = player._socket;
    if (socket == null) {
      return;
    }
    final view = _view?.call(_players.indexOf(player));
    socket.add(jsonEncode({
      't': 'show',
      'me': player.name,
      'color': player.colour.hex,
      'top': view?.top ?? '',
      'big': view?.big ?? '',
      'buzz': view?.canBuzz ?? false,
      'turn': view?.isTurn ?? false,
      'scores': [
        for (final (:name, :hex, :score) in view?.scores ?? const [])
          {'n': name, 'c': hex, 's': score},
      ],
    }));
  }

  void _buzz(QuizPlayer player) {
    final index = _players.indexOf(player);
    if (!_open.contains(index) || _buzzes.containsKey(index)) {
      return;
    }
    _buzzes[index] = _elapsed() - player._delay;
    if (_deciding != null) {
      return;
    }
    // Someone further from the Wi-Fi may have been faster: their buzz can
    // still be on its way.
    final wait = [
      for (final (i, other) in _players.indexed)
        if (_open.contains(i) && !_buzzes.containsKey(i) && other.isConnected)
          other._delay,
    ].fold(Duration.zero, (a, b) => a > b ? a : b);
    if (wait == Duration.zero) {
      _decide();
    } else {
      _deciding = Timer(wait < _longestWait ? wait : _longestWait, _decide);
    }
  }

  void _decide() {
    _deciding = null;
    if (_buzzes.isEmpty) {
      return;
    }
    final first =
        _buzzes.entries.reduce((a, b) => a.value <= b.value ? a : b).key;
    _buzzes.clear();
    _open.clear();
    onBuzz(first);
  }

  /// Takes the player [index] out, before the quiz starts.
  void remove(int index) {
    final player = _players.removeAt(index);
    player._socket?.add('{"t":"gone"}');
    unawaited(player._socket?.close());
    player._socket = null;
    _changed();
  }

  /// For tests: as if a message took [trip] there and back.
  @visibleForTesting
  void setTrip(int player, Duration trip) => _players[player]._trips
    ..clear()
    ..add(trip);

  /// The players from the best on, with their [scores].
  List<({String name, String hex, int score})> ranking(List<int> scores) {
    final order = [
      for (var i = 0; i < math.min(scores.length, _players.length); i++) i
    ]..sort((a, b) => scores[a] != scores[b] ? scores[b] - scores[a] : a - b);
    return [
      for (final i in order)
        (
          name: _players[i].name,
          hex: _players[i].colour.hex,
          score: scores[i],
        ),
    ];
  }
}
