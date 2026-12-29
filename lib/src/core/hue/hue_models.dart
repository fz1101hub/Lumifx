import 'dart:math' as math;

import '../color/light_color.dart';
import '../effects/engine/light_frame.dart';

/// A Hue Bridge found on the local network, before or after pairing.
class HueBridgeInfo {
  const HueBridgeInfo({
    required this.id,
    required this.host,
    this.name,
  });

  /// Bridge id as reported by the bridge, lower case (e.g. `001788fffe6a1b2c`).
  final String id;

  /// IP address or host name.
  final String host;
  final String? name;

  String get displayName =>
      name ?? 'Hue Bridge ${id.length > 6 ? id.substring(id.length - 6) : id}';

  /// Bridge ids are 16 hex digits (the bridge's MAC with fffe inserted).
  static bool isValidId(String id) => RegExp(r'^[0-9a-f]{16}$').hasMatch(id);

  @override
  bool operator ==(Object other) =>
      other is HueBridgeInfo && other.id == id && other.host == host;

  @override
  int get hashCode => Object.hash(id, host);
}

/// What LumiFX needs to talk to a paired bridge.
class HueCredentials {
  const HueCredentials({
    required this.bridge,
    required this.applicationKey,
    this.clientKey,
    this.certificateFingerprint,
  });

  factory HueCredentials.fromJson(Map<String, Object?> json) {
    return HueCredentials(
      bridge: HueBridgeInfo(
        id: json['bridgeId']! as String,
        host: json['host']! as String,
        name: json['name'] as String?,
      ),
      applicationKey: json['applicationKey']! as String,
      clientKey: json['clientKey'] as String?,
      certificateFingerprint: json['certificateFingerprint'] as String?,
    );
  }

  final HueBridgeInfo bridge;

  /// Sent as `hue-application-key` on every v2 request.
  final String applicationKey;

  /// PSK for Hue Entertainment streaming; null if not generated.
  final String? clientKey;

  /// SHA-256 of the bridge TLS certificate, pinned on first contact.
  final String? certificateFingerprint;

  HueCredentials copyWith({
    HueBridgeInfo? bridge,
    String? certificateFingerprint,
  }) {
    return HueCredentials(
      bridge: bridge ?? this.bridge,
      applicationKey: applicationKey,
      clientKey: clientKey,
      certificateFingerprint:
          certificateFingerprint ?? this.certificateFingerprint,
    );
  }

  Map<String, Object?> toJson() => {
        'bridgeId': bridge.id,
        'host': bridge.host,
        'name': bridge.name,
        'applicationKey': applicationKey,
        'clientKey': clientKey,
        'certificateFingerprint': certificateFingerprint,
      };
}

class HueLight {
  const HueLight({
    required this.id,
    required this.name,
    required this.deviceId,
    required this.isOn,
    this.brightness,
    this.color,
    this.supportsColor = false,
    this.supportsColorTemperature = false,
    this.mirek,
    this.mirekMin = 153,
    this.mirekMax = 500,
    this.archetype,
    this.gradientPoints = 0,
    this.gradient = const [],
  });

  factory HueLight.fromJson(Map<String, Object?> json) {
    final metadata = _map(json['metadata']);
    final on = _map(json['on']);
    final dimming = json['dimming'] == null ? null : _map(json['dimming']);
    final color = json['color'] == null ? null : _map(json['color']);
    final xy = color == null ? null : _map(color['xy']);
    final x = xy?['x'];
    final y = xy?['y'];
    final temperature = json['color_temperature'] == null
        ? null
        : _map(json['color_temperature']);
    final schema = _map(temperature?['mirek_schema']);
    return HueLight(
      id: json['id']! as String,
      name: metadata['name'] as String? ?? 'Light',
      archetype: metadata['archetype'] as String?,
      deviceId: _map(json['owner'])['rid'] as String?,
      isOn: on['on'] as bool? ?? false,
      brightness: (dimming?['brightness'] as num?)?.toDouble(),
      color: x is num && y is num ? (x: x.toDouble(), y: y.toDouble()) : null,
      supportsColor: color != null,
      supportsColorTemperature: temperature != null,
      // Only meaningful while the light is in color-temperature mode.
      mirek: temperature?['mirek_valid'] == true
          ? (temperature?['mirek'] as num?)?.toInt()
          : null,
      mirekMin: (schema['mirek_minimum'] as num?)?.toInt() ?? 153,
      mirekMax: (schema['mirek_maximum'] as num?)?.toInt() ?? 500,
      gradientPoints:
          (_map(json['gradient'])['points_capable'] as num?)?.toInt() ?? 0,
      gradient: [
        if (_map(json['gradient'])['points'] case final List<Object?> points)
          for (final point in points)
            if (_map(_map(_map(point)['color'])['xy'])
                case {
                  'x': final num x,
                  'y': final num y,
                })
              (x: x.toDouble(), y: y.toDouble()),
      ],
    );
  }

