import 'dart:async';
import 'dart:convert';

import '../color/light_color.dart';
import '../effects/engine/light_frame.dart';
import '../hue/hue_models.dart';
import '../problems.dart';
import 'ble_radio.dart';
import 'lamp.dart';

/// What a Hue lamp says of itself, or is told; null for what is left out.
typedef HueBleState = ({
  bool? on,
  int? brightness,
  int? mirek,
  ({double x, double y})? xy,
  int? effect,
  int? speed,
});

/// The words of the Hue lamps that have Bluetooth. Philips does not publish
/// them: they are as others have read them off the lamps (HueBLE, which
/// Home Assistant uses).
abstract final class HueBle {
  /// What the lamps call out, by which they are told from the rest.
  static const calling = '0000fe0f-0000-1000-8000-00805f9b34fb';

  static const _light = '932c32bd-0000-47a2-835a-a8d455b859dd';

  static const capability =
      (service: _light, id: '932c32bd-0001-47a2-835a-a8d455b859dd');
  static const power =
      (service: _light, id: '932c32bd-0002-47a2-835a-a8d455b859dd');
  static const brightness =
      (service: _light, id: '932c32bd-0003-47a2-835a-a8d455b859dd');
  static const temperature =
      (service: _light, id: '932c32bd-0004-47a2-835a-a8d455b859dd');
  static const colour =
      (service: _light, id: '932c32bd-0005-47a2-835a-a8d455b859dd');

  /// All of it at once, with the time to take. Older lamps lack it.
  static const all =
      (service: _light, id: '932c32bd-0007-47a2-835a-a8d455b859dd');

  static const _device = '0000180a-0000-1000-8000-00805f9b34fb';
  static const model =
      (service: _device, id: '00002a24-0000-1000-8000-00805f9b34fb');
  static const software =
      (service: _device, id: '00002a28-0000-1000-8000-00805f9b34fb');

  /// The lamp's number, the same whoever asks.
  static const number =
      (service: calling, id: '97fe6561-0001-4f62-86e9-b71ee2da3d22');

  /// The name it was given in the Hue app.
  static const name =
      (service: calling, id: '97fe6561-0003-4f62-86e9-b71ee2da3d22');

  static const _on = 1;
  static const _brightness = 2;
  static const _mirek = 3;
  static const _xy = 4;
  static const _transition = 5;
  static const _effect = 6;
  static const _speed = 8;

  static List<int> _two(int value) => [value & 0xFF, value >> 8 & 0xFF];

  static List<int> bytesOfXy(({double x, double y}) xy) {
    int whole(double v) => (v * 0xFFFF).toInt().clamp(1, 0xFFFE);
    return [..._two(whole(xy.x)), ..._two(whole(xy.y))];
  }

  static ({double x, double y})? xyOf(List<int> bytes) {
    if (bytes.length < 4) {
      return null;
    }
    final x = bytes[0] | bytes[1] << 8;
    final y = bytes[2] | bytes[3] << 8;
    // All zeros, or all ones: it shows a white.
    return x == 0 && y == 0 || x == 0xFFFF && y == 0xFFFF
        ? null
        : (x: x / 0xFFFF, y: y / 0xFFFF);
  }

  static List<int> bytesOfMirek(int mirek) => _two(mirek);

  static int? mirekOf(List<int> bytes) {
    final mirek = bytes.length < 2 ? 0xFFFF : bytes[0] | bytes[1] << 8;
    return mirek == 0xFFFF || mirek == 0 ? null : mirek;
  }

  /// For [all]: each thing told is its kind, its length, itself.
  static List<int> command({
    bool? on,
    int? brightness,
    int? mirek,
    ({double x, double y})? xy,
    Duration? transition,
    int? effect,
    int? speed,
  }) =>
      [
        if (on != null) ...[_on, 1, if (on) 1 else 0],
        if (brightness != null) ...[_brightness, 1, brightness.clamp(1, 254)],
        if (mirek != null) ...[_mirek, 2, ...bytesOfMirek(mirek)],
        if (xy != null) ...[_xy, 4, ...bytesOfXy(xy)],
        if (transition != null) ...[
          _transition,
          2,
          // In tenths of a second.
          ..._two((transition.inMilliseconds / 100).round().clamp(0, 0xFFFE)),
        ],
        if (effect != null) ...[_effect, 1, effect],
        if (speed != null) ...[_speed, 1, speed],
      ];

