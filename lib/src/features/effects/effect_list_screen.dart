import 'package:flutter/material.dart';

import '../../core/effects/effect.dart';
import '../../app_scope.dart';
import '../common/app_text.dart';
import '../home/feature_art.dart';
import '../languages/two_languages_screen.dart';
import '../story_tv/story_tv_screen.dart';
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
import '../common/look.dart';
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

/// Above the stories: the other ways a story can be told. Above the light
/// shows: the concert.
Widget? _header(EffectKind kind) => switch (kind) {
      EffectKind.story => const _OtherStories(),
      EffectKind.show => const ShowsHeader(),
      _ => null,
    };

/// Stories that listen, that ask which way to go, in two languages, made up
/// on the spot: a row of pictures, so that the stories themselves are not
/// far below.
class _OtherStories extends StatelessWidget {
  const _OtherStories();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6);
    final titles = Theme.of(context).textTheme.titleSmall;
    final ways = <(String, FeatureArt, Widget Function())>[
      (
        l10n.listeningStories,
        featureArt['listeningStories']!,
        ListeningStoriesScreen.new,
      ),
      (
        l10n.pathStories,
        (
          motif: LightMotif.forest,
          lights: const [
            Color(0xFF7BE0A0),
            Color(0xFFFFD27A),
            Color(0xFF8FA8FF),
          ],
        ),
        PathStoriesScreen.new,
      ),
      (
        l10n.twoLanguages,
        featureArt['twoLanguages']!,
        TwoLanguagesScreen.new,
      ),
      (l10n.storyMaker, featureArt['storyMaker']!, TaleMakerScreen.new),
      (l10n.storyTv, featureArt['storyTv']!, StoryTvScreen.new),
    ];
    return SizedBox(
      height: scaler.scale(124),
      child: ListView.separated(
        clipBehavior: Clip.none,
        scrollDirection: Axis.horizontal,
        itemCount: ways.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final (title, (:motif, :lights), page) = ways[index];
          return SizedBox(
            width: scaler.scale(136),
            child: PictureTile(
              picture: CustomPaint(
                isComplex: true,
                painter: LightArtPainter(motif: motif, lights: lights, seed: 3),
                child: const SizedBox.expand(),
              ),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => page())),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titles?.copyWith(color: Look.paper),
              ),
            ),
          );
        },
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
                      if (effect.hasRapidFlashes)
                        Tooltip(
                          message: l10n.photosensitivityTitle,
                          child:
                              const Icon(Icons.warning_amber_rounded, size: 20),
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