  final String id;
  final String name;

  /// The owning device; rooms list devices rather than lights.
  final String? deviceId;
  final bool isOn;

  /// 0..100, or null for on/off-only lights.
  final double? brightness;
  final ({double x, double y})? color;
  final bool supportsColor;
  final bool supportsColorTemperature;

  /// Current color temperature in mirek, when the light is showing white.
  final int? mirek;
  final int mirekMin;
  final int mirekMax;
  final String? archetype;

  /// How many colours a gradient light (lightstrips, Play gradient...)
  /// takes at once; 0 for ordinary lights.
  final int gradientPoints;

  /// The colours a gradient light shows now, when it shows a gradient.
  final List<({double x, double y})> gradient;

  bool get isDimmable => brightness != null;

  /// What the light shows now, as a frame: where a gentle start fades from.
  LightFrame get currentFrame => currentFrameOfSegment(0, 1);

  /// What segment [index] of [count] shows now (the nearest gradient point
  /// for gradient lights, the whole light otherwise).
  LightFrame currentFrameOfSegment(int index, int count) {
    if (!isOn) {
      return LightFrame.off;
    }
    final level = ((brightness ?? 100) / 100).clamp(0.0, 1.0);
    final LightColor shown;
    if (mirek case final mirek?) {
      shown = LightColor.fromMirek(mirek);
    } else if (gradient.length >= 2) {
      final point = gradient[count <= 1
          ? 0
          : (index * (gradient.length - 1) / (count - 1)).round()];
      shown = LightColor.fromXy(point.x, point.y);
    } else if (color case final xy?) {
      shown = LightColor.fromXy(xy.x, xy.y);
    } else {
      shown = LightColor.white;
    }
    return LightFrame(shown, level);
  }

  /// How many slots of an effect this light shows when played on a room:
  /// gradient lights show up to [maxSegments] side by side, so effects
  /// move along the strip instead of colouring it all at once.
  int get segments => supportsColor && gradientPoints >= 2
      ? gradientPoints.clamp(2, maxSegments)
      : 1;

  static const maxSegments = 3;

  /// The command that puts this light back the way it is now.
  HueLightCommand get restoreCommand {
    const transition = Duration(milliseconds: 400);
    if (!isOn) {
      return const HueLightCommand(on: false, transition: transition);
    }
    return HueLightCommand(
      on: true,
      brightness: brightness,
      mirek: mirek,
      xy: mirek == null && supportsColor && gradient.isEmpty ? color : null,
      gradient: mirek == null && gradient.length >= 2 ? gradient : null,
      transition: transition,
    );
  }
}

enum HueGroupKind { room, zone }

/// A room or zone, resolved to the lights it contains.
class HueGroup {
  const HueGroup({
    required this.id,
    required this.name,
    required this.kind,
    required this.lightIds,
    this.groupedLightId,
    this.archetype,
    this.idV1,
  });

  final String id;
  final String name;
  final HueGroupKind kind;
  final List<String> lightIds;

  /// The `grouped_light` service for controlling the whole group at once.
  final String? groupedLightId;
  final String? archetype;

  /// The same group in the older API (`3` for `/groups/3`), which the
  /// bridge's schedules use.
  final String? idV1;
}

/// A scene saved on the bridge (made in the Hue app), belonging to one
/// room or zone.
class HueScene {
  const HueScene({
    required this.id,
    required this.name,
    required this.groupId,
    this.isActive = false,
    this.isDynamic = false,
    this.idV1,
  });

