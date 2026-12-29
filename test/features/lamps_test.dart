import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/lamp.dart';
import 'package:lumifx/src/core/lamps/lifx.dart';
import 'package:lumifx/src/core/lamps/wiz.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/bridge/credential_store.dart';
import 'package:lumifx/src/features/effects/catalog/builtin_scenes.dart';
import 'package:lumifx/src/features/effects/playback_controller.dart';
import 'package:lumifx/src/features/lamps/lamps_controller.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';

import '../support/fake_audio_input.dart';
import '../support/fake_bridge.dart';
import '../support/fake_hue_ble.dart';
import '../support/fake_lamps.dart';

final LightingEffect _scene = builtinScenes.first;

Lamp _wiz(FakeWizLamp fake, {String? room}) => Lamp(
      brand: LampBrand.wiz,
      serial: fake.mac,
      host: fake.host,
      port: Wiz.port,
      name: 'Hall',
      room: room,
    );

Lamp _lifx(FakeLifxLamp fake, {String? room}) => Lamp(
      brand: LampBrand.lifx,
      serial: fake.serial,
      host: fake.host,
      port: Lifx.port,
      name: 'Desk',
      room: room,
    );

/// Waits for [done], for as long as a lamp may take.
Future<void> _until(bool Function() done) async {
  final clock = Stopwatch()..start();
  while (!done() && clock.elapsed < const Duration(seconds: 8)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(done(), isTrue);
}

class _Rig {
  _Rig(this.bridge, this.preferences, this.lamps, this.playback);

  static Future<_Rig> of(
    BridgeController bridge, {
    List<Lamp> lamps = const [],
    List<String> hosts = const [],
    List<FakePanels> panels = const [],
    CredentialStore? secrets,
    BleRadio bluetooth = const NoBleRadio(),
  }) async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.load();
    await preferences.setLamps(lamps);
    final controller = LampsController(
      preferences: preferences,
      secrets: secrets ?? InMemoryCredentialStore(),
      finder: finderOf(() => hosts, panels: panels),
      bluetooth: bluetooth,
    );
    return _Rig(
      bridge,
      preferences,
      controller,
      PlaybackController(
        effect: _scene,
        bridge: bridge,
        preferences: preferences,
        audioInput: FakeAudioInput(),
        sleepFade: const Duration(milliseconds: 200),
        lamps: controller,
      ),
    );
  }

  final BridgeController bridge;
  final PreferencesController preferences;
  final LampsController lamps;
  final PlaybackController playback;
}

Future<T> _plugged<T extends Object>(T lamp) async {
  switch (lamp) {
    case final FakeWizLamp wiz:
      await wiz.plug();
      addTearDown(wiz.close);
    case final FakeLifxLamp lifx:
      await lifx.plug();
      addTearDown(lifx.close);
    case final FakePanels panels:
      await panels.plug();
      addTearDown(panels.close);
  }
  return lamp;
}

