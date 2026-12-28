import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../../core/speech/voice_recordings.dart';
import '../common/cover.dart';
import '../common/light_art.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import 'voice_recording_screen.dart';

/// Every story that can be told in the family's own voice, those already
/// begun first.
class FamilyVoicesScreen extends StatelessWidget {
  const FamilyVoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final voices = scope.voices ?? NoVoiceRecordings();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.familyVoices)),
      body: ListenableBuilder(
        listenable: Listenable.merge([voices, scope.preferences]),
        builder: (context, _) {
          final stories = [
            for (final effect in scope.library.ofKind(EffectKind.story))
              if (VoiceRecordingScreen.linesOf(effect, l10n, scope.library)
                  case final lines when lines.isNotEmpty)
                (effect, lines, voices.countOf(effect.id, lines)),
          ];
          final inOrder = [
            ...stories.where((s) => s.$3 > 0),
            ...stories.where((s) => s.$3 == 0),
          ];
          return ListView.builder(
            padding: context.pageInsets(horizontal: 0),
            itemCount: inOrder.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PageBanner(LightMotif.hearth,
                          [Color(0xFFFF8A3D), Color(0xFFFFC46B)]),
                      Text(l10n.familyVoicesDescription,
                          style: theme.textTheme.bodyMedium),
                    ],
                  ),
                );
              }
              final (effect, lines, recorded) = inOrder[index - 1];
              return ListTile(
                leading: Icon(
                  recorded == lines.length
                      ? Icons.check_circle
                      : recorded > 0
                          ? Icons.mic
                          : Icons.mic_none,
                  color: recorded > 0 ? theme.colorScheme.primary : null,
                ),
                title: Text(l10n.effectName(effect)),
                subtitle: Text(l10n.recordedLines(recorded, lines.length)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        VoiceRecordingScreen(storyId: effect.id, lines: lines),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
