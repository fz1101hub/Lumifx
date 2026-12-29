import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/lamps/ble_radio.dart';
import '../../core/lamps/lamp.dart';
import '../../core/lamps/wiz.dart';
import '../../core/problems.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import 'lamps_controller.dart';

/// The lamps that need no bridge: finds them on the Wi-Fi and over
/// Bluetooth, adds them, tells which one is which, and says which Hue room
/// each plays with.
class LampsScreen extends StatefulWidget {
  const LampsScreen({super.key});

  @override
  State<LampsScreen> createState() => _LampsScreenState();
}

class _LampsScreenState extends State<LampsScreen> {
  final _found = <Lamp>[];
  final _busy = <String>{};
  var _searching = false;
  StreamSubscription<Lamp>? _search;

  /// The Hue lamps with Bluetooth. They are only looked for on their own
  /// where the user has allowed it already: the phone's question comes when
  /// they ask for them.
  final _nearby = <Lamp>[];
  BleState? _bluetooth;
  var _askedNearby = false;
  var _searchingNearby = false;
  StreamSubscription<Lamp>? _nearbySearch;

  late final AppLifecycleListener _lifecycle;

  LampsController get _lamps => AppScope.of(context).lamps!;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resumed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_search == null) {
      _look();
      unawaited(_lookNearby(ask: false));
    }
  }

  /// Back from the phone's settings, perhaps.
  void _resumed() {
    if (_askedNearby && _bluetooth != BleState.ready) {
      unawaited(_lookNearby(ask: false));
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_search?.cancel());
    unawaited(_nearbySearch?.cancel());
    super.dispose();
  }

  Future<void> _lookNearby({bool ask = true}) async {
    if (_searchingNearby) {
      return;
    }
    _searchingNearby = ask;
    final state = await _lamps.bluetooth(ask: ask);
    if (!mounted) {
      return;
    }
    setState(() {
      _bluetooth = state;
      _askedNearby = _askedNearby || ask || state == BleState.ready;
      _searchingNearby = state == BleState.ready;
      _nearby.clear();
    });
    if (state != BleState.ready) {
      return;
    }
    await _nearbySearch?.cancel();
    _nearbySearch = _lamps.findNearby().listen(
          (lamp) => setState(() {
            final at = _nearby.indexWhere(lamp.isSame);
            if (at < 0) {
              _nearby.add(lamp);
            } else {
              _nearby[at] = lamp;
            }
          }),
          onError: (Object error, StackTrace stack) =>
              noteProblem('Lamps, Bluetooth', error, stack),
          onDone: () => setState(() => _searchingNearby = false),
        );
  }

  /// Phones stumble over connecting while they search.
  Future<void> _stopLookingNearby() async {
    final search = _nearbySearch;
    _nearbySearch = null;
    await search?.cancel();
    if (mounted) {
      setState(() => _searchingNearby = false);
    }
  }

  void _look() {
    unawaited(_search?.cancel());
    _found.clear();
    _searching = true;
    _search = _lamps.find().listen(
          (lamp) => setState(() => _found.add(lamp)),
          onError: (Object _) {},
          onDone: () => setState(() => _searching = false),
        );
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Does [work] with [lamp], its row showing that it is at it.
  Future<void> _with(Lamp lamp, Future<void> Function() work) async {
    if (!_busy.add(lamp.id)) {
      return;
    }
    setState(() {});
    try {
      await work();
    } on BluetoothClosed catch (error) {
      if (mounted) {
        _say(describeBluetooth(context.l10n, error.state));
      }
    } on Object catch (error, stack) {
      noteProblem('Lamps, ${lamp.brand.label}', error, stack);
      if (mounted) {
        _say(context.l10n.otherLampsSilent(lamp.name));
      }
    } finally {
      _busy.remove(lamp.id);
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _blink(Lamp lamp) => _with(lamp, () async {
        if (lamp.isBluetooth) {
          await _stopLookingNearby();
        }
        try {
          await _lamps.blink(lamp);
        } on LampRefused {
          // Its key is gone, with a new phone or a reset: once more.
          if (mounted && await _letIn(lamp) != null) {
            await _lamps.blink(lamp);
          }
        }
      });

  /// Shows what the user has to do for [lamp] to take commands; null when
  /// they gave up.
  Future<Lamp?> _letIn(Lamp lamp) => showDialog<Lamp>(
        context: context,
        builder: (_) => switch (lamp.brand) {
          LampBrand.nanoleaf => _HoldDialog(lamps: _lamps, lamp: lamp),
          LampBrand.hueBluetooth => _JoinDialog(lamps: _lamps, lamp: lamp),
          _ => _KeyDialog(lamps: _lamps, lamp: lamp),
        },
      );

  Future<void> _add(Lamp lamp) => _with(lamp, () async {
        final playback = AppScope.of(context).playback;
        Lamp? added;
        if (lamp.isBluetooth) {
          await _stopLookingNearby();
          added = mounted ? await _letIn(lamp) : null;
        } else if (lamp.brand == LampBrand.nanoleaf) {
          added = await _letIn(lamp);
        } else {
          try {
            added = await _lamps.add(lamp);
          } on LampRefused {
            added = mounted ? await _letIn(lamp) : null;
          }
        }
        if (added == null) {
          return;
        }
        // With nothing else to play on, the effects play here.
        if (playback.selectedTarget == null) {
          unawaited(playback.changeTarget(PlaybackController.lampsKey));
        }
        if (!mounted) {
          return;
        }
        setState(() {
          _found.removeWhere(lamp.isSame);
          _nearby.removeWhere(lamp.isSame);
        });
        if (added.isBluetooth) {
          // The one that answers: seen to work before anything else.
          unawaited(_blink(added));
        }
        await _edit(added);
      });

  Future<void> _edit(Lamp lamp) => showDialog<void>(
        context: context,
        builder: (_) => _LampDialog(lamps: _lamps, lamp: lamp),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.otherLamps)),
      body: ListenableBuilder(
        listenable: Listenable.merge([scope.preferences, scope.playback]),
        builder: (context, _) {
          final mine = _lamps.lamps;
          final rooms = {for (final g in scope.playback.groups) g.id: g.name};
          return ListView(
            padding: context.pageInsets(),
            children: [
              const FeatureBanner('otherLamps'),
              Text(l10n.otherLampsAbout, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 20),
              if (mine.isNotEmpty) ...[
                Semantics(
                  header: true,
                  child: Text(l10n.otherLampsMine,
                      style: theme.textTheme.titleMedium),
                ),
                const SizedBox(height: 4),
                for (final lamp in mine)
                  Card(
                    child: ListTile(
                      leading: Icon(_iconOf(lamp)),
                      title: Text(lamp.name),
                      subtitle: Text([
                        lamp.brand.label,
                        if (rooms[lamp.room] case final room?) room,
                      ].join(' · ')),
                      trailing: _BlinkButton(
                        busy: _busy.contains(lamp.id),
                        onPressed:
                            _lamps.isPlaying(lamp) ? null : () => _blink(lamp),
                      ),
                      onTap: () => _edit(lamp),
                    ),
                  ),
                const SizedBox(height: 20),
              ],
              ..._hueNearby(context),
              _FoundTitle(
                l10n.otherLampsFound,
                onSearch: _searching ? null : () => setState(_look),
              ),
              for (final lamp in _found) _foundCard(lamp),
              if (_searching)
                _Searching(l10n.otherLampsSearching)
              else if (_found.isEmpty)
                _Note(l10n.otherLampsNone),
            ],
          );
        },
      ),
    );
  }

  /// The Hue lamps with Bluetooth, on a phone that has it.
  List<Widget> _hueNearby(BuildContext context) {
    final l10n = context.l10n;
    final state = _bluetooth;
    if (state == null || state == BleState.missing && !_askedNearby) {
      return const [];
    }
    final ready = state == BleState.ready;
    return [
      _FoundTitle(
        l10n.hueBluetooth,
        onSearch:
            ready && _askedNearby && !_searchingNearby ? _lookNearby : null,
      ),
      for (final lamp in _nearby) _foundCard(lamp),
      if (_searchingNearby)
        _Searching(l10n.hueBluetoothSearching)
      else ...[
        if (!_askedNearby)
          _Note(l10n.hueBluetoothAbout)
        else if (!ready || _nearby.isEmpty)
          _Note(describeBluetooth(l10n, state)),
        if (!ready && state != BleState.missing || !_askedNearby)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _lookNearby,
                  icon: const Icon(Icons.bluetooth_searching),
                  label: Text(l10n.hueBluetoothSearch),
                ),
                if (_askedNearby && state != BleState.off)
                  OutlinedButton(
                    onPressed: () => unawaited(_lamps.openSettings(state)),
                    child: Text(l10n.phoneSettings),
                  ),
              ],
            ),
          ),
      ],
      const SizedBox(height: 20),
    ];
  }

  Widget _foundCard(Lamp lamp) => Card(
        child: ListTile(
          leading: Icon(_iconOf(lamp)),
          title: Text(lamp.name),
          subtitle: Text(lamp.brand.label),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Panels, and what is paired, do nothing before they are
              // joined.
              if (lamp.brand != LampBrand.nanoleaf && !lamp.isBluetooth)
                _BlinkButton(
                  busy: _busy.contains(lamp.id),
                  onPressed: () => _blink(lamp),
                ),
              _AddButton(
                onPressed: _busy.contains(lamp.id) ? null : () => _add(lamp),
              ),
            ],
          ),
        ),
      );

  static IconData _iconOf(Lamp lamp) => switch (lamp.brand) {
        LampBrand.nanoleaf => Icons.hexagon_outlined,
        _ => Icons.lightbulb_outline,
      };
}