  /// The things told in [bytes], by their kind.
  static Map<int, List<int>> parts(List<int> bytes) {
    final parts = <int, List<int>>{};
    var i = 0;
    while (i + 2 <= bytes.length && i + 2 + bytes[i + 1] <= bytes.length) {
      parts[bytes[i]] = bytes.sublist(i + 2, i + 2 + bytes[i + 1]);
      i += 2 + bytes[i + 1];
    }
    return parts;
  }

  static HueBleState readState(List<int> bytes) {
    final said = parts(bytes);
    int? one(int kind) => said[kind]?.firstOrNull;
    final on = one(_on);
    return (
      on: on == null ? null : on != 0,
      brightness: one(_brightness),
      mirek: mirekOf(said[_mirek] ?? const []),
      xy: xyOf(said[_xy] ?? const []),
      effect: one(_effect),
      speed: one(_speed),
    );
  }

  /// The whites a lamp can show, coldest first.
  static ({int coldest, int warmest}) readWhites(List<int> bytes) {
    final said = parts(bytes);
    final coldest = mirekOf(said[1] ?? const []);
    final warmest = mirekOf(said[2] ?? const []);
    return coldest == null || warmest == null || coldest >= warmest
        ? usualWhites
        : (coldest: coldest, warmest: warmest);
  }

  static const usualWhites = (coldest: 153, warmest: 454);

  static LampColours? coloursOf(Set<String> values) =>
      !values.contains(brightness.id)
          ? null
          : values.contains(colour.id)
              ? LampColours.all
              : values.contains(temperature.id)
                  ? LampColours.whites
                  : LampColours.one;
}

/// A connected lamp: the values it has.
typedef _Met = ({Set<String> values, ({int coldest, int warmest}) whites});

/// Where getting hold of a lamp went wrong, and how.
class _Stumble implements Exception {
  const _Stumble(this.step, this.trouble);

  final String step;
  final BleTrouble trouble;
}

/// The connection with one lamp, shared by whoever speaks to it.
class _Wire {
  _Wire(this.id);

  final String id;

  /// How many speak to it.
  int holders = 0;

  /// Held ready, though nobody may speak to it yet.
  bool kept = false;

  Future<_Met>? met;

  /// [met] is a try nobody asked for, which gives up sooner.
  bool quietly = false;

  /// Its answers come as fast as they can.
  bool hurried = false;
  StreamSubscription<void>? losing;
  Timer? letGo;

  bool get isWanted => kept || holders > 0;
}

/// The Hue lamps around the phone that have Bluetooth. Getting hold of one
/// takes a second or two, so those an effect may play on are [keep]t ready,
/// and each is held a little longer than it is needed.
class HueBluetooth {
  HueBluetooth(
    this._radio, {
    this.linger = const Duration(seconds: 45),
    this.pause = const Duration(milliseconds: 400),
    this.keptFor = const Duration(minutes: 10),
    this.tryAgain = const Duration(seconds: 30),
  });

  final BleRadio _radio;

  /// How long a lamp nobody speaks to is held: no other phone can have it
  /// meanwhile.
  final Duration linger;

  /// Before trying again what a phone's Bluetooth got wrong.
  final Duration pause;

  /// How long lamps are [keep]t with nobody speaking to them.
  final Duration keptFor;

  /// How often those that are not there are looked for.
  final Duration tryAgain;

  /// A phone holds about seven Bluetooth things at once, its owner's
  /// headphones and watch among them.
  static const mostKept = 5;

  final _wires = <String, _Wire>{};

  final _accounts = <String, String>{};

  /// What the lamps met since the app was opened are, for the report of a
  /// problem: no names and no numbers of theirs.
  Iterable<String> get accounts => _accounts.values;

  /// Lamps are got hold of one after the other: phones stumble over more.
  bool _busy = false;
  final _waiting = <({String id, Completer<void> go})>[];

  /// Not there the last time: the others go first. Its timer runs for as
  /// long as it is not worth trying [tryAgain].
  final _missed = <String, Timer>{};

  static const _firstPatience = Duration(seconds: 5);
  static const _patience = Duration(seconds: 8);

