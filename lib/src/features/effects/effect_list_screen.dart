import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../../app_scope.dart';
import '../common/app_text.dart';
import '../listening/listening_story_screen.dart';
import '../paths/path_story_screen.dart';
import '../library/scene_editor.dart';
import '../library/story_editor.dart';
import '../search/effect_search.dart';
import '../shows/shows_header.dart';
import '../tales/tale_maker_screen.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import 'player_route.dart';

class EffectListScreen extends StatelessWidget {
  const EffectListScreen({
    required this.kind,
    required this.title,
    super.key,
  });

  final EffectKind kind;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.preferences,
      builder: (context, _) => _build(context, scope.library.ofKind(kind)),
    );
  }

  Widget _build(BuildContext context, List<LightingEffect> effects) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: l10n.searchEffects,
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EffectSearchScreen(kind: kind),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: switch (kind) {
        EffectKind.scene => FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SceneEditor()),
            ),
            icon: const Icon(Icons.palette_outlined),
            label: Text(l10n.newScene),
          ),
        EffectKind.story => FloatingActionButton.extended(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const StoryEditor()),
            ),
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(l10n.newStory),
          ),
        _ => null,
      },
      body: effects.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  context.l10n.nothingHereYet,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : context.isWide
              ? _EffectGrid(effects, header: _header(kind))
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                      20, 20, 20, _canCreate(kind) ? 96 : 20),
                  itemCount: effects.length + (_header(kind) == null ? 0 : 1),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final header = _header(kind);
                    if (header != null) {
                      return index == 0
                          ? header
                          : _EffectCard(effects[index - 1]);
                    }
                    return _EffectCard(effects[index]);
                  },
                ),
    );
  }
}

/// Tablets: cards in rows of two or three, each row as tall as its
/// tallest card, so no fixed height has to fit every language and font
/// size.
class _EffectGrid extends StatelessWidget {
  const _EffectGrid(this.effects, {this.header});

  final List<LightingEffect> effects;

  /// Shown above the cards, full width.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final insets = context.pageInsets(maxWidth: 1100, bottom: 96);
    final width = MediaQuery.sizeOf(context).width - insets.horizontal;
    final columns = (width / 360).floor().clamp(2, 3);
    final rows = [
      for (var i = 0; i < effects.length; i += columns)
        effects.sublist(i, (i + columns).clamp(0, effects.length)),
    ];
    final header = this.header;
    final offset = header == null ? 0 : 1;
    return ListView.separated(
      padding: insets,
      itemCount: rows.length + offset,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, item) {
        if (header != null && item == 0) {
          return header;
        }
        final index = item - offset;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: i < rows[index].length
                      ? _EffectCard(rows[index][i], compact: true)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Whether the user can make their own (a button floats over the list).
bool _canCreate(EffectKind kind) =>
    kind == EffectKind.scene || kind == EffectKind.story;

/// Above the stories: the ways to the choose-your-path stories and to
/// the story maker. Above the light shows: the concert.
Widget? _header(EffectKind kind) => switch (kind) {
      EffectKind.story => const Column(children: [
          _ListeningStoriesCard(),
          _PathStoriesCard(),
          _StoryMakerCard(),
        ]),
      EffectKind.show => const ShowsHeader(),
      _ => null,
    };

class _ListeningStoriesCard extends StatelessWidget {
  const _ListeningStoriesCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        minVerticalPadding: 16,
        leading: LampIcon(Icons.hearing, color: theme.colorScheme.tertiary),
        title: Text(l10n.listeningStories),
        subtitle: Text(l10n.listeningStoriesSubtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
              builder: (_) => const ListeningStoriesScreen()),
        ),
      ),
    );
  }
}

class _PathStoriesCard extends StatelessWidget {
  const _PathStoriesCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        minVerticalPadding: 16,
        leading: LampIcon(Icons.alt_route, color: theme.colorScheme.tertiary),
        title: Text(l10n.pathStories),
        subtitle: Text(l10n.pathStoriesSubtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PathStoriesScreen()),
        ),
      ),
    );
  }
}

class _StoryMakerCard extends StatelessWidget {
  const _StoryMakerCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        minVerticalPadding: 16,
        leading: LampIcon(Icons.auto_stories_outlined,
            color: theme.colorScheme.tertiary),
        title: Text(l10n.storyMaker),
        subtitle: Text(l10n.storyMakerSubtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const TaleMakerScreen()),
        ),
      ),
    );
  }
}

class _EffectCard extends StatelessWidget {
  const _EffectCard(this.effect, {this.compact = false});

  final LightingEffect effect;

  /// In a grid: the description is cut after a few lines, so the rows
  /// stay even.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final scope = AppScope.of(context);
    final library = scope.library;
    final collection = library.isUserScene(effect.id)
        ? l10n.myScenes
        : library.isUserStory(effect.id)
            ? l10n.myStories
            : l10n.collectionName(effect);
    final description = l10n.effectDescription(effect);
    return Card(
      margin: compact ? EdgeInsets.zero : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openPlayer(context, effect),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: compact ? 180 : 188,
              child: ExcludeSemantics(child: LightArt(effect)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.effectName(effect),
                            style: theme.textTheme.titleLarge),
                      ),
                      if (scope.voices case final voices?)
                        ListenableBuilder(
                          listenable: voices,
                          builder: (context, _) => voices.hasAny(effect.id)
                              ? Tooltip(
                                  message: l10n.familyVoices,
                                  child: const Icon(Icons.mic, size: 20),
                                )
                              : const SizedBox.shrink(),
                        ),
                      if (effect.prefersStreaming)
                        Tooltip(
                          message: l10n.bestOnEntertainmentArea,
                          child: const Icon(Icons.bolt, size: 20),
                        ),
                    ],
                  ),
                  if (collection != null)
                    Text(collection, style: theme.textTheme.labelMedium),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      maxLines: compact ? 3 : null,
                      overflow: compact ? TextOverflow.ellipsis : null,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
