import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_house.dart';
import '../../core/hue/hue_models.dart';
import '../../core/hue/hue_reminders.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import 'night_off_editor.dart';

/// Routines for the house that the bridge runs by itself: whites that
/// follow the day and the night switch-off; and, to be deleted, what
/// earlier versions of LumiFX left there.
class HouseScreen extends StatefulWidget {
  const HouseScreen({super.key});

  @override
  State<HouseScreen> createState() => _HouseScreenState();
}

class _HouseScreenState extends State<HouseScreen> {
  List<HueNaturalLight>? _natural;
  List<HueLeftover> _leftovers = const [];
  HueNightOff? _nightOff;
  bool _loading = false;

  /// The bridge did not answer something: the lists may be incomplete.
  bool _incomplete = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_natural == null && !_loading) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final scope = AppScope.of(context);
    final client = scope.bridge.client;
    if (client == null) {
      return;
    }
    setState(() => _loading = true);
    final ids = scope.preferences.naturalLightIds;
    var failed = false;
    Future<List<T>> list<T>(Future<List<T>> answer) =>
        answer.catchError((Object _) {
          failed = true;
          return <T>[];
        });
    final results = await Future.wait<Object>([
      list(client.fetchLeftovers()),
      list(client.fetchNaturalLights(ids)),
      list(client
          .fetchNightOff()
          .then((off) => <HueNightOff>[if (off != null) off])),
    ]);
    if (!mounted) {
      return;
    }
    setState(() {
      _leftovers = results[0] as List<HueLeftover>;
      _natural = results[1] as List<HueNaturalLight>;
      _nightOff = (results[2] as List<HueNightOff>).firstOrNull;
      _incomplete = failed;
      _loading = false;
    });
  }

  Future<void> _run(Future<void> Function() command) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await command();
    } on Object catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(l10n.couldNotUpdateRoutine(describeError(l10n, error))),
        ));
    }
    await _load();
  }

  static String _kindName(AppLocalizations l10n, HueLeftoverKind kind) =>
      switch (kind) {
        HueLeftoverKind.awayMode => l10n.awayMode,
        HueLeftoverKind.nightPath => l10n.nightPath,
        HueLeftoverKind.lightReminder => l10n.lightReminders,
      };

  Future<bool> _confirmDelete(String name) async {
    final l10n = context.l10n;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.deleteRoutineQuestion(name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _newNaturalLight() async {
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    final client = scope.bridge.client;
    final home = scope.bridge.home;
    if (client == null || home == null) {
      return;
    }
    final group = await showDialog<HueGroup>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.houseChooseRoom),
        children: [
          for (final group in home.groups)
            if (group.lightIds.isNotEmpty)
              SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(group),
                child: Text(group.name),
              ),
        ],
      ),
    );
    if (group == null || !mounted) {
      return;
    }
    await _run(() async {
      final id = await client.createNaturalLight(
        name: l10n.naturalLightName(group.name),
        group: group,
        lights: home.lights.values.toList(),
        slotNames: [
          l10n.naturalLightMorning,
          l10n.naturalLightDay,
          l10n.naturalLightAfternoon,
          l10n.naturalLightEvening,
          l10n.naturalLightNight,
        ],
      );
      await scope.preferences.addNaturalLight(id);
      await client.setSmartSceneActive(id, active: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final client = scope.bridge.client;
    final groups = {
      for (final group in scope.bridge.home?.groups ?? const <HueGroup>[]) ...{
        group.id: group.name,
        if (group.idV1 case final v1?) v1: group.name
      },
    };
    final localizations = MaterialLocalizations.of(context);
    final h24 = MediaQuery.alwaysUse24HourFormatOf(context);
    String time(int hour, int minute) =>
        localizations.formatTimeOfDay(TimeOfDay(hour: hour, minute: minute),
            alwaysUse24HourFormat: h24);
    Widget header(IconData icon, String title, String description) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium)),
              ]),
              const SizedBox(height: 4),
              Text(description, style: theme.textTheme.bodySmall),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.house)),
      body: client == null
          ? Center(child: Text(l10n.noBridgeConnected))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: context.pageInsets(),
                children: [
                  if (_loading && _natural == null)
                    const LinearProgressIndicator(),
                  if (_incomplete)
                    Card(
                      color: theme.colorScheme.errorContainer,
                      child: ButtonTile(
                        leading: const Icon(Icons.cloud_off_outlined),
                        title: Text(l10n.houseIncomplete),
                        button: TextButton(
                          onPressed: _loading ? null : _load,
                          child: Text(l10n.retry),
                        ),
                      ),
                    ),
                  if (_leftovers.isNotEmpty)
                    header(Icons.history, l10n.houseLeftovers,
                        l10n.houseLeftoversDescription),
                  for (final leftover in _leftovers)
                    Card(
                      child: ButtonTile(
                        title: Text(leftover.name.isEmpty
                            ? _kindName(l10n, leftover.kind)
                            : leftover.name),
                        subtitle: leftover.name.isEmpty ||
                                leftover.name == _kindName(l10n, leftover.kind)
                            ? null
                            : Text(_kindName(l10n, leftover.kind)),
                        button: IconButton(
                          tooltip: l10n.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await _confirmDelete(leftover.name.isEmpty
                                ? _kindName(l10n, leftover.kind)
                                : leftover.name)) {
                              await _run(() => client.deleteLeftover(leftover));
                            }
                          },
                        ),
                      ),
                    ),
                  header(Icons.wb_twilight, l10n.naturalLight,
                      l10n.naturalLightDescription),
                  for (final light in _natural ?? const <HueNaturalLight>[])
                    Card(
                      child: SwitchListTile(
                        title: Text(groups[light.groupId] ?? light.name),
                        subtitle: Text(light.active
                            ? l10n.naturalLightOn
                            : l10n.naturalLightOff),
                        value: light.active,
                        onChanged: (on) =>
                            _run(() => client.setNaturalLightActive(light, on)),
                        secondary: IconButton(
                          tooltip: l10n.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await _confirmDelete(light.name)) {
                              await _run(() async {
                                await client.deleteNaturalLight(light);
                                await scope.preferences
                                    .removeNaturalLight(light.id);
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: _newNaturalLight,
                      icon: const Icon(Icons.add),
                      label: Text(l10n.naturalLightNew),
                    ),
                  ),
                  header(Icons.nights_stay_outlined, l10n.nightOff,
                      l10n.nightOffDescription),
                  if (_nightOff case final off?)
                    Card(
                      child: SwitchListTile(
                        title: Text(l10n.nightOff),
                        subtitle: Text(l10n.nightOffSummary(
                          [for (final g in off.groupIds) groups[g] ?? g]
                              .join(', '),
                          time(off.hour, off.minute),
                          off.fadeMinutes,
                        )),
                        value: off.enabled,
                        onChanged: (on) => _run(() =>
                            client.setSchedulesEnabled(off.scheduleIds, on)),
                        secondary: IconButton(
                          tooltip: l10n.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await _confirmDelete(l10n.nightOff)) {
                              await _run(() =>
                                  client.deleteSchedules(off.scheduleIds));
                            }
                          },
                        ),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () async {
                        final saved = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                              builder: (_) =>
                                  NightOffEditor(current: _nightOff)),
                        );
                        if (saved == true) {
                          await _load();
                        }
                      },
                      icon: Icon(_nightOff == null ? Icons.add : Icons.edit),
                      label: Text(l10n.nightOffSet),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