/// The title over the lamps found, with a button to search again when there
/// is something to it.
class _FoundTitle extends StatelessWidget {
  const _FoundTitle(this.title, {required this.onSearch});

  final String title;
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        // As tall with the button as without.
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child:
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            if (onSearch != null)
              IconButton(
                tooltip: context.l10n.searchAgain,
                onPressed: onSearch,
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
      );
}

class _Searching extends StatelessWidget {
  const _Searching(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(text,
        style: theme.textTheme.bodyMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant));
  }
}

/// A plus alone where the letters are large: the word would leave no room
/// for the lamp's name.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final add = context.l10n.add;
    return MediaQuery.textScalerOf(context).scale(10) > 13
        ? IconButton.filledTonal(
            tooltip: add,
            onPressed: onPressed,
            icon: const Icon(Icons.add),
          )
        : FilledButton.tonal(onPressed: onPressed, child: Text(add));
  }
}

class _BlinkButton extends StatelessWidget {
  const _BlinkButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => busy
      ? const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        )
      : IconButton(
          tooltip: context.l10n.otherLampsBlink,
          onPressed: onPressed,
          icon: const Icon(Icons.flare),
        );
}

/// Waits for the user to hold the panels' power button.
class _HoldDialog extends StatefulWidget {
  const _HoldDialog({required this.lamps, required this.lamp});

