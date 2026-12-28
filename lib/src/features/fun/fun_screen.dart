import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../home/app_features.dart';

/// Parties and games played with the lights.
class FunScreen extends StatelessWidget {
  const FunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferences = AppScope.of(context).preferences;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fun)),
      body: ListenableBuilder(
        listenable: preferences,
        builder: (context, _) => ListView(
          padding: context.pageInsets(),
          children: [
            for (final game in appFeatures)
              if (game.group == FeatureGroup.games &&
                  !preferences.homeHidden.contains(game.id))
                Card(
                  child: ListTile(
                    minVerticalPadding: 16,
                    leading:
                        LampIcon(game.icon, color: const Color(0xFFFF9AC0)),
                    title: Text(game.title(l10n)),
                    subtitle: Text(game.subtitle(l10n)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => game.open(context),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
