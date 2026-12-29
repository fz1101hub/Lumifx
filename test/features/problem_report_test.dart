import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/app_version.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/hue/hue_bridge_client.dart';
import 'package:lumifx/src/core/hue/hue_exceptions.dart';
import 'package:lumifx/src/core/hue/hue_health.dart';
import 'package:lumifx/src/core/hue/hue_models.dart';
import 'package:lumifx/src/core/lamps/ble_radio.dart';
import 'package:lumifx/src/core/problems.dart';
import 'package:lumifx/src/features/bridge/bridge_controller.dart';
import 'package:lumifx/src/features/settings/problem_report.dart';

void main() {
  final noon = DateTime(2026, 6, 15, 12);

  group('what is kept of an error', () {
    test('its kind and number, never its message', () {
      final log = ProblemLog(clock: () => noon)
        ..add('Bridge',
            const HueException('Lamp "Emma" is not there', statusCode: 503))
        ..add(
            'Bridge',
            const SocketException('No route',
                osError: OSError('to 192.168.1.20', 113)))
        ..add('Files', const FileSystemException('Not found', '/home/emma/x'))
        ..add('Voice', PlatformException(code: 'no_voice', message: 'Emma'))
        ..add('Voice', PlatformException(code: 'Emma cannot speak'))
        ..add('Lamps', const BleRefused('pairingFailed'));
      expect([
        for (final p in log.problems) p.kind
      ], [
        'HueException (status 503)',
        'SocketException (os 113)',
        'FileSystemException',
        'PlatformException (no_voice)',
        'PlatformException',
        'BleRefused (pairingFailed)',
      ]);
    });

    test('the line of LumiFX it came from', () {
      final stack = StackTrace.fromString('''
#0      List.[] (dart:core-patch/growable_array.dart:264:36)
#1      build (package:flutter/src/widgets/framework.dart:5:7)
#2      _tile (package:lumifx/src/features/home/home_screen.dart:77:12)
#3      main (package:lumifx/main.dart:5:7)
''');
      expect(ProblemLog.placeOf(stack), 'home_screen.dart:77');
      expect(ProblemLog.placeOf(StackTrace.empty), isNull);
    });

    test('again and again counts once, and only the last stay', () {
      var now = noon;
      final log = ProblemLog(clock: () => now);
      log.add('Sound', StateError('a'));
      for (var i = 0; i < ProblemLog.most - 1; i++) {
        log.add('Area $i', StateError('b'));
      }
      now = noon.add(const Duration(minutes: 5));
      log.add('Sound', StateError('c'));
      expect(log.problems, hasLength(ProblemLog.most));
      expect(log.problems.last.area, 'Sound');
      expect(log.problems.last.times, 2);
      expect(log.problems.last.at, now);
      log.add('One more', StateError('d'));
      expect(log.problems, hasLength(ProblemLog.most));
      expect(log.problems.first.area, 'Area 1');
    });
  });

  test('uncaught errors are kept, and still shown as usual', () {
    final present = FlutterError.onError;
    final uncaught = PlatformDispatcher.instance.onError;
    addTearDown(() {
      FlutterError.onError = present;
      PlatformDispatcher.instance.onError = uncaught;
    });
    final shown = <Object>[];
    FlutterError.onError = (details) => shown.add(details.exception);
    watchForProblems();
    final error = StateError('x');
    FlutterError.onError!(FlutterErrorDetails(exception: error));
    expect(shown, [error]);
    expect(
        PlatformDispatcher.instance.onError!(error, StackTrace.empty), isFalse);
    expect([for (final p in problemLog.problems) p.area],
        containsAllInOrder(['Screen', 'App']));
  });

  test('a summary of kinds and numbers, with no name in it', () {
    const lamp = HueLight(
        id: 'l1',
        name: 'Emma bedside',
        deviceId: 'd1',
        isOn: true,
        supportsColor: true);
    final report = ProblemReport(
      system: 'android 16',
      language: 'it',
      bridge: BridgeStatus.connected,
      canStream: true,
      home: const HueHome(
        lights: {'l1': lamp},
        rooms: [
          HueGroup(
              id: 'r1',
              name: 'Emma room',
              kind: HueGroupKind.room,
              lightIds: ['l1'])
        ],
        zones: [],
      ),
      health: const HueHealthReport(
        lights: [
          HueLightHealth(
              name: 'Emma bedside',
              model: 'Hue color lamp',
              firmware: '1.104.2',
              issues: {LightIssue.weakSignal}),
          HueLightHealth(
              name: 'Emma desk',
              model: 'Hue color lamp',
              firmware: '1.104.2',
              issues: {}),
        ],
        bridgeModel: 'BSB002',
        bridgeSoftware: '1968096020',
      ),
      playing: const LightingEffect(
          id: 'gen:birthday:Emma',
          kind: EffectKind.interactive,
          name: 'Emma',
          loopDuration: Duration(seconds: 5),
          events: []),
      streaming: true,
      latency: const Duration(milliseconds: 40),
      otherLamps: const ['1 x Hue Bluetooth'],
      settings: const {'sounds': true, 'sound delay': '120 ms'},
      problems: [
        Problem(
            area: 'Sound',
            kind: 'StateError',
            at: noon.subtract(const Duration(minutes: 12)),
            place: 'a.dart:3')
          ..times = 2,
      ],
      now: noon,
    ).toString();
    expect(report, isNot(contains('Emma')));
    expect(report, '''
LumiFX $appVersion (test build)
Phone: android 16, language it

Hue Bridge: connected, streaming key yes
Bridge model BSB002, software 1968096020
Lamps: 1, 1 with colours, 0 with gradients; rooms 1, zones 0, entertainment areas 0
- 2 x Hue color lamp, firmware 1.104.2 (1 weakSignal)
Lamps without a bridge:
- 1 x Hue Bluetooth

Playing: made by the app: birthday, streamed, 40 ms to the lamps
Settings: sounds on, sound delay 120 ms

Problems since the app was opened:
- 12 min ago, Sound: StateError at a.dart:3, 2 times''');
  });

  test('effects of the user are told by their kind', () {
    String name(String id) => ProblemReport.effectName(LightingEffect(
        id: id,
        name: 'Emma',
        kind: EffectKind.scene,
        loopDuration: Duration.zero,
        events: const []));
    expect(name('fireplace'), 'fireplace');
    expect(name('user:emma'), 'a scene of their own');
    expect(name('story:emma'), 'a story of their own');
  });

  test('the version told is the one of the app', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'));
  });
}
