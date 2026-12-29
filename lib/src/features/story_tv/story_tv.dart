import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/cast/cast.dart';
import '../../core/cast/cast_session.dart';
import '../../core/color/light_color.dart';
import '../../core/effects/effect.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/net/home_page_server.dart';
import '../common/app_text.dart';
import '../common/light_art.dart';
import '../effects/playback_controller.dart';
import '../effects/read_along.dart';
import '../home/feature_art.dart';
import '../languages/two_languages.dart';
import '../library/effect_library.dart';
import '../library/preferences_controller.dart';
import 'story_pictures.dart';
import 'story_tv_page.dart';

/// What the television shows: a picture, and the line being told.
@immutable
class TvScene {
  const TvScene(this.art, {this.name = '', this.words = '', this.other = ''});

  final FeatureArt art;

  /// Of what plays.
  final String name;
  final String words;

  /// The same line in the second language, if one was chosen.
  final String other;

  /// The same for the same picture.
  String get picture => [
        art.motif.name,
        for (final light in art.lights) light.toARGB32().toRadixString(16),
      ].join('-');

  List<String> get lines => [
        if (words.isNotEmpty) words else if (name.isNotEmpty) name,
        if (other.isNotEmpty) other,
      ];

  @override
  bool operator ==(Object other) =>
      other is TvScene &&
      other.picture == picture &&
      other.name == name &&
      other.words == words &&
      other.other == this.other;

  @override
  int get hashCode => Object.hash(picture, name, words, other);
}

/// The story on the television, while the lamps go along with it: a page
/// this phone serves on the home Wi-Fi, for a television with a browser,
/// and pictures sent to one with Google Cast.
///
/// It belongs to the app, not to its screen: it is turned on first, then a
/// story is chosen.
class StoryTv extends HomePageServer with ChangeNotifier {
  StoryTv({
    required this.playback,
    required this.preferences,
    required this.library,
    required this.locale,
    this.address,
    this.startCast = CastSession.start,
  });

  final PlaybackController playback;
  final PreferencesController preferences;
  final EffectLibrary library;
  final Locale Function() locale;

  /// Where to serve instead of the phone's Wi-Fi address (tests).
  final InternetAddress? address;

  /// Starts the pictures on a television with Google Cast.
  final Future<CastSession> Function(CastDevice device) startCast;

  /// Easy to type with a remote control; another one if it is taken.
  static const easyPort = 8080;

  /// Forgotten on, with nothing playing, it turns itself off.
  static const patience = Duration(minutes: 30);

  /// How often the page is told what the lamps show.
  static const _lampPace = Duration(milliseconds: 120);

  Uri? _link;
  final _screens = <WebSocket>{};
  final _pictures = <String, FeatureArt>{};
  final _drawn = <String, Future<Uint8List>>{};
  TvScene? _scene;
  Timer? _idle;
  EffectPlayer? _player;
  StreamSubscription<List<LightFrame>>? _frames;
  final _sinceLamps = Stopwatch();

  LightingEffect? _effect;
  String? _language;
  List<(int, String)> _lines = const [];
  List<String?> _others = const [];

  CastSession? _cast;
  CastDevice? _castingTo;
  bool _castStarting = false;
  int _casts = 0;

  AppLocalizations get _l10n {
    final wanted = locale();
    return lookupAppLocalizations(AppLocalizations.supportedLocales.firstWhere(
        (l) => l.languageCode == wanted.languageCode,
        orElse: () => const Locale('en')));
  }

  @override
  String get language => _l10n.localeName;
  @override
  String get wrongCode => _l10n.guestPageWrongCode;

  /// The page's address with its code; null while off.
  Uri? get link => _link;
  bool get isOn => _link != null;

  /// How many pages are open.
  int get screens => _screens.length;

  /// The television the pictures are sent to.
  CastDevice? get castingTo => _castingTo;
  bool get castStarting => _castStarting;