  /// While the user reads, and answers, what the phone asks.
  static const _userPatience = Duration(seconds: 40);

  /// Whether lamps can be looked for; with [ask], the user is asked for
  /// what is missing.
  Future<BleState> state({bool ask = false}) async {
    final state = await _radio.state(ask: ask);
    return state == BleState.ready && await _radio.isBlind()
        ? BleState.blind
        : state;
  }

  Future<void> openSettings(BleState state) => _radio.openSettings(state);

  /// The lamps nearby, paired or not; one again when its name comes later.
  /// Not those of [known] that this phone is paired with.
  Stream<Lamp> find({
    Duration timeout = const Duration(seconds: 10),
    Iterable<Lamp> known = const [],
  }) async* {
    // Phones stumble over connecting while they search.
    _searches++;
    try {
      final paired = {
        for (final lamp in known)
          if (await _radio.isPaired(lamp.host)) lamp.host,
      };
      yield* _radio
          .scan(HueBle.calling, timeout: timeout)
          .where((heard) => !paired.contains(heard.id))
          .map((heard) => Lamp(
                brand: LampBrand.hueBluetooth,
                // Until it tells its own number.
                serial: heard.id,
                host: heard.id,
                port: 0,
                name: heard.name.isEmpty ? 'Hue' : heard.name,
              ));
    } finally {
      _searches--;
      unawaited(_tend());
    }
  }

  /// Pairs the phone with [lamp], just found, and asks it what it is.
  /// Throws a [LampRefused] when it does not let itself be paired, and
  /// [NotALamp] for a plug.
  Future<Lamp> join(Lamp lamp) async {
    final wire = _hold(lamp.host);
    try {
      final met = await _meet(wire, joining: true);
      final colours = HueBle.coloursOf(met.values);
      if (colours == null) {
        throw const NotALamp();
      }
      Future<List<int>> ask(BleValue value) async =>
          met.values.contains(value.id)
              ? await _radio.read(wire.id, value)
              : const [];
      // What it is known by, whatever happens to it or to the phone: not to
      // be done without because of a hiccup, or of a lamp that hangs up once
      // it is paired.
      final number =
          await ask(HueBle.number).onError<BleTrouble>((_, __) async {
        // The phone may not have noticed yet.
        await _drop(wire);
        await _meet(wire, joining: true);
        return ask(HueBle.number);
      });
      final name = utf8
          .decode(
              await ask(HueBle.name)
                  .onError<BleTrouble>((_, __) => const <int>[]),
              allowMalformed: true)
          .replaceAll('\u0000', '')
          .trim();
      return Lamp(
        brand: lamp.brand,
        serial: number.isEmpty
            ? lamp.serial
            : [for (final b in number) b.toRadixString(16).padLeft(2, '0')]
                .join(),
        host: lamp.host,
        port: 0,
        name: name.isEmpty ? lamp.name : name,
        colours: colours,
      );
    } on BleTrouble catch (error) {
      noteProblem('Hue Bluetooth, number', error);
      throw error is BleRefused ? _refused : _silent;
    } finally {
      _release(wire);
    }
  }

  LampLink link(Lamp lamp) => HueBluetoothLink._(lamp, this, _hold(lamp.host));

  bool _resting = false;
  bool _tending = false;
  int _searches = 0;
  Timer? _keeping;
  Timer? _again;

  /// Has the lamps [ids] ready from now on, and no longer those of before:
  /// an effect starts on them at once. Never asks the user for anything,
  /// and gives them back to whoever wants them after [keptFor].
  void keep(Iterable<String> ids) {
    final wanted = ids.take(mostKept).toSet();
    _resting = false;
    for (final wire in _wires.values.toList()) {
      if (wire.kept && !wanted.contains(wire.id)) {
        wire.kept = false;
        _settle(wire);
      }
    }
    for (final id in wanted) {
      _wire(id).kept = true;
    }
    _keeping?.cancel();
    _keeping = wanted.isEmpty ? null : Timer(keptFor, () => keep(const []));
    unawaited(_tend());
  }

  /// Lets go of the lamps nobody speaks to now, and of the others as soon
  /// as nobody does: the app is out of sight, and may be stopped any time.
  void rest() {
    keep(const []);
    _resting = true;
    for (final wire in _wires.values.toList()) {
      _settle(wire);
    }
  }

