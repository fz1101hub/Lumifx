import 'package:flutter/material.dart';

import 'app_text.dart';
import 'layout.dart';

/// Safety and limits (Settings): what LumiFX is not, and what never to
/// leave to it.
class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.limits)),
      body: ListView(
        padding: context.pageInsets(),
        children: [
          for (final (icon, text) in [
            (Icons.lightbulb_outline, l10n.limitsNotADevice),
            (Icons.wifi_off_outlined, l10n.limitsMayFail),
            (Icons.health_and_safety_outlined, l10n.limitsNeverRely),
            (Icons.flash_on_outlined, l10n.limitsFlashes),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(text, style: theme.textTheme.bodyLarge),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
