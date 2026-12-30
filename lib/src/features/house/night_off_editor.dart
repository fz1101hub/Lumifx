import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_models.dart';
import '../../core/hue/hue_reminders.dart';
import '../common/app_text.dart';
import '../common/layout.dart';

/// The night switch-off: which rooms, at what time, how slowly.
class NightOffEditor extends StatefulWidget {
  const NightOffEditor({this.current, super.key});

  /// The one set before, replaced on saving.
  final HueNightOff? current;

  @override
  State<NightOffEditor> createState() => _NightOffEditorState();
}

class _NightOffEditorState extends State<NightOffEditor> {
  late final _rooms = <String>{...?widget.current?.groupIds};
  late TimeOfDay _time = TimeOfDay(
    hour: widget.current?.hour ?? 1,
    minute: widget.current?.minute ?? 0,
  );
  late int _fade =
      HueNightOffDraft.fadeChoices.contains(widget.current?.fadeMinutes)
          ? widget.current!.fadeMinutes
          : 5;
  bool _saving = false;

  Future<void> _save() async {
    final l10n = context.l10n;
    final client = AppScope.of(context).bridge.client;
    if (client == null || _rooms.isEmpty) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await client.setNightOff(
        HueNightOffDraft(
          groupIds: _rooms.toList(),
          hour: _time.hour,
          minute: _time.minute,
          fadeMinutes: _fade,
        ),
        replacing: widget.current,
      );
      navigator.pop(true);
    } on Object catch (error) {
      messenger.showSnackBar(SnackBar(
        content: Text(l10n.couldNotSaveRoutine(describeError(l10n, error))),
      ));
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final groups = [
      for (final group
          in AppScope.of(context).bridge.home?.groups ?? const <HueGroup>[])
        if (group.idV1 != null && group.lightIds.isNotEmpty) group,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nightOff),
        actions: [
          BarButton(
            label: l10n.save,
            onPressed: _saving || _rooms.isEmpty ? null : _save,
          ),
        ],
      ),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          Text(l10n.nightOffDescription, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Text(l10n.nightOffRooms, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final group in groups)
                FilterChip(
                  label: Text(group.name),
                  selected: _rooms.contains(group.idV1),
                  onSelected: (on) => setState(() {
                    if (on && _rooms.length < HueNightOffDraft.maxRooms) {
                      _rooms.add(group.idV1!);
                    } else {
                      _rooms.remove(group.idV1);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TimeTile(
            icon: Icons.nights_stay_outlined,
            title: l10n.nightOffAt,
            time: _time,
            onTap: () async {
              final picked =
                  await showTimePicker(context: context, initialTime: _time);
              if (picked != null) {
                setState(() => _time = picked);
              }
            },
          ),
          Text(l10n.nightOffFade, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final minutes in HueNightOffDraft.fadeChoices)
                ChoiceChip(
                  label: Text(l10n.sleepTimerMinutes(minutes)),
                  selected: _fade == minutes,
                  onSelected: (_) => setState(() => _fade = minutes),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
