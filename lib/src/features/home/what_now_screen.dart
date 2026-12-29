import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/player_route.dart';
import 'app_features.dart';
import 'feature_art.dart';
import 'what_now.dart';

/// Who is here, how much time there is and what they feel like: three
/// things to do with the lights, one tap away.
class WhatNowScreen extends StatefulWidget {
  const WhatNowScreen({super.key});

  @override
  State<WhatNowScreen> createState() => _WhatNowScreenState();
}

class _WhatNowScreenState extends State<WhatNowScreen> {
  WhatNowChoice? _choice;

  /// Suggested already for this choice.
  final _seen = <String>{};
  var _suggestions = const <Idea>[];
  var _round = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_choice == null) {
      _choice = AppScope.of(context).preferences.whatNow;
      _suggest();
    }
  }

  void _choose(WhatNowChoice choice) {
    if (choice == _choice) {
      return;
    }
    AppScope.of(context).preferences.setWhatNow(choice);
    setState(() {
      _choice = choice;
      _seen.clear();
      _suggest();
    });
  }

  void _suggest() {
    final scope = AppScope.of(context);
    final choice = _choice!;
    final now = scope.clock();
    _suggestions = suggest(
      choice,
      now,
      allowed: (idea) => _allowed(scope, idea, choice),
      skip: _seen,
      // Not the same three every day, nor at every tap.
      seed: now.millisecondsSinceEpoch ~/ 1000 + _round++,
    );
    // Every idea has been seen: from the top again.
    if (_suggestions.any((idea) => _seen.contains(idea.id))) {
      _seen.clear();
    }
    _seen.addAll([for (final idea in _suggestions) idea.id]);
  }

  static bool _allowed(AppScope scope, Idea idea, WhatNowChoice choice) {
    if (idea.isEffect) {
      final effect = scope.library.byId(idea.id);
      return effect != null &&
          !(effect.hasRapidFlashes && choice.who == WhoPlays.little);
    }
    final feature = AppFeature.byId(idea.id);
    return feature != null &&
        feature.isAvailable(scope) &&
        !scope.preferences.homeHidden.contains(idea.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final choice = _choice!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.whatNow)),
      body: ListView(
        padding: context.pageInsets(maxWidth: 960, top: 8),
        children: [
          _Question(
            l10n.whatNowWho,
            [
              for (final who in WhoPlays.values)
                (
                  switch (who) {
                    WhoPlays.little => l10n.whatNowLittle,
                    WhoPlays.kids => l10n.whatNowKids,
                    WhoPlays.family => l10n.whatNowFamily,
                    WhoPlays.grownUps => l10n.whatNowGrownUps,
                  },
                  choice.who == who,
                  () => _choose(choice.copyWith(who: who)),
                ),
            ],
          ),
          _Question(
            l10n.whatNowTime,
            [
              for (final minutes in WhatNowChoice.minuteChoices)
                (
                  l10n.sleepTimerMinutes(minutes),
                  choice.minutes == minutes,
                  () => _choose(choice.copyWith(minutes: minutes)),
                ),
            ],
          ),
          _Question(
            l10n.whatNowMood,
            [
              for (final mood in Mood.values)
                (
                  switch (mood) {
                    Mood.calm => l10n.whatNowCalm,
                    Mood.play => l10n.whatNowPlay,
                    Mood.party => l10n.whatNowParty,
                  },
                  choice.mood == mood,
                  () => _choose(choice.copyWith(mood: mood)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(l10n.whatNowIdeas, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 260),
            child: _Suggestions(
              key: ValueKey(_round),
              ideas: _suggestions,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(l10n.whatNowMore),
              onPressed: () => setState(_suggest),
            ),
          ),
        ],
      ),
    );
  }
}

/// A question and its answers, one of them chosen.
class _Question extends StatelessWidget {
  const _Question(this.title, this.answers);

  final String title;
  final List<(String, bool, VoidCallback)> answers;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (label, selected, choose) in answers)
                  ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => choose(),
                  ),
              ],
            ),
          ],
        ),
      );
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.ideas, super.key});

  final List<Idea> ideas;

  @override
  Widget build(BuildContext context) {
    // Side by side on a tablet, the picture above its words.
    if (context.isWide && !context.hasLargeText) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, idea) in ideas.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: _IdeaCard(idea, tall: true)),
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        for (final (i, idea) in ideas.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          _IdeaCard(idea, tall: context.hasLargeText),
        ],
      ],
    );
  }
}

/// A picture with its words beside it, or below when [tall].
class _IdeaCard extends StatelessWidget {
  const _IdeaCard(this.idea, {required this.tall});

  final Idea idea;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final effect =
        idea.isEffect ? AppScope.of(context).library.byId(idea.id) : null;
    final feature = idea.isEffect ? null : AppFeature.byId(idea.id);
    final art = featureArt[idea.id];
    final picture = ExcludeSemantics(
      child: effect != null
          ? LightArt(effect)
          : art != null
              ? RepaintBoundary(
                  child: CustomPaint(
                    isComplex: true,
                    size: Size.infinite,
                    painter: LightArtPainter(
                        motif: art.motif, lights: art.lights, seed: 3),
                  ),
                )
              : Center(child: LampIcon(feature!.icon, size: 72)),
    );
    final words = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            tall ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Text(
            effect != null ? l10n.effectName(effect) : feature!.title(l10n),
            style: theme.textTheme.titleMedium?.copyWith(color: Look.paper),
          ),
          const SizedBox(height: 4),
          Text(
            effect != null
                ? l10n.effectDescription(effect)
                : feature!.subtitle(l10n),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.whatNowMinutes(idea.minutes),
            style: theme.textTheme.labelMedium?.copyWith(color: Look.lamp),
          ),
        ],
      ),
    );
    // One thing to press, for a screen reader too.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: () => effect != null
                ? openPlayer(context, effect)
                : feature!.open(context),
            child: tall
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                          height: context.isWide ? 190 : 150, child: picture),
                      words,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: 126,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 116),
                            child: picture,
                          ),
                        ),
                        Expanded(child: words),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
