/// The family's phones kept the same: what is shared, how two phones'
/// things become one, and the exchange over the home Wi-Fi.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../../core/net/home_page_server.dart';
import '../library/preferences_controller.dart';
import '../library/user_scene.dart';
import '../library/user_story.dart';
import '../playlists/playlist.dart';
import '../routines/child.dart';

/// What a sync did: how many things changed, the children there was no
/// room for, the stories deleted on the other phone.
typedef FamilyMerge = ({
  int changes,
  List<String> leftOut,
  List<String> goneStories,
});

/// What the family keeps the same on every phone: the scenes, stories
/// and playlists made, the favourites and the children's profiles.
class FamilyBundle {
  const FamilyBundle({
    this.scenes = const [],
    this.stories = const [],
    this.playlists = const [],
    this.favorites = const [],
    this.children = const [],
    this.times = const {},
    this.gone = const {},
  });

  /// What this phone holds now.
  factory FamilyBundle.of(PreferencesController preferences) => FamilyBundle(
        scenes: preferences.userScenes,
        stories: preferences.userStories,
        playlists: preferences.playlists,
        favorites: preferences.favorites,
        children: preferences.children,
        times: preferences.familyTimes,
        gone: preferences.familyGone,
      );

  final List<UserScene> scenes;
  final List<UserStory> stories;
  final List<Playlist> playlists;
  final List<String> favorites;
  final List<Child> children;

  /// When each thing was last changed, and when those no longer there were
  /// deleted (see `PreferencesController.familyTimes`).
  final Map<String, int> times;
  final Map<String, int> gone;

  /// Makes this what [preferences] hold.
  Future<void> applyTo(PreferencesController preferences) =>
      preferences.replaceFamily(
        scenes: scenes,
        stories: stories,
        playlists: playlists,
        favorites: favorites,
        children: children,
        times: times,
        gone: gone,
      );

  /// Merges [theirs] into [preferences]; how many things changed, the
  /// children there was no room for and the stories that went.
  static Future<FamilyMerge> mergeInto(
      PreferencesController preferences, FamilyBundle theirs) async {
    final mine = FamilyBundle.of(preferences);
    final (:merged, :changes, :leftOut) = merge(mine, theirs);
    // Also without changes: the times, and the children's shared ids.
    await merged.applyTo(preferences);
    final kept = {for (final s in merged.stories) s.id};
    return (
      changes: changes,
      leftOut: leftOut,
      goneStories: [
        for (final s in mine.stories)
          if (!kept.contains(s.id)) s.id,
      ],
    );
  }

  /// 2: times, deletions and family-wide children's ids.
  static const _version = 2;
  static const maxBytes = 4 * 1024 * 1024;

  Map<String, Object?> toJson() => {
        'v': _version,
        'scenes': [for (final s in scenes) s.toJson()],
        'stories': [for (final s in stories) s.toJson()],
        'playlists': [for (final p in playlists) p.toJson()],
        'favorites': favorites,
        'children': [
          for (final c in children) {'id': c.uid, 'name': c.name},
        ],
        'times': times,
        'gone': gone,
      };

  static FamilyBundle? fromJson(Object? json) {
    if (json is! Map || json['v'] != _version) {
      return null;
    }
    List<Object?> list(String key) =>
        json[key] is List ? json[key] as List : const [];
    return FamilyBundle(
      scenes: [
        for (final item in list('scenes').take(_most))
          if (UserScene.fromJson(item) case final scene?) scene,
      ],
      stories: [
        for (final item in list('stories').take(_most))
          if (UserStory.fromJson(item) case final story?) story,
      ],
      playlists: [
        for (final item in list('playlists').take(_most))
          if (Playlist.fromJson(item) case final playlist?) playlist,
      ],
      favorites: [
        for (final item in list('favorites').take(_most))
          if (item is String && item.length <= 120) item,
      ],
      children: [
        for (final item in list('children').take(Child.maxChildren))
          if (Child.fromJson(item) case final child? when child.uid.isNotEmpty)
            child,
      ],
      times: _times(json['times']),
      gone: _times(json['gone']),
    );
  }

