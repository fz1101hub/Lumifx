import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/hue/hue_contact.dart';
import '../../core/hue/hue_models.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/limits.dart';
import 'door_rule.dart';
import 'door_watch.dart';

/// The doors and windows with a Hue contact sensor: which are open, a room
/// to light up as one opens, and a warning when one stays open.
class DoorsScreen extends StatefulWidget {
  const DoorsScreen({super.key});

  /// "Open since 14:05", or "Closed".
  static String stateOf(BuildContext context, HueContactSensor door) {
    final l10n = context.l10n;
    final since = door.since;
    return switch (door.isOpen) {
      null => l10n.doorUnknown,
      false => l10n.doorClosed,
      true when since == null => l10n.doorOpen,
      true => l10n.doorOpenSince(MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(since!),
              alwaysUse24HourFormat:
                  MediaQuery.alwaysUse24HourFormatOf(context))),
    };
  }

  @override
  State<DoorsScreen> createState() => _DoorsScreenState();
}

class _DoorsScreenState extends State<DoorsScreen> {
  DoorWatch? _doors;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_doors == null) {
      final doors = _doors = AppScope.of(context).doors;
      // It tells its listeners: not while this page is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) => doors?.look());
    }
  }

  @override
  void dispose() {
    final doors = _doors;
    WidgetsBinding.instance.addPostFrameCallback((_) => doors?.lookAway());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final doors = scope.doors;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.doors),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: doors?.refresh,
          ),
        ],
      ),
      body: doors == null || scope.bridge.client == null
          ? Center(child: Text(l10n.noBridgeConnected))
          : ListenableBuilder(
              listenable: Listenable.merge([doors, scope.preferences]),
              builder: (context, _) => ListView(
                padding: context.pageInsets(),
                children: [
                  Text(l10n.doorsDescription,
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  LimitsNote(l10n.doorsLimits),
                  const SizedBox(height: 16),
                  if (!doors.isKnown)
                    const LinearProgressIndicator()
                  else if (doors.doors.isEmpty)
                    Card(
                      color: theme.colorScheme.secondaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.sensors_off_outlined),
                        title: Text(l10n.doorsNone),
                      ),
                    ),
                  for (final door in doors.doors)
                    _DoorCard(
                      key: ValueKey(door.id),
                      door: door,
                      leftOpen: doors.isLeftOpen(door),
                    ),
                ],
              ),
            ),
    );
  }
}

class _DoorCard extends StatelessWidget {
  const _DoorCard({required this.door, required this.leftOpen, super.key});

  final HueContactSensor door;
  final bool leftOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final rule = scope.preferences.doorRules[door.id] ?? const DoorRule();
    final rooms = [
      for (final group in scope.bridge.home?.groups ?? const <HueGroup>[])
        if (group.groupedLightId != null && group.lightIds.isNotEmpty) group,
    ];
    void set({
      required String? welcome,
      required bool eveningsOnly,
      required Duration? warnAfter,
    }) =>
        scope.preferences.setDoorRule(
            door.id,
            DoorRule(
              welcome: welcome,
              eveningsOnly: eveningsOnly,
              warnAfter: warnAfter,
            ));
    String hour(int hour) => MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay(hour: hour, minute: 0),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    final open = door.isOpen ?? false;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                open ? Icons.meeting_room_outlined : Icons.sensor_door_outlined,
                color: leftOpen
                    ? theme.colorScheme.error
                    : open
                        ? theme.colorScheme.primary
                        : null,
              ),
              title: Text(door.name, style: theme.textTheme.titleMedium),
              subtitle: Text(DoorsScreen.stateOf(context, door)),
              trailing: leftOpen
                  ? TextButton(
                      onPressed: () => scope.doors?.hush(door),
                      child: Text(l10n.doorIKnow),
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              // A room no longer there is no longer in the list.
              initialValue:
                  rooms.any((r) => r.id == rule.welcome) ? rule.welcome : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.doorWelcome,
              ),
              items: [
                DropdownMenuItem(child: Text(l10n.doorWelcomeNone)),
                for (final room in rooms)
                  DropdownMenuItem(
                    value: room.id,
                    child: Text(room.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (room) => set(
                welcome: room,
                eveningsOnly: rule.eveningsOnly,
                warnAfter: rule.warnAfter,
              ),
            ),
            if (rule.welcome != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.doorEvenings(
                    hour(DoorRule.eveningFrom), hour(DoorRule.eveningTo))),
                value: rule.eveningsOnly,
                onChanged: (on) => set(
                  welcome: rule.welcome,
                  eveningsOnly: on,
                  warnAfter: rule.warnAfter,
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue:
                  DoorRule.warnChoices.contains(rule.warnAfter?.inMinutes)
                      ? rule.warnAfter?.inMinutes
                      : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.doorWarn,
              ),
              items: [
                DropdownMenuItem(child: Text(l10n.doorWarnNever)),
                for (final minutes in DoorRule.warnChoices)
                  DropdownMenuItem(
                    value: minutes,
                    child: Text(l10n.doorWarnAfter(minutes)),
                  ),
              ],
              onChanged: (minutes) => set(
                welcome: rule.welcome,
                eveningsOnly: rule.eveningsOnly,
                warnAfter: minutes == null ? null : Duration(minutes: minutes),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
