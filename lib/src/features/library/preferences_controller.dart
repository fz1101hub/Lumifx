import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/audio/audio_input.dart';
import '../../core/effects/engine/effect_renderer.dart';
import '../../core/lamps/lamp.dart';
import '../../core/problems.dart';
import '../../core/weather/weather.dart';
import '../bedtime/dream_diary.dart';
import '../bedtime/ritual.dart';
import '../fun/countdown.dart';
import '../fun/surprises.dart';
import '../home/what_now.dart';
import '../house/calendar_lights.dart';
import '../house/door_rule.dart';
import '../house/home_away.dart';
import '../music_box/my_tune.dart';
import '../notifications/notification_lights.dart';
import '../playlists/playlist.dart';
import '../routines/child.dart';
import '../routines/custom_step.dart';
import '../routines/star_shop.dart';
import '../routines/weekly_report.dart';
import '../stickers/stickers.dart';
import 'user_scene.dart';
import 'user_story.dart';

/// Where preferences are persisted. Nothing in here is sensitive; bridge
/// credentials live in [CredentialStore] instead.
abstract interface class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore([SharedPreferencesAsync? preferences])
      : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}

class InMemoryKeyValueStore implements KeyValueStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// Favorites, recently played effects and default playback settings.
class PreferencesController extends ChangeNotifier {
  PreferencesController({required KeyValueStore store}) : _store = store;

  static const _key = 'lumifx.preferences.v1';

  /// Where the preferences are kept in the [KeyValueStore].
  static const storageKey = _key;
  static const maxRecents = 8;

  final KeyValueStore _store;

  List<String> _favorites = const [];
  List<String> _recents = const [];
  EffectControls _defaultControls = const EffectControls();
  String? _lastTarget;
  bool _restoreLights = true;
  bool _softFlashes = false;
  bool _flashWarningShown = false;
  bool _soundAlertsUnderstood = false;
  Map<String, String> _variants = const {};
  Map<String, List<String>> _excludedLights = const {};
  MusicSource _musicSource = MusicSource.microphone;
  bool _songWords = false;
  bool _songListen = false;
  List<Playlist> _playlists = const [];
  List<UserScene> _userScenes = const [];
  List<UserStory> _userStories = const [];

  /// Effect ids, most recently added first.
  List<String> get favorites => _favorites;

  /// Effect ids, most recently played first.
  List<String> get recents => _recents;

  /// Controls a new playback starts with.
  EffectControls get defaultControls => _defaultControls;

  /// The player's last target (`group:<id>`, `area:<id>`), or null for the
  /// preview.
  String? get lastTarget => _lastTarget;

  /// Put lights back the way they were when an effect stops.
  bool get restoreLights => _restoreLights;

  /// Slow down sudden brightness changes (lightning, beats) for
  /// photosensitive users.
  bool get softFlashes => _softFlashes;

  /// The one-time warning before a flashing effect has been shown.
  bool get flashWarningShown => _flashWarningShown;

  /// What the light alerts for sounds are not for has been read and
  /// accepted.
  bool get soundAlertsUnderstood => _soundAlertsUnderstood;

  /// Where Music Sync listens; the phone's own audio only counts where
  /// the platform can capture it (the player falls back to the
  /// microphone elsewhere).
  MusicSource get musicSource => _musicSource;

  /// Whether the title and artist of the song that plays may be sent to
  /// look for when its words are sung. Off until someone says yes.
  bool get songWords => _songWords;

  /// Whether songs may be recognised by their sound in the room: a
  /// fingerprint of it is sent. Off until someone says yes.
  bool get songListen => _songListen;

  /// The user's playlists, in the order they were created.
  List<Playlist> get playlists => _playlists;

  /// The scenes the user made, in the order they were created.
  List<UserScene> get userScenes => _userScenes;

  /// The user's own stories, oldest first.
  List<UserStory> get userStories => _userStories;

  /// The colour variant chosen for an effect, or null for its original.
  String? variantOf(String effectId) => _variants[effectId];

  /// Lights of a room or zone that sit out of effects played on it.
  List<String> excludedLights(String groupId) =>
      _excludedLights[groupId] ?? const [];

  bool isFavorite(String effectId) => _favorites.contains(effectId);

  /// Set once anything changes.
  bool _dirty = false;

  /// True while [load] reads: a change made meanwhile is not written (it
  /// would replace everything saved with a snapshot of mostly empty
  /// fields) but saved once loading is done, on top of what was read.
  bool _loading = false;
  bool _changedWhileLoading = false;
  Future<void> _writes = Future.value();

  /// How many changes were made, and up to which one they are written.
  int _changes = 0;
  int _written = 0;

  bool _loaded = false;
  bool _firstRun = false;
  bool _onboardingDone = false;
  bool _keepPlayingScreenOff = true;
  bool _gentleStart = true;
  bool _soundOn = true;
  double _soundVolume = 0.6;
  Duration _soundDelay = Duration.zero;
  bool _readAlong = true;
  bool _readAloud = false;

  /// The phone reads a story's words aloud as they appear.
  bool get readAloud => _readAloud;

  /// The language stories are told in after the app's own, sentence by
  /// sentence (`en`); null for none.
  String? get secondLanguage => _secondLanguage;
  String? _secondLanguage;

  Future<void> setSecondLanguage(String? value) {
    _secondLanguage = value;
    return _changed();
  }

  Future<void> setReadAloud(bool value) {
    _readAloud = value;
    return _changed();
  }

  var _homePinned = <String>[];
  var _homeHidden = <String>{};

  /// The features kept first on the home (`AppFeature.id`), in order.
  List<String> get homePinned => List.unmodifiable(_homePinned);

  /// The features not shown in the lists.
  Set<String> get homeHidden => Set.unmodifiable(_homeHidden);

  static const maxPinned = 12;

  /// Keeps [id] first on the home, or no more; false when there is no
  /// room for another.
  Future<bool> setPinned(String id, bool pinned) async {
    if (pinned &&
        !_homePinned.contains(id) &&
        _homePinned.length >= maxPinned) {
      return false;
    }
    _homePinned = [
      for (final p in _homePinned)
        if (p != id) p,
      if (pinned) id,
    ];
    _homeHidden = {..._homeHidden}..remove(id);
    await _changed();
    return true;
  }

  /// Moves [id], kept first, to where [target] is.
  Future<void> movePinned(String id, String target) {
    final to = _homePinned.indexOf(target);
    if (to < 0 || !_homePinned.contains(id)) {
      return Future.value();
    }
    _homePinned = [
      for (final p in _homePinned)
        if (p != id) p,
    ]..insert(to, id);
    return _changed();
  }

  Future<void> setHidden(String id, bool hidden) {
    _homeHidden = {
      for (final h in _homeHidden)
        if (h != id) h,
      if (hidden) id,
    };
    return _changed();
  }

  /// The home as it was at the start.
  Future<void> resetHome() {
    _homePinned = [];
    _homeHidden = {};
    return _changed();
  }

  var _lamps = <Lamp>[];

  /// The lamps of other makers the user has added.
  List<Lamp> get lamps => List.unmodifiable(_lamps);

  Future<void> setLamps(List<Lamp> lamps) {
    _lamps = [...lamps];
    return _changed();
  }

  var _adventOpened = <String>[];

  /// Whether door [day] of the advent calendar of the season of [today]
  /// has been opened (the season runs into early January).
  bool isAdventOpened(int day, DateTime today) =>
      _adventOpened.contains(_adventKey(day, today));

  Future<void> openAdventDoor(int day, DateTime today) {
    final key = _adventKey(day, today);
    if (_adventOpened.contains(key)) {
      return Future.value();
    }
    // Only this season's doors are worth keeping.
    final season = _adventKey(0, today).split('-').first;
    _adventOpened = [
      for (final k in _adventOpened)
        if (k.startsWith('$season-')) k,
      key,
    ];
    return _changed();
  }

  static String _adventKey(int day, DateTime today) =>
      '${today.month == 1 ? today.year - 1 : today.year}-$day';