  factory HueScene.fromJson(Map<String, Object?> json) {
    final metadata = _map(json['metadata']);
    final status = _map(json['status'])['active'];
    return HueScene(
      id: json['id']! as String,
      name: metadata['name'] as String? ?? 'Scene',
      groupId: _map(json['group'])['rid'] as String? ?? '',
      // `static` or `dynamic_palette` while the scene is showing.
      isActive: status is String && status != 'inactive',
      // Most gallery scenes carry a palette too but play still, as in the
      // Hue app; only those meant to move start moving.
      isDynamic: json['auto_dynamic'] == true,
      idV1: v1Id(json['id_v1'], 'scenes'),
    );
  }

  final String id;
  final String name;

  /// The room or zone the scene belongs to.
  final String groupId;

  /// The bridge believes the lights currently show this scene.
  final bool isActive;

  /// The same scene in the older API, which the bridge's schedules use.
  final String? idV1;

  /// It starts moving through its palette when recalled (made in the Hue
  /// app to start dynamic, or saved from LumiFX to keep moving).
  final bool isDynamic;
}

/// The colours a dynamic Hue scene moves through, and how fast.
class HueScenePalette {
  const HueScenePalette({
    required this.colors,
    required this.brightness,
    required this.speed,
  });

  /// At most [maxColors] are kept.
  final List<LightColor> colors;

  /// 0..1.
  final double brightness;

  /// 0..1, the bridge's own scale (1 is fastest).
  final double speed;

  static const maxColors = 9;

  Map<String, Object> toJson() => {
        'color': [
          for (final color in colors.take(maxColors))
            {
              'color': {
                'xy': {
                  'x': _round(color.toXy().x, 4),
                  'y': _round(color.toXy().y, 4),
                },
              },
              'dimming': {
                'brightness': _round((brightness * 100).clamp(1.0, 100.0), 2),
              },
            },
        ],
        'dimming': const <Object>[],
        'color_temperature': const <Object>[],
        'effects': const <Object>[],
      };
}

/// A partial state update for one light (Hue API v2 `PUT light`).
class HueLightCommand {
  const HueLightCommand({
    this.on,
    this.brightness,
    this.xy,
    this.mirek,
    this.transition,
    this.gradient,
  });

  /// One colour per segment of a gradient light. The bridge has one
  /// brightness per light, between the segments' average and the
  /// brightest one, so a single bright spot still shows without lifting
  /// the dark segments all the way. A colour's chromaticity says nothing
  /// about how bright it is, so a dark segment would show its colour at
  /// the light's level (black as white): it takes the colour of the
  /// nearest lit segment instead.
  factory HueLightCommand.gradient(
    List<LightColor> colors,
    List<double> brightness, {
    Duration? transition,
  }) {
    final peak = brightness.fold<double>(0, math.max);
    if (peak < 0.005 || colors.isEmpty) {
      return HueLightCommand(on: false, transition: transition);
    }
    final mean =
        brightness.fold<double>(0, (a, b) => a + b) / brightness.length;
    bool lit(int i) =>
        brightness[i] >= peak * 0.2 &&
        math.max(colors[i].r, math.max(colors[i].g, colors[i].b)) > 0.02;
    LightColor shown(int i) {
      for (var d = 0; d < colors.length; d++) {
        if (i - d >= 0 && lit(i - d)) {
          return colors[i - d];
        }
        if (i + d < colors.length && lit(i + d)) {
          return colors[i + d];
        }
      }
      return colors[i];
    }

    return HueLightCommand(
      on: true,
      brightness: ((mean + peak) / 2 * 100).clamp(1.0, 100.0),
      gradient: [
        for (var i = 0; i < colors.length; i++) shown(i).toXy(),
      ],
      transition: transition,
    );
  }

  /// Shows [color] at [brightness] (0..1) as well as [light] can: in color,
  /// as the nearest white for white-ambiance lights, or as brightness only.
  /// Sending an unsupported property makes the bridge reject the whole
  /// command, so properties a light lacks are left out.
  factory HueLightCommand.forLight(
    HueLight light,
    LightColor color,
    double brightness, {
    Duration? transition,
  }) {
    if (brightness < 0.005) {
      return HueLightCommand(on: false, transition: transition);
    }
    return HueLightCommand(
      on: true,
      brightness:
          light.isDimmable ? (brightness * 100).clamp(1.0, 100.0) : null,
      xy: light.supportsColor ? color.toXy() : null,
      mirek: !light.supportsColor && light.supportsColorTemperature
          ? mirekFor(color, light.mirekMin, light.mirekMax)
          : null,
      transition: transition,
    );
  }

