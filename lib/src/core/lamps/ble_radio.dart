import 'dart:async';

/// Whether the phone's Bluetooth can be used.
enum BleState {
  ready,

  /// Switched off.
  off,

  /// The app has not been let to use it.
  refused,

  /// Nor to know the phone's location, without which an older Android
  /// (until 11) does not let it use Bluetooth.
  unlocated,

  /// It is on, and finds nothing while the phone's location is off
  /// (until Android 11).
  blind,

  /// The phone has none.
  missing,
}

/// Something went wrong with a Bluetooth thing.
sealed class BleTrouble implements Exception {
  const BleTrouble([this.code]);

  /// The kind of trouble in one word, as the phone's Bluetooth tells it.
  final String? code;

  @override
  String toString() => '$runtimeType: $code';
}

/// The thing at the other end is not there, or has gone.
class BleAway extends BleTrouble {
  const BleAway([super.code]);
}

/// It is there, and does not take this phone: they are not paired.
class BleRefused extends BleTrouble {
  const BleRefused([super.code]) : isSure = true;

  /// It may as well have been a hiccup: to be asked once more before
  /// anything is undone.
  const BleRefused.perhaps([super.code]) : isSure = false;

  final bool isSure;
}

/// A value kept by a Bluetooth thing: where it is among its services.
typedef BleValue = ({String service, String id});

/// The phone's Bluetooth, as far as the lamps need it. The things it finds
/// go by [String]s that only mean something on this phone.
abstract interface class BleRadio {
  /// Whether it can be used; with [ask], the user is asked to allow it and
  /// to switch it on, where that is all it takes.
  Future<BleState> state({bool ask = false});

  /// Whether a [scan] would find nothing, although [state] is ready.
  Future<bool> isBlind();

  /// Opens the page of the phone's settings where the user can change
  /// [state]: the location for [BleState.blind], or what the app may do.
  Future<void> openSettings(BleState state);

  /// What tells of [service] nearby; the same again when its name comes
  /// later. Closes after [timeout].
  Stream<({String id, String name})> scan(String service,
      {required Duration timeout});

  /// Throws [BleAway] when it does not answer in [timeout], or [BleRefused].
  Future<void> connect(String id, {required Duration timeout});

  /// Pairs this phone with a connected thing, or does nothing if it is
  /// already, or if the phone does it on its own at the first value that
  /// wants it (an iPhone). Throws [BleRefused].
  Future<void> pair(String id);

  /// Whether the phone is paired with [id]: true as well where only the
  /// phone knows (an iPhone).
  Future<bool> isPaired(String id);

  /// Has the phone forget that it is paired: whether it was, and an app can.
  Future<bool> unpair(String id);

  /// The values a connected thing has, by their ids in small letters.
  Future<Set<String>> values(String id);

  /// Throws [BleRefused] when it wants to be paired first.
  Future<List<int>> read(String id, BleValue value,
      {Duration timeout = const Duration(seconds: 4)});

  /// Done once the other end has said so.
  Future<void> write(String id, BleValue value, List<int> bytes,
      {Duration timeout = const Duration(seconds: 3)});

  /// Asks for as little delay as the phone can do, or for no more than
  /// usual.
  Future<void> hurry(String id, {required bool on});

  /// Tells when the connection with [id] is lost, and why.
  Stream<BleAway> lost(String id);

  Future<void> disconnect(String id);
}

/// A phone with no Bluetooth.
class NoBleRadio implements BleRadio {
  const NoBleRadio();

  @override
  Future<BleState> state({bool ask = false}) async => BleState.missing;

  @override
  Future<bool> isBlind() async => false;

  @override
  Future<void> openSettings(BleState state) async {}

  @override
  Stream<({String id, String name})> scan(String service,
          {required Duration timeout}) =>
      const Stream.empty();

  @override
  Future<void> connect(String id, {required Duration timeout}) =>
      throw const BleAway();

  @override
  Future<void> pair(String id) => throw const BleAway();

  @override
  Future<bool> isPaired(String id) async => false;

  @override
  Future<bool> unpair(String id) async => false;

  @override
  Future<Set<String>> values(String id) => throw const BleAway();

  @override
  Future<List<int>> read(String id, BleValue value,
          {Duration timeout = const Duration(seconds: 4)}) =>
      throw const BleAway();

  @override
  Future<void> write(String id, BleValue value, List<int> bytes,
          {Duration timeout = const Duration(seconds: 3)}) =>
      throw const BleAway();

  @override
  Future<void> hurry(String id, {required bool on}) async {}

  @override
  Stream<BleAway> lost(String id) => const Stream.empty();

  @override
  Future<void> disconnect(String id) async {}
}
