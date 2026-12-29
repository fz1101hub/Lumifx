import 'dart:io';

import 'package:lumifx/src/core/phone_files.dart';

/// A phone's file picker: what is saved is kept, and handed back when a
/// file is asked for.
class FakePhoneFiles implements PhoneFiles {
  FakePhoneFiles(this.folder);

  final Directory folder;
  final shared = <String>[];
  String? savedName;

  File get _kept => File('${folder.path}/kept');

  @override
  bool get isSupported => true;

  @override
  Future<Directory> workFolder() async =>
      Directory('${folder.path}/work')..createSync();

  @override
  Future<void> tidy() async {}

  @override
  Future<FileOutcome> save(String path) async {
    savedName = path.split('/').last;
    File(path).copySync(_kept.path);
    return FileOutcome.done;
  }

  @override
  Future<String?> open() async =>
      _kept.copySync('${(await workFolder()).path}/chosen').path;

  @override
  Future<bool> share(String text) async {
    shared.add(text);
    return true;
  }
}
