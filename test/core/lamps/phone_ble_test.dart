import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/lamps/hue_bluetooth.dart';
import 'package:lumifx/src/core/lamps/phone_ble.dart';
import 'package:universal_ble/universal_ble.dart';

const _id = 'aa:bb:cc:dd:ee:ff';

/// The phone under the plugin, with one lamp near it.
class _Phone extends UniversalBlePlatform {
  bool allowed = true;
  bool allows = true;
  AvailabilityState power = AvailabilityState.poweredOn;
  bool bonded = false;
  bool discoverable = true;
  UniversalBleErrorCode? failure;

  /// The phone's own number for it.
  int? native;
  AndroidScanMode? mode;
  final calls = <String>[];
  ScanFilter? filter;

  @override
  Future<AvailabilityState> getBluetoothAvailabilityState() async => power;

  @override
  Future<bool> enableBluetooth() async {
    calls.add('enable');
    power = AvailabilityState.poweredOn;
    return true;
  }

  @override
  Future<bool> disableBluetooth() async => false;

  @override
  Future<bool> hasPermissions({bool withAndroidFineLocation = false}) async =>
      allowed;

  @override
  Future<void> requestPermissions(
      {bool withAndroidFineLocation = false}) async {
    calls.add('ask');
    if (!allows) {
      throw UniversalBleException(
          code: UniversalBleErrorCode.bluetoothNotAllowed, message: 'no');
    }
    allowed = true;
  }

  @override
  Future<void> startScan(
      {ScanFilter? scanFilter, PlatformConfig? platformConfig}) async {
    calls.add('scan');
    filter = scanFilter;
    mode = platformConfig?.android?.scanMode;
    for (final name in ['', '', 'Hue color lamp', 'Hue color lamp']) {
      updateScanResult(BleDevice(deviceId: _id.toUpperCase(), name: name));
    }
  }

  @override
  Future<void> stopScan() async => calls.add('stop');

  @override
  Future<bool> isScanning() async => false;

  @override
  Future<void> connect(String deviceId,
      {Duration? connectionTimeout,
      bool autoConnect = false,
      ConnectionPlatformConfig? platformConfig}) async {
    calls.add('connect');
    updateConnection(deviceId, failure == null);
  }

  @override
  Future<void> disconnect(String deviceId) async {
    calls.add('disconnect');
    updateConnection(deviceId, false);
  }

  @override
  Future<List<BleService>> discoverServices(
          String deviceId, bool withDescriptors,
          {DiscoverServicesPlatformConfig? platformConfig}) async =>
      [
        BleService(HueBle.power.service.toUpperCase(), [
          BleCharacteristic(HueBle.power.id.toUpperCase(), const [], const []),
        ]),
        // Not where it is looked for: some firmware may have it so.
        BleService('1234', [
          BleCharacteristic(HueBle.number.id, const [], const []),
        ]),
      ];

  @override
  Future<bool> isPaired(String deviceId) async => bonded;

  @override
  Future<bool> pair(String deviceId) async => bonded = bonded || discoverable;

  @override
  Future<void> unpair(String deviceId) async => bonded = false;

  @override
  Future<BleConnectionState> getConnectionState(String deviceId) async =>
      BleConnectionState.connected;

  @override
  Future<List<BleDevice>> getSystemDevices(List<String>? withServices) async {
    held = withServices;
    return holds;
  }

  /// What other apps are connected with, and what was asked of it.
  List<BleDevice> holds = [];
  List<String>? held;

  @override
  Future<Uint8List> readValue(
      String deviceId, String service, String characteristic,
      {Duration? timeout}) async {
    if (failure case final failure?) {
      throw UniversalBleException(
          code: failure, message: deviceId, details: '${native ?? deviceId}');
    }
    calls.add('read $service');
    return Uint8List.fromList([1]);
  }

  @override
  Future<void> writeValue(String deviceId, String service,
      String characteristic, Uint8List value, BleOutputProperty how) async {
    calls.add('write ${how.name} $value');
  }