  /// Builds a command that shows [color] at [brightness] (0..1).
  factory HueLightCommand.fromColor(
    LightColor color,
    double brightness, {
    Duration? transition,
  }) {
    if (brightness < 0.005) {
      return HueLightCommand(on: false, transition: transition);
    }
    return HueLightCommand(
      on: true,
      brightness: (brightness * 100).clamp(1.0, 100.0),
      xy: color.toXy(),
      transition: transition,
    );
  }

  /// The white closest to [color], via McCamy's correlated color
  /// temperature approximation, clamped to 2000-6500 K and the light's range.
  static int mirekFor(LightColor color, int minimum, int maximum) {
    final xy = color.toXy();
    final n = (xy.x - 0.3320) / (0.1858 - xy.y);
    final kelvin = (449 * math.pow(n, 3) + 3525 * n * n + 6823.3 * n + 5520.33)
        .clamp(2000.0, 6500.0);
    return (1e6 / kelvin).round().clamp(minimum, maximum);
  }

  final bool? on;

  /// 0..100.
  final double? brightness;
  final ({double x, double y})? xy;
  final int? mirek;
  final Duration? transition;

  /// Colours of a gradient light's points, in order.
  final List<({double x, double y})>? gradient;

  /// Reads what [toJson] writes, without the fade; null when there is
  /// nothing in it to tell a light.
  static HueLightCommand? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    Object? at(Object? map, String key) => map is Map ? map[key] : null;
    ({double x, double y})? point(Object? color) {
      final xy = at(color, 'xy');
      return switch ((at(xy, 'x'), at(xy, 'y'))) {
        (final num x, final num y) => (x: x.toDouble(), y: y.toDouble()),
        _ => null,
      };
    }

    final on = at(json['on'], 'on');
    final brightness = at(json['dimming'], 'brightness');
    final mirek = at(json['color_temperature'], 'mirek');
    final points = at(json['gradient'], 'points');
    final gradient = [
      if (points is List)
        for (final p in points)
          if (point(at(p, 'color')) case final xy?) xy,
    ];
    return on is! bool
        ? null
        : HueLightCommand(
            on: on,
            brightness: brightness is num ? brightness.toDouble() : null,
            xy: point(json['color']),
            mirek: mirek is int ? mirek : null,
            gradient: gradient.length < 2 ? null : gradient,
          );
  }

  /// The same state without the fade, as scenes store it.
  HueLightCommand withoutTransition() => HueLightCommand(
        on: on,
        brightness: brightness,
        xy: xy,
        mirek: mirek,
        gradient: gradient,
      );

  Map<String, Object> toJson() => {
        if (on != null) 'on': {'on': on!},
        if (brightness != null)
          'dimming': {'brightness': _round(brightness!, 2)},
        if (xy != null)
          'color': {
            'xy': {'x': _round(xy!.x, 4), 'y': _round(xy!.y, 4)},
          },
        if (mirek != null) 'color_temperature': {'mirek': mirek!},
        if (gradient != null)
          'gradient': {
            'points': [
              for (final point in gradient!)
                {
                  'color': {
                    'xy': {'x': _round(point.x, 4), 'y': _round(point.y, 4)},
                  },
                },
            ],
          },
        if (transition != null)
          'dynamics': {'duration': transition!.inMilliseconds},
      };
}

double _round(double value, int digits) =>
    double.parse(value.toStringAsFixed(digits));

Map<String, Object?> _map(Object? value) =>
    value is Map ? value.cast<String, Object?>() : const {};

/// One addressable segment of an entertainment area. A plain bulb is one
/// channel; gradient lights expose several.
class HueEntertainmentChannel {
  const HueEntertainmentChannel({
    required this.id,
    required this.x,
    required this.y,
    required this.z,
    required this.lightIds,
  });

  /// Channel id used in streaming messages (0..255).
  final int id;

  /// Position in the area, each axis -1..1: x left→right, y back→front
  /// (front is where the screen or listener faces), z floor→ceiling.
  final double x;
  final double y;
  final double z;

  /// Lights rendering this channel.
  final List<String> lightIds;
}

