import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../library/preferences_controller.dart';
import 'app_text.dart';
import 'layout.dart';

/// The health warnings: whom flashing lights, sudden sounds and frights can
/// harm, and what to do then. LumiFX opens with them, before anything else,
/// until they are read ([asked]); after that they are in Settings.
///
/// The facts come from Epilepsy Action, the Migraine Trust, the National
/// Autistic Society and the NHS (docs/ARCHITECTURE.md, "Health warnings").
/// When they change in a way everybody should read, raise
/// [PreferencesController.healthVersion].
class HealthScreen extends StatelessWidget {
  const HealthScreen({this.asked = false, super.key});

  /// At the opening: it stays until it is read, and flashes can be softened
  /// before the first one.
  final bool asked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final preferences = scope.preferences;
    final page = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !asked,
        title: Text(l10n.healthTitle),
      ),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          if (asked) ...[
            Text(l10n.healthIntro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
          ],
          for (final (icon, title, text) in [
            (Icons.flare, l10n.healthFlashesTitle, l10n.healthFlashes),
            (
              Icons.psychology_outlined,
              l10n.healthOthersTitle,
              l10n.healthOthers
            ),
            (
              Icons.medical_services_outlined,
              l10n.healthDoctorTitle,
              l10n.healthDoctor
            ),
            (Icons.light_outlined, l10n.healthSaferTitle, l10n.healthSafer),
            (Icons.front_hand_outlined, l10n.healthStopTitle, l10n.healthStop),
            (
              Icons.emergency_outlined,
              l10n.healthSeizureTitle,
              l10n.healthSeizure
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child:
                              Text(title, style: theme.textTheme.titleMedium),
                        ),
                        const SizedBox(height: 4),
                        Text(text, style: theme.textTheme.bodyLarge),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          // Not for a child in kids mode to change.
          if (!preferences.kidsLocked)
            Card(
              child: ListenableBuilder(
                listenable: preferences,
                builder: (context, _) => SwitchListTile(
                  title: Text(l10n.softFlashes),
                  subtitle: Text(scope.playback.systemReducesMotion
                      ? l10n.softFlashesBySystem
                      : l10n.softFlashesDescription),
                  value: scope.playback.softFlashes,
                  onChanged: scope.playback.systemReducesMotion
                      ? null
                      : preferences.setSoftFlashes,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            l10n.healthNotAdvice,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      // In sight on a small phone too.
      bottomNavigationBar: asked
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          unawaited(preferences.setHealthRead());
                        },
                        child: Text(l10n.healthRead),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
    return asked ? PopScope(canPop: false, child: page) : page;
  }
}

/// A health warning where it is needed, always in sight: a tap opens them
/// all.
class HealthNote extends StatelessWidget {
  const HealthNote(this.text, {this.compact = false, super.key});

  final String text;

  /// Smaller and with no card: above Play, which has to stay in sight on a
  /// small phone.
  final bool compact;

  /// What to say of [effect] before it plays, if anything.
  static String? of(AppLocalizations l10n, LightingEffect effect) =>
      effect.usesCamera
          ? l10n.healthNoteTv
          : effect.hasFlashes
              ? l10n.healthNoteFlashes
              : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(top: compact ? 4 : 12),
      child: Material(
        color: compact
            ? Colors.transparent
            : theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(compact ? 8 : 16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HealthScreen()),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: compact
                  ? const EdgeInsets.symmetric(vertical: 4)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.health_and_safety_outlined,
                      size: compact ? 20 : 22,
                      color: theme.colorScheme.primary),
                  SizedBox(width: compact ? 10 : 12),
                  Expanded(
                    child: Text(text,
                        style: compact
                            ? theme.textTheme.bodySmall
                            : theme.textTheme.bodyMedium),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right,
                      size: 20, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [HealthNote] where a page has no room for its words: a sign in the bar
/// that says them and opens the health warnings.
class HealthSign extends StatelessWidget {
  const HealthSign(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: text,
        icon: const Icon(Icons.health_and_safety_outlined),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HealthScreen()),
        ),
      );
}