  /// More than anyone makes; what bounds a stranger is [maxBytes].
  static const _most = 2000;

  static Map<String, int> _times(Object? value) => {
        if (value is Map)
          for (final MapEntry(:key, :value) in value.entries.take(4 * _most))
            if (key is String &&
                key.length <= 140 &&
                value is int &&
                value >= 0 &&
                value < 1 << 50)
              key: value,
      };

  /// Both phones' things together, the same on both after one exchange.
  /// Of an item changed on both, the later change wins; one deleted after
  /// its last change stays deleted. Without times (or with the same) the
  /// one whose data sorts last wins, which is again the same on both.
  ///
  /// Children are the same by their id or, when each phone made its own
  /// profile, by name. A child removed on one phone stays on the other,
  /// where their stars and dreams are. Those beyond [Child.maxChildren]
  /// are [leftOut].
  static ({FamilyBundle merged, int changes, List<String> leftOut}) merge(
      FamilyBundle mine, FamilyBundle theirs) {
    var changes = 0;
    final times = <String, int>{};
    final gone = <String, int>{};
    theirs = theirs._withChildrenOf(mine);
    // The other way round it is the other phone that finds the names.
    mine = mine._withChildrenOf(theirs);

    /// Which of two versions is kept: mine, theirs, or none.
    T? settle<T>(String key, T? a, T? b, String Function(T) data) {
      final child = key.startsWith('child:');
      if (child && a == null && mine.gone.containsKey(key)) {
        return null;
      }
      final deleted =
          child ? 0 : math.max(mine.gone[key] ?? 0, theirs.gone[key] ?? 0);
      final timeA = a == null ? -1 : mine.times[key] ?? 0;
      final timeB = b == null ? -1 : theirs.times[key] ?? 0;
      final latest = math.max(timeA, timeB);
      if (deleted > latest) {
        gone[key] = deleted;
        if (a != null) {
          changes++;
        }
        return null;
      }
      if (latest > 0) {
        times[key] = latest;
      }
      if (a == null) {
        changes++;
        return b;
      }
      if (b == null || data(a) == data(b)) {
        return a;
      }
      final theirsWins =
          timeA == timeB ? data(b).compareTo(data(a)) > 0 : timeB > timeA;
      if (theirsWins) {
        changes++;
      }
      return theirsWins ? b : a;
    }

    List<T> settleAll<T extends Object>(String kind, List<T> a, List<T> b,
        String Function(T) id, String Function(T) data) {
      final ours = {for (final item in a) id(item): item};
      final other = {for (final item in b) id(item): item};
      return [
        for (final key in {...ours.keys, ...other.keys})
          if (settle('$kind:$key', ours[key], other[key], data)
              case final kept?)
            kept,
      ];
    }

    String json(Object? Function() of) => jsonEncode(of());
    final scenes = settleAll('scene', mine.scenes, theirs.scenes, (s) => s.id,
        (s) => json(s.toJson));
    final stories = settleAll('story', mine.stories, theirs.stories,
        (s) => s.id, (s) => json(s.toJson));
    final playlists = settleAll('playlist', mine.playlists, theirs.playlists,
        (p) => p.id, (p) => json(p.toJson));
    final favorites = settleAll(
        'favorite', mine.favorites, theirs.favorites, (f) => f, (_) => '');
    final children = settleAll(
        'child', mine.children, theirs.children, (c) => c.uid, (c) => c.name);
    // This phone's own children keep their place, and the id their stars
    // are kept under here; new ones come in while there is room.
    final own = {for (final c in mine.children) c.uid: c.id};
    final placed = <Child>[];
    final leftOut = <String>[];
    for (final c in children) {
      if (!own.containsKey(c.uid) && placed.length >= Child.maxChildren) {
        leftOut.add(c.name);
        changes--;
        continue;
      }
      placed.add(Child(
        // The first child of a phone without profiles gets the stars
        // earned there before.
        id: own[c.uid] ?? (own.isEmpty && placed.isEmpty ? '' : c.uid),
        name: c.name,
        uid: c.uid,
      ));
    }
    // What was deleted before either phone had it is still worth knowing.
    for (final side in [mine, theirs]) {
      side.gone.forEach((key, time) {
        if (!times.containsKey(key) &&
            time > (gone[key] ?? 0) &&
            (identical(side, mine) || !key.startsWith('child:'))) {
          gone[key] = time;
        }
      });
    }
    return (
      merged: FamilyBundle(
        scenes: scenes,
        stories: stories,
        playlists: playlists,
        favorites: favorites,
        children: placed,
        times: times,
        gone: gone,
      ),
      changes: changes,
      leftOut: leftOut,
    );
  }