/// An entertainment area configured in the Hue app, which can be driven by
/// high-frequency streaming.
class HueEntertainmentArea {
  const HueEntertainmentArea({
    required this.id,
    required this.name,
    required this.channels,
    this.configurationType,
    this.isStreaming = false,
    this.locations = const [],
  });

  final String id;
  final String name;
  final List<HueEntertainmentChannel> channels;

  /// Where each member light was placed; what the area editor edits.
  final List<HueServiceLocation> locations;

  /// `screen`, `music`, `3dspace`, ...
  final String? configurationType;

  /// True while some app (possibly not LumiFX) is streaming to it.
  final bool isStreaming;

  /// Channels ordered left to right, then back to front, so that effects
  /// that move across slots move across the room.
  List<HueEntertainmentChannel> get spatialChannels =>
      [...channels]..sort((a, b) {
          final byX = a.x.compareTo(b.x);
          return byX != 0 ? byX : a.y.compareTo(b.y);
        });
}

/// A point in an entertainment area, each axis -1..1 (see
/// [HueEntertainmentChannel] for the axes).
class HuePosition {
  const HuePosition(this.x, this.y, [this.z = 0]);

  factory HuePosition.fromJson(Object? json) {
    final map = json is Map ? json : const <Object?, Object?>{};
    double axis(String key) =>
        ((map[key] as num?)?.toDouble() ?? 0).clamp(-1.0, 1.0);
    return HuePosition(axis('x'), axis('y'), axis('z'));
  }

  final double x;
  final double y;
  final double z;

  HuePosition copyWith({double? x, double? y, double? z}) => HuePosition(
        (x ?? this.x).clamp(-1.0, 1.0),
        (y ?? this.y).clamp(-1.0, 1.0),
        (z ?? this.z).clamp(-1.0, 1.0),
      );

  Map<String, Object> toJson() => {
        'x': double.parse(x.toStringAsFixed(3)),
        'y': double.parse(y.toStringAsFixed(3)),
        'z': double.parse(z.toStringAsFixed(3)),
      };

  @override
  bool operator ==(Object other) =>
      other is HuePosition && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);
}

/// A light able to take part in entertainment areas (an `entertainment`
/// service on the bridge).
class HueEntertainmentService {
  const HueEntertainmentService({
    required this.id,
    required this.lightIds,
    this.isRenderer = true,
    this.segments = 1,
  });

  final String id;

  /// Lights of the owning device; usually exactly one.
  final List<String> lightIds;

  /// False for devices that can only proxy the stream, not show it.
  final bool isRenderer;

  /// Independently addressable segments (gradient lights have several).
  final int segments;
}

/// One member light of an area and where it is placed.
class HueServiceLocation {
  const HueServiceLocation({
    required this.serviceId,
    required this.positions,
    this.equalizationFactor,
  });

  final String serviceId;

  /// Where it is; both ends of a gradient light. The bridge takes no more
  /// than two.
  final List<HuePosition> positions;

  /// How much of its brightness it gives (0..1), when the Hue app or
  /// another one has set it.
  final num? equalizationFactor;

  Map<String, Object> toJson() => {
        'service': {'rid': serviceId, 'rtype': 'entertainment'},
        'positions': [for (final p in positions) p.toJson()],
        if (equalizationFactor case final factor?)
          'equalization_factor': factor,
      };
}

/// What it takes to create or update an entertainment area.
class HueEntertainmentAreaDraft {
  const HueEntertainmentAreaDraft({
    required this.name,
    required this.locations,
    this.configurationType = 'music',
  });

  final String name;

  /// `music`, `screen`, `3dspace` or `other`.
  final String configurationType;
  final List<HueServiceLocation> locations;

  Map<String, Object> toJson() => {
        'metadata': {'name': name},
        'configuration_type': configurationType,
        'locations': {
          'service_locations': [for (final l in locations) l.toJson()],
        },
      };
}

/// The id in [value] (`/groups/3`, `/scenes/AbC`) when it names a
/// [collection] of the older API, else null.
String? v1Id(Object? value, String collection) {
  if (value is! String) {
    return null;
  }
  final match =
      RegExp('^/$collection/([A-Za-z0-9-]{1,40})\$').firstMatch(value);
  return match?[1];
}
