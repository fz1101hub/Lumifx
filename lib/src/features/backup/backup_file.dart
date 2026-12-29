import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pointycastle/export.dart'
    show
        AEADParameters,
        ChaCha20Poly1305,
        ChaCha7539Engine,
        KeyParameter,
        Poly1305;

import '../../core/inflate.dart';

/// Why a backup cannot be read.
enum BackupProblem { notABackup, newer, wrongPassword, damaged }

class BackupException implements Exception {
  const BackupException(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupException: ${problem.name}';
}

/// What a backup holds, once read; the recordings are in the folder given.
class BackupContents {
  const BackupContents({
    required this.made,
    required this.preferences,
    required this.recordings,
    this.photos = 0,
  });

  final DateTime made;

  /// As `PreferencesController.exportAll` gave them.
  final Map<String, Object?> preferences;
  final int recordings;
  final int photos;
}

/// A backup as one file:
///
/// * `LUMIFX-BACKUP/1` and a line feed, then a byte: 0 in the clear, 1
///   sealed with a password (a 16-byte salt and the PBKDF2 rounds follow);
/// * entries, each a length and as many bytes: a name and its content.
///   Sealed, each is ChaCha20-Poly1305 (far faster than AES-GCM in Dart)
///   with its number as the nonce, the header as associated data;
/// * the last entry is `end` and says how many came before it, so a file
///   cut short is told from a whole one.
///
/// Written and read an entry at a time, in another isolate: an hour of
/// recordings does not have to fit in memory, nor stop the screen.
abstract final class BackupFile {
  static const extension = 'lumifx';
  static const _magic = 'LUMIFX-BACKUP/';
  static const _version = '1';

  @visibleForTesting
  static List<int> keyOf(String password, Uint8List salt, int iterations) =>
      _Header(salt: salt, iterations: iterations).keyOf(password);

  /// PBKDF2 rounds: a second or two on a phone, once.
  static const iterations = 300000;
  static const _maxIterations = 5000000;
  static const _maxEntry = 64 * 1024 * 1024;
  static const _maxJson = 32 * 1024 * 1024;
  static const _maxEntries = 20000;
  static const _tagBytes = 16;
  static const _main = 'lumifx.json';
  static const _end = 'end';
  static final _voice =
      RegExp(r'^voice/([A-Za-z0-9_-]{1,200})/(\d{1,6})\.(m4a|jpg)$');

  /// Writes [preferences] and [recordings] (their places and files) to
  /// [path]; sealed with [password] unless it is null.
  static Future<void> write(
    String path, {
    required Map<String, Object?> preferences,
    Map<String, String> recordings = const {},
    String? password,
    required DateTime made,
    int iterations = BackupFile.iterations,
  }) =>
      Isolate.run(() =>
          _write(path, preferences, recordings, password, made, iterations));

  /// Whether [path] asks for a password; throws when it is no backup.
  static Future<bool> isSealed(String path) async {
    final file = File(path).openSync();
    try {
      return _Header.read(file).salt != null;
    } finally {
      file.closeSync();
    }
  }

  /// Reads [path], putting the recordings in [folder] (or nowhere).
  static Future<BackupContents> read(
    String path, {
    String? password,
    String? folder,
  }) =>
      Isolate.run(() => _read(path, password, folder));

  static void _write(
    String path,
    Map<String, Object?> preferences,
    Map<String, String> recordings,
    String? password,
    DateTime made,
    int iterations,
  ) {
    final header = _Header(
      salt: password == null ? null : _randomBytes(16),
      iterations: iterations,
    );
    final key = password == null ? null : header.keyOf(password);
    final file = File(path).openSync(mode: FileMode.write);
    try {
      file.writeFromSync(header.bytes);
      var count = 0;
      void add(String name, List<int> content) {
        final label = utf8.encode(name);
        final entry = (BytesBuilder(copy: false)
              ..add(_uint32(label.length))
              ..add(label)
              ..add(content))
            .takeBytes();
        final sealed =
            key == null ? entry : _cipher(true, key, count, header, entry);
        file
          ..writeFromSync(_uint32(sealed.length))
          ..writeFromSync(sealed);
        count++;
      }

      add(
          _main,
          zlib.encode(utf8.encode(jsonEncode({
            'made': made.toUtc().toIso8601String(),
            'preferences': preferences,
          }))));
      for (final MapEntry(key: place, value: source) in recordings.entries) {
        final name = 'voice/$place';
        final recording = File(source);
        if (_voice.hasMatch(name) &&
            count < _maxEntries &&
            recording.existsSync() &&
            recording.lengthSync() < _maxEntry ~/ 2) {
          add(name, recording.readAsBytesSync());
        }
      }
      add(_end, utf8.encode('$count'));
    } finally {
      file.closeSync();
    }
  }