  /// This with the children of [other] recognised: a child neither phone
  /// knows by id but both by name is one child, and takes the same id on
  /// both.
  FamilyBundle _withChildrenOf(FamilyBundle other) {
    final known = {for (final c in children) c.uid};
    final theirs = {for (final c in other.children) c.uid};
    final ids = <String, String>{};
    for (final child in children) {
      if (theirs.contains(child.uid)) {
        continue;
      }
      final same = other.children
          .where((c) =>
              !known.contains(c.uid) &&
              !ids.containsValue(c.uid) &&
              c.name.trim().toLowerCase() == child.name.trim().toLowerCase())
          .firstOrNull;
      // The smaller id, so both phones choose the same.
      if (same != null && same.uid.compareTo(child.uid) < 0) {
        ids[child.uid] = same.uid;
      }
    }
    if (ids.isEmpty) {
      return this;
    }
    String key(String key) {
      final id = key.startsWith('child:') ? ids[key.substring(6)] : null;
      return id == null ? key : 'child:$id';
    }

    return FamilyBundle(
      scenes: scenes,
      stories: stories,
      playlists: playlists,
      favorites: favorites,
      children: [
        for (final c in children)
          Child(id: c.id, name: c.name, uid: ids[c.uid] ?? c.uid),
      ],
      times: {for (final e in times.entries) key(e.key): e.value},
      gone: gone,
    );
  }
}

/// The exchange between two phones on the home Wi-Fi, over one socket.
///
/// Both first prove that they know the code shown on the sharing phone,
/// without saying it; only then does either send anything, encrypted
/// (AES-GCM) with a key made from the code. Lines are text, `->` is the
/// phone that joins:
///
///     -> LUMIFX-SYNC/2 <its nonce>
///     <- <the host's nonce>
///     -> <proof>
///     <- <proof>
///     -> <length>, then its sealed bundle
///     <- <length>, then the host's
abstract final class FamilySync {
  static const _hello = 'LUMIFX-SYNC/2';
  static const timeout = Duration(seconds: 10);

  /// Whether [host] is an address on a home network: the children's names
  /// go nowhere else.
  static bool isHome(String host) {
    final address = InternetAddress.tryParse(host);
    return address != null &&
        (HomePageServer.isPrivate(address) || address.isLoopback);
  }

  /// No 0 and O, no 1 and I: read from one phone and typed on another.
  static const _alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const codeLength = 10;

  /// Long enough (50 bits) that whoever listens to the exchange cannot
  /// try every code on what they heard.
  static String newCode([math.Random? random]) {
    final r = random ?? math.Random.secure();
    return List.generate(
        codeLength, (_) => _alphabet[r.nextInt(_alphabet.length)]).join();
  }