  /// Gets hold of those that are [keep]t.
  Future<void> _tend() async {
    if (_tending) {
      return;
    }
    _tending = true;
    final tried = <String>{};
    while (_searches == 0) {
      final next = _wires.values
          .where((w) => w.kept && w.met == null && !tried.contains(w.id))
          .firstOrNull;
      if (next == null) {
        break;
      }
      tried.add(next.id);
      try {
        await _meet(next, quietly: true);
      } on Object {
        // Not there now.
      }
    }
    _tending = false;
    _tendAgain();
  }

  void _tendAgain() {
    _again?.cancel();
    _again = _wires.values.any((w) => w.kept && w.met == null)
        ? Timer(tryAgain, _tend)
        : null;
  }

  _Wire _wire(String id) =>
      _wires.putIfAbsent(id, () => _Wire(id))..letGo?.cancel();

  _Wire _hold(String id) => _wire(id)..holders += 1;

  void _release(_Wire wire) {
    wire.holders--;
    _settle(wire);
  }

  /// What becomes of a lamp once fewer want it.
  void _settle(_Wire wire) {
    if (wire.holders > 0) {
      return;
    }
    if (wire.kept) {
      if (wire.hurried) {
        wire.hurried = false;
        unawaited(_radio.hurry(wire.id, on: false));
      }
      return;
    }
    wire.letGo?.cancel();
    if (_resting) {
      _part(wire);
    } else {
      wire.letGo = Timer(linger, () => _part(wire));
    }
  }

  void _part(_Wire wire) {
    if (identical(_wires[wire.id], wire)) {
      _wires.remove(wire.id);
    }
    _lose(wire);
    // In its turn: not in the way of whoever wants the lamp by then.
    unawaited(_inTurn(wire.id, () => _radio.disconnect(wire.id)));
  }

  Future<void> _drop(_Wire wire) async {
    _lose(wire);
    await _radio.disconnect(wire.id);
  }

  void _lose(_Wire wire) {
    wire
      ..met = null
      ..hurried = false;
    unawaited(wire.losing?.cancel());
    wire.losing = null;
    if (wire.kept && !_tending) {
      _tendAgain();
    }
  }

  Future<T> _inTurn<T>(String id, Future<T> Function() work) async {
    if (_busy) {
      final go = Completer<void>();
      _waiting.add((id: id, go: go));
      await go.future;
    }
    _busy = true;
    try {
      return await work();
    } finally {
      if (_waiting.isEmpty) {
        _busy = false;
      } else {
        final next = _waiting.indexWhere((w) => !_missed.containsKey(w.id));
        _waiting.removeAt(next < 0 ? 0 : next).go.complete();
      }
    }
  }

  /// The lamp, once connected and paired. [quietly]: only if the user need
  /// not know. [again]: one that was not there a moment ago is left alone
  /// for a while, or the phone would do nothing but look for it while the
  /// others play.
  Future<_Met> _meet(_Wire wire,
      {bool joining = false, bool quietly = false, bool again = false}) {
    if (wire.met case final met?) {
      return wire.quietly && !quietly
          ? met.then((lamp) => lamp,
              onError: (Object _) =>
                  _meet(wire, joining: joining, again: again))
          : met;
    }
    if (again && (_missed[wire.id]?.isActive ?? false)) {
      return _radio.state().then((state) =>
          throw state == BleState.ready ? _silent : BluetoothClosed(state));
    }
    late final Future<_Met> met;
    met = () async {
      try {
        final lamp = await _connect(wire, joining: joining, quietly: quietly);
        // Connected still, perhaps at the second try, which began by
        // letting go of it.
        wire
          ..met = wire.losing == null ? null : met
          ..quietly = false;
        return lamp;
      } on Object {
        if (identical(wire.met, met)) {
          wire
            ..met = null
            ..quietly = false;
        }
        rethrow;
      }
    }();
    wire.quietly = quietly;
    return wire.met = met;
  }

