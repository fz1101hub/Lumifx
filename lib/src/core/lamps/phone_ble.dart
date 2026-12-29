import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:universal_ble/universal_ble.dart';

import 'ble_radio.dart';

/// The Bluetooth of an Android phone or an iPhone.
class PhoneBleRadio implements BleRadio {
  PhoneBleRadio();

  /// Where each lamp keeps its values: as it says, rather than as they say
  /// it does.
  final _services = <String, Map<String, String>>{};

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// What the plugin does not tell or do (NearbyChannel.kt, AppDelegate.swift).
  static const _phone = MethodChannel('com.lumifx/nearby');

  @override
  Future<BleState> state({bool ask = false}) async {
    try {
      // Looked at first: on an iPhone, asking for anything else puts up
      // the question for the user.
      if (!await UniversalBle.hasPermissions()) {
        if (!ask) {
          return await _refused();
        }
        try {
          await UniversalBle.requestPermissions();
        } on Object {
          return await _refused();
        }
      }
      var state = await UniversalBle.getBluetoothAvailabilityState();
      if (state == AvailabilityState.poweredOff && ask && _isAndroid) {
        try {
          // The user has all the time to answer.
          await UniversalBle.enableBluetooth(
              timeout: const Duration(minutes: 1));
        } on Object {
          // They would rather not.
        }
        state = await UniversalBle.getBluetoothAvailabilityState();
      }
      return switch (state) {
        AvailabilityState.poweredOn => BleState.ready,
        AvailabilityState.unauthorized => BleState.refused,
        AvailabilityState.unsupported => BleState.missing,
        _ => BleState.off,
      };
    } on Object {
      return BleState.missing;
    }
  }

  static Future<BleState> _refused() async =>
      await _tells('wantsLocation') ? BleState.unlocated : BleState.refused;

