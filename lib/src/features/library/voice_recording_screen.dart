import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../../core/problems.dart';
import '../../core/speech/voice_recordings.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/read_along.dart';
import 'effect_library.dart';
import 'scene_editor.dart';

/// How many of a story's lines have a recording.
extension RecordedLines on VoiceRecordings {
  int countOf(String storyId, List<(int, String)> lines) =>
      lines.where((line) => pathOf(storyId, line.$1) != null).length;
}

/// Records the lines of a story, the app's or the user's own, in the voice
/// of the family: when the story plays, each recorded line is heard as the
/// lights reach it.
class VoiceRecordingScreen extends StatefulWidget {
  const VoiceRecordingScreen({
    required this.storyId,
    required this.lines,
    super.key,
  });

  final String storyId;

  /// What is told in one breath, and the second it comes at: a sentence
  /// with lights of its own is a line of its own (see [spokenLinesOf]).
  final List<(int, String)> lines;

  /// The lines to record of [effect]; empty when it is not a story to
  /// find again (a game, a timer, one made for one evening).
  static List<(int, String)> linesOf(
    LightingEffect effect,
    AppLocalizations l10n,
    EffectLibrary library,
  ) =>
      effect.kind != EffectKind.story || effect.isGenerated
          ? const []
          : spokenLinesOf(effect, narrationOf(effect, l10n, library));

  /// The longest a line may be.
  static const maxLength = Duration(seconds: VoiceRecordings.longest);

  @override
  State<VoiceRecordingScreen> createState() => _VoiceRecordingScreenState();
}

class _VoiceRecordingScreenState extends State<VoiceRecordingScreen> {
  late VoiceRecordings _voices;
  late VoiceRecorder _recorder;
  late VoicePlayer _player;
  int? _recording;
  Timer? _limit;
  final _cards = <int, GlobalKey>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _voices = scope.voices ?? NoVoiceRecordings();
    _recorder = scope.voiceRecorder;
    _player = scope.voicePlayer;
  }

  @override
  void dispose() {
    _limit?.cancel();
    // What was being said is kept.
    unawaited(_stop());
    unawaited(_player.stop());
    super.dispose();
  }

  /// A tap on "Record" is being answered: another one does nothing.
  bool _starting = false;

  Future<void> _start(int at) async {
    if (_starting || _recording == at) {
      return;
    }
    _starting = true;
    try {
      await _record(at);
    } finally {
      _starting = false;
    }
  }

  Future<void> _record(int at) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (_recording != null) {
      await _stop();
    }
    await _player.stop();
    if (!await _recorder.requestPermission()) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.recordingDenied)));
      return;
    }
    try {
      final path = await _voices.newPath(widget.storyId, at);
      await _recorder.start(path);
      if (!mounted) {
        await _recorder.stop();
        return;
      }
      setState(() => _recording = at);
      _limit?.cancel();
      _limit = Timer(VoiceRecordingScreen.maxLength, () => unawaited(_stop()));
    } on Object catch (error) {
      noteProblem('Recording', error);
      messenger.showSnackBar(SnackBar(content: Text(l10n.recordingDenied)));
    }
  }

  Future<void> _stop() async {
    final at = _recording;
    _limit?.cancel();
    _limit = null;
    if (at == null) {
      return;
    }
    try {
      await _recorder.stop();
    } on Object catch (error) {
      noteProblem('Recording', error);
    }
    _voices.saved(widget.storyId, at);
    if (mounted) {
      setState(() => _recording = null);
    }
  }

  /// Straight on with the line after: a story is read in one go.
  Future<void> _next(int at) async {
    await _start(at);
    final card = _cards[at]?.currentContext;
    if (card != null && card.mounted) {
      await Scrollable.ensureVisible(card,
          alignment: 0.3, duration: const Duration(milliseconds: 250));
    }
  }

  Future<void> _deleteAll() async {
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.recordingsDeleteAll),
        content: Text(l10n.recordingsDeleteAllText),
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
    if (sure ?? false) {
      await _player.stop();
      await _voices.deleteStory(widget.storyId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lines = widget.lines;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recordVoices),
        actions: [
          ListenableBuilder(
            listenable: _voices,
            builder: (context, _) => IconButton(
              tooltip: l10n.recordingsDeleteAll,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _recording == null && _voices.hasAny(widget.storyId)
                  ? _deleteAll
                  : null,
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _voices,
        builder: (context, _) => ListView(
          padding: context.pageInsets(),
          children: [
            Text(l10n.recordVoicesDescription,
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (lines.isEmpty)
              Text(l10n.recordingNoWords)
            else
              Text(
                l10n.recordedLines(
                    _voices.countOf(widget.storyId, lines), lines.length),
                style: theme.textTheme.titleSmall,
              ),
            const SizedBox(height: 8),
            for (final (index, (at, words)) in lines.indexed)
              Builder(builder: (context) {
                final path = _voices.pathOf(widget.storyId, at);
                final recording = _recording == at;
                return Card(
                  key: _cards[at] ??= GlobalKey(),
                  color: recording ? theme.colorScheme.errorContainer : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              formatClock(Duration(seconds: at)),
                              style: theme.textTheme.labelMedium,
                            ),
                            if (path != null && !recording) ...[
                              const SizedBox(width: 12),
                              Icon(Icons.check_circle,
                                  size: 16, color: theme.colorScheme.primary),
                              const SizedBox(width: 4),
                              Text(l10n.recorded,
                                  style: theme.textTheme.labelMedium),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(words, style: theme.textTheme.titleMedium),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            children: [
                              if (recording) ...[
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: theme.colorScheme.error,
                                    foregroundColor: theme.colorScheme.onError,
                                  ),
                                  onPressed: _stop,
                                  icon: const Icon(Icons.stop),
                                  label: Text(l10n.stopRecording),
                                ),
                                if (index + 1 < lines.length)
                                  FilledButton.tonalIcon(
                                    onPressed: () => _next(lines[index + 1].$1),
                                    icon: const Icon(Icons.skip_next),
                                    label: Text(l10n.recordingNextLine),
                                  ),
                              ] else ...[
                                if (path != null) ...[
                                  IconButton(
                                    tooltip: l10n.playRecording,
                                    icon: const Icon(Icons.play_arrow),
                                    onPressed: () => _player.play(path),
                                  ),
                                  IconButton(
                                    tooltip: l10n.deleteRecording,
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _voices.delete(widget.storyId, at),
                                  ),
                                ],
                                FilledButton.tonalIcon(
                                  onPressed: () => _start(at),
                                  icon: const Icon(Icons.mic),
                                  label: Text(l10n.recordLine),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