  var _countdowns = <Countdown>[];

  /// Days to wait for, soonest first.
  List<Countdown> get countdowns => List.unmodifiable(_countdowns);

  /// Saves [countdown]; false when there is no room for another.
  Future<bool> saveCountdown(Countdown countdown) async {
    if (_countdowns.length >= Countdown.maxCountdowns &&
        !_countdowns.any((c) => c.id == countdown.id)) {
      return false;
    }
    _countdowns = [
      for (final c in _countdowns)
        if (c.id != countdown.id) c,
      countdown,
    ]..sort((a, b) => a.date.compareTo(b.date));
    await _changed();
    return true;
  }

  Future<void> deleteCountdown(String id) {
    _countdowns = [
      for (final c in _countdowns)
        if (c.id != id) c,
    ];
    _surprises = {..._surprises}..remove(id);
    return _changed();
  }

  var _surprises = <String, SurpriseCalendar>{};

  /// What is hidden behind the days of the advent calendar or of a
  /// countdown; null when nobody made one.
  SurpriseCalendar? surprisesOf(String id) => _surprises[id];

  Iterable<String> get surpriseCalendars => _surprises.keys;

  Future<void> _setSurprises(String id, SurpriseCalendar calendar) {
    _surprises = {..._surprises, id: calendar};
    return _changed();
  }

  Future<void> setSurpriseDays(String id, int days) => _setSurprises(
      id, (_surprises[id] ?? const SurpriseCalendar()).copyWith(days: days));

  /// Keeps [words] behind [day]; null takes the day's surprise away.
  Future<void> setSurpriseNote(String id, int day, String? words) {
    final calendar = _surprises[id] ?? const SurpriseCalendar();
    return _setSurprises(
      id,
      calendar.copyWith(notes: {
        for (final MapEntry(:key, :value) in calendar.notes.entries)
          if (key != day) key: value,
        if (words != null) day: SurpriseCalendar.cut(words),
      }),
    );
  }

  Future<void> openSurprise(String id, int day) {
    final calendar = _surprises[id] ?? const SurpriseCalendar();
    return calendar.opened.contains(day)
        ? Future.value()
        : _setSurprises(
            id, calendar.copyWith(opened: {...calendar.opened, day}));
  }

  Future<void> deleteSurprises(String id) {
    _surprises = {..._surprises}..remove(id);
    return _changed();
  }

  var _children = <Child>[];
  var _activeChild = '';

  /// The children with a profile; none until a grown-up adds one.
  List<Child> get children => List.unmodifiable(_children);

  /// The child whose routines and stars show; null without profiles.
  Child? get activeChild =>
      _children.where((c) => c.id == _activeChild).firstOrNull ??
      _children.firstOrNull;

  /// The active child's id, empty without profiles (or for the first).
  String get activeChildId => activeChild?.id ?? '';

  /// Adds a child, who becomes the active one, and gives back their id.
  Future<String> addChild(String name) async {
    final uid = 'c${_randomId(12)}';
    final id = _children.isEmpty ? '' : uid;
    final child = Child.fromJson({'id': id, 'name': name, 'uid': uid});
    if (child == null || _children.length >= Child.maxChildren) {
      return activeChildId;
    }
    _children = [..._children, child];
    _activeChild = id;
    await _changed();
    return id;
  }

  Future<void> renameChild(String id, String name) {
    _children = [
      for (final c in _children) c.id == id ? c.renamed(name) ?? c : c
    ];
    return _changed();
  }

  /// Before there was sync the first child had no id of their own.
  void _nameFirstChild() {
    if (_children.any((c) => c.uid.isEmpty)) {
      _children = [
        for (final c in _children)
          c.uid.isEmpty
              ? Child(id: c.id, name: c.name, uid: 'c${_randomId(12)}')
              : c,
      ];
      _changedWhileLoading = true;
    }
  }

  /// Removes a child with their stars, routine steps, bedtimes, dreams,
  /// stickers and spent stars.
  Future<void> removeChild(String id) {
    _children = [
      for (final c in _children)
        if (c.id != id) c
    ];
    _stars = [
      for (final key in _stars)
        if (!_belongsTo(key, id)) key
    ];
    _routineSteps = {
      for (final MapEntry(:key, :value) in _routineSteps.entries)
        if (!_belongsTo(key, id)) key: value,
    };
    _bedtimes = [
      for (final key in _bedtimes)
        if (!_belongsTo(key, id)) key
    ];
    _dreams = [
      for (final d in _dreams)
        if (d.child != id) d
    ];
    _starsSpent = {..._starsSpent}..remove(id);
    _stickers = {
      for (final MapEntry(:key, :value) in _stickers.entries)
        if (!_belongsTo(key, id)) key: value,
    };
    _stickerPackets = {
      for (final key in _stickerPackets)
        if (!_belongsTo(key, id)) key,
    };
    if (_activeChild == id) {
      _activeChild = _children.firstOrNull?.id ?? '';
    }
    return _changed();
  }

  Future<void> setActiveChild(String id) {
    _activeChild = id;
    return _changed();
  }

  /// [key] of [child]: as it is for the first child (or without
  /// profiles), with the child's id in front for the others.
  static String _ofChild(String child, String key) =>
      child.isEmpty ? key : '$child|$key';

  static bool _belongsTo(String key, String child) =>
      child.isEmpty ? !key.contains('|') : key.startsWith('$child|');

  var _customSteps = <CustomStep>[];

  /// The steps a grown-up made, for any routine.
  List<CustomStep> get customSteps => List.unmodifiable(_customSteps);

  /// Makes a step; null when there are too many or the name is empty.
  Future<CustomStep?> addCustomStep(
      String name, int iconIndex, String color) async {
    final step = CustomStep.fromJson({
      'id': '${DateTime.now().microsecondsSinceEpoch}',
      'name': name,
      'icon': iconIndex,
      'color': color,
    });
    if (step == null || _customSteps.length >= CustomStep.maxSteps) {
      return null;
    }
    _customSteps = [..._customSteps, step];
    await _changed();
    return step;
  }

  /// Removes a step a grown-up made, from every routine too.
  Future<void> removeCustomStep(String id) {
    final key = 'custom:$id';
    _customSteps = [
      for (final s in _customSteps)
        if (s.id != id) s
    ];
    _routineSteps = {
      for (final MapEntry(key: routine, value: steps) in _routineSteps.entries)
        // One left without steps could never be finished: all of them again.
        if (steps.any((s) => s != key))
          routine: [
            for (final s in steps)
              if (s != key) s
          ],
    };
    return _changed();
  }

  var _routineSteps = <String, List<String>>{};

  /// The steps a grown-up kept in [routine] (by name) for [child] (the
  /// active one by default); null: all of them.
  List<String>? routineSteps(String routine, {String? child}) =>
      _routineSteps[_ofChild(child ?? activeChildId, routine)];

  Future<void> setRoutineSteps(String routine, List<String> steps,
      {String? child}) {
    _routineSteps = {
      ..._routineSteps,
      _ofChild(child ?? activeChildId, routine): steps.take(20).toList(),
    };
    return _changed();
  }

  var _notificationLights = const NotificationLightsSettings();

  /// Which apps' notifications flash the lights, and how (Android).
  NotificationLightsSettings get notificationLights => _notificationLights;

  Future<void> setNotificationLights(NotificationLightsSettings settings) {
    _notificationLights = settings;
    return _changed();
  }

  var _stars = <String>[];

  /// The stars the active child earned, one per routine and day
  /// (`yyyy-mm-dd:routine`).
  Set<String> get stars => starsOf(activeChildId);

  /// The stars [child] earned.
  Set<String> starsOf(String child) => {
        for (final key in _stars)
          if (_belongsTo(key, child))
            child.isEmpty ? key : key.substring(child.length + 1),
      };