  Future<String> _accountOf(String id, Set<String> values, int ready) async {
    Future<String> word(BleValue value) async {
      try {
        final said = values.contains(value.id)
            ? await _radio.read(id, value)
            : const <int>[];
        // Letters, digits and dots: a model or a version, and nothing else.
        final word = String.fromCharCodes([
          for (final b in said)
            if (b > 0x20 && b < 0x7F) b
        ]);
        return word.isEmpty ? 'unknown' : word;
      } on Exception {
        return 'unknown';
      }
    }

    return '${await word(HueBle.model)}, software '
        '${await word(HueBle.software)}, '
        '${HueBle.coloursOf(values)?.name ?? 'no light'}, '
        '${values.contains(HueBle.all.id) ? 'whole commands' : 'one thing at a time'}, '
        'ready in $ready ms';
  }

  static const _silent = LampSilent(LampBrand.hueBluetooth);
  static const _refused = LampRefused(LampBrand.hueBluetooth);

  Future<_Met> _connect(_Wire wire,
      {required bool joining, required bool quietly}) async {
    // The first try often fails for no reason, and is not the last, but for
    // a lamp that was not there the time before either. Another lamp may go
    // in between.
    var stumbles = quietly || !joining && _missed.containsKey(wire.id) ? 1 : 0;
    var resets = joining ? 0 : 1;
    var patience = _firstPatience;
    while (true) {
      final _Stumble stumble;
      try {
        return await _inTurn(
            wire.id,
            () => _try(wire,
                joining: joining, quietly: quietly, patience: patience));
      } on _Stumble catch (error) {
        stumble = error;
      }
      final (refuses, isSure) = switch (stumble.trouble) {
        BleRefused(:final isSure) => (true, isSure),
        BleAway() => (false, true),
      };
      if (stumbles == 0 && !(refuses && isSure)) {
        stumbles++;
        patience = _patience;
      } else if (refuses && resets == 0 && await _radio.unpair(wire.id)) {
        // The lamp no longer knows the phone, which still thinks it does:
        // from the start, once. (Never for less: it would take the pairing
        // from the Hue app as well.)
        resets++;
      } else {
        if (!quietly) {
          noteProblem('Hue Bluetooth, ${stumble.step}', stumble.trouble);
        }
        // One that was there, and would not talk to a phone that wants to be
        // let in, does not want it.
        throw refuses || joining && stumble.step != _connecting
            ? _refused
            : _silent;
      }
      await Future<void>.delayed(pause);
    }
  }

  static const _connecting = 'connecting';

  /// One try. Throws a [_Stumble] when it goes wrong.
  Future<_Met> _try(_Wire wire,
      {required bool joining,
      required Duration patience,
      required bool quietly}) async {
    final id = wire.id;
    if (!wire.isWanted) {
      throw _silent;
    }
    final state = await _radio.state();
    if (state != BleState.ready) {
      throw BluetoothClosed(state);
    }
    if (quietly && !await _radio.isPaired(id)) {
      throw _silent;
    }
    final clock = Stopwatch()..start();
    var step = _connecting;
    try {
      await _radio.connect(id, timeout: patience);
      _missed.remove(id)?.cancel();
      wire.losing = _radio.lost(id).listen((why) {
        if (wire.holders > 0) {
          noteProblem('Hue Bluetooth, lost', why);
        }
        _lose(wire);
      });
      step = 'pairing';
      try {
        await _radio.pair(id);
      } on BleRefused catch (error) {
        // Unless it is only that the connection was lost, which the phone
        // may tell a little later.
        await Future<void>.delayed(pause);
        if (wire.losing == null) {
          throw BleAway(error.code);
        }
        rethrow;
      }
      step = 'services';
      final values = await _radio.values(id);
      step = 'first question';
      if (values.contains(HueBle.power.id)) {
        // It only tells those it is paired with: an iPhone asks the user
        // now.
        await _radio.read(id, HueBle.power,
            timeout: joining ? _userPatience : _patience);
      }
      final ready = clock.elapsedMilliseconds;
      var whites = HueBle.usualWhites;
      if (HueBle.coloursOf(values) == LampColours.whites &&
          values.contains(HueBle.capability.id)) {
        try {
          whites = HueBle.readWhites(await _radio.read(id, HueBle.capability));
        } on Exception {
          // Those most of them have.
        }
      }
      if (!_accounts.containsKey(id)) {
        _accounts[id] = await _accountOf(id, values, ready);
      }
      return (values: values, whites: whites);
    } on BleTrouble catch (error) {
      if (step == _connecting) {
        _missed[id]?.cancel();
        _missed[id] = Timer(tryAgain, () {});
      } else {
        await _drop(wire);
      }
      throw _Stumble(step, error);
    }
  }