  final LampsController lamps;
  final Lamp lamp;

  @override
  State<_HoldDialog> createState() => _HoldDialogState();
}

class _HoldDialogState extends State<_HoldDialog> {
  /// Asked every other second, for a minute.
  static const _tries = 30;
  var _tried = 0;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    unawaited(_try());
  }

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  Future<void> _try() async {
    Lamp? added;
    try {
      added = await widget.lamps.add(widget.lamp, cancelled: () => !mounted);
    } on LampRefused {
      // Not held yet.
    } on LampSilent {
      // Perhaps a packet lost: once more.
    } on Object catch (error, stack) {
      noteProblem('Lamps, Nanoleaf', error, stack);
    }
    if (!mounted) {
      return;
    }
    if (added != null) {
      Navigator.of(context).pop(added);
      return;
    }
    setState(() => _tried++);
    if (_tried < _tries) {
      _next = Timer(const Duration(seconds: 2), _try);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final over = _tried >= _tries;
    return AlertDialog(
      title: Text(l10n.otherLampsConnect(widget.lamp.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.touch_app_outlined, size: 56),
          const SizedBox(height: 16),
          Text(over ? l10n.otherLampsHoldFailed : l10n.otherLampsHold),
          if (!over) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: 1 - _tried / _tries),
          ],
        ],
      ),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        if (over)
          FilledButton(
            onPressed: () {
              setState(() => _tried = 0);
              unawaited(_try());
            },
            child: Text(l10n.retry),
          ),
      ],
    );
  }
}

/// Pairs the phone with a Hue lamp over Bluetooth, and says what to do when
/// the lamp does not let it in.
class _JoinDialog extends StatefulWidget {
  const _JoinDialog({required this.lamps, required this.lamp});

  final LampsController lamps;
  final Lamp lamp;

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  /// Null while it is at it.
  List<String>? _wrong;
  var _begun = false;

