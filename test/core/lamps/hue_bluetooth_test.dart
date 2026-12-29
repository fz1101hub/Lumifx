import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/color/light_color.dart';
import 'package:lumifx/src/core/effects/engine/light_frame.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/hue_bluetooth.dart';
import 'package:lumifx/src/core/lamps/lamp.dart';
import 'package:lumifx/src/core/lamps/lamp_session.dart';

import '../../support/fake_hue_ble.dart';

const _red = LightColor(1, 0, 0);

void main() {
  // The bytes are those the tests of HueBLE know the lamps to take.
  test('commands are as the lamps take them', () {
    String told(List<int> bytes) => hex(bytes);
    expect(told(HueBle.command(on: true)), '010101');
    expect(told(HueBle.command(on: false)), '010100');
    expect(told(HueBle.command(on: false, brightness: 100)), '010100020164');
    expect(told(HueBle.command(mirek: 100)), '03026400');
    expect(told(HueBle.command(xy: (x: 0.5, y: 0.5))), '0404ff7fff7f');
    expect(
        told(
            HueBle.command(on: false, transition: const Duration(seconds: 10))),
        '01010005026400');
    expect(told(HueBle.command(mirek: 500, effect: 1, speed: 100)),
        '0302f401060101080164');
    expect(
        told(HueBle.command(
          xy: (x: 0.3, y: 0.3),
          transition: const Duration(seconds: 100),
          effect: 2,
          speed: 150,
        )),
        '0404cc4ccc4c0502e803060102080196');
  });

  List<int> bytes(String hex) => [
        for (var i = 0; i < hex.length; i += 2)
          int.parse(hex.substring(i, i + 2), radix: 16),
      ];

  test('what the lamps say is understood', () {
    final colour =
        HueBle.readState(bytes('01010102015004049bc54f3606010108015e'));
    expect(colour.on, isTrue);
    expect(colour.brightness, 0x50);
    expect(colour.xy!.x, closeTo(0.772, 0.001));
    expect(colour.xy!.y, closeTo(0.212, 0.001));
    expect(colour.mirek, isNull);
    expect(colour.effect, 1);
    expect(colour.speed, 0x5e);

    final white = HueBle.readState(bytes('01010102015003022c0106010108015e'));
    expect(white.mirek, 300);
    expect(white.xy, isNull);

    // Cut short, or something else: what there is of it.
    expect(HueBle.readState(bytes('0101000202')).on, isFalse);
    expect(HueBle.readState(const []).on, isNull);
    expect(HueBle.readWhites(bytes('01029900' '0202f401')),
        (coldest: 153, warmest: 500));
    expect(HueBle.readWhites(const []), HueBle.usualWhites);
  });

  HueBluetooth phoneOf(BleRadio radio) => HueBluetooth(radio,
      linger: const Duration(milliseconds: 40), pause: Duration.zero);

  Lamp found(FakeHueLamp lamp, {LampColours colours = LampColours.all}) => Lamp(
        brand: LampBrand.hueBluetooth,
        serial: lamp.id,
        host: lamp.id,
        port: 0,
        name: 'Hue',
        colours: colours,
      );

  FakeHueLamp paired(String id,
          {bool whole = true, bool colours = true, bool whites = true}) =>
      FakeHueLamp(id, whole: whole, colours: colours, whites: whites)
        ..knowsPhone = true
        ..knownToPhone = true;

  test('a lamp is found, and found again with its name', () async {
    final radio = FakeBleRadio([FakeHueLamp('A')]);
    final lamps = await phoneOf(radio).find().toList();
    expect([for (final l in lamps) l.name], ['Hue', 'Hue color lamp']);
    expect(lamps.first.isSame(lamps.last), isTrue);
    expect(lamps.first.isBluetooth, isTrue);
  });

  test('a lamp is paired once it can be, and says what it is', () async {
    final lamp = FakeHueLamp('A', givenName: 'Desk', colours: false);
    final radio = FakeBleRadio([lamp])..stumbles = 1;
    final phone = phoneOf(radio);
    await expectLater(phone.join(found(lamp)), throwsA(isA<LampRefused>()));
    lamp.open = true;
    final joined = await phone.join(found(lamp));
    expect(joined.name, 'Desk');
    expect(joined.serial, '0017880102030405');
    expect(joined.host, 'A');
    expect(joined.colours, LampColours.whites);
    // Let go of after a while, for other phones.
    expect(lamp.connected, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(lamp.connected, isFalse);
  });

  test('a lamp that has forgotten the phone is paired again', () async {
    final lamp = FakeHueLamp('A')
      ..knownToPhone = true
      ..open = true;
    final phone = phoneOf(FakeBleRadio([lamp]));
    await phone.join(found(lamp));
    expect(lamp.knowsPhone, isTrue);
    expect(lamp.connections, 2);
    // Held on to from then.
    final link = phone.link(found(lamp));
    await link.state();
    expect(lamp.connections, 2);
    link.close();
  });

  test('a plug, a lamp that is off and a phone with no Bluetooth', () async {
    final plug = FakeHueLamp('A',
        colours: false, whites: false, dims: false, whole: false)
      ..open = true;
    final away = FakeHueLamp('B')..away = true;
    final radio = FakeBleRadio([plug, away]);
    final phone = phoneOf(radio);
    await expectLater(phone.join(found(plug)), throwsA(isA<NotALamp>()));
    await expectLater(phone.join(found(away)), throwsA(isA<LampSilent>()));
    radio.now = BleState.off;
    away.away = false;
    await expectLater(
        phone.join(found(away)),
        throwsA(isA<BluetoothClosed>()
            .having((error) => error.state, 'state', BleState.off)));
    expect(away.connections, 0);
  });

  test('what it is known by is asked twice, and not made up', () async {
    final lamp = FakeHueLamp('A', givenName: 'Desk')..open = true;
    final radio = FakeBleRadio([lamp])
      ..hiccups[HueBle.number.id] = const BleAway('timeout')
      ..hiccups[HueBle.name.id] = const BleAway('timeout');
    final phone = phoneOf(radio);
    final joined = await phone.join(found(lamp));
    expect(joined.serial, '0017880102030405');
    expect(joined.name, 'Hue', reason: 'the name can wait');
  });

  test('one that hangs up once it is paired is called again', () async {
    final lamp = FakeHueLamp('A')..open = true;
    final radio = FakeBleRadio([lamp])
      ..hiccups[HueBle.number.id] = const BleAway('deviceDisconnected');
    radio.onHiccup = () => radio.cut(lamp);
    final joined = await phoneOf(radio).join(found(lamp));
    expect(joined.serial, '0017880102030405');
    expect(lamp.connections, 2);

    // An Android phone tells of the question first, then of the lamp.
    final other = FakeHueLamp('B')..open = true;
    final android = FakeBleRadio([other])
      ..hiccups[HueBle.number.id] = const BleAway('deviceDisconnected');
    android.onHiccup = () {
      other.connected = false;
      Timer(const Duration(milliseconds: 1), () => android.cut(other));
    };
    expect(
        (await phoneOf(android).join(found(other))).serial, '0017880102030405');
  });

  test('a connection lost while pairing is no refusal', () async {
    final lamp = FakeHueLamp('A')..open = true;
    final radio = FakeBleRadio([lamp])..slips = 1;
    final joined = await phoneOf(radio).join(found(lamp));
    expect(joined.serial, '0017880102030405');
  });

  test('only a lamp that says no costs the phone its pairing', () async {
    // Paired by the Hue app, and not to be paired again without it.
    final lamp = paired('A');
    final radio = FakeBleRadio([lamp])
      ..hiccups[HueBle.power.id] = const BleAway('timeout');
    final phone = phoneOf(radio);
    expect((await phone.join(found(lamp))).serial, '0017880102030405');
    expect(lamp.knownToPhone, isTrue);
    // Nor what may be a no, or a connection lost at the wrong time.
    final other = paired('B');
    final doubt = FakeBleRadio([other])
      ..hiccups[HueBle.power.id] = const BleRefused.perhaps('unknown 137');
    await phoneOf(doubt).join(found(other));
    expect(other.knownToPhone, isTrue);
  });

  test('a lamp shows each frame and is put back', () async {
    final lamp = paired('A')
      ..effect = 1
      ..speed = 40;
    final link = phoneOf(FakeBleRadio([lamp])).link(found(lamp));
    final before = await link.state();
    expect(before.isOn, isTrue);
    expect(before.frame.brightness, closeTo(100 / 254, 0.001));
    await link.begin();
    await link
        .show(const [LightFrame(_red, 1)], const Duration(milliseconds: 200));
    expect(lamp.on, isTrue);
    expect(lamp.brightness, 254);
    expect(lamp.xy!.x, greaterThan(0.6));
    expect(lamp.effect, 0, reason: 'its own candle stops');
    expect(lamp.taken.last, startsWith('0007:0101010201fe0404'));
    expect(lamp.taken.last, contains('05020200'));
    await link.show(const [LightFrame.off], Duration.zero);
    expect(lamp.taken.last, '0007:01010005020000');
    await link.putBack(before);
    expect(lamp.on, isTrue);
    expect(lamp.brightness, 100);
    expect(lamp.mirek, 366);
    expect((lamp.effect, lamp.speed), (1, 40));
    link.close();
    await expectLater(link.state(), throwsA(isA<LampSilent>()));
  });

  test('a lamp that was off goes dark before its colour comes back', () async {
    final lamp = paired('A')..on = false;
    final link = phoneOf(FakeBleRadio([lamp])).link(found(lamp));
    final before = await link.state();
    expect(before.shown.isOff, isTrue);
    await link.show(const [LightFrame(_red, 0.5)], Duration.zero);
    expect(lamp.on, isTrue);
    await link.putBack(before);
    expect(lamp.on, isFalse);
    expect(lamp.mirek, 366);
    expect(lamp.looks.skip(1).every((look) => !look.on), isTrue);
    link.close();
  });

  test('an older lamp is told one thing at a time, and only what is new',
      () async {
    final lamp = paired('A', whole: false);
    final link = phoneOf(FakeBleRadio([lamp])).link(found(lamp));
    final before = await link.state();
    await link.begin();
    await link.show(const [LightFrame(_red, 1)], Duration.zero);
    expect([for (final t in lamp.taken) t.substring(0, 4)],
        ['0005', '0003', '0002']);
    await link.show(const [LightFrame(_red, 0.5)], Duration.zero);
    expect(lamp.taken, hasLength(4));
    expect(lamp.taken.last, '0003:7f');
    await link.show(const [LightFrame.off], Duration.zero);
    expect(lamp.on, isFalse);
    await link.putBack(before);
    expect((lamp.on, lamp.brightness, lamp.mirek), (true, 100, 366));
    link.close();
  });

  test('a lamp of whites shows the nearest white', () async {
    final lamp = paired('A', colours: false);
    final link = phoneOf(FakeBleRadio([lamp]))
        .link(found(lamp, colours: LampColours.whites));
    await link
        .show(const [LightFrame(LightColor(1, 0.55, 0.2), 1)], Duration.zero);
    expect(lamp.xy, isNull);
    expect(lamp.mirek, greaterThan(400));
    link.close();
  });

  Future<void> play(LampSession session, double brightness,
      {int frames = 16}) async {
    for (var i = 0; i < frames; i++) {
      session.update({
        for (final slot in session.slots) slot: LightFrame(_red, brightness),
      }, const Duration(milliseconds: 40));
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('a session waits for the first lamp, and goes on without one', () async {
    final desk = paired('A');
    final hall = paired('B')..away = true;
    final radio = FakeBleRadio([desk, hall])
      ..reach = const Duration(milliseconds: 30);
    final phone = phoneOf(radio);
    final session =
        LampSession(lamps: [found(desk), found(hall)], link: phone.link);
    expect(await session.meet(within: const Duration(milliseconds: 5)), 0);
    expect(await session.seek(), 1);
    await play(session, 1);
    expect(desk.brightness, 254);

    // Off and on at the wall: it joins in again by itself.
    radio.cut(desk);
    await play(session, 0.4);
    expect(desk.connections, 2);
    expect(desk.brightness, 102);

    await session.close();
    await session.putBack();
    session.letGo();
    expect((desk.brightness, desk.mirek), (100, 366));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(desk.connected, isFalse);
  });

  test('a lamp back from the wall is told its colour again', () async {
    // An older one, told only what is new.
    final lamp = paired('A', whole: false);
    final radio = FakeBleRadio([lamp]);
    final session =
        LampSession(lamps: [found(lamp)], link: phoneOf(radio).link);
    await session.meet();
    await play(session, 1);
    expect(lamp.xy, isNotNull);
    radio.cut(lamp);
    lamp
      ..xy = null
      ..mirek = 366;
    await play(session, 0.4);
    expect((lamp.connections, lamp.brightness), (2, 102));
    expect(lamp.xy, isNotNull);
    session.letGo();
  });

  test('a lamp is put back even if the command fails once', () async {
    final lamp = paired('A');
    final radio = FakeBleRadio([lamp]);
    final session =
        LampSession(lamps: [found(lamp)], link: phoneOf(radio).link);
    await session.meet();
    await play(session, 1);
    await session.close();
    radio.hiccups[HueBle.all.id] = const BleAway('timeout');
    await session.putBack();
    session.letGo();
    expect((lamp.brightness, lamp.mirek), (100, 366));
  });

  group('in the time it takes', () {
    /// Of a phone and lamps that take it: seconds, for those not there.
    ({FakeBleRadio radio, HueBluetooth phone, LampSession session}) rig(
        FakeAsync async, List<FakeHueLamp> lamps) {
      final radio = FakeBleRadio(lamps)..silence = null;
      final phone = HueBluetooth(radio);
      return (
        radio: radio,
        phone: phone,
        session: LampSession(
          lamps: [for (final lamp in lamps) found(lamp)],
          link: phone.link,
          clock: () => DateTime(2026).add(async.elapsed),
        ),
      );
    }

    void tick(FakeAsync async, LampSession session, double brightness,
        {int times = 1}) {
      for (var i = 0; i < times; i++) {
        session.update({
          for (final slot in session.slots) slot: LightFrame(_red, brightness),
        }, const Duration(milliseconds: 40));
        async.elapse(const Duration(milliseconds: 40));
      }
    }

    test('one that is off does not make the others wait long', () {
      fakeAsync((async) {
        final it = rig(async, [paired('A')..away = true, paired('B')]);
        it.radio.reach = const Duration(milliseconds: 1500);
        int? met;
        Duration? after;
        () async {
          met =
              await it.session.meet(within: const Duration(milliseconds: 1500));
          if (met == 0) {
            met = await it.session.seek();
          }
          after = async.elapsed;
        }();
        async.elapse(const Duration(seconds: 60));
        expect(met, 1);
        expect(after, lessThan(const Duration(seconds: 8)));
        it.session.letGo();
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('those gone at the wall do not hold up the next effect', () {
      fakeAsync((async) {
        final lamps = [
          for (final id in ['A', 'B', 'C']) paired(id),
        ];
        final it = rig(async, lamps);
        unawaited(it.session.meet());
        async.elapse(const Duration(seconds: 1));
        for (final lamp in lamps) {
          it.radio.cut(lamp);
          lamp.away = true;
        }
        Duration? took;
        final from = async.elapsed;
        () async {
          await it.session.close();
          await it.session.putBack();
          it.session.letGo();
          took = async.elapsed - from;
        }();
        async.elapse(const Duration(minutes: 3));
        expect(took, lessThan(const Duration(seconds: 5)));
        // Nor is the phone kept looking for what nobody wants.
        expect(it.radio.tries.length, lessThan(7));
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('no colour of the effect comes after the lamp was put back', () {
      fakeAsync((async) {
        final lamp = paired('A');
        final it = rig(async, [lamp]);
        unawaited(it.session.meet());
        async.elapse(const Duration(seconds: 1));
        tick(async, it.session, 1, times: 20);
        expect(lamp.brightness, 254);
        it.radio
          ..cut(lamp)
          ..reach = const Duration(seconds: 3)
          ..tries.clear();
        // Stopped just as it is being got hold of again.
        for (var i = 0; i < 400 && it.radio.tries.isEmpty; i++) {
          tick(async, it.session, 0.5);
        }
        expect(it.radio.tries, ['A']);
        final before = lamp.taken.length;
        () async {
          await it.session.close();
          await it.session.putBack();
          it.session.letGo();
        }();
        async.elapse(const Duration(seconds: 60));
        expect((lamp.brightness, lamp.mirek), (100, 366));
        expect(lamp.taken, hasLength(before + 1));
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('a lamp is put back when it is stopped soon after being missed', () {
      fakeAsync((async) {
        final lamp = paired('A');
        final it = rig(async, [lamp]);
        unawaited(it.session.meet());
        async.elapse(const Duration(seconds: 1));
        tick(async, it.session, 1, times: 20);
        // Carried out of reach and back, never without power.
        it.radio.cut(lamp);
        lamp.away = true;
        tick(async, it.session, 0.5, times: 350);
        lamp.away = false;
        tick(async, it.session, 0.5, times: 25);
        expect(lamp.brightness, 254);
        () async {
          await it.session.close();
          await it.session.putBack();
          it.session.letGo();
        }();
        async.elapse(const Duration(seconds: 90));
        expect((lamp.brightness, lamp.mirek), (100, 366));
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('a lamp is put back though it does not answer once', () {
      fakeAsync((async) {
        final lamp = paired('A');
        final it = rig(async, [lamp]);
        it.radio.reach = const Duration(milliseconds: 1500);
        unawaited(it.session.meet());
        async.elapse(const Duration(seconds: 3));
        tick(async, it.session, 1, times: 20);
        expect(lamp.brightness, 254);
        it.radio.unanswered = 1;
        () async {
          await it.session.close();
          await it.session.putBack();
          it.session.letGo();
        }();
        async.elapse(const Duration(seconds: 90));
        expect((lamp.brightness, lamp.mirek), (100, 366));
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('Bluetooth is blamed, even if a lamp has just been missed', () {
      fakeAsync((async) {
        final radio = FakeBleRadio([paired('A')..away = true])..silence = null;
        final phone = HueBluetooth(radio);
        BleState? closed;
        Future<void> start() async {
          final session =
              LampSession(lamps: [found(radio.lamps.first)], link: phone.link);
          if (await session.meet() == 0) {
            await session.seek();
          }
          closed = session.bluetoothClosed;
          session.letGo();
        }

        unawaited(start());
        async.elapse(const Duration(seconds: 20));
        expect(closed, isNull);
        radio.now = BleState.off;
        unawaited(start());
        async.elapse(const Duration(seconds: 20));
        expect(closed, BleState.off);
        phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });

    test('a still light comes back, and one that is off is left alone', () {
      fakeAsync((async) {
        final lamp = paired('A');
        final it = rig(async, [lamp]);
        unawaited(it.session.meet());
        async.elapse(const Duration(seconds: 1));
        tick(async, it.session, 1, times: 20);
        it.radio.cut(lamp);
        lamp
          ..away = true
          ..brightness = 200
          ..xy = null
          ..mirek = 366;
        it.radio.tries.clear();
        tick(async, it.session, 1, times: 1500);
        // Twice at first, then every half a minute.
        expect(it.radio.tries.length, inInclusiveRange(3, 4));
        lamp.away = false;
        tick(async, it.session, 1, times: 1000);
        expect(lamp.brightness, 254);
        expect(lamp.xy, isNotNull);
        it.session.letGo();
        it.phone.close();
        async.elapse(const Duration(minutes: 1));
      });
    });
  });

  group('lamps held ready', () {
    const short = Duration(milliseconds: 60);
    HueBluetooth keeper(BleRadio radio,
            {Duration keptFor = const Duration(minutes: 1)}) =>
        HueBluetooth(radio,
            linger: const Duration(milliseconds: 20),
            pause: Duration.zero,
            tryAgain: short,
            keptFor: keptFor);

    test('are there at once, and let go of when out of sight', () async {
      final desk = paired('A');
      final hall = paired('B')..away = true;
      final radio = FakeBleRadio([hall, desk]);
      final phone = keeper(radio)..keep(['B', 'A']);
      addTearDown(phone.close);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(desk.connected, isTrue);
      expect(radio.tries, ['B', 'A']);

      // Switched on again at the wall, the other one is there too.
      hall.away = false;
      await Future<void>.delayed(short * 1.5);
      expect(hall.connected, isTrue);

      final link = phone.link(found(desk));
      await link.state();
      expect(radio.hurried, isEmpty);
      await link.show(const [LightFrame(_red, 1)], Duration.zero);
      expect(radio.hurried, {'A'});
      link.close();
      await Future<void>.delayed(short);
      expect((desk.connected, desk.connections), (true, 1));
      expect(radio.hurried, isEmpty);

      // One an effect plays on goes when it is over.
      final playing = phone.link(found(hall));
      phone.rest();
      await Future<void>.delayed(Duration.zero);
      expect((desk.connected, hall.connected), (false, true));
      playing.close();
      await Future<void>.delayed(Duration.zero);
      expect(hall.connected, isFalse);
      await Future<void>.delayed(short * 2);
      expect((desk.connections, hall.connections), (1, 1));
    });

    test('are no longer held after a while', () async {
      final desk = paired('A');
      final phone = keeper(FakeBleRadio([desk]), keptFor: short)..keep(['A']);
      addTearDown(phone.close);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(desk.connected, isTrue);
      await Future<void>.delayed(short * 2);
      expect(desk.connected, isFalse);
    });

    test('are never paired by themselves', () async {
      final strange = FakeHueLamp('A')..open = true;
      final radio = FakeBleRadio([strange]);
      final phone = keeper(radio)..keep(['A']);
      addTearDown(phone.close);
      await Future<void>.delayed(short * 2);
      expect(strange.knowsPhone, isFalse);
      expect(radio.tries, isEmpty);
      // An effect that wants it does pair it.
      final link = phone.link(found(strange));
      await link.state();
      expect(strange.knowsPhone, isTrue);
      link.close();
    });

    test('are tried anew by an effect that starts meanwhile', () async {
      final desk = paired('A')..away = true;
      final radio = FakeBleRadio([desk])
        ..silence = const Duration(milliseconds: 30);
      final phone = keeper(radio)..keep(['A']);
      addTearDown(phone.close);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final link = phone.link(found(desk));
      final state = link.state();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      desk.away = false;
      expect((await state).isOn, isTrue);
      link.close();
    });

    test('and searched for only when nobody searches for new ones', () async {
      final desk = paired('A');
      final radio = FakeBleRadio([desk]);
      final phone = keeper(radio);
      addTearDown(phone.close);
      final search = phone.find().drain<void>();
      await Future<void>.delayed(Duration.zero);
      phone.keep(['A']);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(radio.tries, isEmpty);
      await search;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(desk.connected, isTrue);
    });
  });

  test('lamps that are off hold up nobody', () async {
    final off = [paired('A')..away = true, paired('B')..away = true];
    final on = paired('C');
    final radio = FakeBleRadio([...off, on])
      ..silence = const Duration(milliseconds: 40);
    final phone = phoneOf(radio);
    Future<void> play() async {
      final session = LampSession(
          lamps: [for (final lamp in radio.lamps) found(lamp)],
          link: phone.link);
      await session.meet(within: const Duration(milliseconds: 5));
      expect(await session.seek(), 1);
      session.letGo();
    }

    await play();
    // The one that is on goes before anyone's second try.
    expect(radio.tries.take(3), ['A', 'B', 'C']);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(on.connected, isFalse);
    radio.tries.clear();
    await play();
    // A was asked at once; then the one that was there the last time.
    expect(radio.tries.take(2), ['A', 'C']);
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });

  test('a lamp keeps through the preferences', () {
    final lamp = found(FakeHueLamp('AA:BB'), colours: LampColours.whites);
    final back = Lamp.fromJson(lamp.toJson())!;
    expect(back.isSame(lamp), isTrue);
    expect(back.isBluetooth, isTrue);
    expect(back.colours, LampColours.whites);
  });
}
