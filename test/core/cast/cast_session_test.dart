import 'dart:typed_data';
import 'dart:io';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/cast/cast.dart';
import 'package:lumifx/src/core/cast/cast_session.dart';

import '../../support/fake_cast_tv.dart';

Future<void> _soon() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  late FakeCastTv tv;

  setUp(() async => tv = await FakeCastTv.start());
  tearDown(() => tv.close());

  test('starts the viewer, shows pictures, and closes it', () async {
    final session = await FakeCastTv.cast(tv.device);
    session.show(Uri.parse('http://192.168.1.2:8080/a.png'), title: 'Tale');
    await _soon();
    expect(tv.heard.map((m) => (m.$1, m.$2['type'])), [
      ('connection', 'CONNECT'),
      ('receiver', 'LAUNCH'),
      ('connection', 'CONNECT'),
      ('media', 'LOAD'),
    ]);
    expect(tv.pictures, [Uri.parse('http://192.168.1.2:8080/a.png')]);
    final load = tv.heard.last.$2;
    expect(load['sessionId'], 'S-${CastSession.viewer}');
    expect(load['requestId'], isA<int>());

    await session.stop();
    await _soon();
    expect(tv.heard.map((m) => m.$2['type']), containsAllInOrder(['STOP']));
    expect(tv.isLeft, isTrue);
    expect(session.isClosed, isTrue);
  });

  test('answers its pings, and lets go when something else is put on',
      () async {
    final session = await FakeCastTv.cast(tv.device);
    tv.ping();
    await _soon();
    expect(tv.heard.last.$1, 'heartbeat');
    expect(tv.heard.last.$2, {'type': 'PONG'});
    tv.status([CastSession.viewer]);
    await _soon();
    expect(session.isClosed, isFalse);
    tv.status(['FILMS']);
    await _soon();
    expect(session.isClosed, isTrue);
  });

  test('a television that does not answer is given up', () async {
    tv.isStuck = true;
    await expectLater(
        FakeCastTv.cast(tv.device), throwsA(isA<CastException>()));
    await tv.close();
    await expectLater(
        FakeCastTv.cast(tv.device), throwsA(isA<CastException>()));
  });

  test('messages keep their shape, however they are cut', () {
    final message = (
      from: 'a',
      to: 'b',
      channel: 'c',
      text: 'Perché no? ${'è' * 300}',
    );
    final bytes = [...encodeCast(message), ...encodeCast(message)];
    final reader = CastReader();
    expect([
      for (final byte in bytes) ...reader.add([byte])
    ], [
      message,
      message
    ]);
    expect(() => CastReader().add([0xFF, 0xFF, 0xFF, 0xFF]),
        throwsFormatException);
    expect(() => CastReader().add([0, 0, 0, 3, 0x12, 9, 1]),
        throwsFormatException);
  });

  test('loudspeakers have no picture', () {
    CastDevice? of(Map<String, String> about) => NsdCastDiscovery.deviceOf(
        (name: 'x', host: '192.168.1.9', port: 8009, about: about));
    expect(of({'ca': '4', 'fn': 'Kitchen'}), isNull);
    expect(of({'ca': '463365', 'fn': 'Salotto', 'id': '1'})?.name, 'Salotto');
    expect(of({})?.name, 'x');
  });

  test('a television that hangs up at once is no error of the app', () async {
    final errors = <Object>[];
    await runZonedGuarded(() async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((socket) {
        socket.done.ignore();
        socket.listen((_) {}, onError: (Object _) {});
        // SO_LINGER at zero: a reset instead of a goodbye.
        socket
          ..setRawOption(RawSocketOption(
              1, 13, Uint8List.fromList([1, 0, 0, 0, 0, 0, 0, 0])))
          ..destroy();
      });
      await expectLater(
          CastSession.start(tv.device,
              patience: const Duration(milliseconds: 300),
              connect: (_) => Socket.connect('127.0.0.1', server.port)),
          throwsA(isA<CastException>()));
      await _soon();
      await server.close();
    }, (error, _) => errors.add(error));
    expect(errors, isEmpty);
  }, testOn: 'linux');
}