  static Future<bool> _tells(String what) async {
    if (!_isAndroid) {
      return false;
    }
    try {
      return await _phone.invokeMethod<bool>(what) ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> isBlind() => _tells('isBlind');

  @override
  Future<void> openSettings(BleState state) async {
    try {
      await _phone.invokeMethod<void>(
          state == BleState.blind ? 'openLocation' : 'openApp');
    } on Object {
      // The user finds the way.
    }
  }

  @override
  Stream<({String id, String name})> scan(String service,
      {required Duration timeout}) {
    final names = <String, String>{};
    late final StreamController<({String id, String name})> found;
    StreamSubscription<BleDevice>? hearing;
    Timer? end;
    var over = false;

    void add(BleDevice device) {
      final name = device.name?.trim() ?? '';
      final known = names[device.deviceId];
      if (!over && (known == null || known.isEmpty && name.isNotEmpty)) {
        names[device.deviceId] = name;
        found.add((id: device.deviceId, name: name));
      }
    }

    Future<void> finish() async {
      if (over) {
        return;
      }
      over = true;
      end?.cancel();
      await hearing?.cancel();
      try {
        await UniversalBle.stopScan();
      } on Object {
        // Switched off meanwhile.
      }
      unawaited(found.close());
    }

    Future<void> begin() async {
      end = Timer(timeout, finish);
      hearing = UniversalBle.scanStream.listen(add);
      try {
        (await _held(service)).forEach(add);
        if (over) {
          return;
        }
        await UniversalBle.startScan(
          // Told in one part of the call or in the other, as they like.
          scanFilter:
              ScanFilter(withServices: [service], withServiceData: [service]),
          // It is a matter of seconds, and the user waits: all ears.
          platformConfig: PlatformConfig(
              android: AndroidOptions(scanMode: AndroidScanMode.lowLatency)),
        );
        if (over) {
          await UniversalBle.stopScan();
        }
      } on Object catch (error, stack) {
        if (!over) {
          found.addError(error, stack);
        }
        await finish();
      }
    }

    found = StreamController(onListen: begin, onCancel: finish);
    return found.stream;
  }

  /// Those another app of this phone holds (the Hue app), which may not
  /// call out meanwhile. Android only knows what they are once it has asked
  /// each, for seconds: there they go by their name.
  static Future<List<BleDevice>> _held(String service) async {
    try {
      final held = await UniversalBle.getSystemDevices(
          withServices: _isAndroid ? null : [service]);
      return [
        for (final device in held)
          if (!_isAndroid ||
              (device.name?.toLowerCase().contains('hue') ?? false))
            device,
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> connect(String id, {required Duration timeout}) async {
    int? native;
    final changes = UniversalBle.connectionChangeStream(id)
        .listen((change) => native = change.nativeErrorCode ?? native);
    try {
      await UniversalBle.connect(id,
          timeout: timeout,
          // Closed with the app, even while Android keeps its process.
          platformConfig: ConnectionPlatformConfig(
              android: AndroidConnectionOptions(closeGattOnDetach: true)));
    } on Object catch (error) {
      // Or the phone goes on trying, and refuses the next time. Waited for:
      // its end must not be taken for that of the next try.
      await _leave(id, const Duration(seconds: 2));
      throw _trouble(error, native);
    } finally {
      unawaited(changes.cancel());
    }
  }

  @override
  Future<void> pair(String id) async {
    if (!BleCapabilities.hasSystemPairingApi) {
      return;
    }
    try {
      await UniversalBle.pair(id, timeout: const Duration(seconds: 40));
    } on Object catch (error) {
      throw BleRefused(_code(error));
    }
  }

  @override
  Future<bool> isPaired(String id) async {
    if (!BleCapabilities.hasSystemPairingApi) {
      return true;
    }
    try {
      return await UniversalBle.isPaired(id) == true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> unpair(String id) async {
    if (!BleCapabilities.hasSystemPairingApi || !await isPaired(id)) {
      return false;
    }
    try {
      await UniversalBle.unpair(id);
      return true;
    } on Object {
      // Only the phone's settings can, then.
      return false;
    }
  }

  @override
  Future<Set<String>> values(String id) => _asking(() async {
        final services = _services[id] = {
          for (final service in await UniversalBle.discoverServices(id,
              timeout: const Duration(seconds: 12)))
            for (final value in service.characteristics)
              value.uuid.toLowerCase(): service.uuid.toLowerCase(),
        };
        return services.keys.toSet();
      });

  String _serviceOf(String id, BleValue value) =>
      _services[id]?[value.id] ?? value.service;

  @override
  Future<List<int>> read(String id, BleValue value,
          {Duration timeout = const Duration(seconds: 4)}) =>
      _asking(() => UniversalBle.read(id, _serviceOf(id, value), value.id,
          timeout: timeout));

  @override
  Future<void> write(String id, BleValue value, List<int> bytes,
          {Duration timeout = const Duration(seconds: 3)}) =>
      _asking(() => UniversalBle.write(
          id, _serviceOf(id, value), value.id, Uint8List.fromList(bytes),
          timeout: timeout));

  static const _unpaired = {
    UniversalBleErrorCode.notPaired,
    UniversalBleErrorCode.authenticationFailure,
    UniversalBleErrorCode.insufficientAuthentication,
    UniversalBleErrorCode.insufficientAuthorization,
    UniversalBleErrorCode.insufficientEncryption,
    UniversalBleErrorCode.insufficientKeySize,
    UniversalBleErrorCode.protectionLevelNotMet,
    UniversalBleErrorCode.accessDenied,
    UniversalBleErrorCode.readNotPermitted,
    UniversalBleErrorCode.writeNotPermitted,
  };

  /// The kind of [error], with the number the phone gives it: the same word
  /// may stand for many. Nothing else it says, which may name the lamp.
  static String _code(Object error, [int? native]) {
    final word = switch (error) {
      UniversalBleException(:final code) => code.name,
      TimeoutException() => 'timeout',
      _ => '${error.runtimeType}',
    };
    final number = native?.toString() ??
        (error is UniversalBleException ? '${error.details}' : '');
    return RegExp(r'^-?\d{1,5}$').hasMatch(number) ? '$word $number' : word;
  }

  static BleTrouble _trouble(Object error, [int? native]) {
    final code = _code(error, native);
    if (error is UniversalBleException && _unpaired.contains(error.code)) {
      return BleRefused(code);
    }
    // What the plugin has no word for: Android's GATT_AUTH_FAIL, which may
    // stand for a connection lost at the wrong time too, and an iPhone that
    // knows a lamp which no longer knows it.
    if (_isAndroid) {
      return code.endsWith(' 137') ? BleRefused.perhaps(code) : BleAway(code);
    }
    return native == 14 ? BleRefused(code) : BleAway(code);
  }

  static Future<T> _asking<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on Object catch (error) {
      throw _trouble(error);
    }
  }

  @override
  Future<void> hurry(String id, {required bool on}) async {
    if (!_isAndroid) {
      return;
    }
    try {
      await UniversalBle.requestConnectionPriority(
          id,
          on
              ? BleConnectionPriority.highPerformance
              : BleConnectionPriority.balanced);
    } on Object {
      // As fast as it goes, then.
    }
  }

  @override
  Stream<BleAway> lost(String id) => UniversalBle.connectionChangeStream(id)
      .where((change) => !change.isConnected)
      .map((change) => BleAway([
            change.errorCode?.name ?? 'unsaid',
            if (change.nativeErrorCode case final native?) '$native',
          ].join(' ')));

  @override
  Future<void> disconnect(String id) => _leave(id, const Duration(seconds: 5));

  static Future<void> _leave(String id, Duration timeout) async {
    try {
      await UniversalBle.disconnect(id, timeout: timeout);
    } on Object {
      // Gone already.
    }
  }
}
