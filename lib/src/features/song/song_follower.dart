import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/color/light_color.dart';
import '../../core/color/photo_palette.dart';
import '../../core/effects/engine/effect_player.dart';
import '../../core/problems.dart';
import '../../core/song/lyrics_source.dart';
import '../../core/song/now_playing_source.dart';
import '../../core/song/song.dart';
import '../../core/song/song_ear.dart';
import '../../core/song/song_map.dart';
import '../../core/song/song_words.dart';
import 'song_looks.dart';
import 'word_lights.dart';

/// What came of looking for the words of the song.
enum SongWords {
  /// Not allowed to look (a setting, off by default).
  off,
  looking,

  /// Followed: see [SongFollower.map].
  found,

  /// No one has written down when they are sung, or there are none.
  none,

  /// The service could not be asked, for now.
  unavailable,
}

/// Has the lights follow the song that plays: its cover gives the colours,
/// its parts the way they move, and the words that name something the
/// lights can show show it as they are sung.
///
/// It knows the song from the phone (see [NowPlayingSource]) or, where the
/// phone does not say, by its sound (see [SongEar]).
class SongFollower extends ChangeNotifier {
  SongFollower({
    required NowPlayingSource source,
    required LyricsSource lyrics,
    required SongRecogniser recogniser,
    DateTime Function()? clock,
    Future<List<String>> Function(Uint8List cover)? paletteOf,
  })  : _source = source,
        _lyrics = lyrics,
        _clock = clock ?? DateTime.now,
        _paletteOf = paletteOf ?? paletteFromImage,
        ear = SongEar(recogniser, clock: clock);

  final NowPlayingSource _source;
  final LyricsSource _lyrics;
  final DateTime Function() _clock;
  final Future<List<String>> Function(Uint8List cover) _paletteOf;

  /// Listens for songs the phone does not know of; to be given the sound
  /// of the microphone.
  final SongEar ear;

  static const _tick = Duration(milliseconds: 50);

  /// How often access is looked at again while there is none: it is given
  /// in the settings, away from the app.
  static const _askAgain = Duration(seconds: 2);

  /// How long a song keeps to a cover of one colour before each step of
  /// [openPalette].
  static const _opens = [
    Duration(seconds: 20),
    Duration(seconds: 45),
    Duration(seconds: 75),
  ];

  /// A chorus brings all the colours at once, but not before this.
  static const _coverFirst = Duration(seconds: 12);

  /// The light starts this much before its word, to be there on it.
  static const _early = Duration(milliseconds: 100);

  EffectPlayer? _player;
  Duration Function(bool heard) _lead = (_) => Duration.zero;
  bool Function() _hears = () => false;
  Timer? _timer;
  StreamSubscription<NowPlaying?>? _told;
  StreamSubscription<NowPlaying?>? _heardSongs;
  bool? _access;
  DateTime? _askedAt;
  bool _disposed = false;

  NowPlaying? _fromPhone;
  NowPlaying? _fromEar;
  Song? _song;
  List<String>? _coverPalette;
  Uint8List? _coverRead;
  SongMap? _map;
  SongWords _words = SongWords.off;
  bool _wantsWords = false;
  bool _wantsEar = false;
  Timer? _search;
  int _searches = 0;

  /// The songs looked for since the app started: never kept beyond.
  final _known = <Song, SongMap?>{};
  final _nudges = <Song, Duration>{};

  /// Where the song was when the lights began to follow it, and how far
  /// its colours have opened since.
  Duration? _from;
  int _opened = 0;

  Duration? _at;
  SongMood? _mood;
  bool? _moodHeard;
  List<String>? _moodPalette;
  int _moodOpened = 0;
  SongFeeling? _feeling;
  SongThing? _thing;

  bool get isFollowing => _player != null;

  /// Whether this phone can tell what plays at all.
  bool get canKnow => _source.isSupported;

