import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../home/app_features.dart';
import '../home/feature_art.dart';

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
        builder: (context, _) {
          final games = [
            for (final game in appFeatures)
              if (game.group == FeatureGroup.games &&
                  !preferences.homeHidden.contains(game.id))
                game,
          ];
          return GridView.builder(
            padding: context.pageInsets(maxWidth: 1080, horizontal: 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: context.pictureColumns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // The words grow, the pictures stay as they are.
              mainAxisExtent: 108 + MediaQuery.textScalerOf(context).scale(48),
            ),
            itemCount: games.length,
            itemBuilder: (context, i) => _GameTile(games[i]),
          );
        },
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile(this.game);

  final AppFeature game;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final art = featureArt[game.id];
    return Semantics(
      button: true,
      hint: game.subtitle(l10n),
      child: PictureTile(
        picture: art == null
            ? Center(child: LampIcon(game.icon, size: 72))
            : RepaintBoundary(
                child: CustomPaint(
                  isComplex: true,
                  size: Size.infinite,
                  painter: LightArtPainter(
                      motif: art.motif, lights: art.lights, seed: 3),
                ),
              ),
        onTap: () => game.open(context),
        child: Text(
          game.title(l10n),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Look.paper),
        ),
      ),
    );
  }
}
