import 'dart:async';
import 'dart:convert';

import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/hue_bluetooth.dart';

/// A Hue lamp with Bluetooth.
class FakeHueLamp {
  FakeHueLamp(
    this.id, {
    this.name = 'Hue color lamp',
    this.givenName = '',
    this.number = const [0x00, 0x17, 0x88, 0x01, 0x02, 0x03, 0x04, 0x05],
    this.whole = true,
    this.colours = true,
    this.whites = true,
    this.dims = true,
  });

  final String id;

  /// What it calls out.
  String name;

  /// What it was called in the Hue app.
  final String givenName;
  final List<int> number;

  /// Whether it takes everything in one command, as the newer ones do.
  final bool whole;
  final bool colours;
  final bool whites;
  final bool dims;

  /// Off at the wall, or out of reach.
  bool away = false;

  /// Made discoverable in the Hue app.
  bool open = false;

  /// Paired with this phone, as the lamp and as the phone see it.
  bool knowsPhone = false;
  bool knownToPhone = false;

  bool connected = false;
  int connections = 0;

  bool on = true;
  int brightness = 100;
  int? mirek = 366;
  ({double x, double y})? xy;
  int effect = 0;
  int speed = 0;

  /// Every command it took, in hex.
  final taken = <String>[];

  /// How it looked after each.
  final looks = <({bool on, int brightness})>[];
}

