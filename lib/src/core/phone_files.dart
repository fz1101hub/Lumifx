import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'problems.dart';

enum FileOutcome { done, cancelled, failed }

/// Files the user keeps where they like (the phone, a cloud drive), chosen
/// with the system's own picker: no storage permission is needed.
abstract interface class PhoneFiles {
  bool get isSupported;

  /// A folder for files on their way in or out.
  Future<Directory> workFolder();

  /// At launch: deletes what was on its way when the app was closed.
  Future<void> tidy();

  /// Asks where to keep a copy of [path], under its own name.
  Future<FileOutcome> save(String path);

  /// Asks for a file; the path of a copy, or null when none was chosen.
  /// Throws a [FileSystemException] when it cannot be read.
  Future<String?> open();

  /// Hands [text] to the app the user chooses.
  Future<bool> share(String text);
}

class NoPhoneFiles implements PhoneFiles {
  const NoPhoneFiles();

  @override
  bool get isSupported => false;

  @override
  Future<Directory> workFolder() async => Directory.systemTemp;

  @override
  Future<void> tidy() async {}

  @override
  Future<FileOutcome> save(String path) async => FileOutcome.failed;

  @override
  Future<String?> open() async => null;

  @override
  Future<bool> share(String text) async => false;
}

/// `com.lumifx/files`: FilesChannel.kt on Android, FilesBridge in
/// AppDelegate.swift on iOS.
class ChannelPhoneFiles implements PhoneFiles {
  ChannelPhoneFiles({@visibleForTesting bool? supported})
      : isSupported = supported ?? (Platform.isAndroid || Platform.isIOS);

  static const _channel = MethodChannel('com.lumifx/files');

  @override
  final bool isSupported;

  @override
  Future<Directory> workFolder() async =>
      Directory('${(await getTemporaryDirectory()).path}/files')
          .create(recursive: true);

  @override
  Future<void> tidy() async {
    try {
      final folder = Directory('${(await getTemporaryDirectory()).path}/files');
      if (folder.existsSync()) {
        await folder.delete(recursive: true);
      }
    } on Object catch (error) {
      noteProblem('Files', error);
    }
  }

  @override
  Future<FileOutcome> save(String path) async {
    try {
      final saved = await _channel.invokeMethod<bool>('save', {'path': path});
      return saved ?? false ? FileOutcome.done : FileOutcome.cancelled;
    } on PlatformException catch (error) {
      noteProblem('Files', error);
      return FileOutcome.failed;
    } on MissingPluginException {
      return FileOutcome.failed;
    }
  }

  @override
  Future<String?> open() async {
    final to = '${(await workFolder()).path}/chosen';
    try {
      final chosen = await _channel.invokeMethod<bool>('open', {'path': to});
      return chosen ?? false ? to : null;
    } on PlatformException catch (error) {
      throw FileSystemException(error.message ?? error.code);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> share(String text) async {
    try {
      return await _channel.invokeMethod<bool>('share', {'text': text}) ??
          false;
    } on PlatformException catch (error) {
      noteProblem('Files', error);
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
