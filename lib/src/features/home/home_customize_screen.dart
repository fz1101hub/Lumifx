import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../library/preferences_controller.dart';
import 'app_features.dart';

/// Which features come first on the home, and which are not shown.
class HomeCustomizeScreen extends StatelessWidget {
  const HomeCustomizeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final preferences = scope.preferences;
    Widget header(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleMedium),
          ),
        );
    return ListenableBuilder(
      listenable: Listenable.merge([preferences, scope.bridge]),
      builder: (context, _) {
        final pinned = [
          for (final id in preferences.homePinned)
            if (AppFeature.byId(id) case final feature?) feature,
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.homeCustomize),
            actions: [
              if (preferences.homePinned.isNotEmpty ||
                  preferences.homeHidden.isNotEmpty)
                IconButton(
                  tooltip: l10n.homeReset,
                  icon: const Icon(Icons.restart_alt),
                  onPressed: preferences.resetHome,
                ),
            ],
          ),
          body: ListView(
            padding: context.pageInsets(),
            children: [
              Text(l10n.homeCustomizeHelp, style: theme.textTheme.bodyMedium),
              if (pinned.isNotEmpty) ...[
                header(l10n.homePinned),
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) =>
                      preferences.movePinned(pinned[from].id, pinned[to].id),
                  children: [
                    for (final (i, feature) in pinned.indexed)
                      _FeatureTile(
                        key: ValueKey(feature.id),
                        feature: feature,
                        dragIndex: i,
                      ),
                  ],
                ),
              ],
              for (final (group, title) in [
                (FeatureGroup.family, l10n.homeFamily),
                (FeatureGroup.more, l10n.homeMore),
                (FeatureGroup.house, l10n.homeYourHome),
                (FeatureGroup.games, l10n.fun),
              ])
                if ([
                  for (final feature in appFeatures)
                    if (feature.group == group &&
                        feature.isAvailable(scope) &&
                        !preferences.homePinned.contains(feature.id))
                      feature,
                ]
                    case final features when features.isNotEmpty) ...[
                  header(title),
                  for (final feature in features)
                    _FeatureTile(feature: feature),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature, this.dragIndex, super.key});

  final AppFeature feature;

  /// Its place among those kept first.
  final int? dragIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferences = AppScope.of(context).preferences;
    final name = feature.title(l10n);
    final pinned = preferences.homePinned.contains(feature.id);
    final hidden = preferences.homeHidden.contains(feature.id);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(feature.icon),
      title: Text(name),
      enabled: !hidden,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: pinned ? l10n.homeUnpin(name) : l10n.homePin(name),
            icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              if (!await preferences.setPinned(feature.id, !pinned)) {
                messenger.showSnackBar(SnackBar(
                    content: Text(
                        l10n.homePinnedFull(PreferencesController.maxPinned))));
              }
            },
          ),
          if (dragIndex case final index?)
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.drag_handle),
              ),
            )
          else
            IconButton(
              tooltip: hidden ? l10n.homeShow(name) : l10n.homeHide(name),
              icon: Icon(hidden
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined),
              onPressed: () => preferences.setHidden(feature.id, !hidden),
            ),
        ],
      ),
    );
  }
}