  @visibleForTesting
  TvScene get scene => _scene ?? _sceneNow();

  Future<bool>? _opening;

  /// Turns it on. False when the phone is not on a home network.
  Future<bool> open() =>
      _opening ??= _open().whenComplete(() => _opening = null);

  Future<bool> _open() async {
    if (isOn) {
      return true;
    }
    final at = address ?? await HomePageServer.lanAddress();
    if (at == null) {
      return false;
    }
    Uri link;
    try {
      link = await start(at, port: address == null ? easyPort : 0);
    } on SocketException {
      link = await start(at);
    }
    _link = link;
    playback.addListener(_onPlayback);
    preferences.addListener(_onPlayback);
    _onPlayback();
    notifyListeners();
    return true;
  }

  Future<void> close() async {
    if (!isOn) {
      return;
    }
    _link = null;
    playback.removeListener(_onPlayback);
    preferences.removeListener(_onPlayback);
    _idle?.cancel();
    _idle = null;
    unawaited(_frames?.cancel());
    _frames = null;
    _player = null;
    _scene = null;
    _effect = null;
    _pictures.clear();
    _drawn.clear();
    notifyListeners();
    await stopCasting();
    for (final screen in [..._screens]) {
      unawaited(screen.close(WebSocketStatus.goingAway));
    }
    _screens.clear();
    await stop();
  }

  @override
  void dispose() {
    unawaited(close());
    super.dispose();
  }

  /// Sends the pictures to [device] as well. False when it did not answer.
  Future<bool> castTo(CastDevice device) async {
    await stopCasting();
    final cast = ++_casts;
    _castStarting = true;
    _castingTo = device;
    notifyListeners();
    CastSession? session;
    try {
      session = await startCast(device);
    } on CastException {
      // Said by the screen.
    }
    if (cast != _casts || !isOn) {
      // Another one was chosen meanwhile, or it was turned off.
      await session?.stop();
      return false;
    }
    _castStarting = false;
    if (session == null) {
      _castingTo = null;
      notifyListeners();
      return false;
    }
    _cast = session;
    unawaited(session.closed.then((_) {
      if (identical(_cast, session)) {
        _cast = null;
        _castingTo = null;
        notifyListeners();
      }
    }));
    _showOnCast(scene);
    notifyListeners();
    return true;
  }

  Future<void> stopCasting() async {
    _casts++;
    final session = _cast;
    _cast = null;
    _castingTo = null;
    _castStarting = false;
    await session?.stop();
    if (isOn) {
      notifyListeners();
    }
  }

  void _onPlayback() {
    final idle = playback.status == PlaybackStatus.idle;
    if (!idle) {
      _idle?.cancel();
      _idle = null;
    } else {
      _idle ??= Timer(patience, () => unawaited(close()));
    }
    final player = playback.player;
    if (!identical(player, _player)) {
      unawaited(_frames?.cancel());
      _player = player;
      _frames = player?.frames.listen((_) => _onFrame());
    }
    _update();
  }

  void _onFrame() {
    _update();
    if (_screens.isEmpty ||
        (_sinceLamps.isRunning && _sinceLamps.elapsed < _lampPace)) {
      return;
    }
    _sinceLamps
      ..reset()
      ..start();
    _tell({'l': _lamps()});
  }

  /// Each lamp's colour, as bright as it is.
  List<String> _lamps() => [
        for (final frame in _player?.currentFrames ?? const <LightFrame>[])
          LightColor.lerp(LightColor.black, frame.color,
                  frame.brightness.clamp(0.0, 1.0))
              .toHex(),
      ];

  void _update() {
    final scene = _sceneNow();
    if (scene == _scene) {
      return;
    }
    _scene = scene;
    _tell(_told(scene));
    _showOnCast(scene);
  }