  @override
  Future<void> requestConnectionPriority(
          String deviceId, BleConnectionPriority priority) async =>
      calls.add(priority.name);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Phone phone;
  late PhoneBleRadio radio;
  setUp(() {
    radio = PhoneBleRadio();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    UniversalBle.setInstance(phone = _Phone());
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('the user is asked only when they want it', () async {
    phone.allowed = false;
    expect(await radio.state(), BleState.refused);
    expect(phone.calls, isEmpty);
    phone.allows = false;
    expect(await radio.state(ask: true), BleState.refused);
    phone
      ..allows = true
      ..power = AvailabilityState.poweredOff;
    expect(await radio.state(ask: true), BleState.ready);
    expect(phone.calls, ['ask', 'ask', 'enable']);
    phone.power = AvailabilityState.poweredOff;
    expect(await radio.state(), BleState.off);
    phone.power = AvailabilityState.unsupported;
    expect(await radio.state(), BleState.missing);
  });

  test('an older Android finds nothing with its location off', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final asked = <String>[];
    var off = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('com.lumifx/nearby');
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.method);
      return call.method == 'openApp' ? null : off;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final hue = HueBluetooth(radio);
    expect(await hue.state(ask: true), BleState.blind);
    await hue.openSettings(BleState.blind);
    off = false;
    expect(await hue.state(), BleState.ready);
    phone.allowed = false;
    expect(await hue.state(), BleState.refused);
    await hue.openSettings(BleState.refused);
    // One that wants to be let know the location says so.
    off = true;
    expect(await hue.state(), BleState.unlocated);
    await hue.openSettings(BleState.unlocated);
    expect(asked, [
      'isBlind',
      'openLocation',
      'isBlind',
      'wantsLocation',
      'openApp',
      'wantsLocation',
      'openApp',
    ]);
    // An iPhone does without.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await radio.isBlind(), isFalse);
  });

  test('a lamp is heard once, and once more with its name', () async {
    final heard = await radio
        .scan(HueBle.calling, timeout: const Duration(milliseconds: 30))
        .toList();
    expect(heard, [
      (id: _id, name: ''),
      (id: _id, name: 'Hue color lamp'),
    ]);
    expect(phone.filter!.withServices, [HueBle.calling]);
    expect(phone.calls, ['scan', 'stop']);
    expect(phone.mode, AndroidScanMode.lowLatency);
  });

  test('a lamp another app holds is found though it may not call', () async {
    phone.holds = [
      BleDevice(deviceId: '11:22:33:44:55:66', name: 'Philips hue lamp'),
      BleDevice(deviceId: '11:22:33:44:55:77', name: 'Headphones'),
    ];
    Future<List<String>> names() async => [
          await for (final heard in radio.scan(HueBle.calling,
              timeout: const Duration(milliseconds: 30)))
            heard.name,
        ];
    // Android would ask each what it is, for seconds.
    expect(await names(), ['Philips hue lamp', '', 'Hue color lamp']);
    expect(phone.held, isNull);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await names();
    expect(phone.held, [HueBle.calling]);
  });

  test('a search given up stops the phone searching', () async {
    await radio.scan(HueBle.calling, timeout: const Duration(minutes: 1)).first;
    expect(phone.calls.last, 'stop');
  });

  test('a lamp is connected, paired and spoken to', () async {
    const wait = Duration(seconds: 1);
    await radio.connect(_id, timeout: wait);
    await radio.pair(_id);
    expect(phone.bonded, isTrue);
    expect(await radio.values(_id), {HueBle.power.id, HueBle.number.id});
    expect(await radio.read(_id, HueBle.power), [1]);
    expect(await radio.read(_id, HueBle.number), [1]);
    await radio.hurry(_id, on: true);
    await radio.write(_id, HueBle.power, const [0]);
    expect(phone.calls, [
      'connect',
      'read ${HueBle.power.service}',
      'read 00001234-0000-1000-8000-00805f9b34fb',
      'highPerformance',
      'write withResponse [0]',
    ]);
    final lost = radio.lost(_id).first;
    phone.updateConnection(_id.toUpperCase(), false);
    await lost.timeout(wait);
    expect(await radio.unpair(_id), isTrue);
    expect(await radio.unpair(_id), isFalse);
  });

  test('what goes wrong is told in one word', () async {
    Future<BleTrouble> trouble(Future<void> Function() work) async {
      try {
        await work();
      } on BleTrouble catch (error) {
        return error;
      }
      throw StateError('It went well');
    }

    phone.discoverable = false;
    expect(await trouble(() => radio.pair(_id)), isA<BleRefused>());
    phone.failure = UniversalBleErrorCode.insufficientEncryption;
    final refused = await trouble(() => radio.read(_id, HueBle.power));
    expect(refused, isA<BleRefused>());
    expect(refused.code, 'insufficientEncryption');
    // Android's own number for a lamp that has forgotten the phone.
    phone
      ..failure = UniversalBleErrorCode.readFailed
      ..native = 137;
    final forgotten = await trouble(() => radio.read(_id, HueBle.power));
    expect(forgotten, isA<BleRefused>());
    expect(forgotten.code, 'readFailed 137');
    expect((forgotten as BleRefused).isSure, isFalse);
    expect((refused as BleRefused).isSure, isTrue);
    phone.native = null;
    phone.failure = UniversalBleErrorCode.deviceDisconnected;
    final away = await trouble(() => radio.read(_id, HueBle.power));
    expect(away, isA<BleAway>());
    expect(away.code, 'deviceDisconnected');
    phone.calls.clear();
    expect(
        await trouble(
            () => radio.connect(_id, timeout: const Duration(seconds: 1))),
        isA<BleAway>());
    expect(phone.calls, ['connect', 'disconnect']);
  });
}