  /// Whether it lets LumiFX know; null until asked.
  bool? get hasAccess => _access;

  NowPlaying? get now {
    final phone = _fromPhone;
    // What the room hears, unless the phone itself plays.
    return phone != null && (phone.playing || _fromEar == null)
        ? phone
        : _fromEar;
  }

  /// The song followed.
  Song? get song => _song;

  /// The colours the lights take: the cover's, or some of the song's own.
  /// A cover of one colour is how the song starts: more come as it goes.
  List<String> get palette {
    final song = _song;
    if (song == null) {
      return const ['#FF6A2B', '#9B5CFF'];
    }
    return openPalette(_coverPalette ?? paletteOfSong(song), _opened,
        plainHue: _hueOfSong(song).toDouble());
  }

  bool get hasCover => _coverPalette != null;
  SongWords get words => _words;
  SongMap? get map => _map;

  /// What the lights show now because the song says it.
  SongThing? get thing => _thing;

  /// How the song feels at this moment, as far as its words tell.
  SongFeeling? get feeling => _feeling;

  /// How much later than found the words of this song are sung: some are
  /// timed on another version. Forgotten with the song.
  Duration get nudge => _nudges[_song] ?? Duration.zero;

  void setNudge(Duration value) {
    final song = _song;
    if (song == null) {
      return;
    }
    const most = Duration(seconds: 5);
    _nudges[song] = value > most ? most : (value < -most ? -most : value);
    _at = null;
    _notify();
  }

  /// Follows on [player]. [lead] is how far ahead of the song the lights
  /// have to look, [hears] whether they have its rhythm.
  void start(
    EffectPlayer player, {
    required Duration Function(bool heard) lead,
    required bool Function() hears,
  }) {
    _lead = lead;
    _hears = hears;
    if (identical(_player, player)) {
      _mood = null;
      return;
    }
    stop();
    _player = player;
    _heardSongs = ear.songs.listen((heard) {
      _fromEar = heard;
      _changed();
    });
    if (_wantsEar) {
      ear.start();
    }
    unawaited(_look());
    _timer = Timer.periodic(_tick, (_) => tick());
    _notify();
  }

  void stop() {
    if (_player == null) {
      return;
    }
    _player = null;
    _timer?.cancel();
    _timer = null;
    _search?.cancel();
    _search = null;
    _searches++;
    unawaited(_told?.cancel());
    _told = null;
    unawaited(_heardSongs?.cancel());
    _heardSongs = null;
    unawaited(ear.stop());
    _fromPhone = null;
    _fromEar = null;
    _song = null;
    _coverPalette = null;
    _coverRead = null;
    _from = null;
    _opened = 0;
    _map = null;
    _words = _wantsWords ? SongWords.looking : SongWords.off;
    _at = null;
    _mood = null;
    _feeling = null;
    _thing = null;
    _access = null;
    _notify();
  }

  /// Applies the settings: whether to look for the [words] of a song, and
  /// to recognise songs by [listening].
  void allow({required bool words, required bool listening}) {
    if (words != _wantsWords) {
      _wantsWords = words;
      _map = null;
      _words = SongWords.off;
      _search?.cancel();
      _searches++;
      if (_song != null) {
        _findWords();
      }
      _notify();
    }
    if (listening != _wantsEar) {
      _wantsEar = listening;
      if (!listening) {
        unawaited(ear.stop());
        _fromEar = null;
        _changed();
      } else if (_player != null) {
        ear.start();
      }
      _notify();
    }
  }

  /// Asks the phone to say what plays.
  Future<void> askAccess() async {
    await _source.requestAccess();
    _askedAt = null;
  }