  /// The least delay the phone can do, while an effect plays.
  Future<void> _hurry(_Wire wire) async {
    if (!wire.hurried) {
      wire.hurried = true;
      await _radio.hurry(wire.id, on: true);
    }
  }

  void close() {
    _keeping?.cancel();
    _again?.cancel();
    for (final missed in _missed.values) {
      missed.cancel();
    }
    for (final wire in _wires.values.toList()) {
      wire
        ..kept = false
        ..letGo?.cancel();
      _part(wire);
    }
  }
}

class HueBluetoothLink implements LampLink {
  HueBluetoothLink._(this.lamp, this._phone, this._wire);

  final Lamp lamp;
  final HueBluetooth _phone;
  final _Wire _wire;
  bool _closed = false;

  /// The last command did not get through.
  bool _lost = false;

  /// It has been looked for once already.
  bool _sought = false;

  /// The effect is over: what is still on its way comes too late.
  bool _ending = false;

  /// The connection [_told] is about, by the values it has.
  Set<String>? _toldTo;

  /// One of the lamp's own effects (a candle) is on: it would go on under
  /// the app's colours.
  bool _ownEffect = false;

  /// What the lamp was last told, where each thing is told on its own.
  final _told = <String, List<int>>{};

  /// [ask]s the lamp, its answers in the words of every [LampLink].
  Future<T> _with<T>(Future<T> Function(_Met met) ask,
      {bool ending = false}) async {
    _ending = _ending || ending;
    if (_closed) {
      throw HueBluetooth._silent;
    }
    try {
      if (ending) {
        await _startOver();
      }
      final again = _sought;
      _sought = true;
      final met = await _phone._meet(_wire, again: again && !ending);
      if (_closed || _ending && !ending) {
        throw HueBluetooth._silent;
      }
      if (!identical(met.values, _toldTo)) {
        // Perhaps without power meanwhile: it is told everything again.
        _told.clear();
        _toldTo = met.values;
      }
      final answer = await ask(met);
      _lost = false;
      return answer;
    } on Exception catch (error) {
      _lost = true;
      _told.clear();
      if (error is BleTrouble) {
        noteProblem('Hue Bluetooth, command', error);
      }
      switch (error) {
        case BleRefused():
          throw const LampRefused(LampBrand.hueBluetooth);
        case BleAway():
          throw const LampSilent(LampBrand.hueBluetooth);
        default:
          rethrow;
      }
    }
  }

  Future<List<int>> _read(BleValue value) =>
      _phone._radio.read(_wire.id, value);

  /// At the end there is little time, and it must be enough for two tries.
  Future<void> _write(BleValue value, List<int> bytes) =>
      _phone._radio.write(_wire.id, value, bytes,
          timeout: _ending
              ? const Duration(milliseconds: 1500)
              : const Duration(seconds: 3));

  /// [_write], unless it is what the lamp was told last.
  Future<void> _tell(BleValue value, List<int> bytes) async {
    final told = _told[value.id];
    if (told != null &&
        told.length == bytes.length &&
        told.indexed.every((b) => b.$2 == bytes[b.$1])) {
      return;
    }
    await _write(value, bytes);
    _told[value.id] = bytes;
  }

  Future<HueBleState> _look(_Met met) async {
    if (met.values.contains(HueBle.all.id)) {
      try {
        final said = HueBle.readState(await _read(HueBle.all));
        if (said.on != null) {
          return said;
        }
      } on BleTrouble {
        // One thing at a time, then.
      }
    }
    Future<List<int>> one(BleValue value) async =>
        met.values.contains(value.id) ? await _read(value) : const [];
    final on = await one(HueBle.power);
    return (
      on: on.isNotEmpty && on.first != 0,
      brightness: (await one(HueBle.brightness)).firstOrNull,
      mirek: HueBle.mirekOf(await one(HueBle.temperature)),
      xy: HueBle.xyOf(await one(HueBle.colour)),
      effect: null,
      speed: null,
    );
  }

