import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/look.dart';
import 'surprises.dart';

/// What is behind a day, if anything.
typedef Hidden = ({String words, String? photo, String? voice});

/// What the family put behind [day] of calendar [id]; null when nothing.
Hidden? hiddenBehind(AppScope scope, String id, int day) {
  final words = scope.preferences.surprisesOf(id)?.notes[day]?.trim() ?? '';
  final files = SurpriseCalendar.filesOf(id);
  final photo = scope.voices?.photoOf(files, day);
  final voice = scope.voices?.pathOf(files, day);
  return words.isEmpty && photo == null && voice == null
      ? null
      : (words: words, photo: photo, voice: voice);
}

/// Brings out what is behind [day], over the lights that play; nothing
/// happens when there is nothing. Its voice waits for the phone's own to
/// finish telling the lights, which takes [told].
Future<void> showSurprise(BuildContext context, String id, int day,
    {required Duration told}) async {
  final hidden = hiddenBehind(AppScope.of(context), id, day);
  if (hidden == null) {
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _Surprise(hidden, told: told),
  );
}

class _Surprise extends StatefulWidget {
  const _Surprise(this.hidden, {required this.told});

  final Hidden hidden;
  final Duration told;

  @override
  State<_Surprise> createState() => _SurpriseState();
}

class _SurpriseState extends State<_Surprise> {
  AppScope? _scope;
  Timer? _voice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scope == null) {
      final scope = _scope = AppScope.of(context);
      _voice = Timer(
        scope.preferences.readAloud
            ? widget.told
            : const Duration(milliseconds: 600),
        () => _say(asked: false),
      );
    }
  }

  /// The voice left for this day; without one, the words, if the phone
  /// reads aloud (or was [asked] to).
  void _say({required bool asked}) {
    _voice?.cancel();
    final scope = _scope!;
    final (:words, photo: _, :voice) = widget.hidden;
    if (voice != null) {
      unawaited(scope.voicePlayer.play(voice));
    } else if (words.isNotEmpty && (asked || scope.preferences.readAloud)) {
      unawaited(scope.speaker
          .speak(words, Localizations.localeOf(context).languageCode));
    }
  }

  @override
  void dispose() {
    _voice?.cancel();
    unawaited(_scope?.voicePlayer.stop());
    unawaited(_scope?.speaker.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (:words, :photo, :voice) = widget.hidden;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.card_giftcard, color: Look.lamp),
              const SizedBox(width: 10),
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(l10n.surpriseForYou,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: Look.lamp)),
                ),
              ),
            ],
          ),
          if (photo != null) ...[
            const SizedBox(height: 16),
            SurprisePhoto(photo),
          ],
          if (words.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(words,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(height: 1.3)),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (voice != null || words.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.volume_up_outlined),
                  label: Text(l10n.playRecording),
                  onPressed: () => _say(asked: true),
                ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.close),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A photo of the family's, whole, as tall as fits.
class SurprisePhoto extends StatelessWidget {
  const SurprisePhoto(this.path, {super.key});

  final String path;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.46),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Look.tileRadius),
          child: Image.file(
            File(path),
            semanticLabel: context.l10n.surprisePhoto,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image_outlined, size: 72),
          ),
        ),
      );
}
