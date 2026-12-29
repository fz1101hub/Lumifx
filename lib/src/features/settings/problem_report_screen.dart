import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../../core/hue/hue_health.dart';
import '../../core/problems.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/playback_controller.dart';
import 'privacy_screen.dart';
import 'problem_report.dart';

/// Something does not work: a technical summary, shown whole before the
/// user decides whether to send it, and to whom.
class ProblemReportScreen extends StatefulWidget {
  const ProblemReportScreen({super.key});

  @override
  State<ProblemReportScreen> createState() => _ProblemReportScreenState();
}

class _ProblemReportScreenState extends State<ProblemReportScreen> {
  final _words = TextEditingController();
  HueHealthReport? _health;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_asked) {
      _asked = true;
      unawaited(_askBridge());
    }
  }

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _askBridge() async {
    final bridge = AppScope.of(context).bridge;
    final client = bridge.client;
    if (client == null || !bridge.isConnected) {
      return;
    }
    try {
      final health = await client.fetchHealth();
      if (mounted) {
        setState(() => _health = health);
      }
    } on Object catch (error) {
      noteProblem('Lamp check', error);
      if (mounted) {
        setState(() {});
      }
    }
  }

  String get _summary {
    final scope = AppScope.of(context);
    final bridge = scope.bridge;
    final playback = scope.playback;
    final preferences = scope.preferences;
    final idle = playback.status == PlaybackStatus.idle;
    return ProblemReport(
      system: '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      language: Localizations.localeOf(context).languageCode,
      bridge: bridge.status,
      bridgeProblem: bridge.problem,
      canStream: bridge.credentials?.clientKey != null,
      away: bridge.isAway,
      home: bridge.home,
      health: _health,
      otherLamps: scope.lamps?.accounts ?? const [],
      playing: idle ? null : playback.effect,
      streaming: playback.isStreaming,
      latency: playback.selectedTarget == null ? null : playback.latency,
      settings: {
        'sounds': preferences.soundOn,
        'sound delay': '${preferences.soundDelay.inMilliseconds} ms',
        'read aloud': preferences.readAloud,
        'soft flashes': preferences.softFlashes,
        'gentle start': preferences.gentleStart,
        'play with the screen off': preferences.keepPlayingScreenOff,
      },
      problems: problemLog.problems,
      now: problemLog.clock(),
    ).toString();
  }

  String get _text {
    final words = _words.text.trim();
    return words.isEmpty ? _summary : '$words\n\n$_summary';
  }

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.l10n.reportCopied;
    await Clipboard.setData(ClipboardData(text: _text));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final files = AppScope.of(context).files;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportProblem)),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          Text(l10n.reportIntro, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextField(
            controller: _words,
            minLines: 3,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.reportWords,
              helperText: l10n.reportWordsHint,
              helperMaxLines: 3,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.reportSummary, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              // Technical, for whoever mends the app: always in English,
              // and read from the left.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  _summary,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(fontFamily: 'monospace'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (files.isSupported) ...[
            FilledButton.icon(
              icon: const Icon(Icons.ios_share),
              label: Text(l10n.reportSend),
              onPressed: () => unawaited(files.share(_text)),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: Text(l10n.reportCopy),
            onPressed: _copy,
          ),
          const SizedBox(height: 16),
          Text(l10n.reportWhere, style: theme.textTheme.bodySmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()),
              ),
              child: Text(l10n.privacyPolicy),
            ),
          ),
        ],
      ),
    );
  }
}
