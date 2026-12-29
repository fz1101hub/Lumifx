import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/lamps/lamp.dart';
import 'package:lumifx/src/core/lamps/lamp_finder.dart';
import 'package:lumifx/src/core/lamps/lamp_session.dart';
import 'package:lumifx/src/core/lamps/lifx.dart';
import 'package:lumifx/src/core/lamps/nanoleaf.dart';
import 'package:lumifx/src/core/lamps/udp_talk.dart';
import 'package:lumifx/src/core/lamps/wiz.dart';

import '../../support/fake_lamps.dart';

LightFrame _frame(String hex, [double brightness = 1]) =>
    LightFrame(LightColor.fromHex(hex), brightness);

/// Switched off at the wall.
class _Gone implements LampLink {
  @override
  Object? noSuchMethod(Invocation invocation) => invocation.memberName == #close
      ? null
      : Future<Never>.error(const LampSilent(LampBrand.wiz));
}

void main() {
  setUp(() => HttpOverrides.global = null);

  group('colours', () {
    test('go to hue and saturation and back', () {
      for (final hex in ['#FF0000', '#00FF00', '#2040FF', '#FFC26B']) {
        final color = LightColor.fromHex(hex);
        final hue = hueOf(color);
        expect(fullColor(colorOfHue(hue.hue, hue.saturation)).toHex(),
            fullColor(color).toHex());
      }
      expect(hueOf(LightColor.black).saturation, 0);
    });

    test('a blue is the coldest white, a candle a warm one', () {
      expect(kelvinOf(LightColor.fromHex('#2040FF')), 6500);
      expect(kelvinOf(LightColor.fromHex('#FFB45C')), lessThan(3000));
    });
  });

  group('WiZ', () {
    test('signs as the maker\'s app does', () {
      // The known answer of pywizlight's own test.
      final message = jsonDecode(utf8.decode(Wiz.message(
        'setPilot',
        params: const {'state': true},
        key: '00112233445566778899aabbccddeeff',
        now: DateTime.fromMillisecondsSinceEpoch(1790441723 * 1000),
      ))) as Map;
      expect(message['params'], {'state': true, 'sigTs': 1790441723});
      expect(message['hmac'], 'vARMv4JpVsxYabcBovABd25ISBzYT8+71v0CUtpU1sg=');
      expect(Wiz.bytesOfKey('not a key'), isNull);
      expect(Wiz.bytesOfKey('00:11:22:33:44:55:66:77'), hasLength(8));
    });

    test('shows colours, whites and the dark', () {
      Map<String, Object?> pilot(LightFrame frame,
              [LampColours colours = LampColours.all]) =>
          Wiz.pilotOf(frame, colours);
      expect(pilot(_frame('#FF0000', 0.8)),
          {'state': true, 'r': 255, 'g': 0, 'b': 0, 'dimming': 80});
      // Dimmer than its dimmer goes: the colour is mixed darker.
      expect(pilot(_frame('#FF0000', 0.05)),
          {'state': true, 'r': 128, 'g': 0, 'b': 0, 'dimming': 10});
      expect(pilot(_frame('#FFFFFF')).keys, contains('temp'));
      expect(pilot(LightFrame.off), {'state': false});
      expect(pilot(_frame('#FF0000'), LampColours.whites).keys,
          ['state', 'temp', 'dimming']);
      expect(pilot(_frame('#FF0000'), LampColours.one),
          {'state': true, 'dimming': 100});
    });

    test('a plug is no lamp', () {
      Lamp? lamp(String? module) => Wiz.lampOf(
          '10.0.0.2',
          utf8.encode(jsonEncode({
            'method': 'getSystemConfig',
            'result': {
              'mac': 'A8BB50D46A1C',
              if (module != null) 'moduleName': module
            },
          })));
      expect(lamp('ESP10_SOCKET_06'), isNull);
      expect(lamp('ESP01_SHRGB_03')!.colours, LampColours.all);
      expect(lamp('ESP21_SHTW_01')!.colours, LampColours.whites);
      expect(lamp('ESP06_SHDW9_01')!.colours, LampColours.one);
      expect(lamp(null)!.name, 'WiZ 6A1C');
    });
  });

  group('LIFX', () {
    test('writes the packet of the maker\'s own example', () {
      // lan.developer.lifx.com/docs/encoding-a-packet: a light to green.
      final packet = LifxMessage(
        Lifx.setColor,
        serial: 'd073d5001337',
        source: 2,
        sequence: 1,
        wantsAcknowledgement: true,
        payload:
            Lifx.colorPayload(Lifx.hsbkOf(_frame('#00FF00')), Duration.zero),
      ).bytes;
      expect(packet, [
        0x31, 0, 0, 0x14, 2, 0, 0, 0, //
        0xd0, 0x73, 0xd5, 0, 0x13, 0x37, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1,
        0, 0, 0, 0, 0, 0, 0, 0, 102, 0, 0, 0,
        0, 0x55, 0x55, 0xff, 0xff, 0xff, 0xff, 0xac, 0x0d, 0, 0, 0, 0,
      ]);
      final read = LifxMessage.read(packet)!;
      expect((read.type, read.serial, read.sequence),
          (Lifx.setColor, 'd073d5001337', 1));
      expect(LifxMessage.read(Uint8List(40)), isNull);
    });

    test('a light that is off takes its colour before it comes on', () async {
      final fake = FakeLifxLamp('127.0.10.1', on: false);
      await fake.plug();
      addTearDown(fake.close);
      final talk = UdpTalk();
      addTearDown(talk.close);
      final link = LifxLink(
          Lamp(
            brand: LampBrand.lifx,
            serial: fake.serial,
            host: fake.host,
            port: Lifx.port,
            name: 'Desk',
          ),
          talk);
      final was = fake.color;
      final before = await link.state();
      expect(before.isOn, isFalse);
      await link.begin();
      await link.show([_frame('#FF0000')], Duration.zero);
      await link.show([_frame('#0000FF')], Duration.zero);
      expect(fake.taken, ['color', 'on', 'color']);
      await link.putBack(before);
      expect(fake.on, isFalse);
      expect(fake.color, was);
    });
  });

  group('Nanoleaf', () {
    test('a packet has the colour of its part for every panel', () {
      expect(
        Nanoleaf.packet([10, 300], [_frame('#FF0000'), _frame('#0000FF', 0.5)],
            const Duration(milliseconds: 200)),
        [0, 2, 0, 10, 255, 0, 0, 0, 0, 2, 1, 44, 0, 0, 128, 0, 0, 2],
      );
    });

    test('plays on the panels and gives them their effect back', () async {
      final fake = FakePanels('127.0.10.2');
      await fake.plug();
      addTearDown(fake.close);
      final talk = UdpTalk();
      addTearDown(talk.close);
      final lamp = Nanoleaf.lampOf(fake.service)!;
      await expectLater(
          NanoleafLink(lamp, talk).join(), throwsA(isA<LampRefused>()));
      await expectLater(NanoleafLink(lamp, talk, token: 'old').state(),
          throwsA(isA<LampRefused>()));
      fake.held = true;
      final token = await NanoleafLink(lamp, talk).join();
      final link = NanoleafLink(lamp, talk, token: token);
      addTearDown(link.close);
      final before = await link.state();
      expect(before.own, {'brightness': 60, 'effect': 'Northern Lights'});
      await link.begin();
      expect(fake.effect, '*ExtControl*');
      await link.show([
        _frame('#FF0000'),
        _frame('#00FF00'),
        _frame('#0000FF'),
      ], Duration.zero);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      // From left to right, and nothing for the controller.
      expect(fake.colours, {
        10: [255, 0, 0],
        20: [0, 255, 0],
        30: [0, 0, 255],
      });
      await link.putBack(before);
      expect(fake.effect, 'Northern Lights');
      expect(fake.state['brightness'], {'value': 60});
    });
  });

  test('finds each lamp once, and no plug', () async {
    final wiz = FakeWizLamp('127.0.11.1');
    final plug =
        FakeWizLamp('127.0.11.2', mac: 'a8bb50000002', module: 'ESP10_SOCKET');
    final lifx = FakeLifxLamp('127.0.11.3');
    final panels = FakePanels('127.0.11.4');
    for (final lamp in [wiz, plug, lifx]) {
      await lamp.plug();
      addTearDown(lamp.close);
    }
    final found = await finderOf(
      () => [for (var i = 1; i < 60; i++) '127.0.11.$i'],
      panels: [panels],
    ).find(timeout: const Duration(seconds: 1)).toList();
    expect({
      for (final lamp in found) lamp.id: (lamp.name, lamp.host)
    }, {
      'lamp:wiz:a8bb50000001': ('WiZ 0001', '127.0.11.1'),
      'lamp:lifx:d073d5000001': ('Desk', '127.0.11.3'),
      'lamp:nanoleaf:aa:bb:cc': ('Shapes 1A2B', '127.0.11.4'),
    });
    expect(found, hasLength(3));
  });

  test('looks at every address around the phone but its own', () {
    final around =
        NetworkLampFinder.neighboursOf(InternetAddress('192.168.1.40'));
    expect(around, hasLength(253));
    expect(around, isNot(contains('192.168.1.40')));
    expect(around.first, '192.168.1.1');
  });

  test('a lamp is kept as it was, and what is not one is dropped', () {
    const lamp = Lamp(
      brand: LampBrand.nanoleaf,
      serial: 'x',
      host: '10.0.0.9',
      port: 16021,
      name: 'Wall',
      zones: 3,
      room: 'r1',
    );
    final read = Lamp.fromJson(jsonDecode(jsonEncode(lamp.toJson())))!;
    expect(read.toJson(), lamp.toJson());
    expect(read.slots, [
      'lamp:nanoleaf:x#0',
      'lamp:nanoleaf:x#1',
      'lamp:nanoleaf:x#2',
    ]);
    expect(Lamp.fromJson({'brand': 'other', 'serial': 'x'}), isNull);
    expect(Lamp.fromJson('x'), isNull);
  });

  test('a lamp off at the wall joins in when it is back, elsewhere', () async {
    final here = FakeWizLamp('127.0.12.1')..unplugged = true;
    final there = FakeWizLamp('127.0.12.2');
    await here.plug();
    await there.plug();
    addTearDown(here.close);
    addTearDown(there.close);
    final talk = UdpTalk();
    final lamp = Lamp(
      brand: LampBrand.wiz,
      serial: here.mac,
      host: here.host,
      port: Wiz.port,
      name: 'Hall',
    );
    final session = LampSession(
      lamps: [lamp],
      link: (lamp) => WizLink(lamp, talk),
      locate: (lamp) async => Lamp(
        brand: lamp.brand,
        serial: lamp.serial,
        host: there.host,
        port: lamp.port,
        name: lamp.name,
      ),
      onClosed: talk.close,
    );
    expect(await session.meet(within: const Duration(milliseconds: 100)), 0);
    expect(session.before, [LightFrame.off]);
    final clock = Stopwatch()..start();
    const tick = Duration(milliseconds: 40);
    while (there.taken.isEmpty && clock.elapsed < const Duration(seconds: 12)) {
      session.update({lamp.id: _frame('#FF0000')}, tick);
      await Future<void>.delayed(tick);
    }
    expect(there.taken.first, {
      'state': true,
      'r': 255,
      'g': 0,
      'b': 0,
      'dimming': 100,
    });
    await session.close();
    await session.putBack();
    expect(there.pilot, {'state': true, 'temp': 2700, 'dimming': 40});
    session.letGo();
  });

  test('a lamp that stays off is looked for less and less', () async {
    final talk = UdpTalk();
    const lamp = Lamp(
      brand: LampBrand.wiz,
      serial: 'a8bb50000001',
      host: '127.0.12.9',
      port: Wiz.port,
      name: 'Cellar',
    );
    var now = DateTime(2026, 6, 15, 21);
    final searches = <int>[];
    final start = now;
    final session = LampSession(
      lamps: [lamp],
      link: (_) => _Gone(),
      locate: (_) async {
        searches.add(now.difference(start).inMinutes);
        return null;
      },
      onClosed: talk.close,
      clock: () => now,
    );
    for (var second = 0; second < 3600; second += 2) {
      now = start.add(Duration(seconds: second));
      session.update({
        lamp.id: _frame(second % 4 == 0 ? '#FF0000' : '#0000FF'),
      }, const Duration(seconds: 2));
      await Future<void>.delayed(Duration.zero);
    }
    expect(searches, [0, 1, 3, 7, 15, 30, 45]);
    await session.close();
    session.letGo();
  });
}