  /// Gives the active child (or [child]) the star of [key] unless it was
  /// given already; true if new.
  bool earnStar(String key, {String? child}) {
    final stored = _ofChild(child ?? activeChildId, key);
    if (_stars.contains(stored)) {
      return false;
    }
    // A year of stars for each child is plenty to keep.
    _stars = [..._stars, stored];
    if (_stars.length > _maxStars) {
      _stars = _stars.sublist(_stars.length - _maxStars);
    }
    unawaited(_changed());
    return true;
  }

  static const _maxStars = 800 * Child.maxChildren;

  /// How often each child won each sticker, and the packets they have not
  /// opened yet: a new sticker, or one that turned golden.
  var _stickers = <String, int>{};
  var _stickerPackets = <String>{};

  /// The stickers of [child], by id, with how often each was won.
  Map<String, int> stickersOf(String child) => {
        for (final MapEntry(:key, :value) in _stickers.entries)
          if (_belongsTo(key, child)) _stripped(key, child): value,
      };

  /// The stickers [child] won and has not unwrapped yet.
  Set<String> stickerPacketsOf(String child) => {
        for (final key in _stickerPackets)
          if (_belongsTo(key, child)) _stripped(key, child),
      };

  static String _stripped(String key, String child) =>
      child.isEmpty ? key : key.substring(child.length + 1);

  /// Told when a packet arrives, with the child it is for.
  void Function(String child)? onStickerPacket;

  /// Gives sticker [id] to the active child (or [child]).
  void earnSticker(String id, {String? child}) {
    final to = child ?? activeChildId;
    final key = _ofChild(to, id);
    final times = (_stickers[key] ?? 0) + 1;
    if (times > _maxTimes) {
      return;
    }
    _stickers = {..._stickers, key: times};
    final packet = times == 1 || times == Sticker.golden;
    if (packet) {
      _stickerPackets = {..._stickerPackets, key};
    }
    unawaited(_changed());
    if (packet) {
      onStickerPacket?.call(to);
    }
  }

  static const _maxTimes = 999;
  static const _maxStickers = 400 * Child.maxChildren;

  Future<void> openStickerPacket(String id, {required String child}) {
    _stickerPackets = {..._stickerPackets}..remove(_ofChild(child, id));
    return _changed();
  }

  var _rhythmBest = <String, int>{};
  String? _rhythmLevel;

  /// The best game of each piece at each level (`level:piece`), in per
  /// cent; 0 when never played.
  int rhythmBest(String key) => _rhythmBest[key] ?? 0;

  /// Keeps [percent] if it beats the best; true when it does.
  bool recordRhythm(String key, int percent) {
    if (percent <= rhythmBest(key)) {
      return false;
    }
    _rhythmBest = {..._rhythmBest, key: percent};
    unawaited(_changed());
    return true;
  }

  /// The level last played at, by name.
  String? get rhythmLevel => _rhythmLevel;

  Future<void> setRhythmLevel(String level) {
    _rhythmLevel = level;
    return _changed();
  }

  var _stickersSeen = false;

  /// Whether anyone ever looked at the album.
  bool get stickersSeen => _stickersSeen;

  Future<void> setStickersSeen() {
    if (_stickersSeen) {
      return Future.value();
    }
    _stickersSeen = true;
    return _changed();
  }

  var _ritual = const RitualSettings();

  /// How the bedtime ritual goes.
  RitualSettings get ritual => _ritual;

  Future<void> setRitual(RitualSettings settings) {
    _ritual = settings;
    return _changed();
  }

  var _rewards = <Reward>[];

  /// The star shop's rewards, the same for every child.
  List<Reward> get rewards => List.unmodifiable(_rewards);

  Future<void> addReward(String name, int cost, int icon) {
    final reward = Reward.fromJson({
      'id': 'r${DateTime.now().microsecondsSinceEpoch}',
      'name': name,
      'cost': cost,
      'icon': icon,
    });
    if (reward == null || _rewards.length >= Reward.maxRewards) {
      return Future.value();
    }
    _rewards = [..._rewards, reward];
    return _changed();
  }

  Future<void> removeReward(String id) {
    _rewards = [
      for (final r in _rewards)
        if (r.id != id) r
    ];
    return _changed();
  }

  var _starsSpent = <String, int>{};

  /// Stars [child] spent in the star shop.
  int starsSpent(String child) => _starsSpent[child] ?? 0;

  /// The stars [child] can still spend.
  int starBalance(String child) =>
      (starsOf(child).length - starsSpent(child)).clamp(0, 1 << 30);

  /// Spends [cost] of [child]'s stars; false when there are not enough.
  bool spendStars(String child, int cost) {
    if (cost <= 0 || starBalance(child) < cost) {
      return false;
    }
    _starsSpent = {..._starsSpent, child: starsSpent(child) + cost};
    unawaited(_changed());
    return true;
  }

  List<String>? _kidsActivities;

  /// The games kids mode offers besides the effects (by name); null for
  /// all of them.
  List<String>? get kidsActivities => _kidsActivities;

  Future<void> setKidsActivities(List<String> names) {
    _kidsActivities = names.take(10).toList();
    return _changed();
  }

  List<String>? _kidsEffects;

  /// The effects offered in kids mode; null until a grown-up chooses.
  List<String>? get kidsEffects => _kidsEffects;

  static const maxKidsEffects = 200;

  Future<void> setKidsEffects(List<String> ids) {
    _kidsEffects = ids.take(maxKidsEffects).toList();
    return _changed();
  }

  bool _kidsLocked = false;

  /// Kids mode is on: LumiFX opens in it until a grown-up leaves it.
  bool get kidsLocked => _kidsLocked;

  Future<void> setKidsLocked(bool value) {
    if (value == _kidsLocked) {
      return Future.value();
    }
    _kidsLocked = value;
    return _changed();
  }

  var _naturalLights = <String>[];

  /// The smart scenes LumiFX made for natural light (the bridge does not
  /// say who made one).
  Set<String> get naturalLightIds => _naturalLights.toSet();

  static const _maxNaturalLights = 200;

  Future<void> addNaturalLight(String id) {
    _naturalLights = [..._naturalLights.where((i) => i != id), id];
    return _changed();
  }

  Future<void> removeNaturalLight(String id) {
    _naturalLights = [..._naturalLights.where((i) => i != id)];
    return _changed();
  }

  int _countingBest = 0;

  /// The most right answers in one game of Count the lights.
  int get countingBest => _countingBest;

  /// Keeps [score] if it beats the best; true when it does.
  bool recordCountingScore(int score) {
    if (score <= _countingBest) {
      return false;
    }
    _countingBest = score;
    unawaited(_changed());
    return true;
  }

  String? _learnLanguage;

  /// The language chosen last in Colours in another language.
  String? get learnLanguage => _learnLanguage;

  Future<void> setLearnLanguage(String code) {
    _learnLanguage = code;
    return _changed();
  }

  Map<String, String> _speechVoices = const {};

  /// The voice chosen to read aloud, by speech language (`it-IT`); a
  /// language without one reads with the most natural voice the phone
  /// has.
  Map<String, String> get speechVoices => _speechVoices;

  String? speechVoiceFor(String language) => _speechVoices[language];

  /// Chooses [voiceId] for [language]; null goes back to the automatic
  /// choice.
  Future<void> setSpeechVoice(String language, String? voiceId) {
    _speechVoices = {
      for (final MapEntry(:key, :value) in _speechVoices.entries)
        if (key != language) key: value,
      if (voiceId != null) language: voiceId,
    };
    return _changed();
  }

  var _myTunes = <MyTune>[];

  /// The tunes kept from the light piano, newest last.
  List<MyTune> get myTunes => List.unmodifiable(_myTunes);

  /// Keeps [tune], replacing one of the same name; the oldest goes when
  /// there are too many.
  Future<void> saveTune(MyTune tune) {
    _myTunes = [
      for (final t in _myTunes)
        if (t.name != tune.name) t,
      tune,
    ];
    if (_myTunes.length > MyTune.maxTunes) {
      _myTunes = _myTunes.sublist(_myTunes.length - MyTune.maxTunes);
    }
    return _changed();
  }

