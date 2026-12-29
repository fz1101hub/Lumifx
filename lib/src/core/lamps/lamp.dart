import 'dart:math' as math;

import '../color/light_color.dart';
import '../effects/engine/light_frame.dart';
import '../hue/hue_models.dart';
import 'ble_radio.dart';

/// The lamps the app speaks to with no bridge in between: those of other
/// makers, and Hue's own that have Bluetooth.
enum LampBrand {
  hueBluetooth('Hue Bluetooth'),
  wiz('WiZ'),
  lifx('LIFX'),
  nanoleaf('Nanoleaf');

  const LampBrand(this.label);

  /// As the maker writes it: the same in every language.
  final String label;
}

/// What a lamp can show.
enum LampColours {
  /// Any colour.
  all,

  /// Whites, from warm to cold.
  whites,

  /// One white, more or less bright.
  one,
}

/// A lamp the app talks to directly, with no bridge in between: over the
/// home Wi-Fi, or over Bluetooth.
class Lamp {
  const Lamp({
    required this.brand,
    required this.serial,
    required this.host,
    required this.port,
    required this.name,
    this.colours = LampColours.all,
    this.zones = 1,
    this.room,
  });

  /// Null for what is not a lamp the app knows.
  static Lamp? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final brand =
        LampBrand.values.where((b) => b.name == json['brand']).firstOrNull;
    final serial = json['serial'];
    final host = json['host'];
    final port = json['port'];
    if (brand == null || serial is! String || host is! String || port is! int) {
      return null;
    }
    final name = json['name'];
    final zones = json['zones'];
    final room = json['room'];
    return Lamp(
      brand: brand,
      serial: serial,
      host: host,
      port: port,
      name: name is String && name.isNotEmpty ? name : brand.label,
      colours: LampColours.values
              .where((c) => c.name == json['colours'])
              .firstOrNull ??
          LampColours.all,
      zones: zones is int ? zones.clamp(1, maxZones) : 1,
      room: room is String ? room : null,
    );
  }

  Map<String, Object?> toJson() => {
        'brand': brand.name,
        'serial': serial,
        'host': host,
        'port': port,
        'name': name,
        if (colours != LampColours.all) 'colours': colours.name,
        if (zones != 1) 'zones': zones,
        if (room != null) 'room': room,
      };

  final LampBrand brand;

  /// The maker's own number for it (its address on the network card, for
  /// most): the same when the router gives it another [host].
  final String serial;

  /// Its address on the network; over Bluetooth, what this phone calls it.
  final String host;
  final int port;
  final String name;
  final LampColours colours;

  /// How many parts show a colour of their own, as a gradient strip's do:
  /// panels are taken together in at most [maxZones] of them.
  final int zones;

  /// The Hue room (or zone) it stands in, and plays with; null for a lamp
  /// that only plays with the others like it.
  final String? room;

  static const maxZones = 4;

  /// Tells these slots of an effect from those of the Hue lights.
  static const slotPrefix = 'lamp:';

  bool get isBluetooth => brand == LampBrand.hueBluetooth;

  String get id => '$slotPrefix${brand.name}:$serial';

  /// Its slots in an effect, named as those of the gradient lights are.
  List<String> get slots =>
      zones == 1 ? [id] : [for (var i = 0; i < zones; i++) '$id#$i'];

  /// What its slots are called.
  List<String> get slotNames =>
      zones == 1 ? [name] : [for (var i = 1; i <= zones; i++) '$name $i'];

  bool isSame(Lamp other) => id == other.id;

  /// The same lamp, where [other] was found.
  Lamp movedTo(Lamp other) => _with(host: other.host, port: other.port);

  Lamp named(String name) => _with(name: name);

  Lamp withZones(int zones) => _with(zones: zones.clamp(1, maxZones));

  Lamp inRoom(String? room) => Lamp(
        brand: brand,
        serial: serial,
        host: host,
        port: port,
        name: name,
        colours: colours,
        zones: zones,
        room: room,
      );

  Lamp _with({String? host, int? port, String? name, int? zones}) => Lamp(
        brand: brand,
        serial: serial,
        host: host ?? this.host,
        port: port ?? this.port,
        name: name ?? this.name,
        colours: colours,
        zones: zones ?? this.zones,
        room: room,
      );
}