  static BackupContents _read(String path, String? password, String? folder) {
    final file = File(path).openSync();
    try {
      final header = _Header.read(file);
      if (header.salt != null && password == null) {
        throw const BackupException(BackupProblem.wrongPassword);
      }
      final key = header.salt == null ? null : header.keyOf(password!);
      DateTime? made;
      Map<String, Object?>? preferences;
      var recordings = 0;
      var photos = 0;
      for (var index = 0; index <= _maxEntries + 1; index++) {
        final length = _readLength(file);
        final raw = file.readSync(length);
        if (raw.length != length) {
          throw const BackupException(BackupProblem.damaged);
        }
        final Uint8List entry;
        try {
          entry = key == null ? raw : _cipher(false, key, index, header, raw);
        } on Object {
          // The first entry says whether the password is right.
          throw BackupException(
              index == 0 ? BackupProblem.wrongPassword : BackupProblem.damaged);
        }
        final label = ByteData.sublistView(entry).getUint32(0);
        final name = utf8.decode(Uint8List.sublistView(entry, 4, 4 + label));
        final content = Uint8List.sublistView(entry, 4 + label);
        if (name == _main) {
          final json =
              jsonDecode(utf8.decode(inflate(content, _maxJson))) as Map;
          made = DateTime.parse(json['made'] as String).toLocal();
          preferences = (json['preferences'] as Map).cast<String, Object?>();
        } else if (name == _end) {
          if (utf8.decode(content) != '$index' || preferences == null) {
            break;
          }
          return BackupContents(
              made: made!,
              preferences: preferences,
              recordings: recordings,
              photos: photos);
        } else if (_voice.firstMatch(name) case final match?) {
          if (folder != null) {
            Directory('$folder/${match[1]}').createSync(recursive: true);
            File('$folder/${match[1]}/${match[2]}.${match[3]}')
                .writeAsBytesSync(content);
          }
          match[3] == 'jpg' ? photos++ : recordings++;
        }
        // Anything else comes from a later version: not for this one.
      }
      throw const BackupException(BackupProblem.damaged);
    } on BackupException {
      rethrow;
    } on FileSystemException {
      // Such as no room left for the recordings.
      rethrow;
    } on Object {
      throw const BackupException(BackupProblem.damaged);
    } finally {
      file.closeSync();
    }
  }

  static int _readLength(RandomAccessFile file) {
    final bytes = file.readSync(4);
    if (bytes.length != 4) {
      throw const BackupException(BackupProblem.damaged);
    }
    final length = ByteData.sublistView(bytes).getUint32(0);
    if (length < 4 || length > _maxEntry) {
      throw const BackupException(BackupProblem.damaged);
    }
    return length;
  }

  static Uint8List _uint32(int value) =>
      Uint8List(4)..buffer.asByteData().setUint32(0, value);

  static Uint8List _randomBytes(int length) {
    final random = math.Random.secure();
    return Uint8List.fromList(
        List.generate(length, (_) => random.nextInt(256)));
  }

  /// The key is new for every file (its salt is), so an entry's number is
  /// nonce enough, and puts each in its place.
  static Uint8List _cipher(
      bool sealing, Uint8List key, int index, _Header header, Uint8List input) {
    final cipher = ChaCha20Poly1305(ChaCha7539Engine(), Poly1305())
      ..init(
          sealing,
          AEADParameters(
              KeyParameter(key),
              _tagBytes * 8,
              Uint8List(12)..buffer.asByteData().setUint32(8, index),
              header.bytes));
    final output = Uint8List(cipher.getOutputSize(input.length));
    var length = cipher.processBytes(input, 0, input.length, output, 0);
    length += cipher.doFinal(output, length);
    return Uint8List.sublistView(output, 0, length);
  }
}

class _Header {
  const _Header({required this.salt, required this.iterations});

  /// Null in the clear.
  final Uint8List? salt;
  final int iterations;

  Uint8List get bytes => (BytesBuilder()
        ..add(utf8.encode('${BackupFile._magic}${BackupFile._version}\n'))
        ..addByte(salt == null ? 0 : 1)
        ..add(salt ?? const [])
        ..add(salt == null ? const [] : BackupFile._uint32(iterations)))
      .takeBytes();

  /// PBKDF2 with HMAC-SHA256, of one block.
  Uint8List keyOf(String password) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var round = hmac.convert([...salt!, 0, 0, 0, 1]).bytes;
    final key = Uint8List.fromList(round);
    for (var i = 1; i < iterations; i++) {
      round = hmac.convert(round).bytes;
      for (var j = 0; j < key.length; j++) {
        key[j] ^= round[j];
      }
    }
    return key;
  }

  static _Header read(RandomAccessFile file) {
    const magic = BackupFile._magic;
    final start = file.readSync(magic.length);
    if (latin1.decode(start) != magic) {
      throw const BackupException(BackupProblem.notABackup);
    }
    final rest = file.readSync(3);
    if (rest.length != 3 ||
        latin1.decode(rest.sublist(0, 2)) != '${BackupFile._version}\n') {
      throw const BackupException(BackupProblem.newer);
    }
    if (rest[2] == 0) {
      return const _Header(salt: null, iterations: 0);
    }
    final salt = file.readSync(16);
    final rounds = file.readSync(4);
    if (salt.length != 16 || rounds.length != 4) {
      throw const BackupException(BackupProblem.damaged);
    }
    final iterations = ByteData.sublistView(rounds).getUint32(0);
    if (iterations < 1 || iterations > BackupFile._maxIterations) {
      throw const BackupException(BackupProblem.damaged);
    }
    return _Header(salt: salt, iterations: iterations);
  }
}