  /// Closed, by the user or by itself.
  var _over = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_begun) {
      _begun = true;
      unawaited(_join());
    }
  }

  Future<void> _join() async {
    final l10n = context.l10n;
    final name = widget.lamp.name;
    List<String> wrong;
    try {
      final added = await widget.lamps.add(widget.lamp, cancelled: () => _over);
      if (mounted && !_over) {
        Navigator.of(context).pop(added);
      }
      return;
    } on LampRefused {
      wrong = [l10n.hueBluetoothFailed, l10n.hueBluetoothForget];
    } on BluetoothClosed catch (error) {
      wrong = [describeBluetooth(l10n, error.state)];
    } on NotALamp {
      wrong = [l10n.hueBluetoothPlug(name)];
    } on Object catch (error, stack) {
      if (error is! LampSilent) {
        noteProblem('Lamps, Hue Bluetooth', error, stack);
      }
      wrong = [l10n.otherLampsSilent(name)];
    }
    if (mounted) {
      setState(() => _wrong = wrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wrong = _wrong;
    return PopScope(
      onPopInvokedWithResult: (popped, _) => _over = _over || popped,
      child: AlertDialog(
        title: Text(l10n.otherLampsConnect(widget.lamp.name)),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wrong == null) ...[
              Text(l10n.hueBluetoothJoining),
              const SizedBox(height: 20),
              const LinearProgressIndicator(),
            ] else
              for (final (i, line) in wrong.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                Text(line),
              ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          if (wrong != null)
            FilledButton(
              onPressed: () {
                setState(() => _wrong = null);
                unawaited(_join());
              },
              child: Text(l10n.retry),
            ),
        ],
      ),
    );
  }
}

/// Asks for the key of a WiZ lamp that only takes signed commands.
class _KeyDialog extends StatefulWidget {
  const _KeyDialog({required this.lamps, required this.lamp});

  final LampsController lamps;
  final Lamp lamp;

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _key = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _use() async {
    final l10n = context.l10n;
    final key = _key.text.trim();
    if (Wiz.bytesOfKey(key) == null) {
      setState(() => _error = l10n.otherLampsKeyWrong);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final added = await widget.lamps.add(widget.lamp, key: key);
      if (mounted) {
        Navigator.of(context).pop(added);
      }
      return;
    } on LampRefused {
      error = l10n.otherLampsKeyWrong;
    } on Object {
      error = l10n.otherLampsSilent(widget.lamp.name);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.otherLampsKeyTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.otherLampsKeyAbout),
          const SizedBox(height: 16),
          TextField(
            controller: _key,
            enabled: !_busy,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _use(),
            decoration: InputDecoration(
              labelText: l10n.otherLampsKey,
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _use,
          child: Text(l10n.add),
        ),
      ],
    );
  }
}

/// The name of a lamp and the room it plays with; takes it away too.
class _LampDialog extends StatefulWidget {
  const _LampDialog({required this.lamps, required this.lamp});

  final LampsController lamps;
  final Lamp lamp;

  @override
  State<_LampDialog> createState() => _LampDialogState();
}

class _LampDialogState extends State<_LampDialog> {
  late final _name = TextEditingController(text: widget.lamp.name);
  late String? _room = widget.lamp.room;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    final lamps = widget.lamps;
    if (name.isNotEmpty) {
      await lamps.rename(widget.lamp, name);
    }
    if (lamps.byId(widget.lamp.id) case final lamp?) {
      await lamps.setRoom(lamp, _room);
    }
    if (mounted) {
      navigator.pop();
    }
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    await widget.lamps.remove(widget.lamp);
    if (mounted) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rooms = AppScope.of(context).playback.groups;
    // A room taken off the bridge since is as good as none.
    final room = rooms.any((g) => g.id == _room) ? _room : null;
    return AlertDialog(
      title: Text(widget.lamp.brand.label),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          TextField(
            controller: _name,
            maxLength: 32,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.name),
          ),
          if (rooms.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: room,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.otherLampsRoom),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(l10n.otherLampsNoRoom,
                      overflow: TextOverflow.ellipsis),
                ),
                for (final group in rooms)
                  DropdownMenuItem(
                    value: group.id,
                    child: Text(group.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => _room = value,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _remove,
          style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error),
          child: Text(l10n.remove),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