String hex(List<int> bytes) =>
    [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

/// A phone's Bluetooth among [lamps].
class FakeBleRadio implements BleRadio {
  FakeBleRadio(this.lamps, {this.now = BleState.ready});

  final List<FakeHueLamp> lamps;
  BleState now;

  /// What it becomes once the user has been asked.
  BleState? asked;

  /// Connections that fail for no reason, still to come.
  int stumbles = 0;
  bool scanning = false;

  /// How long it takes to get hold of a lamp.
  Duration reach = Duration.zero;

  /// How long one that is not there is waited for.
  Duration silence = Duration.zero;

  /// The lamps it tried to get hold of, in turn.
  final tries = <String>[];
  bool _connecting = false;

  final _lost = StreamController<String>.broadcast(sync: true);

  FakeHueLamp _lamp(String id) => lamps.firstWhere((l) => l.id == id);

  FakeHueLamp _here(String id) {
    final lamp = _lamp(id);
    if (!lamp.connected || lamp.away) {
      throw const BleAway('not connected');
    }
    return lamp;
  }

  void cut(FakeHueLamp lamp) {
    lamp.connected = false;
    _lost.add(lamp.id);
  }

  @override
  Future<BleState> state({bool ask = false}) async =>
      now = ask ? asked ?? now : now;

  /// The phone's location is off, and it matters.
  bool blind = false;

  /// The pages of the phone's settings that were opened.
  final opened = <BleState>[];

  @override
  Future<bool> isBlind() async => blind;

  @override
  Future<void> openSettings(BleState state) async => opened.add(state);

  @override
  Stream<({String id, String name})> scan(String service,
      {required Duration timeout}) async* {
    if (service != HueBle.calling) {
      throw ArgumentError(service);
    }
    if (blind) {
      return;
    }
    scanning = true;
    try {
      for (final lamp in lamps) {
        if (!lamp.away) {
          yield (id: lamp.id, name: '');
          yield (id: lamp.id, name: lamp.name);
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    } finally {
      scanning = false;
    }
  }

  @override
  Future<void> connect(String id, {required Duration timeout}) async {
    final lamp = _lamp(id);
    tries.add(id);
    if (_connecting) {
      throw StateError('One at a time');
    }
    _connecting = true;
    final takes = lamp.away ? silence : reach;
    if (takes > Duration.zero) {
      await Future<void>.delayed(takes);
    }
    _connecting = false;
    if (scanning || lamp.away || stumbles-- > 0) {
      throw const BleAway('no answer');
    }
    lamp
      ..connected = true
      ..connections += 1;
  }

  @override
  Future<void> pair(String id) async {
    final lamp = _here(id);
    if (lamp.knownToPhone) {
      return;
    }
    if (!lamp.open) {
      throw const BleRefused('not discoverable');
    }
    lamp
      ..knowsPhone = true
      ..knownToPhone = true;
  }

  @override
  Future<bool> isPaired(String id) async => _lamp(id).knownToPhone;

  @override
  Future<bool> unpair(String id) async {
    final lamp = _lamp(id);
    final was = lamp.knownToPhone;
    lamp.knownToPhone = false;
    return was;
  }

  @override
  Future<Set<String>> values(String id) async {
    final lamp = _here(id);
    return {
      HueBle.power.id,
      HueBle.number.id,
      HueBle.name.id,
      HueBle.model.id,
      HueBle.software.id,
      if (lamp.dims) HueBle.brightness.id,
      if (lamp.whites) ...[HueBle.temperature.id, HueBle.capability.id],
      if (lamp.colours) HueBle.colour.id,
      if (lamp.whole) HueBle.all.id,
    };
  }

  FakeHueLamp _paired(String id) {
    final lamp = _here(id);
    if (!lamp.knowsPhone || !lamp.knownToPhone) {
      throw const BleRefused('not paired');
    }
    return lamp;
  }

  @override
  Future<List<int>> read(String id, BleValue value,
      {Duration timeout = const Duration(seconds: 4)}) async {
    final lamp = _paired(id);
    final mirek = lamp.mirek;
    final xy = lamp.xy;
    return switch (value.id) {
      final v when v == HueBle.power.id => [if (lamp.on) 1 else 0],
      final v when v == HueBle.brightness.id => [lamp.brightness],
      final v when v == HueBle.temperature.id =>
        mirek == null ? const [0xFF, 0xFF] : HueBle.bytesOfMirek(mirek),
      final v when v == HueBle.colour.id =>
        xy == null ? const [0xFF, 0xFF, 0xFF, 0xFF] : HueBle.bytesOfXy(xy),
      final v when v == HueBle.capability.id => const [
          1, 2, 153, 0, 2, 2, 0xF4, 1, //
        ],
      final v when v == HueBle.number.id => lamp.number,
      final v when v == HueBle.model.id => utf8.encode('LCA006\u0000'),
      final v when v == HueBle.software.id => utf8.encode('1.122.2'),
      final v when v == HueBle.name.id => utf8.encode(lamp.givenName),
      _ => HueBle.command(
          on: lamp.on,
          brightness: lamp.brightness,
          mirek: mirek,
          xy: xy,
          effect: lamp.effect,
          speed: lamp.speed,
        ),
    };
  }

  @override
  Future<void> write(String id, BleValue value, List<int> bytes,
      {Duration timeout = const Duration(seconds: 3)}) async {
    final lamp = _paired(id);
    lamp.taken.add('${value.id.substring(9, 13)}:${hex(bytes)}');
    switch (value.id) {
      case final v when v == HueBle.power.id:
        lamp.on = bytes.first != 0;
      case final v when v == HueBle.brightness.id:
        lamp.brightness = bytes.first;
      case final v when v == HueBle.temperature.id:
        lamp
          ..mirek = HueBle.mirekOf(bytes)
          ..xy = null;
      case final v when v == HueBle.colour.id:
        lamp
          ..xy = HueBle.xyOf(bytes)
          ..mirek = null;
      default:
        final told = HueBle.readState(bytes);
        lamp
          ..on = told.on ?? lamp.on
          ..brightness = told.brightness ?? lamp.brightness
          ..effect = told.effect ?? lamp.effect
          ..speed = told.speed ?? lamp.speed;
        if (told.xy != null || told.mirek != null) {
          lamp
            ..xy = told.xy
            ..mirek = told.mirek;
        }
    }
    lamp.looks.add((on: lamp.on, brightness: lamp.brightness));
  }

  /// The lamps the phone asks for as little delay as it can.
  final hurried = <String>{};

  @override
  Future<void> hurry(String id, {required bool on}) async =>
      on ? hurried.add(id) : hurried.remove(id);

  @override
  Stream<void> lost(String id) => _lost.stream.where((lost) => lost == id);

  @override
  Future<void> disconnect(String id) async {
    if (_lamp(id).connected) {
      cut(_lamp(id));
    }
  }
}
