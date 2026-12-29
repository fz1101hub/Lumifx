import '../../core/app_version.dart';
import '../../core/effects/effect.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_health.dart';
import '../../core/problems.dart';
import '../bridge/bridge_controller.dart';
import '../library/effect_library.dart';
import '../library/user_scene.dart';

/// What the report says of the app at this moment. Only kinds and numbers
/// come in here: no names of people, rooms, lamps, stories or files, no
/// addresses and no keys.
class ProblemReport {
  const ProblemReport({
    required this.system,
    required this.language,
    required this.bridge,
    required this.now,
    this.bridgeProblem,
    this.canStream = false,
    this.away = false,
    this.home,
    this.health,
    this.otherLamps = const [],
    this.playing,
    this.streaming = false,
    this.latency,
    this.settings = const {},
    this.problems = const [],
  });

  /// "android 15 (API 35)", as the phone says it.
  final String system;
  final String language;
  final BridgeStatus bridge;
  final BridgeProblem? bridgeProblem;

  /// Paired with a streaming key.
  final bool canStream;

  /// Reached over the internet.
  final bool away;
  final HueHome? home;
  final HueHealthReport? health;

  /// The kinds of lamps with no bridge.
  final List<String> otherLamps;

  /// The effect playing; null when none is.
  final LightingEffect? playing;
  final bool streaming;
  final Duration? latency;
  final Map<String, Object> settings;
  final List<Problem> problems;
  final DateTime now;

  /// An effect of the app by its id; the user's own only by their kind,
  /// since their ids and the generated ones may hold words of theirs.
  static String effectName(LightingEffect effect) {
    final id = effect.id;
    if (id.startsWith(UserScene.idPrefix)) {
      return 'a scene of their own';
    }
    if (id.startsWith(EffectLibrary.storyPrefix)) {
      return 'a story of their own';
    }
    if (effect.isGenerated) {
      final kind = id.substring(LightingEffect.generatedPrefix.length);
      return 'made by the app: ${kind.split(RegExp('[:_]')).first}';
    }
    return id;
  }

  @override
  String toString() => [
        'LumiFX $appVersion (${appBuild ?? 'test build${testBuild == null ? '' : ' $testBuild'}'})',
        'Phone: $system, language $language',
        '',
        ..._bridgeLines,
        if (otherLamps.isNotEmpty) ...[
          'Lamps without a bridge:',
          for (final lamp in otherLamps) '- $lamp',
        ],
        '',
        if (playing case final effect?)
          'Playing: ${effectName(effect)}, '
              '${latency == null ? 'preview' : '${streaming ? 'streamed' : 'one lamp at a time'}, '
                  '${latency!.inMilliseconds} ms to the lamps'}'
        else
          'Playing: nothing',
        if (settings.isNotEmpty)
          'Settings: ${[
            for (final MapEntry(:key, :value) in settings.entries)
              '$key ${value is bool ? (value ? 'on' : 'off') : value}',
          ].join(', ')}',
        '',
        if (problems.isEmpty)
          'Problems since the app was opened: none'
        else ...[
          'Problems since the app was opened:',
          for (final problem in problems.reversed)
            '- ${_ago(problem.at)}, ${problem.area}: ${problem.kind}'
                '${problem.place == null ? '' : ' at ${problem.place}'}'
                '${problem.times > 1 ? ', ${problem.times} times' : ''}',
        ],
      ].join('\n');

  Iterable<String> get _bridgeLines sync* {
    final problem = bridgeProblem;
    yield 'Hue Bridge: ${bridge.name}${away ? ', over the internet' : ''}'
        '${problem == null ? '' : ' (${problem.name})'}'
        '${bridge == BridgeStatus.unpaired ? '' : ', streaming key ${canStream ? 'yes' : 'no'}'}';
    if (health case final health?) {
      yield 'Bridge model ${health.bridgeModel ?? 'unknown'}, '
          'software ${health.bridgeSoftware ?? 'unknown'}'
          '${health.bridgeUpdateReady ? ', update ready' : ''}';
    }
    final home = this.home;
    if (home == null) {
      return;
    }
    final lights = home.lights.values;
    yield 'Lamps: ${lights.length}, '
        '${lights.where((l) => l.supportsColor).length} with colours, '
        '${lights.where((l) => l.gradientPoints > 0).length} with gradients; '
        'rooms ${home.rooms.length}, zones ${home.zones.length}, '
        'entertainment areas ${home.entertainmentAreas.length}';
    final models = <String, List<HueLightHealth>>{};
    for (final light in health?.lights ?? const <HueLightHealth>[]) {
      models
          .putIfAbsent(
              '${light.model ?? 'unknown lamp'}, '
              'firmware ${light.firmware ?? 'unknown'}',
              () => [])
          .add(light);
    }
    for (final MapEntry(key: model, value: lights) in models.entries) {
      final issues = [
        for (final issue in LightIssue.values)
          if (lights.where((l) => l.issues.contains(issue)).length
              case final count when count > 0)
            '$count ${issue.name}',
      ];
      yield '- ${lights.length} x $model'
          '${issues.isEmpty ? '' : ' (${issues.join(', ')})'}';
    }
  }

  String _ago(DateTime at) {
    final minutes = now.difference(at).inMinutes;
    return minutes < 1
        ? 'just now'
        : minutes < 120
            ? '$minutes min ago'
            : '${minutes ~/ 60} h ago';
  }
}
