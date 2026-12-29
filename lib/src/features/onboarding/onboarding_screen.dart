import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../backup/backup_screen.dart';
import '../bridge/bridge_setup_screen.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/light_art.dart';

/// Three pages on the very first launch: what LumiFX does, connecting the
/// Hue Bridge, and trying it without one. Skippable at any time.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() {
    unawaited(AppScope.of(context).preferences.setOnboardingDone());
    Navigator.of(context).pop();
  }

  void _next() => _pages.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );

  Future<void> _connect() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BridgeSetupScreen()),
    );
    if (!mounted) {
      return;
    }
    if (AppScope.of(context).bridge.credentials != null) {
      _finish();
    } else {
      _next();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pages = [
      _Page(
        motif: LightMotif.castle,
        lights: const [Color(0xFFFF9A5C), Color(0xFFB36BFF), Color(0xFFFFD27A)],
        title: l10n.onboardingWelcomeTitle,
        body: l10n.onboardingWelcomeBody,
        actions: [
          FilledButton(onPressed: _next, child: Text(l10n.next)),
          if (AppScope.of(context).files.isSupported)
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              ),
              child: Text(l10n.backupHaveOne),
            ),
        ],
      ),
      _Page(
        motif: LightMotif.wall,
        lights: const [Color(0xFFFFB03D), Color(0xFFFF4FA3), Color(0xFF35C9FF)],
        title: l10n.onboardingBridgeTitle,
        body: l10n.onboardingBridgeBody,
        actions: [
          FilledButton(onPressed: _connect, child: Text(l10n.connectNow)),
          TextButton(onPressed: _next, child: Text(l10n.later)),
        ],
      ),
      _Page(
        motif: LightMotif.aurora,
        lights: const [Color(0xFF2BF0A0), Color(0xFF3FC8FF), Color(0xFF9B6BFF)],
        title: l10n.onboardingPreviewTitle,
        body: l10n.onboardingPreviewBody,
        actions: [
          FilledButton(onPressed: _finish, child: Text(l10n.getStarted)),
        ],
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          if (_page < pages.length - 1)
            BarButton(label: l10n.skip, onPressed: _finish),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: pages,
              ),
            ),
            Semantics(
              label: l10n.pageOf(_page + 1, pages.length),
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.all(4),
                      width: i == _page ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i == _page
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.motif,
    required this.lights,
    required this.title,
    required this.body,
    required this.actions,
  });

  final LightMotif motif;
  final List<Color> lights;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 528),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: SizedBox(
                            width: double.infinity,
                            height: math.min(380, height * 0.40),
                            child: CustomPaint(
                              isComplex: true,
                              painter: LightArtPainter(
                                  motif: motif, lights: lights, seed: 3),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // In sight on a small phone too.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
              child: Column(
                children: [
                  for (final action in actions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SizedBox(width: double.infinity, child: action),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