  Future<void> _look() async {
    if (!_source.isSupported) {
      _access = false;
      return;
    }
    _askedAt = _clock();
    final player = _player;
    final access = await _source.hasAccess();
    if (!identical(player, _player) || player == null) {
      return;
    }
    if (access && _told == null) {
      _told = _source.watch().listen(
        (now) {
          _fromPhone = now;
          _changed();
        },
        onError: (Object error) {
          noteProblem('Now playing', error);
          unawaited(_told?.cancel());
          _told = null;
          _access = null;
          _fromPhone = null;
          _changed();
        },
      );
    }
    if (access != _access) {
      _access = access;
      _notify();
    }
  }

  void _changed() {
    final now = this.now;
    if (now?.song != _song) {
      final before = _song;
      _song = now?.song;
      // The same song, now with its length: the lights stay as they are.
      if (before?.title != _song?.title || before?.artist != _song?.artist) {
        _coverPalette = null;
        _coverRead = null;
        _from = null;
        _opened = 0;
        _thing = null;
        _player?.clearOver();
      }
      _map = null;
      _words = SongWords.off;
      _at = null;
      _search?.cancel();
      _searches++;
      if (_song != null) {
        _findWords();
      }
    }
    if (now?.cover case final cover? when !identical(cover, _coverRead)) {
      _coverRead = cover;
      unawaited(_readCover(cover));
    }
    _notify();
  }

  Future<void> _readCover(Uint8List cover) async {
    try {
      final palette = await _paletteOf(cover);
      if (identical(cover, _coverRead) && palette.isNotEmpty) {
        _coverPalette = palette;
        _notify();
      }
    } on Object catch (error) {
      noteProblem('Song cover', error);
    }
  }

  void _findWords() {
    final song = _song!;
    if (!_wantsWords) {
      _words = SongWords.off;
      return;
    }
    if (_known.containsKey(song)) {
      _take(_known[song]);
      return;
    }
    _words = SongWords.looking;
    final search = ++_searches;
    // Not for every song someone skips past.
    _search = Timer(const Duration(milliseconds: 900),
        () => unawaited(_ask(song, search, tries: 3)));
  }

  Future<void> _ask(Song song, int search, {required int tries}) async {
    bool over() => _disposed || search != _searches;
    try {
      final map = await _lyrics.mapOf(song);
      if (_known.length >= 50) {
        _known.remove(_known.keys.first);
      }
      _known[song] = map;
      if (!over()) {
        _take(map);
        _notify();
      }
    } on LyricsUnavailable catch (problem) {
      if (over()) {
        return;
      }
      _words = SongWords.unavailable;
      _notify();
      if (tries <= 1) {
        noteProblem('Song words', problem);
        return;
      }
      // Not all the phones at the same instant.
      final wait = (problem.wait ?? const Duration(seconds: 10)).inSeconds;
      _search = Timer(
          Duration(
              milliseconds:
                  (wait.clamp(5, 120) * 1000 + math.Random().nextInt(4000))),
          () => unawaited(_ask(song, search, tries: tries - 1)));
    }
  }

  void _take(SongMap? map) {
    _map = map;
    _words = map == null ? SongWords.none : SongWords.found;
    _at = null;
  }

  /// Has the lights be where the song is. Called by a timer; public for
  /// tests.
  @visibleForTesting
  void tick() {
    final player = _player;
    if (player == null) {
      return;
    }
    final time = _clock();
    if (_access != true && _source.isSupported) {
      final asked = _askedAt;
      if (asked == null || time.difference(asked) >= _askAgain) {
        unawaited(_look());
      }
    }
    final now = this.now;
    final playing = now != null && now.playing;
    final at =
        now == null ? null : now.positionAt(time) + _lead(now.heard) - nudge;
    final map = _map;

    final mood = !playing
        ? SongMood.calm
        : map == null || map.parts.isEmpty
            ? SongMood.plain
            : SongMood.of(map.partAt(at!));
    if (playing) {
      _open(at!, map);
    }
    _dress(player, mood, playing ? map?.feelingAt(at!) : null);

    if (!playing || map == null || at == null) {
      _at = null;
      return;
    }
    _play(player, map, at + _early);
  }

