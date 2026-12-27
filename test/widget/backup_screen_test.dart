import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/backup/backup_screen.dart';
import 'package:lumifx/src/features/home/home_screen.dart';

import '../support/fake_phone_files.dart';
import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('a backup with a password is saved and put back', (tester) async {
    final temp = Directory.systemTemp.createTempSync('lumifx_backup');
    addTearDown(() => temp.deleteSync(recursive: true));
    final files = FakePhoneFiles(temp);
    final preferences = await pumpLumiFx(tester, files: files);
    await preferences.addChild('Mia');
    await preferences.toggleFavorite('aurora');
    preferences.earnStar('2026-06-14:evening');

    /// Taps, and waits for the file to be written or read elsewhere.
    Future<void> tapAndWait(String text, Finder until) async {
      await tester.tap(find.text(text));
      for (var i = 0; i < 200 && until.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 400));
      expect(until, findsWidgets);
    }

    unawaited(Navigator.of(tester.element(find.byType(HomeScreen))).push(
        MaterialPageRoute<void>(
            builder: (_) => const BackupScreen(iterations: 10))));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'short');
    await tester.tap(find.text('Save a backup'));
    await tester.pump();
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(files.savedName, isNull);
    await tester.enterText(find.byType(TextField), 'correct horse');
    await tapAndWait('Save a backup', find.text('Backup saved.'));
    expect(files.savedName, 'LumiFX 2026-06-15.lumifx');
    expect(Directory('${temp.path}/work').listSync(), isEmpty,
        reason: 'no copy stays behind');

    await preferences.toggleFavorite('aurora');
    await preferences.removeChild(preferences.children.single.id);
    expect(preferences.stars, isEmpty);

    await tapAndWait(
        'Restore from a backup', find.text("The backup's password"));
    await tester.enterText(find.byType(TextField).last, 'wrong horse');
    await tapAndWait(
        'Open', find.text("That password doesn't open this backup."));
    expect(preferences.children, isEmpty);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapAndWait(
        'Restore from a backup', find.text("The backup's password"));
    await tester.enterText(find.byType(TextField).last, 'correct horse');
    await tapAndWait('Open', find.text('Backup of June 15, 2026'));
    expect(find.text('Mia'), findsOneWidget);
    expect(find.text('1 star'), findsOneWidget);
    // No way out halfway.
    await tester.tap(find.text('Restore'));
    await tester.binding.handlePopRoute();
    for (var i = 0;
        i < 200 && find.text('Everything is back.').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.text('Everything is back.'), findsOneWidget);
    expect(find.byType(BackupScreen), findsOneWidget);
    expect(preferences.children.single.name, 'Mia');
    expect(preferences.favorites, ['aurora']);
    expect(preferences.stars, {'2026-06-14:evening'});
    expect(Directory('${temp.path}/work').listSync(), isEmpty);
    await tester.pumpAndSettle();
  });
}