  Future<void> deleteTune(String name) {
    _myTunes = [
      for (final t in _myTunes)
        if (t.name != name) t,
    ];
    return _changed();
  }

  String? _toothFairy;

  /// The tooth fairy's visit planned: the child's id and the time, as
  /// `<child>|<minutes since the epoch>`; null when none is planned.
  ({String child, DateTime at})? get toothFairy {
    final [child, minutes, ...] = [...?_toothFairy?.split('|'), '', ''];
    final at = int.tryParse(minutes);
    return _toothFairy == null || at == null
        ? null
        : (
            child: child,
            at: DateTime.fromMillisecondsSinceEpoch(
                at * Duration.millisecondsPerMinute),
          );
  }

  /// Plans the tooth fairy's visit, or forgets it (null).
  Future<void> setToothFairy(({String child, DateTime at})? visit) {
    _toothFairy = visit == null
        ? null
        : '${visit.child}|'
            '${visit.at.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute}';
    return _changed();
  }

  String? _homeAway;

  /// Leaving and coming home, or null when off.
  HomeAwaySettings? get homeAway => HomeAwaySettings.decode(_homeAway);

  Future<void> setHomeAway(HomeAwaySettings? settings) {
    _homeAway = settings?.encode();
    return _changed();
  }

  String? _homeAwayLeftover;

  /// The presence sensor still to be deleted from its bridge, which did
  /// not answer when leaving and coming home was switched off.
  ({String bridgeId, String sensorId})? get homeAwayLeftover =>
      switch (_homeAwayLeftover?.split('|')) {
        [final bridge, final sensor] => (bridgeId: bridge, sensorId: sensor),
        _ => null,
      };

  Future<void> setHomeAwayLeftover(
      ({String bridgeId, String sensorId})? sensor) {
    _homeAwayLeftover =
        sensor == null ? null : '${sensor.bridgeId}|${sensor.sensorId}';
    return _changed();
  }

  String _phoneId = '';

  /// Tells this phone's own schedules on the bridge from those of the
  /// family's other phones: random, never leaves the home.
  String get phoneId {
    if (_phoneId.isEmpty) {
      _phoneId = _randomId(6);
      unawaited(_changed());
    }
    return _phoneId;
  }

  static final _random = math.Random.secure();

  static String _randomId(int length) =>
      List.generate(length, (_) => _random.nextInt(36).toRadixString(36))
          .join();

  String? _calendarLights;

  /// The lights before appointments, or null when off.
  CalendarLightsSettings? get calendarLights =>
      CalendarLightsSettings.decode(_calendarLights);

  Future<void> setCalendarLights(CalendarLightsSettings? settings) {
    _calendarLights = settings?.encode();
    return _changed();
  }

  var _dreams = <Dream>[];

  /// The dreams [child] told, newest first.
  List<Dream> dreamsOf(String child) => [
        for (final dream in _dreams.reversed)
          if (dream.child == child) dream,
      ];

  /// Keeps [dream], in place of one with the same id.
  Future<void> saveDream(Dream dream) {
    _dreams = [
      for (final d in _dreams)
        if (d.id != dream.id) d,
      dream,
    ];
    if (_dreams.length > Dream.maxDreams * Child.maxChildren) {
      _dreams =
          _dreams.sublist(_dreams.length - Dream.maxDreams * Child.maxChildren);
    }
    return _changed();
  }

  Future<void> deleteDream(String id) {
    _dreams = [
      for (final d in _dreams)
        if (d.id != id) d,
    ];
    return _changed();
  }

  var _bedtimes = <String>[];

  /// When bedtime started for [child] on the last evenings, oldest first
  /// (one per evening, the last start).
  List<DateTime> bedtimesOf(String child) => [
        for (final key in _bedtimes)
          if (_belongsTo(key, child))
            if (int.tryParse(
                    child.isEmpty ? key : key.substring(child.length + 1))
                case final minutes?)
              DateTime.fromMillisecondsSinceEpoch(
                  minutes * Duration.millisecondsPerMinute),
      ];

  /// Notes that bedtime started at [at] for the active child (or [child]),
  /// in place of an earlier start the same evening.
  void recordBedtime(DateTime at, {String? child}) {
    final id = child ?? activeChildId;
    final evening = WeeklyReport.eveningOf(at);
    final earlier = {
      for (final t in bedtimesOf(id))
        if (WeeklyReport.eveningOf(t) == evening)
          _ofChild(id,
              '${t.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute}'),
    };
    _bedtimes = [
      for (final key in _bedtimes)
        if (!earlier.contains(key)) key,
      _ofChild(
          id, '${at.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute}'),
    ];
    // Two months of evenings for each child.
    if (_bedtimes.length > _maxBedtimes) {
      _bedtimes = _bedtimes.sublist(_bedtimes.length - _maxBedtimes);
    }
    unawaited(_changed());
  }

  static const _maxBedtimes = 60 * Child.maxChildren;

  String? _goalTeam;

  /// The team the goal celebration is for: a `GoalTeam` name, or the
  /// colours of a team of your own (`#RRGGBB,#RRGGBB`).
  String? get goalTeam => _goalTeam;

  Future<void> setGoalTeam(String team) {
    _goalTeam = team;
    return _changed();
  }

  String? _whatNow;

  /// What was asked last of "What shall we do now?".
  WhatNowChoice get whatNow => WhatNowChoice.decode(_whatNow);

  Future<void> setWhatNow(WhatNowChoice choice) {
    _whatNow = choice.encode();
    return _changed();
  }

  int? _napMinutes;

  /// The rest chosen last for the nap light.
  int? get napMinutes => _napMinutes;

  Future<void> setNapMinutes(int minutes) {
    _napMinutes = minutes;
    return _changed();
  }

  String? _noiseLimit;

  /// The noise light's limit chosen last (a `NoiseLimit` name).
  String? get noiseLimit => _noiseLimit;

  Future<void> setNoiseLimit(String name) {
    _noiseLimit = name;
    return _changed();
  }

  bool _teethTune = true;

  /// Whether the teeth timer plays a tune.
  bool get teethTune => _teethTune;

  Future<void> setTeethTune(bool on) {
    _teethTune = on;
    return _changed();
  }

  int _pianoEchoBest = 0;

  /// The longest tune played back in Repeat after me.
  int get pianoEchoBest => _pianoEchoBest;

  /// Keeps [notes] if it beats the best; true when it does.
  bool recordPianoEcho(int notes) {
    if (notes <= _pianoEchoBest) {
      return false;
    }
    _pianoEchoBest = notes;
    unawaited(_changed());
    return true;
  }

  int _simonBest = 0;

  /// The longest sequence repeated in the memory game.
  int get simonBest => _simonBest;

  /// Keeps [score] if it beats the best; true when it does.
  bool recordSimonScore(int score) {
    if (score <= _simonBest) {
      return false;
    }
    _simonBest = score;
    unawaited(_changed());
    return true;
  }

  WeatherPlace? _weatherPlace;

  /// Where the weather lights look at the sky; null until one is chosen.
  WeatherPlace? get weatherPlace => _weatherPlace;

  Future<void> setWeatherPlace(WeatherPlace? place) {
    _weatherPlace = place;
    return _changed();
  }

  String _bedtimeStory = defaultBedtimeStory;
  int _bedtimeStoryMinutes = 10;
  int _bedtimeGlowMinutes = 20;
  double _bedtimeBrightness = 0.6;

  Map<String, String> _buttonActions = const {};

  /// What each Hue button does: an effect id, [buttonStop] or
  /// [buttonBedtime], by the button's id.
  Map<String, String> get buttonActions => _buttonActions;

  static const buttonStop = '@stop';
  static const buttonBedtime = '@bedtime';
  static const _maxButtons = 64;