  /// [code] as typed: small letters, spaces and dashes do not matter.
  static String tidyCode(String code) =>
      code.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '');

  /// Joins the phone sharing at [host]:[port] with [code]: sends [mine],
  /// returns theirs. Nothing is sent to a phone that does not know the
  /// code.
  static Future<FamilyBundle> join(
      String host, int port, String code, FamilyBundle mine) async {
    if (!isHome(host)) {
      throw const FamilySyncException('not a home address');
    }
    final socket = await Socket.connect(host, port, timeout: timeout);
    try {
      final reader = _Reader(socket);
      final nonce = _Secret.nonce();
      socket.write('$_hello $nonce\n');
      final theirNonce = await reader.line().timeout(timeout);
      if (!_Secret.isNonce(theirNonce)) {
        throw const FamilySyncException('not a LumiFX phone');
      }
      final secret = _Secret(tidyCode(code), nonce, theirNonce);
      socket.write('${secret.proof(host: false)}\n');
      if (await reader.line().timeout(timeout) != secret.proof(host: true)) {
        throw const FamilySyncException('wrong code');
      }
      await _send(socket, secret.seal(mine, fromHost: false));
      final theirs = secret.open(await _receive(reader), fromHost: true);
      if (theirs == null) {
        throw const FamilySyncException('unreadable');
      }
      return theirs;
    } finally {
      socket.destroy();
    }
  }

  static Future<void> _send(Socket socket, Uint8List sealed) async {
    socket
      ..write('${sealed.length}\n')
      ..add(sealed);
    await socket.flush();
  }

  static Future<Uint8List> _receive(_Reader reader) async {
    final length = int.tryParse(await reader.line().timeout(timeout));
    if (length == null ||
        length < 0 ||
        length > FamilyBundle.maxBytes + _Secret.tagBytes) {
      throw const FamilySyncException('refused');
    }
    return Uint8List.fromList(await reader.bytes(length).timeout(timeout));
  }
}

/// What both phones make out of the code for one exchange.
class _Secret {
  factory _Secret(String code, String joinNonce, String hostNonce) {
    final keys = (PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
          ..init(Pbkdf2Parameters(
              utf8.encode('$joinNonce$hostNonce'), _iterations, 64)))
        .process(utf8.encode(code));
    return _Secret._(
        Uint8List.sublistView(keys, 0, 32), Uint8List.sublistView(keys, 32));
  }

  _Secret._(this._proofKey, this._sealKey);

  static const _iterations = 5000;
  static const tagBytes = 16;

  final Uint8List _proofKey;
  final Uint8List _sealKey;

  static String nonce() {
    final random = math.Random.secure();
    return List.generate(32, (_) => random.nextInt(16).toRadixString(16))
        .join();
  }

  static bool isNonce(String text) => RegExp(r'^[0-9a-f]{32}$').hasMatch(text);

  String proof({required bool host}) {
    final mac = (HMac(SHA256Digest(), 64)..init(KeyParameter(_proofKey)))
        .process(utf8.encode(host ? 'host' : 'join'));
    return [for (final b in mac) b.toRadixString(16).padLeft(2, '0')].join();
  }

  /// The key is new at each exchange and seals one message each way, so
  /// the direction is nonce enough.
  GCMBlockCipher _cipher(bool sealing, {required bool fromHost}) =>
      GCMBlockCipher(AESEngine())
        ..init(
            sealing,
            AEADParameters(KeyParameter(_sealKey), tagBytes * 8,
                Uint8List(12)..[0] = fromHost ? 2 : 1, Uint8List(0)));

  Uint8List seal(FamilyBundle bundle, {required bool fromHost}) =>
      _cipher(true, fromHost: fromHost)
          .process(utf8.encode(jsonEncode(bundle.toJson())));

  /// Null when it is no bundle; throws when it was not sealed with this.
  FamilyBundle? open(Uint8List sealed, {required bool fromHost}) =>
      FamilyBundle.fromJson(jsonDecode(
          utf8.decode(_cipher(false, fromHost: fromHost).process(sealed))));
}

class FamilySyncException implements Exception {
  const FamilySyncException(this.reason);

  final String reason;

