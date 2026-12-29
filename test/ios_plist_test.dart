import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the iPhone shows when it asks for a permission: Info.plist holds
/// the English words, InfoPlist.xcstrings the ones it really shows, in
/// every language. Apple refuses an app that asks without saying why.
void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final asked = {
    for (final m in RegExp(
            r'<key>(NS\w+UsageDescription)</key>\s*<string>([^<]+)</string>')
        .allMatches(plist))
      m[1]!: m[2]!.replaceAll('&quot;', '"').replaceAll('&amp;', '&'),
  };
  final strings =
      (jsonDecode(File('ios/Runner/InfoPlist.xcstrings').readAsStringSync())
          as Map<String, Object?>)['strings']! as Map<String, Object?>;

  String words(String key, String language) {
    final entry = strings[key]! as Map<String, Object?>;
    final languages = entry['localizations']! as Map<String, Object?>;
    final unit = (languages[language]! as Map<String, Object?>)['stringUnit']!
        as Map<String, Object?>;
    return unit['value']! as String;
  }

  test('every permission says why, in the eight languages', () {
    expect(asked, isNotEmpty);
    for (final MapEntry(:key, :value) in asked.entries) {
      expect(words(key, 'en'), value,
          reason: '$key: change every language with Info.plist');
      for (final l in ['it', 'de', 'fr', 'es', 'nl', 'pt-BR', 'ja']) {
        expect(words(key, l), isNotEmpty);
        expect(words(key, l), isNot(value), reason: '$key in $l');
      }
    }
  });

  test('the reasons for the listed system calls are in the manifests', () {
    String read(String path) => File(path).readAsStringSync();
    String swift(String folder) => [
          for (final file in Directory(folder).listSync())
            if (file.path.endsWith('.swift')) read(file.path),
        ].join();
    for (final folder in ['ios/Runner', 'ios/LumiFXWidget']) {
      final code = swift(folder);
      final manifest = read('$folder/PrivacyInfo.xcprivacy');
      expect(
          code.contains('UserDefaults(suiteName:'), manifest.contains('1C8F.1'),
          reason: folder);
      expect(code.contains('systemUptime'), manifest.contains('35F9.1'),
          reason: folder);
      for (final other in [
        'creationDate',
        'modificationDate',
        'volumeAvailableCapacity',
        'activeInputModes',
        'mach_absolute_time',
      ]) {
        expect(code, isNot(contains(other)), reason: folder);
      }
    }
  });
}