  @override
  Future<LampState> state() => _with((met) async {
        final said = await _look(met);
        final effect = said.effect ?? 0;
        _ownEffect = effect != 0;
        _told.clear();
        final xy = said.xy;
        final mirek = said.mirek;
        return LampState(
          isOn: said.on ?? false,
          frame: LightFrame(
            xy != null
                ? LightColor.fromXy(xy.x, xy.y)
                : mirek != null
                    ? LightColor.fromMirek(mirek)
                    : LightColor.white,
            ((said.brightness ?? 254) / 254).clamp(0.0, 1.0),
          ),
          own: {
            if (said.brightness case final brightness?)
              'brightness': brightness,
            if (xy != null) ...{'x': xy.x, 'y': xy.y},
            if (xy == null && mirek != null) 'mirek': mirek,
            if (effect != 0) ...{
              'effect': effect,
              if (said.speed case final speed?) 'speed': speed,
            },
          },
        );
      });

  @override
  Future<void> check() => state();

  /// Lets go of a connection that has died without a word.
  Future<void> _startOver() async {
    if (_lost && _wire.losing != null) {
      await _phone._drop(_wire);
    }
  }

  @override
  Future<void> begin() async {
    await _startOver();
    _told.clear();
    await _with((_) async {});
  }

  @override
  Future<void> show(List<LightFrame> zones, Duration transition) =>
      _with((met) async {
        await _phone._hurry(_wire);
        final frame = zones.first;
        final whole = met.values.contains(HueBle.all.id);
        if (frame.isOff) {
          return whole
              ? _write(
                  HueBle.all, HueBle.command(on: false, transition: transition))
              : _tell(HueBle.power, const [0]);
        }
        final brightness = (frame.brightness * 254).round().clamp(1, 254);
        final xy = lamp.colours == LampColours.all ? frame.color.toXy() : null;
        final mirek = lamp.colours == LampColours.whites
            ? HueLightCommand.mirekFor(
                frame.color, met.whites.coldest, met.whites.warmest)
            : null;
        if (whole) {
          await _write(
              HueBle.all,
              HueBle.command(
                on: true,
                brightness: brightness,
                xy: xy,
                mirek: mirek,
                transition: transition,
                effect: _ownEffect ? 0 : null,
              ));
          _ownEffect = false;
          return;
        }
        // The colour first, for one that comes on not to flash its old one.
        if (xy != null) {
          await _tell(HueBle.colour, HueBle.bytesOfXy(xy));
        }
        if (mirek != null) {
          await _tell(HueBle.temperature, HueBle.bytesOfMirek(mirek));
        }
        await _tell(HueBle.brightness, [brightness]);
        await _tell(HueBle.power, const [1]);
      });

  @override
  Future<void> putBack(LampState state) => _with((met) async {
        final own = state.own;
        final x = own['x'] as double?;
        final y = own['y'] as double?;
        final xy = x == null || y == null ? null : (x: x, y: y);
        final brightness = own['brightness'] as int?;
        final mirek = own['mirek'] as int?;
        const fade = Duration(milliseconds: 400);
        if (met.values.contains(HueBle.all.id)) {
          if (!state.isOn) {
            await _write(
                HueBle.all, HueBle.command(on: false, transition: fade));
            // Dark by then: the rest comes back unseen.
            await Future<void>.delayed(fade + const Duration(milliseconds: 50));
          }
          return _write(
              HueBle.all,
              HueBle.command(
                on: state.isOn,
                brightness: brightness,
                mirek: mirek,
                xy: xy,
                transition: fade,
                effect: own['effect'] as int?,
                speed: own['speed'] as int?,
              ));
        }
        _told.clear();
        if (!state.isOn) {
          return _tell(HueBle.power, const [0]);
        }
        if (xy != null) {
          await _tell(HueBle.colour, HueBle.bytesOfXy(xy));
        }
        if (mirek != null) {
          await _tell(HueBle.temperature, HueBle.bytesOfMirek(mirek));
        }
        if (brightness != null) {
          await _tell(HueBle.brightness, [brightness]);
        }
        await _tell(HueBle.power, const [1]);
      }, ending: true);

  @override
  Future<void> off() => _with(
      (met) => met.values.contains(HueBle.all.id)
          ? _write(HueBle.all,
              HueBle.command(on: false, transition: const Duration(seconds: 2)))
          : _tell(HueBle.power, const [0]),
      ending: true);

  @override
  void close() {
    if (!_closed) {
      _closed = true;
      _phone._release(_wire);
    }
  }
}