  /// Sets what [buttonId] does; null leaves the button alone.
  Future<void> setButtonAction(String buttonId, String? action) {
    _buttonActions = {
      for (final MapEntry(:key, :value) in _buttonActions.entries)
        if (key != buttonId) key: value,
      if (action != null && _buttonActions.length < _maxButtons)
        buttonId: action,
    };
    return _changed();
  }

  Map<String, DoorRule> _doorRules = const {};

  /// What to do about each door or window, by its contact sensor's id.
  Map<String, DoorRule> get doorRules => _doorRules;

  /// Sets what to do about [sensorId]; an empty rule leaves it alone.
  Future<void> setDoorRule(String sensorId, DoorRule rule) {
    _doorRules = {
      for (final MapEntry(:key, :value) in _doorRules.entries)
        if (key != sensorId) key: value,
      if (!rule.isEmpty &&
          (_doorRules.containsKey(sensorId) || _doorRules.length < _maxButtons))
        sensorId: rule,
    };
    return _changed();
  }

  static const defaultBedtimeStory = 'sleeping_dragon';
  static const bedtimeStoryChoices = [5, 10, 15, 20, 30];
  static const bedtimeGlowChoices = [5, 10, 20, 30, 45, 60];

  /// Bedtime as last chosen, so the next one is a single tap.
  String get bedtimeStory => _bedtimeStory;
  int get bedtimeStoryMinutes => _bedtimeStoryMinutes;
  int get bedtimeGlowMinutes => _bedtimeGlowMinutes;
  double get bedtimeBrightness => _bedtimeBrightness;

  Future<void> setBedtime({
    String? story,
    int? storyMinutes,
    int? glowMinutes,
    double? brightness,
  }) {
    _bedtimeStory = story ?? _bedtimeStory;
    if (storyMinutes != null && bedtimeStoryChoices.contains(storyMinutes)) {
      _bedtimeStoryMinutes = storyMinutes;
    }
    if (glowMinutes != null && bedtimeGlowChoices.contains(glowMinutes)) {
      _bedtimeGlowMinutes = glowMinutes;
    }
    if (brightness != null) {
      _bedtimeBrightness = brightness.clamp(0.1, 1.0);
    }
    return _changed();
  }

  /// The words of a story shown in time with its lights.
  bool get readAlong => _readAlong;

  Future<void> setReadAlong(bool value) {
    _readAlong = value;
    return _changed();
  }

  /// Ambient sounds under the effects that have them.
  bool get soundOn => _soundOn;

  /// 0..1.
  double get soundVolume => _soundVolume;

  Future<void> setSoundOn(bool value) {
    _soundOn = value;
    return _changed();
  }

  Future<void> setSoundVolume(double value) {
    _soundVolume = value.clamp(0.0, 1.0);
    return _changed();
  }

  /// How much later than the phone plays it a sound is heard, for the
  /// lights to wait: a Bluetooth speaker adds a fifth of a second or more
  /// that the phone does not tell apps about. Negative brings the lights
  /// forward.
  Duration get soundDelay => _soundDelay;
  static const minSoundDelay = Duration(milliseconds: -200);
  static const maxSoundDelay = Duration(milliseconds: 600);

  Future<void> setSoundDelay(Duration value) {
    _soundDelay = _clampDelay(value);
    return _changed();
  }

  static Duration _clampDelay(Duration value) => value < minSoundDelay
      ? minSoundDelay
      : (value > maxSoundDelay ? maxSoundDelay : value);

  /// Effects fade in from what the lights show instead of jumping.
  bool get gentleStart => _gentleStart;

  Future<void> setGentleStart(bool value) {
    _gentleStart = value;
    return _changed();
  }

  /// Effects on the lights go on when the phone locks (Android only).
  bool get keepPlayingScreenOff => _keepPlayingScreenOff;

  Future<void> setKeepPlayingScreenOff(bool value) {
    _keepPlayingScreenOff = value;
    return _changed();
  }

  /// [load] has finished.
  bool get isLoaded => _loaded;

  /// Nothing was stored yet when [load] ran: the app was just installed.
  bool get isFirstRun => _firstRun;

  /// The welcome pages have been seen (or skipped).
  bool get onboardingDone => _onboardingDone;

  Future<void> setOnboardingDone() {
    _onboardingDone = true;
    return _changed();
  }

  /// What is stored could not be read: nothing is written over it, and the
  /// next launch finds it as it was.
  bool _unread = false;

  /// Where preferences that make no sense are put aside, instead of being
  /// written over by the next change.
  static const brokenKey = '$_key.broken';