  TvScene _sceneNow() {
    final l10n = _l10n;
    final player = _player;
    final effect = playback.effect;
    if (player == null ||
        playback.status == PlaybackStatus.idle ||
        player.effect.id != effect.id) {
      return TvScene(
        (
          motif: LightMotif.hearth,
          lights: const [Color(0xFFFFB45C), Color(0xFFFF7A3C)],
        ),
        words: l10n.storyTvWaiting,
      );
    }
    final second = TwoLanguages.chosen(preferences, l10n.localeName);
    final language = '${l10n.localeName} $second';
    if (!identical(effect, _effect) || language != _language) {
      _effect = effect;
      _language = language;
      _lines = narrationOf(effect, l10n, library);
      _others = TwoLanguages.of(effect, _lines, second, library);
    }
    final index = narrationIndexAt(effect, _lines, player.position);
    return TvScene(
      StoryPictures.of(effect, [for (final (at, _) in _lines) at], index),
      name: l10n.effectName(effect),
      words: index == null ? '' : _lines[index].$2,
      other: index == null ? '' : _others.elementAtOrNull(index) ?? '',
    );
  }

  Map<String, Object?> _told(TvScene scene) {
    _pictures[scene.picture] = scene.art;
    return {
      'p': scene.picture,
      'n': scene.name,
      't': scene.words,
      'o': scene.other,
    };
  }

  void _tell(Map<String, Object?> message) {
    if (_screens.isEmpty) {
      return;
    }
    final text = jsonEncode(message);
    for (final screen in _screens) {
      screen.add(text);
    }
  }

  void _showOnCast(TvScene scene) {
    final cast = _cast;
    final link = _link;
    if (cast == null || link == null) {
      return;
    }
    _pictures[scene.picture] = scene.art;
    cast.show(
      link.replace(
        path: '/written/${scene.picture}.png',
        queryParameters: {
          'c': code,
          for (final (i, line) in scene.lines.indexed) 'w$i': line,
        },
      ),
      title: scene.name,
    );
  }

  @override
  String? codePage({required bool wrong}) =>
      storyTvCodePage(_l10n, wrong: wrong);

  @override
  Future<bool> respond(HttpRequest request) async {
    final response = request.response;
    switch (request.uri.pathSegments) {
      case [] || ['']:
        HomePageServer.writePage(response, storyTvPage(_l10n, code));
      case ['live']:
        await _onScreen(request);
        return true;
      case ['picture' || 'written', final file] when file.endsWith('.png'):
        await _sendPicture(request, file.substring(0, file.length - 4));
      default:
        response.statusCode = HttpStatus.notFound;
    }
    return false;
  }

  Future<void> _sendPicture(HttpRequest request, String name) async {
    final response = request.response;
    final art = _pictures[name];
    if (art == null) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    final query = request.uri.queryParameters;
    final words = request.uri.pathSegments.first == 'written'
        ? [
            for (final key in ['w0', 'w1'])
              if (query[key] case final line?) line,
          ]
        : const <String>[];
    final key = '$name ${words.join('\n')}';
    if (!_drawn.containsKey(key) && _drawn.length > 5) {
      unawaited(_drawn.remove(_drawn.keys.first));
    }
    final png = await (_drawn[key] ??= StoryPictures.png(art, words: words));
    response.headers
      ..contentType = ContentType('image', 'png')
      ..contentLength = png.length
      // The same address is always the same picture.
      ..set('cache-control', 'private, max-age=3600');
    response.add(png);
  }

  Future<void> _onScreen(HttpRequest request) async {
    final screen = await WebSocketTransformer.upgrade(request);
    if (!isOn) {
      unawaited(screen.close());
      return;
    }
    screen.pingInterval = const Duration(seconds: 10);
    _screens.add(screen);
    screen
      ..add(jsonEncode(_told(scene)))
      ..listen(
        // It only shows.
        (_) {},
        onError: (Object _) {},
        onDone: () {
          if (_screens.remove(screen) && isOn) {
            notifyListeners();
          }
        },
      );
    notifyListeners();
  }
}