BridgeController _noBridge() =>
    BridgeController(store: InMemoryCredentialStore());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => HttpOverrides.global = null);

  test('a Hue lamp with Bluetooth is added, plays and is put back', () async {
    final desk = FakeHueLamp('AA', givenName: 'Desk');
    final radio = FakeBleRadio([desk])
      ..reach = const Duration(milliseconds: 40);
    final rig = await _Rig.of(_noBridge(), bluetooth: radio);
    addTearDown(rig.playback.dispose);
    final lamps = rig.lamps;
    final found = await lamps.findNearby().last;
    await expectLater(lamps.add(found), throwsA(isA<LampRefused>()));
    expect(lamps.lamps, isEmpty);
    desk.open = true;
    final added = (await lamps.add(found))!;
    expect(added.name, 'Desk');
    expect(added.id, 'lamp:hueBluetooth:0017880102030405');
    expect(await lamps.findNearby().isEmpty, isTrue);
    // For the report of a problem: what it is, not which.
    expect(lamps.accounts.first, '1 x Hue Bluetooth');
    expect(lamps.accounts.last, contains('LCA006'));
    expect(lamps.accounts.last, contains('whole commands'));
    expect(lamps.accounts.join(), isNot(contains('Desk')));

    await lamps.blink(added);
    expect(desk.taken, hasLength(greaterThan(4)));
    expect((desk.brightness, desk.mirek), (100, 366));

    await rig.playback.changeTarget(PlaybackController.lampsKey);
    await rig.playback.start();
    expect(rig.playback.status, PlaybackStatus.playing);
    await _until(() => desk.xy != null);
    await rig.playback.stop();
    await _until(() => desk.mirek == 366 && desk.brightness == 100);
    expect(desk.connections, 2, reason: 'held on to since it was added');

    // On another phone (or after a reset) it goes by another address: it
    // keeps its name and its room.
    await lamps.setRoom(added, 'room');
    await lamps.rename(lamps.byId(added.id)!, 'Writing desk');
    final moved = FakeHueLamp('BB', givenName: 'Desk')..open = true;
    radio.lamps.add(moved);
    desk.away = true;
    final again = (await lamps.add(await lamps.findNearby().last))!;
    expect(lamps.lamps, hasLength(1));
    expect(
        (again.host, again.name, again.room), ('BB', 'Writing desk', 'room'));
  });

  group('a Hue lamp of the list', () {
    const known = Lamp(
      brand: LampBrand.hueBluetooth,
      serial: '0017880102030405',
      host: 'AA',
      port: 0,
      name: 'Bedside',
      room: 'r',
    );

    test('is found again by a phone that is not paired with it', () async {
      // The list came with a backup, from another phone.
      final desk = FakeHueLamp('AA')..open = true;
      final rig = await _Rig.of(_noBridge(),
          bluetooth: FakeBleRadio([desk]), lamps: const [known]);
      addTearDown(rig.playback.dispose);
      final lamps = rig.lamps;
      expect(await lamps.add(await lamps.findNearby().last), isA<Lamp>());
      expect(desk.knowsPhone, isTrue);
      expect(await lamps.findNearby().isEmpty, isTrue);
      expect(lamps.lamps.single.name, 'Bedside');
    });

    test('keeps its name and its room after a reset', () async {
      final desk = FakeHueLamp('AA')..reset('BB');
      final rig = await _Rig.of(_noBridge(),
          bluetooth: FakeBleRadio([desk]), lamps: const [known]);
      addTearDown(rig.playback.dispose);
      await rig.lamps.add(await rig.lamps.findNearby().last);
      final lamp = rig.lamps.lamps.single;
      expect((lamp.host, lamp.name, lamp.room), ('BB', 'Bedside', 'r'));
    });

    test('is not blamed for the phone\'s Bluetooth', () async {
      final desk = FakeHueLamp('AA')
        ..knowsPhone = true
        ..knownToPhone = true;
      final radio = FakeBleRadio([desk]);
      final rig =
          await _Rig.of(_noBridge(), bluetooth: radio, lamps: const [known]);
      addTearDown(rig.playback.dispose);
      await rig.playback.changeTarget(PlaybackController.lampsKey);
      for (final state in [BleState.off, BleState.refused]) {
        radio.now = state;
        final notice = rig.playback.notices.first;
        await rig.playback.start();
        final told = await notice;
        expect(told.kind, PlaybackNoticeKind.bluetoothClosed);
        expect((told.error! as BluetoothClosed).state, state);
        expect(rig.playback.status, PlaybackStatus.idle);
      }
      expect(desk.connections, 0);
    });

    test('is missed by the others, who say why once', () async {
      final hall = await _plugged(FakeWizLamp('127.0.0.77'));
      final rig = await _Rig.of(_noBridge(),
          bluetooth: FakeBleRadio([FakeHueLamp('AA')], now: BleState.off),
          hosts: [hall.host],
          lamps: [known, _wiz(hall)]);
      addTearDown(rig.playback.dispose);
      final told = <PlaybackNoticeKind>[];
      final listening =
          rig.playback.notices.listen((notice) => told.add(notice.kind));
      addTearDown(listening.cancel);
      await rig.playback.changeTarget(PlaybackController.lampsKey);
      for (var i = 0; i < 2; i++) {
        await rig.playback.start();
        expect(rig.playback.status, PlaybackStatus.playing);
        await rig.playback.stop();
      }
      expect(told, [PlaybackNoticeKind.bluetoothClosed]);
    });
  });

  test('Hue lamps are held ready while the app is looked at', () async {
    final desk = FakeHueLamp('AA')
      ..knowsPhone = true
      ..knownToPhone = true;
    const lamp = Lamp(
      brand: LampBrand.hueBluetooth,
      serial: '1',
      host: 'AA',
      port: 0,
      name: 'Desk',
    );
    final rig = await _Rig.of(_noBridge(),
        lamps: [lamp], bluetooth: FakeBleRadio([desk]));
    final playback = rig.playback;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(desk.connected, isFalse);
    rig.lamps.resume();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(desk.connected, isTrue);

    await playback.changeTarget(PlaybackController.lampsKey);
    await playback.start();
    expect(playback.status, PlaybackStatus.playing);
    // Out of sight, it plays on: the lamp goes when it is over.
    rig.lamps.pause();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(desk.connected, isTrue);
    await playback.stop();
    await _until(() => !desk.connected);
    expect(desk.connections, 1);
    expect((desk.brightness, desk.mirek), (100, 366));

    // One that is taken off the list is let go of too.
    rig.lamps.resume();
    await _until(() => desk.connected);
    await rig.lamps.remove(lamp);
    rig.lamps.pause();
    await _until(() => !desk.connected);
    playback.dispose();
    rig.lamps.dispose();
  });

  test('a Hue lamp out of reach is said to be', () async {
    final desk = FakeHueLamp('AA')..away = true;
    final rig = await _Rig.of(_noBridge(), bluetooth: FakeBleRadio([desk]));
    final playback = rig.playback;
    addTearDown(playback.dispose);
    await rig.preferences.setLamps(const [
      Lamp(
        brand: LampBrand.hueBluetooth,
        serial: '1',
        host: 'AA',
        port: 0,
        name: 'Desk',
      ),
    ]);
    await playback.changeTarget(PlaybackController.lampsKey);
    final notice = playback.notices.first;
    await playback.start();
    expect((await notice).kind, PlaybackNoticeKind.lampsSilent);
    expect(playback.isPlaying, isFalse);
  });

  test('the lamps play with no bridge, and are put back', () async {
    final wiz = await _plugged(FakeWizLamp('127.0.20.1'));
    final lifx = await _plugged(FakeLifxLamp('127.0.20.2', on: false));
    final rig = await _Rig.of(_noBridge(), lamps: [_wiz(wiz), _lifx(lifx)]);
    final playback = rig.playback;
    addTearDown(playback.dispose);
    expect(playback.selectedTarget, isNull);

    await playback.changeTarget(PlaybackController.lampsKey);
    expect(playback.targetName, 'Hall + Desk');
    expect([for (final l in playback.lightNames) (l as NamedSlot).name],
        ['Hall', 'Desk']);
    final was = lifx.color;
    await playback.start();
    expect(playback.status, PlaybackStatus.playing);
    expect(rig.lamps.isPlaying(_wiz(wiz)), isTrue);
    await _until(() => wiz.taken.isNotEmpty && lifx.on);
    expect(playback.latency, lessThan(const Duration(milliseconds: 80)));

    await playback.stop();
    await _until(() => !lifx.on && lifx.color == was);
    await _until(() => wiz.pilot['temp'] == 2700);
    expect(wiz.pilot, {'state': true, 'temp': 2700, 'dimming': 40});
    await _until(() => !rig.lamps.isPlaying(_wiz(wiz)));
  });

  test('the sleep timer switches them off', () async {
    final wiz = await _plugged(FakeWizLamp('127.0.20.3'));
    final rig = await _Rig.of(_noBridge(), lamps: [_wiz(wiz)]);
    final playback = rig.playback;
    addTearDown(playback.dispose);
    await playback.changeTarget(PlaybackController.lampsKey);
    playback.setSleepTimer(const Duration(milliseconds: 300));
    await playback.start();
    await _until(() => playback.status == PlaybackStatus.idle);
    await _until(() => !rig.lamps.isPlaying(_wiz(wiz)));
    expect(wiz.pilot['state'], isFalse);
  });

  test('lamps that do not answer are said to, and nothing starts', () async {
    final wiz = await _plugged(FakeWizLamp('127.0.20.4')..unplugged = true);
    final hosts = <String>[];
    final rig = await _Rig.of(_noBridge(), hosts: hosts, lamps: [_wiz(wiz)]);
    final playback = rig.playback;
    addTearDown(playback.dispose);
    await playback.changeTarget(PlaybackController.lampsKey);
    final notice = playback.notices.first;
    await playback.start();
    expect((await notice).kind, PlaybackNoticeKind.lampsSilent);
    expect(playback.status, PlaybackStatus.idle);

    // Back, at another address: it is looked for anew.
    final back = await _plugged(FakeWizLamp('127.0.20.12'));
    hosts.add(back.host);
    await playback.start();
    expect(playback.status, PlaybackStatus.playing);
    await _until(() => back.taken.isNotEmpty);
    await playback.stop();
  });

  test('a lamp with another address is followed there', () async {
    final wiz = await _plugged(FakeWizLamp('127.0.20.6'));
    final rig = await _Rig.of(_noBridge(), hosts: [
      '127.0.20.6'
    ], lamps: [
      Lamp(
        brand: LampBrand.wiz,
        serial: wiz.mac,
        host: '127.0.20.5',
        port: Wiz.port,
        name: 'Hall',
      ),
    ]);
    final playback = rig.playback;
    addTearDown(playback.dispose);
    await playback.changeTarget(PlaybackController.lampsKey);
    await playback.start();
    expect(playback.status, PlaybackStatus.playing);
    await _until(() => wiz.taken.isNotEmpty);
    expect(rig.preferences.lamps.single.host, '127.0.20.6');
    await playback.stop();
  });

  testWidgets('they play with the Hue lights of their room', (tester) async {
    final sent = <String>[];
    final bridge = await connectedBridge(tester, sent: sent);
    await tester.runAsync(() async {
      final wiz = await _plugged(FakeWizLamp('127.0.20.7'));
      final elsewhere = await _plugged(FakeLifxLamp('127.0.20.8'));
      final rig = await _Rig.of(bridge,
          lamps: [_wiz(wiz, room: 'r1'), _lifx(elsewhere)]);
      final playback = rig.playback;
      await playback.changeTarget('group:r1');
      expect([for (final lamp in playback.lampsHere) lamp.name], ['Hall']);
      expect(playback.targetName, 'Living room');
      await playback.start();
      expect([for (final l in playback.lightNames) (l as NamedSlot).name],
          ['Sofa', 'Hall']);
      await _until(() => wiz.taken.isNotEmpty && sent.isNotEmpty);
      // The bridge hears nothing of the other maker's lamp.
      expect(sent.every((s) => s.contains('/light/l1 ')), isTrue);
      // (This bridge makes no scenes: what it was asked for is enough.)
      await playback
          .saveAsHueScene('Now')
          .then<void>((_) {}, onError: (Object _) {});
      expect(sent.where((s) => s.contains('/scene')).single,
          isNot(contains('lamp:')));
      await playback.stop();
      await _until(() => !rig.lamps.isPlaying(_wiz(wiz)));
      expect(wiz.pilot, {'state': true, 'temp': 2700, 'dimming': 40});
      expect(elsewhere.taken, isEmpty);
      playback.dispose();
    });
  });

  group('adding', () {
    test('panels give a key once their button is held', () async {
      final panels = await _plugged(FakePanels('127.0.20.9'));
      final secrets = InMemoryCredentialStore();
      final rig =
          await _Rig.of(_noBridge(), panels: [panels], secrets: secrets);
      addTearDown(rig.playback.dispose);
      final found = await rig.lamps
          .find(timeout: const Duration(milliseconds: 200))
          .single;
      await expectLater(rig.lamps.add(found), throwsA(isA<LampRefused>()));
      expect(rig.lamps.lamps, isEmpty);
      panels.held = true;
      final added = (await rig.lamps.add(found))!;
      expect(added.zones, 3);
      expect(await secrets.loadLampKeys(), {added.id: FakePanels.token});
      // The key is not in what a backup takes.
      expect('${rig.preferences.exportAll()}', isNot(contains('tok/en')));

      await rig.playback.changeTarget(PlaybackController.lampsKey);
      expect(rig.playback.lightNames, hasLength(3));
      await rig.playback.start();
      await _until(() => panels.packets > 2);
      await rig.playback.stop();
      await _until(() => panels.effect == 'Northern Lights');

      await rig.lamps.remove(added);
      expect(await secrets.loadLampKeys(), isEmpty);
      expect(rig.playback.selectedTarget, isNull);
    });

    test('a WiZ lamp that wants a key plays with the right one', () async {
      const key = '00112233445566778899aabbccddeeff';
      final wiz = await _plugged(FakeWizLamp('127.0.20.10', key: key));
      final rig = await _Rig.of(_noBridge());
      addTearDown(rig.playback.dispose);
      final lamp = _wiz(wiz);
      await expectLater(rig.lamps.add(lamp), throwsA(isA<LampRefused>()));
      await expectLater(
          rig.lamps.add(lamp, key: 'ff' * 16), throwsA(isA<LampRefused>()));
      await rig.lamps.add(lamp, key: key);
      wiz.taken.clear();
      await rig.lamps.blink(lamp);
      expect(wiz.taken, hasLength(greaterThanOrEqualTo(5)));
      expect(wiz.pilot, {'state': true, 'temp': 2700, 'dimming': 40});
    });

    test('again keeps the name and the room', () async {
      final wiz = await _plugged(FakeWizLamp('127.0.20.11'));
      final rig = await _Rig.of(_noBridge());
      addTearDown(rig.playback.dispose);
      final lamp = (await rig.lamps.add(_wiz(wiz)))!;
      await rig.lamps.rename(lamp, 'Reading');
      await rig.lamps.setRoom(rig.lamps.lamps.single, 'r1');
      await rig.lamps.add(_wiz(wiz));
      final kept = rig.lamps.lamps.single;
      expect((kept.name, kept.room), ('Reading', 'r1'));
    });
  });
}