  Future<String?> _read() async {
    for (var attempt = 0;; attempt++) {
      try {
        return await _store.read(_key);
      } on Object catch (error) {
        noteProblem('Preferences', error);
        if (attempt == 2) {
          _unread = true;
          return null;
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> load() async {
    _loading = true;
    String? raw;
    try {
      raw = await _read();
      if (raw == null) {
        _firstRun = !_dirty && !_unread;
        // Not the welcome pages of a first launch either.
        _onboardingDone = _onboardingDone || _unread;
        return;
      }
      // What was saved wins over anything changed before it was read: the
      // saved scenes, stories, profiles and stars must never be lost.
      _apply((jsonDecode(raw) as Map).cast<String, Object?>());
      _nameFirstChild();
    } on Object catch (error) {
      // Not worth failing over; but what was there is kept.
      noteProblem('Preferences', error);
      if (raw != null) {
        try {
          await _store.write(brokenKey, raw);
        } on Object {
          _unread = true;
        }
      }
    } finally {
      _familySeen = _familyNow();
      _loading = false;
      _loaded = true;
      notifyListeners();
      if (_changedWhileLoading) {
        _changedWhileLoading = false;
        unawaited(_changed());
      }
    }
  }

  /// Takes the values from [json], as [_snapshot] writes them; one that
  /// makes no sense is as at the start.
  void _apply(Map<String, Object?> json) {
    _kidsLocked = json['kidsLocked'] == true;
    _favorites = _strings(json['favorites']);
    _recents = _strings(json['recents']);
    final target = json['lastTarget'];
    _lastTarget = target is String ? target : null;
    final lamps = json['lamps'];
    _lamps = [
      if (lamps is List)
        for (final item in lamps)
          if (Lamp.fromJson(item) case final lamp?) lamp,
    ];
    _restoreLights = _flag(json['restoreLights'], or: true);
    _softFlashes = _flag(json['softFlashes'], or: false);
    _flashWarningShown = _flag(json['flashWarningShown'], or: false);
    _soundAlertsUnderstood = _flag(json['soundAlertsUnderstood'], or: false);
    _onboardingDone = _flag(json['onboardingDone'], or: true);
    _keepPlayingScreenOff = _flag(json['keepPlayingScreenOff'], or: true);
    _gentleStart = _flag(json['gentleStart'], or: true);
    _soundOn = _flag(json['soundOn'], or: true);
    _soundVolume = _unit(json['soundVolume'], 0.6);
    _soundDelay = switch (json['soundDelay']) {
      final num ms when ms.isFinite =>
        _clampDelay(Duration(milliseconds: ms.round())),
      _ => Duration.zero,
    };
    _readAlong = _flag(json['readAlong'], or: true);
    _readAloud = json['readAloud'] == true;
    final second = json['secondLanguage'];
    _secondLanguage = second is String ? second : null;
    _weatherPlace = WeatherPlace.fromJson(json['weatherPlace']);
    _adventOpened = _strings(json['adventOpened']).take(60).toList();
    _homePinned = _featureIds(json['homePinned']).take(maxPinned).toList();
    _homeHidden = _featureIds(json['homeHidden']).take(200).toSet();
    final countdowns = json['countdowns'];
    _countdowns = [
      if (countdowns is List)
        for (final item in countdowns.take(Countdown.maxCountdowns))
          if (Countdown.fromJson(item) case final countdown?) countdown,
    ]..sort((a, b) => a.date.compareTo(b.date));
    final surprises = json['surprises'];
    _surprises = {
      if (surprises is Map)
        for (final MapEntry(:key, :value)
            in surprises.entries.take(Countdown.maxCountdowns + 1))
          if (key is String && key.length <= 40)
            if (SurpriseCalendar.fromJson(value) case final calendar?)
              key: calendar,
    };
    final routines = json['routineSteps'];
    _routineSteps = {
      if (routines is Map)
        for (final MapEntry(:key, :value) in routines.entries)
          if (key is String && value is List && key.length <= 60)
            key: _strings(value).take(20).toList(),
    };
    _stars = _strings(json['stars']).take(_maxStars).toList();
    final children = json['children'];
    _children = [
      if (children is List)
        for (final item in children.take(Child.maxChildren))
          if (Child.fromJson(item) case final child?) child,
    ];
    final active = json['activeChild'];
    _activeChild = active is String ? active : '';
    _ritual = RitualSettings.fromJson(json['ritual']);
    final custom = json['customSteps'];
    _customSteps = [
      if (custom is List)
        for (final item in custom.take(CustomStep.maxSteps))
          if (CustomStep.fromJson(item) case final step?) step,
    ];
    final rewards = json['rewards'];
    _rewards = [
      if (rewards is List)
        for (final item in rewards.take(Reward.maxRewards))
          if (Reward.fromJson(item) case final reward?) reward,
    ];
    final spent = json['starsSpent'];
    _starsSpent = {
      if (spent is Map)
        for (final MapEntry(:key, :value) in spent.entries)
          if (key is String && value is int && value >= 0) key: value,
    };
    final stickers = json['stickers'];
    _stickers = {
      if (stickers is Map)
        for (final MapEntry(:key, :value)
            in stickers.entries.take(_maxStickers))
          if (key is String && value is int && value > 0)
            key: math.min(value, _maxTimes),
    };
    final packets = json['stickerPackets'];
    _stickerPackets = {
      if (packets is List)
        for (final key in packets)
          if (key is String && _stickers.containsKey(key)) key,
    };
    _stickersSeen = json['stickersSeen'] == true;
    final rhythm = json['rhythmBest'];
    _rhythmBest = {
      if (rhythm is Map)
        for (final MapEntry(:key, :value) in rhythm.entries.take(200))
          if (key is String && value is int && value > 0)
            key: math.min(value, 100),
    };
    final rhythmLevel = json['rhythmLevel'];
    _rhythmLevel = rhythmLevel is String ? rhythmLevel : null;
    _notificationLights =
        NotificationLightsSettings.fromJson(json['notificationLights']);
    final activities = json['kidsActivities'];
    _kidsActivities =
        activities is List ? _strings(activities).take(10).toList() : null;
    final kids = json['kidsEffects'];
    _kidsEffects =
        kids is List ? _strings(kids).take(maxKidsEffects).toList() : null;
    _naturalLights = _strings(json['naturalLights'])
        .where((id) => id.length <= 80)
        .take(_maxNaturalLights)
        .toList();
    final counting = json['countingBest'];
    _countingBest =
        counting is int && counting > 0 && counting < 10000 ? counting : 0;
    final learn = json['learnLanguage'];
    _learnLanguage = learn is String && learn.length <= 5 ? learn : null;
    final whatNow = json['whatNow'];
    _whatNow = whatNow is String && whatNow.length <= 40 ? whatNow : null;
    final nap = json['napMinutes'];
    _napMinutes = nap is int && nap > 0 && nap <= 240 ? nap : null;
    final noise = json['noiseLimit'];
    _noiseLimit = noise is String && noise.length <= 20 ? noise : null;
    _teethTune = json['teethTune'] != false;
    final echo = json['pianoEchoBest'];
    _pianoEchoBest = echo is int && echo > 0 && echo <= 100 ? echo : 0;
    final simon = json['simonBest'];
    _simonBest = simon is int && simon > 0 && simon < 1000 ? simon : 0;
    final tunes = json['myTunes'];
    _myTunes = [
      if (tunes is Map)
        for (final MapEntry(:key, :value)
            in tunes.entries.take(MyTune.maxTunes))
          if (key is String && value is String)
            if (MyTune.decode(key, value) case final tune?) tune,
    ];
    final homeAway = json['homeAway'];
    _homeAway = homeAway is String && homeAway.length <= 300 ? homeAway : null;
    final leftover = json['homeAwayLeftover'];
    _homeAwayLeftover =
        leftover is String && leftover.length <= 100 ? leftover : null;
    final phone = json['phoneId'];
    _phoneId = phone is String && RegExp(r'^[0-9a-z]{6}$').hasMatch(phone)
        ? phone
        : '';
    final calendar = json['calendarLights'];
    _calendarLights =
        calendar is String && calendar.length <= 80 ? calendar : null;
    final dreams = json['dreams'];
    _dreams = [
      if (dreams is List)
        for (final d in dreams.take(Dream.maxDreams * Child.maxChildren))
          if (Dream.fromJson(d) case final dream?) dream,
    ];
    final bedtimes = json['bedtimes'];
    _bedtimes = [
      if (bedtimes is List)
        for (final key in bedtimes.take(_maxBedtimes))
          if (key is String && key.length <= 60) key,
    ];
    final fairy = json['toothFairy'];
    _toothFairy = fairy is String && fairy.length <= 80 ? fairy : null;
    final goal = json['goalTeam'];
    _goalTeam = goal is String && goal.length <= 40 ? goal : null;
    final speechVoices = json['speechVoices'];
    _speechVoices = {
      if (speechVoices is Map)
        for (final MapEntry(:key, :value) in speechVoices.entries.take(16))
          if (key is String &&
              value is String &&
              key.length <= 16 &&
              value.length <= 200)
            key: value,
    };
    final buttons = json['buttonActions'];
    _buttonActions = {
      if (buttons is Map)
        for (final MapEntry(:key, :value) in buttons.entries.take(_maxButtons))
          if (key is String &&
              value is String &&
              key.length <= 80 &&
              value.length <= 80)
            key: value,
    };
    final doors = json['doorRules'];
    _doorRules = {
      if (doors is Map)
        for (final MapEntry(:key, :value) in doors.entries.take(_maxButtons))
          if (key is String && key.length <= 80)
            if (DoorRule.fromJson(value) case final rule?) key: rule,
    };
    final bedtime = json['bedtime'];
    if (bedtime is Map) {
      final story = bedtime['story'];
      final storyMinutes = bedtime['storyMinutes'];
      final glowMinutes = bedtime['glowMinutes'];
      if (story is String && story.length <= 80) {
        _bedtimeStory = story;
      }
      if (bedtimeStoryChoices.contains(storyMinutes)) {
        _bedtimeStoryMinutes = storyMinutes as int;
      }
      if (bedtimeGlowChoices.contains(glowMinutes)) {
        _bedtimeGlowMinutes = glowMinutes as int;
      }
      _bedtimeBrightness = _unit(bedtime['brightness'], 0.6).clamp(0.1, 1.0);
    }
    _songWords = json['songWords'] == true;
    _songListen = json['songListen'] == true;
    _musicSource = MusicSource.values.asNameMap()[json['musicSource']] ??
        MusicSource.microphone;
    final scenes = json['userScenes'];
    _userScenes = [
      if (scenes is List)
        for (final item in scenes)
          if (UserScene.fromJson(item) case final scene?) scene,
    ];
    final stories = json['userStories'];
    _userStories = [
      if (stories is List)
        for (final item in stories)
          if (UserStory.fromJson(item) case final story?) story,
    ];
    final playlists = json['playlists'];
    _playlists = [
      if (playlists is List)
        for (final item in playlists)
          if (Playlist.fromJson(item) case final playlist?) playlist,
    ];
    final variants = json['variants'];
    _variants = {
      if (variants is Map)
        for (final MapEntry(:key, :value) in variants.entries)
          if (key is String && value is String) key: value,
    };
    final excluded = json['excludedLights'];
    _excludedLights = {
      if (excluded is Map)
        for (final MapEntry(:key, :value) in excluded.entries)
          if (key is String && value is List) key: _strings(value),
    };
    final controls = json['defaultControls'];
    if (controls is Map) {
      _defaultControls = EffectControls(
        brightness: _unit(controls['brightness'], 1),
        intensity: _unit(controls['intensity'], 1),
        speed: switch (controls['speed']) {
          final num speed when speed.isFinite =>
            speed.toDouble().clamp(0.25, 3.0),
          _ => 1,
        },
      );
    }
    _familyTimes = _times(json['familyTimes']);
    _familyGone = _times(json['familyGone']);
  }

  /// What belongs to this phone and not to the family: a backup leaves it
  /// out, and restoring one does not touch it. (The circle around home, the
  /// calendar and their marks on the bridge are this phone's own.)
  static const _ofThisPhone = [
    'phoneId',
    'homeAway',
    'homeAwayLeftover',
    'calendarLights',
    'kidsLocked',
  ];

  /// Everything for a backup.
  Map<String, Object?> exportAll() => {
        for (final MapEntry(:key, :value) in _snapshot().entries)
          if (!_ofThisPhone.contains(key)) key: value,
      };

  /// Puts back what [exportAll] gave, in place of everything here; throws,
  /// changing nothing, when it cannot be read, or kept on this phone.
  Future<void> restoreAll(Map<String, Object?> backup) async {
    // As it would be read from the disk: lists and maps of plain values.
    Map<String, Object?> plain(Object? value) =>
        (jsonDecode(jsonEncode(value)) as Map).cast<String, Object?>();
    final before = plain(_snapshot());
    try {
      _apply({
        ...plain(backup),
        for (final key in _ofThisPhone) key: before[key],
      });
    } on Object {
      _apply(before);
      rethrow;
    }
    final seen = _familySeen;
    final unread = _unread;
    final firstRun = _firstRun;
    _nameFirstChild();
    _changedWhileLoading = false;
    // Restored, not changed now: another phone's later version still wins.
    _familySeen = _familyNow();
    _firstRun = false;
    // What could not be read at launch is given up for the backup.
    _unread = false;
    notifyListeners();
    final snapshot = jsonEncode(_snapshot());
    final written = _writes.then((_) => _store.write(_key, snapshot));
    _writes = written.catchError((Object _) {});
    try {
      await written;
    } on Object {
      _apply(before);
      _familySeen = seen;
      _unread = unread;
      _firstRun = firstRun;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> toggleFavorite(String effectId) {
    _favorites = isFavorite(effectId)
        ? [
            for (final id in _favorites)
              if (id != effectId) id
          ]
        : [effectId, ..._favorites];
    return _changed();
  }

  Future<void> recordPlayed(String effectId) {
    _recents = [
      effectId,
      for (final id in _recents)
        if (id != effectId) id,
    ].take(maxRecents).toList();
    return _changed();
  }

  Future<void> setDefaultControls(EffectControls controls) {
    _defaultControls = controls;
    return _changed();
  }

  Future<void> setRestoreLights(bool value) {
    _restoreLights = value;
    return _changed();
  }

  Future<void> setSoftFlashes(bool value) {
    _softFlashes = value;
    return _changed();
  }

  Future<void> setSoundAlertsUnderstood(bool value) {
    _soundAlertsUnderstood = value;
    return _changed();
  }

  Future<void> setFlashWarningShown(bool value) {
    _flashWarningShown = value;
    return _changed();
  }

  /// Adds [playlist], or replaces the one with the same id.
  Future<void> savePlaylist(Playlist playlist) {
    final index = _playlists.indexWhere((p) => p.id == playlist.id);
    _playlists = [
      for (final p in _playlists) p.id == playlist.id ? playlist : p,
      if (index < 0) playlist,
    ];
    return _changed();
  }

  /// Adds [scene], or replaces the one with the same id.
  Future<void> saveUserScene(UserScene scene) {
    final exists = _userScenes.any((s) => s.id == scene.id);
    _userScenes = [
      for (final s in _userScenes) s.id == scene.id ? scene : s,
      if (!exists) scene,
    ];
    return _changed();
  }

  /// Adds scenes, stories and playlists in one go (an imported link).
  Future<void> addAll({
    List<UserScene> scenes = const [],
    List<UserStory> stories = const [],
    List<Playlist> playlists = const [],
  }) {
    _userScenes = [..._userScenes, ...scenes];
    _userStories = [..._userStories, ...stories];
    _playlists = [..._playlists, ...playlists];
    return _changed();
  }

  /// Takes the family's things as merged with another phone's: the
  /// scenes, stories, playlists, favourites and children's profiles.
  Future<void> replaceFamily({
    required List<UserScene> scenes,
    required List<UserStory> stories,
    required List<Playlist> playlists,
    required List<String> favorites,
    required List<Child> children,
    required Map<String, int> times,
    required Map<String, int> gone,
  }) {
    _userScenes = [...scenes];
    _userStories = [...stories];
    _playlists = [...playlists];
    _favorites = [...favorites];
    _children = [...children];
    if (!_children.any((c) => c.id == _activeChild)) {
      _activeChild = _children.firstOrNull?.id ?? '';
    }
    // Not changed here and now: when they were made or deleted, on
    // whichever phone.
    _familyTimes = {...times};
    _familyGone = {...gone};
    _familySeen = _familyNow();
    return _changed();
  }

  /// When each of the family's things (a scene, a favourite, a child's
  /// name...) was last changed, and when the ones no longer there were
  /// deleted, in milliseconds since the epoch: how two phones that sync
  /// tell the newer version.
  Map<String, int> get familyTimes => Map.unmodifiable(_familyTimes);
  Map<String, int> get familyGone => Map.unmodifiable(_familyGone);
  var _familyTimes = <String, int>{};
  var _familyGone = <String, int>{};

  /// The family's things as last looked at.
  var _familySeen = <String, String>{};

  static const _maxGone = 1000;

  Map<String, String> _familyNow() => {
        for (final s in _userScenes) 'scene:${s.id}': jsonEncode(s.toJson()),
        for (final s in _userStories) 'story:${s.id}': jsonEncode(s.toJson()),
        for (final p in _playlists) 'playlist:${p.id}': jsonEncode(p.toJson()),
        for (final f in _favorites) 'favorite:$f': '',
        for (final c in _children) 'child:${c.uid}': c.name,
      };

  /// Notes when each thing that differs from last time changed.
  void _stampFamily() {
    final now = _familyNow();
    final clock = DateTime.now().millisecondsSinceEpoch;
    // Later than what it replaces, even if that came from a phone whose
    // clock runs ahead.
    int after(String key) {
      final last = math.max(_familyTimes[key] ?? 0, _familyGone[key] ?? 0);
      return math.max(clock, last + 1);
    }

    for (final MapEntry(:key, :value) in now.entries) {
      if (_familySeen[key] != value) {
        _familyTimes[key] = after(key);
        _familyGone.remove(key);
      }
    }
    for (final key in _familySeen.keys) {
      if (!now.containsKey(key)) {
        _familyGone[key] = after(key);
        _familyTimes.remove(key);
      }
    }
    if (_familyGone.length > _maxGone) {
      final newest = _familyGone.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _familyGone = Map.fromEntries(newest.take(_maxGone));
    }
    _familySeen = now;
  }

  static Map<String, int> _times(Object? value) => {
        if (value is Map)
          for (final MapEntry(:key, :value) in value.entries)
            if (key is String && value is int && value >= 0) key: value,
      };

  /// Adds [story], or replaces the one with the same id.
  Future<void> saveUserStory(UserStory story) {
    final exists = _userStories.any((s) => s.id == story.id);
    _userStories = [
      for (final s in _userStories) s.id == story.id ? story : s,
      if (!exists) story,
    ];
    return _changed();
  }

  /// Removes the scene, and takes it out of favourites, recents and
  /// playlists.
  Future<void> deleteUserScene(String id) {
    _userScenes = [
      for (final s in _userScenes)
        if (s.id != id) s,
    ];
    return _forget(id);
  }

  /// Removes the story, and takes it out of favourites, recents and
  /// playlists.
  Future<void> deleteUserStory(String id) {
    _userStories = [
      for (final s in _userStories)
        if (s.id != id) s,
    ];
    return _forget(id);
  }

  Future<void> _forget(String id) {
    _favorites = [
      for (final f in _favorites)
        if (f != id) f,
    ];
    _recents = [
      for (final r in _recents)
        if (r != id) r,
    ];
    _playlists = [
      for (final p in _playlists)
        p.effectIds.contains(id)
            ? p.copyWith(effectIds: [
                for (final e in p.effectIds)
                  if (e != id) e,
              ])
            : p,
    ];
    if (_bedtimeStory == id) {
      _bedtimeStory = defaultBedtimeStory;
    }
    return _changed();
  }

  Future<void> deletePlaylist(String id) {
    _playlists = [
      for (final p in _playlists)
        if (p.id != id) p,
    ];
    return _changed();
  }

  Future<void> setMusicSource(MusicSource value) {
    _musicSource = value;
    return _changed();
  }

  Future<void> setSongWords(bool value) {
    _songWords = value;
    return _changed();
  }

  Future<void> setSongListen(bool value) {
    _songListen = value;
    return _changed();
  }

  Future<void> setLightExcluded(
    String groupId,
    String lightId,
    bool excluded,
  ) {
    final ids = {
      ...excludedLights(groupId),
      if (excluded) lightId,
    }..removeWhere((id) => !excluded && id == lightId);
    _excludedLights = {
      for (final MapEntry(:key, :value) in _excludedLights.entries)
        if (key != groupId) key: value,
      if (ids.isNotEmpty) groupId: ids.toList(),
    };
    return _changed();
  }

  Future<void> setVariant(String effectId, String? variantId) {
    _variants = {
      for (final MapEntry(:key, :value) in _variants.entries)
        if (key != effectId) key: value,
      if (variantId != null) effectId: variantId,
    };
    return _changed();
  }

  Future<void> setLastTarget(String? target) {
    if (target == _lastTarget) {
      return Future.value();
    }
    _lastTarget = target;
    return _changed();
  }

  /// Writes are serialised so they land on disk in the order they were
  /// made; a failed write is logged, not thrown at a fire-and-forget
  /// caller (the in-memory state already shows the change).
  Future<void> _changed() {
    _dirty = true;
    notifyListeners();
    if (_loading) {
      _changedWhileLoading = true;
      return Future.value();
    }
    _stampFamily();
    if (_unread) {
      return Future.value();
    }
    final change = ++_changes;
    return _writes = _writes.then((_) {
      if (_written >= change) {
        // Written already with one made before: a finger on a slider
        // changes things faster than the phone writes them.
        return Future<void>.value();
      }
      _written = _changes;
      return _store.write(_key, jsonEncode(_snapshot()));
    }).catchError((Object error) => noteProblem('Preferences', error));
  }

  static const _lightsKey = '$_key.lights';
  Future<void> _lightWrites = Future.value();

  /// Keeps [lights], how the lights were before the effect that plays,
  /// until they are put back (null): apart from the rest, as it is of this
  /// evening only and no part of a backup.
  Future<void> keepLights(String? lights) => _lightWrites = _lightWrites
      .then((_) => _store.write(_lightsKey, lights ?? ''))
      .catchError((Object error) => noteProblem('Lights', error));

  /// What [keepLights] was last given.
  Future<String?> keptLights() async {
    try {
      final lights = await _store.read(_lightsKey);
      return lights == null || lights.isEmpty ? null : lights;
    } on Object catch (error) {
      noteProblem('Lights', error);
      return null;
    }
  }

  Map<String, Object?> _snapshot() => {
        'favorites': _favorites,
        'recents': _recents,
        'lastTarget': _lastTarget,
        if (_lamps.isNotEmpty)
          'lamps': [for (final lamp in _lamps) lamp.toJson()],
        'restoreLights': _restoreLights,
        'softFlashes': _softFlashes,
        'flashWarningShown': _flashWarningShown,
        'soundAlertsUnderstood': _soundAlertsUnderstood,
        'onboardingDone': _onboardingDone,
        'keepPlayingScreenOff': _keepPlayingScreenOff,
        'gentleStart': _gentleStart,
        'soundOn': _soundOn,
        'soundVolume': _soundVolume,
        'soundDelay': _soundDelay.inMilliseconds,
        'readAlong': _readAlong,
        'readAloud': _readAloud,
        'secondLanguage': _secondLanguage,
        'weatherPlace': _weatherPlace?.toJson(),
        'simonBest': _simonBest,
        'pianoEchoBest': _pianoEchoBest,
        'countingBest': _countingBest,
        'learnLanguage': _learnLanguage,
        'napMinutes': _napMinutes,
        'whatNow': _whatNow,
        'speechVoices': _speechVoices,
        'goalTeam': _goalTeam,
        'toothFairy': _toothFairy,
        'bedtimes': _bedtimes,
        'dreams': [for (final d in _dreams) d.toJson()],
        'calendarLights': _calendarLights,
        'homeAway': _homeAway,
        'homeAwayLeftover': _homeAwayLeftover,
        'phoneId': _phoneId,
        'familyTimes': _familyTimes,
        'familyGone': _familyGone,
        'myTunes': {for (final t in _myTunes) t.name: t.encoded},
        'noiseLimit': _noiseLimit,
        'teethTune': _teethTune,
        'naturalLights': _naturalLights,
        'kidsEffects': _kidsEffects,
        'kidsActivities': _kidsActivities,
        'routineSteps': _routineSteps,
        'stars': _stars,
        'children': [for (final c in _children) c.toJson()],
        'activeChild': _activeChild,
        'starsSpent': _starsSpent,
        'stickers': _stickers,
        'stickerPackets': [..._stickerPackets],
        'stickersSeen': _stickersSeen,
        'rhythmBest': _rhythmBest,
        'rhythmLevel': _rhythmLevel,
        'rewards': [for (final r in _rewards) r.toJson()],
        'ritual': _ritual.toJson(),
        'customSteps': [for (final s in _customSteps) s.toJson()],
        'notificationLights': _notificationLights.toJson(),
        'kidsLocked': _kidsLocked,
        'adventOpened': _adventOpened,
        'homePinned': _homePinned,
        'homeHidden': [..._homeHidden],
        'countdowns': [for (final c in _countdowns) c.toJson()],
        'surprises': {
          for (final MapEntry(:key, :value) in _surprises.entries)
            key: value.toJson(),
        },
        'buttonActions': _buttonActions,
        'doorRules': {
          for (final MapEntry(:key, :value) in _doorRules.entries)
            key: value.toJson(),
        },
        'bedtime': {
          'story': _bedtimeStory,
          'storyMinutes': _bedtimeStoryMinutes,
          'glowMinutes': _bedtimeGlowMinutes,
          'brightness': _bedtimeBrightness,
        },
        'musicSource': _musicSource.name,
        'songWords': _songWords,
        'songListen': _songListen,
        'playlists': [for (final p in _playlists) p.toJson()],
        'userScenes': [for (final s in _userScenes) s.toJson()],
        'userStories': [for (final s in _userStories) s.toJson()],
        'variants': _variants,
        'excludedLights': _excludedLights,
        'defaultControls': {
          'brightness': _defaultControls.brightness,
          'intensity': _defaultControls.intensity,
          'speed': _defaultControls.speed,
        },
      };

  static bool _flag(Object? value, {required bool or}) =>
      value is bool ? value : or;

  static Set<String> _featureIds(Object? value) =>
      _strings(value).where((id) => id.length <= 40).toSet();

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  /// A 0..1 number, or [fallback] for anything else (a wrong type must
  /// not throw and lose the rest of the preferences).
  static double _unit(Object? value, double fallback) =>
      (value is num && value.isFinite ? value.toDouble() : fallback)
          .clamp(0.0, 1.0);
}