/// What a lamp showed before an effect.
class LampState {
  const LampState({required this.isOn, required this.frame, required this.own});

  final bool isOn;

  /// As far as it can be told: to fade in from.
  final LightFrame frame;

  /// In the lamp's own words, to put it back exactly.
  final Map<String, Object?> own;

  LightFrame get shown => isOn ? frame : LightFrame.off;
}

/// The lamp does not take commands from the app: it wants a key, or the
/// one it was given is no longer good.
class LampRefused implements Exception {
  const LampRefused(this.brand);

  final LampBrand brand;

  @override
  String toString() => 'LampRefused: ${brand.label}';
}

/// The lamp has not answered.
class LampSilent implements Exception {
  const LampSilent(this.brand);

  final LampBrand brand;

  @override
  String toString() => 'LampSilent: ${brand.label}';
}

/// The phone's Bluetooth cannot be used: no lamp is to blame.
class BluetoothClosed implements Exception {
  const BluetoothClosed(this.state);

  final BleState state;

  @override
  String toString() => 'BluetoothClosed: ${state.name}';
}

/// What was to be added gives no light: a smart plug.
class NotALamp implements Exception {
  const NotALamp();

  @override
  String toString() => 'NotALamp';
}

/// The way to one lamp, in the words of its maker.
abstract interface class LampLink {
  /// What it shows now. Throws [LampSilent] or [LampRefused].
  Future<LampState> state();

  /// Whether it takes commands: [LampRefused] if it does not. Changes
  /// nothing that can be seen.
  Future<void> check();

  /// Readies it for [show].
  Future<void> begin();

  /// Shows [zones] (one frame for each of its parts), taking [transition]
  /// to get there where the lamp can.
  Future<void> show(List<LightFrame> zones, Duration transition);

  Future<void> putBack(LampState state);

  Future<void> off();

  void close();
}

/// How a colour looks to lamps that think in hue and saturation: the
/// brightness is told apart, as in every [LightFrame].
({double hue, double saturation}) hueOf(LightColor color) {
  final peak = math.max(color.r, math.max(color.g, color.b));
  final low = math.min(color.r, math.min(color.g, color.b));
  final spread = peak - low;
  if (peak <= 0 || spread <= 0) {
    return (hue: 0, saturation: 0);
  }
  final double sixth;
  if (peak == color.r) {
    sixth = ((color.g - color.b) / spread) % 6;
  } else if (peak == color.g) {
    sixth = (color.b - color.r) / spread + 2;
  } else {
    sixth = (color.r - color.g) / spread + 4;
  }
  return (hue: sixth / 6, saturation: spread / peak);
}

/// The other way round: [hue] and [saturation] from 0 to 1.
LightColor colorOfHue(double hue, double saturation) {
  double channel(double shift) {
    final k = (shift + hue * 6) % 6;
    return 1 - saturation * math.max(0, math.min(1, math.min(k, 4 - k)));
  }

  return LightColor(channel(5), channel(3), channel(1));
}

/// [color] with its strongest channel full: how bright it is, is the
/// frame's to say.
LightColor fullColor(LightColor color) {
  final peak = math.max(color.r, math.max(color.g, color.b));
  return peak <= 0
      ? LightColor.white
      : LightColor(color.r / peak, color.g / peak, color.b / peak);
}

/// So little colour that a lamp's white shows it better.
bool isWhite(LightColor color) => hueOf(color).saturation < 0.12;

/// The white nearest to [color], in kelvin: the coldest for a blue, which is
/// further from every white than the usual reckoning reaches.
int kelvinOf(LightColor color, {int min = 2200, int max = 6500}) =>
    color.b > color.r && color.b >= color.g && !isWhite(color)
        ? max
        : (1e6 / HueLightCommand.mirekFor(color, 153, 500))
            .round()
            .clamp(min, max);
