import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/fun/quiz_phones.dart';
import 'package:lumifx/src/features/learn/colour_words.dart';

const _text = (
  title: 'Quiz',
  name: 'Name?',
  join: 'Join',
  full: 'Full',
  lost: 'Lost',
  wrongCode: 'Wrong code',
  language: 'en',
);

/// A player's browser.
class _Phone {
  _Phone(this._socket) {
    _socket.listen((data) {
      final message = jsonDecode(data as String) as Map<String, Object?>;
      if (message['t'] == 'ping') {
        if (answersPings) {
          send({'t': 'pong'});
        }
      } else {
        shown.add(message);
      }
    }, onDone: () => closed = true);
  }

  static Future<_Phone> open(Uri link) async => _Phone(await WebSocket.connect(
      link.replace(scheme: 'ws', path: '/play').toString()));

  final WebSocket _socket;
  final shown = <Map<String, Object?>>[];
  bool closed = false;
  bool answersPings = true;

  void send(Map<String, Object?> message) => _socket.add(jsonEncode(message));
  void join(String name, {String? key}) =>
      send({'t': 'join', 'name': name, 'key': key ?? 'key-of-$name-1234'});
  void buzz() => send({'t': 'buzz'});
  Future<void> close() => _socket.close();
}

Future<void> _wait([int ms = 40]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late QuizPhones phones;
  late Uri link;
  final buzzed = <int>[];

  setUp(() async {
    buzzed.clear();
    phones = QuizPhones(text: _text, onBuzz: buzzed.add);
    link = await phones.start(InternetAddress.loopbackIPv4);
  });
  tearDown(() => phones.dispose());

  Future<_Phone> joined(String name, {String? key}) async {
    final phone = await _Phone.open(link)
      ..join(name, key: key);
    await _wait();
    return phone;
  }

  test('the page and the game need the code', () async {
    final client = HttpClient();
    addTearDown(client.close);
    Future<HttpClientResponse> get(Uri uri) async =>
        (await client.getUrl(uri)).close();
    final page = await get(link);
    expect(page.statusCode, HttpStatus.ok);
    expect(page.headers.value('content-security-policy'),
        contains("default-src 'none'"));
    expect(await page.transform(utf8.decoder).join(), contains('Join'));
    final wrong = link.replace(queryParameters: {'c': 'nope'});
    expect((await get(wrong)).statusCode, HttpStatus.forbidden);
    await expectLater(_Phone.open(wrong), throwsA(isA<WebSocketException>()));
  });

  test('players join with a name and a colour of their own', () async {
    var changes = 0;
    phones.addListener(() => changes++);
    phones.show((_) => const QuizView(big: 'Wait'));
    final anna = await joined('  Anna\n ');
    await joined('anna', key: 'another-phone');
    await joined('', key: 'a-third-phone');
    await joined('A name that never ends', key: 'a-fourth-phone');
    expect(phones.players.map((p) => p.name),
        ['Anna', 'anna 2', 'Green', 'A name that ne']);
    expect(phones.players.map((p) => p.colour), [
      LearnColour.red,
      LearnColour.blue,
      LearnColour.green,
      LearnColour.yellow,
    ]);
    expect(changes, 4);
    expect(anna.shown.single, containsPair('me', 'Anna'));
    expect(anna.shown.single, containsPair('color', LearnColour.red.hex));
    expect(anna.shown.single, containsPair('big', 'Wait'));
  });

  test('only those who may buzz do, and only the first counts', () async {
    final anna = await joined('Anna');
    final leo = await joined('Leo');
    anna.buzz();
    await _wait();
    expect(buzzed, isEmpty, reason: 'no question yet');

    phones.show((_) => const QuizView(big: 'Go', canBuzz: true), open: {1});
    anna.buzz();
    await _wait(120);
    expect(buzzed, isEmpty, reason: 'out for this question');
    leo.buzz();
    await _wait(120);
    leo.buzz();
    anna.buzz();
    await _wait(120);
    expect(buzzed, [1]);
  });

  test('the first to press wins, not the first to arrive', () async {
    final near = await joined('Near');
    final far = await joined('Far');
    near.answersPings = far.answersPings = false;
    phones.show((_) => const QuizView(big: 'Go', canBuzz: true), open: {0, 1});
    phones
      ..setTrip(0, const Duration(milliseconds: 4))
      ..setTrip(1, const Duration(milliseconds: 140));
    near.buzz();
    await _wait(20);
    expect(buzzed, isEmpty, reason: 'the far one may have been faster');
    far.buzz();
    await _wait(120);
    expect(buzzed, [1]);

    // Too late even so.
    phones.show((_) => const QuizView(big: 'Go', canBuzz: true), open: {0, 1});
    near.buzz();
    await _wait(110);
    far.buzz();
    await _wait(110);
    expect(buzzed, [1, 0]);
  });

  test('a phone that comes back finds its place', () async {
    phones.show((player) => QuizView(big: 'Player $player'));
    final anna = await joined('Anna', key: 'the-phone-of-anna');
    await joined('Leo');
    await anna.close();
    await _wait();
    expect(phones.players.first.isConnected, isFalse);
    final again = await joined('Someone', key: 'the-phone-of-anna');
    expect(phones.players.map((p) => p.name), ['Anna', 'Leo']);
    expect(phones.players.first.isConnected, isTrue);
    expect(again.shown.single, containsPair('big', 'Player 0'));
  });

  test('a full quiz says so; one taken out can come back in', () async {
    for (var i = 0; i < QuizPhones.maxPlayers; i++) {
      await joined('P$i');
    }
    final late_ = await joined('Late');
    expect(late_.shown.single, {'t': 'full'});
    phones.remove(3);
    await _wait();
    expect(phones.players, hasLength(QuizPhones.maxPlayers - 1));
    final next = await joined('Next');
    expect(next.shown.single, containsPair('me', 'Next'));
    expect(phones.players.map((p) => p.colour).toSet(),
        hasLength(QuizPhones.maxPlayers));
  });

  test('nonsense is ignored', () async {
    final anna = await joined('Anna');
    anna
      ..send({'t': 'join', 'name': 'Two', 'key': 'x'})
      ..send({'t': 'what'})
      .._socket.add('not json')
      .._socket.add([1, 2, 3])
      .._socket.add('[]');
    await _wait();
    expect(anna.closed, isFalse);
    expect(phones.players, hasLength(1));
  });

  test('the ranking, the best first', () async {
    for (final name in ['A', 'B', 'C']) {
      await joined(name);
    }
    expect(phones.ranking([1, 3, 1]).map((r) => '${r.name}${r.score}'),
        ['B3', 'A1', 'C1']);
  });

  test('at the end every phone is let go, also one there was no room for',
      () async {
    final all = [
      for (var i = 0; i <= QuizPhones.maxPlayers; i++) await joined('P$i'),
    ];
    expect(all.last.shown.single, {'t': 'full'});
    await phones.stop();
    await _wait(80);
    expect(all.map((phone) => phone.closed), everyElement(isTrue));
  });
}