  /// Brings more colours to a cover of one, as the song goes on.
  void _open(Duration at, SongMap? map) {
    var from = _from ?? at;
    if (at < from) {
      from = at; // From the start again, or from before where it was found.
    }
    _from = from;
    // What the phone says may be a moment behind what it said before: the
    // colours close again only where the song has really gone back.
    final opened = math.max(_stepAt(at, from, map),
        math.min(_opened, _stepAt(at + const Duration(seconds: 2), from, map)));
    if (opened != _opened) {
      _opened = opened;
      _notify();
    }
  }

  static int _stepAt(Duration at, Duration from, SongMap? map) {
    final followed = at - from;
    if (followed >= _coverFirst && (map?.hasChorusBetween(from, at) ?? false)) {
      return openPaletteSteps;
    }
    return _opens.where((after) => followed >= after).length;
  }

  void _dress(EffectPlayer player, SongMood mood, SongFeeling? feeling) {
    final heard = _hears();
    final palette = this.palette;
    if (mood == _mood &&
        feeling == _feeling &&
        heard == _moodHeard &&
        listEquals(palette, _moodPalette)) {
      _moodOpened = _opened;
      return;
    }
    final first = _mood == null;
    final arrives = mood == SongMood.chorus && mood != _mood;
    final opens = _opened > _moodOpened && mood == _mood;
    _mood = mood;
    _moodOpened = _opened;
    _moodHeard = heard;
    _moodPalette = palette;
    if (feeling != _feeling) {
      _feeling = feeling;
      _notify();
    }
    player.crossfadeTo(
      songLook(mood, palette, heard: heard, feeling: feeling),
      // A chorus arrives; the rest slides in, new colours most of all.
      over: Duration(
          milliseconds: first
              ? 1500
              : arrives
                  ? 500
                  : opens
                      ? 4000
                      : 1200),
    );
  }

  void _play(EffectPlayer player, SongMap map, Duration at) {
    final before = _at;
    _at = at;
    if (before == null ||
        at < before ||
        at - before > const Duration(milliseconds: 1500)) {
      // Another point of the song: what was sung before it is past.
      player.clearOver();
      _thing = null;
      return;
    }
    SongMoment? due;
    for (final moment in map.moments) {
      if (moment.at > at) {
        break;
      }
      if (moment.at > before) {
        due = moment;
      }
    }
    if (due != null) {
      _thing = due.thing;
      player.showOver(
        thingLook(due.thing),
        length: due.length,
        attack: Duration(milliseconds: isSudden(due.thing) ? 40 : 200),
        release: due.length < const Duration(seconds: 2)
            ? due.length * 0.3
            : const Duration(milliseconds: 1500),
      );
      _notify();
    } else if (_thing != null && player.over == null) {
      _thing = null;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    stop();
    _disposed = true;
    unawaited(ear.dispose());
    super.dispose();
  }
}

/// Colours for a [song] without a cover: always the same for the same one,
/// and seldom those of another.
List<String> paletteOfSong(Song song) {
  final hue = _hueOfSong(song);
  return [
    for (final (turn, saturation) in [
      (0, 0.95),
      (28, 0.8),
      (332, 0.85),
      (180, 0.9),
    ])
      _hex((hue + turn) % 360, saturation),
  ];
}

int _hueOfSong(Song song) {
  // Not hashCode, which changes from one run of the app to the next.
  var hash = 7;
  for (final unit in '${song.artist}\n${song.title}'.toLowerCase().codeUnits) {
    hash = (hash * 31 + unit) & 0x3FFFFFFF;
  }
  return hash % 360;
}

String _hex(int hue, double saturation) {
  double channel(int n) {
    final k = (n + hue / 60) % 6;
    return 1 - saturation * math.max(0, math.min(1, math.min(k, 4 - k)));
  }

  return LightColor(channel(5), channel(3), channel(1)).toHex();
}
