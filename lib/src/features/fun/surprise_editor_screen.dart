import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/photos/photo_picker.dart';
import '../../core/problems.dart';
import '../../core/speech/voice_recordings.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/look.dart';
import '../kids/kids_mode.dart';
import 'surprise_reveal.dart';
import 'surprises.dart';

/// Where a grown-up puts words, photos and voices behind the days of a
/// calendar.
class SurpriseEditorScreen extends StatelessWidget {
  const SurpriseEditorScreen({
    required this.calendar,
    required this.days,
    required this.dayName,
    this.maxDays,
    super.key,
  });

  /// [SurpriseCalendar.adventId], or the id of a countdown.
  final String calendar;

  /// The days to prepare, in order, with [maxDays] chosen or on its own.
  final List<int> Function(int chosen) days;
  final String Function(AppLocalizations l10n, int day) dayName;

  /// How many days there can be, when the grown-up chooses.
  final int? maxDays;

  /// Asks for a grown-up first, so that the surprises stay surprises.
  static Future<void> open(
      BuildContext context, SurpriseEditorScreen screen) async {
    final navigator = Navigator.of(context);
    if (await GrownUpGate.ask(context, title: context.l10n.surprisesPrepare)) {
      await navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.surprisesDelete),
        content: Text(l10n.surprisesDeleteText),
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
    );
    if (sure == true) {
      await scope.preferences.deleteSurprises(calendar);
      await scope.voices?.deleteStory(SurpriseCalendar.filesOf(calendar));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final preferences = scope.preferences;
    return ListenableBuilder(
      listenable: Listenable.merge([preferences, scope.voices]),
      builder: (context, _) {
        final surprises = preferences.surprisesOf(calendar);
        final chosen = (surprises ?? const SurpriseCalendar()).days;
        final choices = [
          for (final days in SurpriseCalendar.dayChoices)
            if (maxDays case final max? when days <= max) days,
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.surprisesPrepare),
            actions: [
              if (surprises != null && surprises.notes.isNotEmpty)
                IconButton(
                  tooltip: l10n.surprisesDelete,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: () => _deleteAll(context),
                ),
            ],
          ),
          body: ListView(
            padding: context.pageInsets(top: 8),
            children: [
              Text(l10n.surprisesDescription,
                  style: theme.textTheme.bodyMedium),
              if (choices.length > 1) ...[
                const SizedBox(height: 16),
                Text(l10n.surpriseHowMany, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final days in choices)
                      ChoiceChip(
                        label: Text('$days'),
                        selected: chosen == days,
                        onSelected: (_) =>
                            preferences.setSurpriseDays(calendar, days),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              for (final day in days(chosen))
                _DayCard(
                  name: dayName(l10n, day),
                  hidden: hiddenBehind(scope, calendar, day),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _SurpriseDayScreen(
                        calendar: calendar,
                        day: day,
                        name: dayName(l10n, day),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard(
      {required this.name, required this.hidden, required this.onTap});

  final String name;
  final Hidden? hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hidden = this.hidden;
    return Card(
      child: ListTile(
        minVerticalPadding: 12,
        title: Text(name),
        subtitle: Text(
          hidden == null
              ? l10n.surpriseNothing
              : [
                  if (hidden.words.isNotEmpty) hidden.words,
                  if (hidden.photo != null) l10n.surprisePhoto,
                  if (hidden.voice != null) l10n.surpriseVoice,
                ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          hidden == null ? Icons.add : Icons.card_giftcard,
          color: hidden == null ? null : Look.lamp,
        ),
        onTap: onTap,
      ),
    );
  }
}

/// What is behind one day: words, a photo, a voice.
class _SurpriseDayScreen extends StatefulWidget {
  const _SurpriseDayScreen({
    required this.calendar,
    required this.day,
    required this.name,
  });

  final String calendar;
  final int day;
  final String name;

  @override
  State<_SurpriseDayScreen> createState() => _SurpriseDayScreenState();
}

class _SurpriseDayScreenState extends State<_SurpriseDayScreen> {
  final _words = TextEditingController();
  late AppScope _scope;
  var _ready = false;
  var _recording = false;
  var _busy = false;
  Timer? _limit;

  String get _files => SurpriseCalendar.filesOf(widget.calendar);
  VoiceRecordings get _voices => _scope.voices ?? NoVoiceRecordings();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = AppScope.of(context);
    if (!_ready) {
      _ready = true;
      _words.text =
          _scope.preferences.surprisesOf(widget.calendar)?.notes[widget.day] ??
              '';
    }
  }

  @override
  void dispose() {
    _limit?.cancel();
    if (_recording) {
      unawaited(_scope.voiceRecorder.stop());
    }
    unawaited(_scope.voicePlayer.stop());
    _words.dispose();
    super.dispose();
  }

  /// Keeps the words, and that there is something here at all.
  Future<void> _keep() {
    final words = _words.text.trim();
    final something = words.isNotEmpty ||
        _voices.pathOf(_files, widget.day) != null ||
        _voices.photoOf(_files, widget.day) != null;
    final kept =
        _scope.preferences.surprisesOf(widget.calendar)?.notes[widget.day];
    final next = something ? words : null;
    return kept == next
        ? Future.value()
        : _scope.preferences.setSurpriseNote(widget.calendar, widget.day, next);
  }

  void _sorry(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick(PhotoSource source) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final photo = await _scope.photos.pick(source, side: 1280);
      if (photo != null) {
        await _voices.savePhoto(_files, widget.day, photo);
        await _keep();
      }
    } on Object catch (error) {
      noteProblem('Surprise photo', error);
      if (mounted) {
        _sorry(context.l10n.photoFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _record() async {
    if (_recording) {
      return _stop();
    }
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await _scope.voicePlayer.stop();
      if (!await _scope.voiceRecorder.requestPermission()) {
        if (mounted) {
          _sorry(context.l10n.recordingDenied);
        }
        return;
      }
      await _scope.voiceRecorder
          .start(await _voices.newPath(_files, widget.day));
      if (!mounted) {
        await _scope.voiceRecorder.stop();
        return;
      }
      _limit = Timer(const Duration(seconds: 2 * VoiceRecordings.longest),
          () => unawaited(_stop()));
      setState(() => _recording = true);
    } on Object catch (error) {
      noteProblem('Surprise recording', error);
      if (mounted) {
        _sorry(context.l10n.recordingDenied);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _stop() async {
    _limit?.cancel();
    if (!_recording) {
      return;
    }
    await _scope.voiceRecorder.stop();
    _recording = false;
    _voices.saved(_files, widget.day);
    await _keep();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 10),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleMedium),
          ),
        );
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) {
          unawaited(_recording ? _stop() : _keep());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: ListenableBuilder(
          listenable: _voices,
          builder: (context, _) {
            final photo = _voices.photoOf(_files, widget.day);
            final voice = _voices.pathOf(_files, widget.day);
            return ListView(
              padding: context.pageInsets(top: 8),
              children: [
                title(l10n.surpriseWords),
                TextField(
                  controller: _words,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: SurpriseCalendar.maxText,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.surpriseWordsHint,
                    // The title says it on screen.
                    semanticCounterText: '',
                  ),
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    unawaited(_keep());
                  },
                ),
                if (_scope.voices != null) ...[
                  title(l10n.surprisePhoto),
                  if (photo != null) ...[
                    Center(child: SurprisePhoto(photo)),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(l10n.choosePhoto),
                        onPressed:
                            _busy ? null : () => _pick(PhotoSource.gallery),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(l10n.takePhoto),
                        onPressed:
                            _busy ? null : () => _pick(PhotoSource.camera),
                      ),
                      if (photo != null)
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l10n.surprisePhotoRemove),
                          onPressed: () async {
                            await _voices.deletePhoto(_files, widget.day);
                            await _keep();
                          },
                        ),
                    ],
                  ),
                  title(l10n.surpriseVoice),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        style: _recording
                            ? FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.error,
                                foregroundColor: theme.colorScheme.onError,
                              )
                            : null,
                        icon: Icon(_recording ? Icons.stop : Icons.mic_none),
                        label: Text(_recording
                            ? l10n.stopRecording
                            : l10n.surpriseRecord),
                        onPressed: _record,
                      ),
                      if (voice != null && !_recording) ...[
                        OutlinedButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: Text(l10n.playRecording),
                          onPressed: () =>
                              unawaited(_scope.voicePlayer.play(voice)),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l10n.deleteRecording),
                          onPressed: () async {
                            await _scope.voicePlayer.stop();
                            await _voices.delete(_files, widget.day);
                            await _keep();
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