  @override
  String toString() => 'FamilySyncException: $reason';
}

/// A phone sharing its things: it answers one joining phone at a time,
/// with the right code, until stopped or [maxWrongCodes] were tried.
class FamilySyncHost {
  FamilySyncHost({
    required this.mine,
    required this.onJoined,
    this.onBlocked,
    String? code,
  }) : code = code ?? FamilySync.newCode();

  /// This phone's things now.
  final FamilyBundle Function() mine;

  /// The things of a phone that joined.
  final void Function(FamilyBundle theirs) onJoined;
  final String code;

  /// Someone kept trying: sharing has stopped.
  final void Function()? onBlocked;

  /// A family mistypes once or twice; more is someone guessing.
  static const maxWrongCodes = 5;
  var _wrongCodes = 0;

  ServerSocket? _server;

  int? get port => _server?.port;

  Future<void> start(InternetAddress address) async {
    await stop();
    final server = await ServerSocket.bind(address, 0);
    _server = server;
    server.listen((socket) => unawaited(_serve(socket)), onError: (_) {});
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close();
  }

  Future<void> _serve(Socket socket) async {
    try {
      final reader = _Reader(socket);
      final words =
          (await reader.line().timeout(FamilySync.timeout)).split(' ');
      if (words.length != 2 ||
          words[0] != FamilySync._hello ||
          !_Secret.isNonce(words[1]) ||
          _wrongCodes >= maxWrongCodes) {
        return;
      }
      final nonce = _Secret.nonce();
      socket.write('$nonce\n');
      final proof = await reader.line().timeout(FamilySync.timeout);
      final secret = _Secret(code, words[1], nonce);
      if (_wrongCodes >= maxWrongCodes) {
        return;
      }
      if (proof != secret.proof(host: false)) {
        if (++_wrongCodes == maxWrongCodes) {
          await stop();
          onBlocked?.call();
        }
        return;
      }
      socket.write('${secret.proof(host: true)}\n');
      final theirs =
          secret.open(await FamilySync._receive(reader), fromHost: false);
      if (theirs == null) {
        return;
      }
      await FamilySync._send(socket, secret.seal(mine(), fromHost: true));
      onJoined(theirs);
    } on Object {
      // A stranger or a dropped connection: nothing changes.
    } finally {
      socket.destroy();
    }
  }
}

/// Reads lines and numbers of bytes from a socket.
class _Reader {
  _Reader(Stream<Uint8List> stream) {
    stream.listen((chunk) {
      if (_buffer.length + chunk.length > _most) {
        // Nobody sends this much.
        _done = true;
      } else {
        _buffer.addAll(chunk);
      }
      _check();
    }, onDone: () {
      _done = true;
      _check();
    }, onError: (Object _) {
      _done = true;
      _check();
    });
  }

  static const _most = FamilyBundle.maxBytes + 1024;
  final _buffer = <int>[];
  var _done = false;
  bool Function()? _waiting;

  void _check() {
    if (_waiting?.call() ?? false) {
      _waiting = null;
    }
  }

  Future<String> line() {
    final done = Completer<String>();
    _waiting = () {
      final end = _buffer.indexOf(10);
      if (end >= 0) {
        final text = utf8.decode(_buffer.sublist(0, end));
        _buffer.removeRange(0, end + 1);
        done.complete(text);
        return true;
      }
      if (_done || _buffer.length > 200) {
        done.completeError(const FamilySyncException('no line'));
        return true;
      }
      return false;
    };
    _check();
    return done.future;
  }

  Future<List<int>> bytes(int count) {
    final done = Completer<List<int>>();
    _waiting = () {
      if (_buffer.length >= count) {
        final data = _buffer.sublist(0, count);
        _buffer.removeRange(0, count);
        done.complete(data);
        return true;
      }
      if (_done) {
        done.completeError(const FamilySyncException('cut short'));
        return true;
      }
      return false;
    };
    _check();
    return done.future;
  }
}
