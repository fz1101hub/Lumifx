import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/color/light_color.dart';
import '../../core/effects/engine/light_frame.dart';
import '../../core/lamps/ble_radio.dart';
import '../../core/lamps/hue_bluetooth.dart';
import '../../core/lamps/lamp.dart';
import '../../core/lamps/lamp_finder.dart';
import '../../core/lamps/lamp_session.dart';
import '../../core/lamps/lifx.dart';
import '../../core/lamps/nanoleaf.dart';
import '../../core/lamps/udp_talk.dart';
import '../../core/lamps/wiz.dart';
import '../../core/problems.dart';
import '../bridge/credential_store.dart';
import '../library/preferences_controller.dart';

/// The lamps that need no bridge: found on the Wi-Fi (those of other
/// makers) or over Bluetooth (Hue's own), added by the user, and played on
/// by the effects. The list is in the preferences, their keys in
/// the phone's safe.
class LampsController {
  LampsController({
    required PreferencesController preferences,
    required CredentialStore secrets,
    LampFinder finder = const NoLampFinder(),
    BleRadio bluetooth = const NoBleRadio(),
  })  : _preferences = preferences,
        _secrets = secrets,
        _finder = finder,
        _hue = HueBluetooth(bluetooth) {
    _preferences.addListener(_changed);
  }

  final PreferencesController _preferences;
  final CredentialStore _secrets;
  final LampFinder _finder;
  final HueBluetooth _hue;

  List<Lamp> get lamps => _preferences.lamps;

  bool _inSight = false;
  Set<String> _ready = const {};

  /// The app is looked at: an effect may start any time, and the lamps with
  /// Bluetooth are held ready for it.
  void resume() {
    _inSight = true;
    _keepReady();
  }

  /// The app is out of sight: whoever wants the lamps can have them, but
  /// for those an effect plays on.
  void pause() {
    _inSight = false;
    _hue.rest();
  }

  void _keepReady() {
    if (_inSight) {
      _hue.keep(_ready = _nearbyIds);
    }
  }

  Set<String> get _nearbyIds => {
        for (final lamp in lamps)
          if (lamp.isBluetooth) lamp.host,
      };

  void _changed() {
    if (_inSight && !setEquals(_ready, _nearbyIds)) {
      _keepReady();
    }
  }

  void dispose() {
    _inSight = false;
    _preferences.removeListener(_changed);
    _hue.close();
  }

  /// The kinds of lamps there are, for the report of a problem: neither
  /// their names nor their addresses.
  List<String> get accounts => [
        for (final brand in LampBrand.values)
          if (lamps.where((l) => l.brand == brand).length case final count
              when count > 0)
            '$count x ${brand.label}',
        for (final met in _hue.accounts) 'met: $met',
      ];

  Lamp? byId(String id) => lamps.where((l) => l.id == id).firstOrNull;

  final _playing = <LampSession>{};

  /// Whether an effect plays on [lamp] now.
  bool isPlaying(Lamp lamp) =>
      _playing.any((session) => session.lamps.any(lamp.isSame));

  /// The lamps on the network that are not among the user's yet. Those that
  /// are, and have got another address, are followed there.
  Stream<Lamp> find({Duration timeout = const Duration(seconds: 6)}) =>
      _finder.find(timeout: timeout).where((found) {
        final known = byId(found.id);
        if (known != null) {
          _follow(known, found);
        }
        return known == null;
      });

  /// Whether the Hue lamps with Bluetooth can be looked for; with [ask],
  /// the user is asked for what is missing.
  Future<BleState> bluetooth({bool ask = false}) => _hue.state(ask: ask);

  /// Opens the phone's settings where [state] can be changed.
  Future<void> openSettings(BleState state) => _hue.openSettings(state);

  /// The Hue lamps with Bluetooth nearby that are not among the user's yet,
  /// or are and this phone is not paired with them (the list may come from
  /// another phone); one again when its name comes later.
  Stream<Lamp> findNearby({Duration timeout = const Duration(seconds: 10)}) =>
      _hue.find(timeout: timeout, known: [
        for (final lamp in lamps)
          if (lamp.isBluetooth) lamp
      ]);

  Lamp _follow(Lamp known, Lamp found) {
    if (found.host == known.host && found.port == known.port) {
      return known;
    }
    final moved = known.movedTo(found);
    unawaited(_replace(moved));
    return moved;
  }

  Future<void> _replace(Lamp lamp) => _preferences.setLamps([
        for (final l in lamps) l.isSame(lamp) ? lamp : l,
      ]);

  LampLink _link(Lamp lamp, UdpTalk talk, String? key) => switch (lamp.brand) {
        LampBrand.hueBluetooth => _hue.link(lamp),
        LampBrand.wiz => WizLink(lamp, talk, key: key),
        LampBrand.lifx => LifxLink(lamp, talk),
        LampBrand.nanoleaf => NanoleafLink(lamp, talk, token: key),
      };

