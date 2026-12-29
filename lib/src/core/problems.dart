import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'hue/hue_exceptions.dart';
import 'lamps/ble_radio.dart';

/// Something that went wrong: where, and what kind of error. Never what
/// the error said, which may hold an address, a file's path or a name.
class Problem {
  Problem({
    required this.area,
    required this.kind,
    required this.at,
    this.place,
  });

  final String area;
  final String kind;

  /// The line of LumiFX it came from, when known.
  final String? place;
  DateTime at;
  int times = 1;

  bool _sameAs(Problem other) =>
      area == other.area && kind == other.kind && place == other.place;
}

/// What went wrong since the app was opened, for the report the user may
/// choose to send. In memory only: nothing is stored or sent from here.
class ProblemLog {
  ProblemLog({this.clock = DateTime.now});

  final DateTime Function() clock;

  static const most = 30;

  final _problems = <Problem>[];

  /// Oldest first; what happened again counts once, at its last time.
  List<Problem> get problems => List.unmodifiable(_problems);

  void add(String area, Object error, [StackTrace? stack]) {
    final problem = Problem(
      area: area,
      kind: kindOf(error),
      place: stack == null ? null : placeOf(stack),
      at: clock(),
    );
    final again = _problems.indexWhere(problem._sameAs);
    if (again >= 0) {
      problem.times += _problems.removeAt(again).times;
    } else if (_problems.length == most) {
      _problems.removeAt(0);
    }
    _problems.add(problem);
  }

  /// The type of [error], with its number or code: enough to look it up.
  static String kindOf(Object error) {
    final detail = switch (error) {
      HueException(:final statusCode?) => 'status $statusCode',
      HueException(:final type?) => 'error $type',
      BleTrouble(:final code?) => code,
      // A code is one word; anything longer may be a message.
      PlatformException(:final code)
          when RegExp(r'^[\w.-]{1,40}$').hasMatch(code) =>
        code,
      FileSystemException(:final osError?) => 'os ${osError.errorCode}',
      SocketException(:final osError?) => 'os ${osError.errorCode}',
      _ => null,
    };
    return '${error.runtimeType}${detail == null ? '' : ' ($detail)'}';
  }

  /// The first line of LumiFX in [stack], as `file.dart:12`.
  static String? placeOf(StackTrace stack) {
    final found =
        RegExp(r'package:lumifx/(?:\S*/)?(\w+\.dart:\d+)').firstMatch('$stack');
    return found?.group(1);
  }
}

final problemLog = ProblemLog();

/// An error the app went on after: printed for a developer, and kept for
/// the report. In the app people use, the phone's log gets no more than the
/// report: an address in an error may hold the bridge's key.
void noteProblem(String area, Object error, [StackTrace? stack]) {
  debugPrint('$area: ${kReleaseMode ? ProblemLog.kindOf(error) : error}');
  problemLog.add(area, error, stack);
}

/// Has the errors nobody caught kept too, besides being printed as usual.
void watchForProblems() {
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    problemLog.add('Screen', details.exception, details.stack);
    present?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    problemLog.add('App', error, stack);
    // Not dealt with: printed as usual, except in the app people use.
    return kReleaseMode;
  };
}