  /// Adds [lamp] once it takes commands. Throws a [LampRefused] while it
  /// does not: Nanoleaf until its power button has been held, a WiZ lamp
  /// that wants the [key] of the maker's app until it has it, a Hue lamp
  /// with Bluetooth until it lets itself be paired. [NotALamp] for a plug.
  /// Null when [cancelled] says that the user no longer wants it.
  Future<Lamp?> add(Lamp lamp,
      {String? key, bool Function()? cancelled}) async {
    final talk = UdpTalk();
    LampLink? link;
    try {
      var added = lamp;
      var secret = key;
      if (lamp.brand == LampBrand.nanoleaf) {
        final joining = NanoleafLink(lamp, talk);
        try {
          secret = await joining.join();
        } finally {
          joining.close();
        }
        final panels = NanoleafLink(lamp, talk, token: secret);
        link = panels;
        added = lamp.withZones(
            Nanoleaf.zonesOf(Nanoleaf.panelsOf(await panels.look())));
      } else if (lamp.isBluetooth) {
        added = await _hue.join(lamp);
      } else {
        link = _link(lamp, talk, secret);
        await link.check();
      }
      if (cancelled?.call() ?? false) {
        return null;
      }
      final keys = await _secrets.loadLampKeys();
      if (secret != null) {
        await _secrets.saveLampKeys({...keys, lamp.id: secret});
      }
      // Added again after a reset: it keeps its name and its room.
      if (byId(added.id) ?? _atThePlaceOf(added) case final known?) {
        added = added.named(known.name).inRoom(known.room);
        await _preferences.setLamps([
          for (final l in lamps) l.isSame(known) ? added : l,
        ]);
      } else {
        await _preferences.setLamps([...lamps, added]);
      }
      return added;
    } finally {
      link?.close();
      talk.close();
    }
  }

  /// The one with Bluetooth that has the address of [lamp]: one that could
  /// not tell its number when it was added.
  Lamp? _atThePlaceOf(Lamp lamp) => lamp.isBluetooth
      ? lamps.where((l) => l.isBluetooth && l.host == lamp.host).firstOrNull
      : null;

  Future<void> rename(Lamp lamp, String name) => _replace(lamp.named(name));

  Future<void> setRoom(Lamp lamp, String? room) => _replace(lamp.inRoom(room));

  Future<void> remove(Lamp lamp) async {
    await _preferences.setLamps([
      for (final l in lamps)
        if (!l.isSame(lamp)) l,
    ]);
    try {
      final keys = await _secrets.loadLampKeys();
      if (keys.remove(lamp.id) != null) {
        await _secrets.saveLampKeys(keys);
      }
    } on Object catch (error) {
      noteProblem('Lamps, key', error);
    }
  }

  /// Has [lamp] shine twice, to tell which one it is, and puts it back.
  /// Throws when it does not answer.
  Future<void> blink(Lamp lamp) async {
    if (isPlaying(lamp)) {
      return;
    }
    final talk = UdpTalk();
    final link = _link(lamp, talk, await _keyOf(lamp));
    try {
      final before = await link.state();
      await link.begin();
      const bright = LightFrame(LightColor.white, 1);
      const dim = LightFrame(LightColor.white, 0.1);
      for (final frame in const [bright, dim, bright, dim]) {
        await link.show(
            List.filled(lamp.zones, frame), const Duration(milliseconds: 200));
        await Future<void>.delayed(const Duration(milliseconds: 550));
      }
      await link.putBack(before);
    } finally {
      link.close();
      talk.close();
    }
  }

  Future<String?> _keyOf(Lamp lamp) async {
    try {
      return (await _secrets.loadLampKeys())[lamp.id];
    } on Object catch (error) {
      // The phone's safe is shut right now.
      noteProblem('Lamps, key', error);
      return null;
    }
  }

  /// Readies [lamps] for an effect; [LampSession.letGo] when it is over.
  Future<LampSession> open(List<Lamp> lamps) async {
    var keys = const <String, String>{};
    try {
      keys = await _secrets.loadLampKeys();
    } on Object catch (error) {
      noteProblem('Lamps, key', error);
    }
    final talk = UdpTalk();
    late final LampSession session;
    session = LampSession(
      lamps: lamps,
      link: (lamp) => _link(lamp, talk, keys[lamp.id]),
      locate: _locate,
      onClosed: () {
        talk.close();
        _playing.remove(session);
        _keepReady();
      },
    );
    _playing.add(session);
    return session;
  }

  Stream<Lamp>? _searching;
  final _met = <Lamp>[];

  /// Where [lamp] is now; several looked for at once share one search, and
  /// each goes on as soon as it is found.
  Future<Lamp?> _locate(Lamp lamp) async {
    if (lamp.isBluetooth) {
      // Always at the same address, if at all.
      return null;
    }
    final search = _searching ??= () {
      _met.clear();
      return _finder
          .find(timeout: const Duration(milliseconds: 2500))
          .asBroadcastStream(onCancel: (search) {
        _searching = null;
        unawaited(search.cancel());
      });
    }();
    var here = _met.where(lamp.isSame).firstOrNull;
    if (here == null) {
      await for (final found in search) {
        _met.add(found);
        if (found.isSame(lamp)) {
          here = found;
          break;
        }
      }
    }
    if (here == null) {
      return null;
    }
    final known = byId(lamp.id);
    return known == null ? lamp.movedTo(here) : _follow(known, here);
  }
}
