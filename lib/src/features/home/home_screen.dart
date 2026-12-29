import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../bedtime/ritual_screen.dart';
import '../bridge/bridge_controller.dart';
import '../bridge/bridge_setup_screen.dart';
import '../bridge/forget_bridge_dialog.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/effect_list_screen.dart';
import '../effects/player_route.dart';
import '../lamps/lamps_screen.dart';
import '../routines/kid_routine.dart';
import '../routines/routines_screen.dart';
import '../search/effect_search.dart';
import '../settings/settings_screen.dart';
import 'app_features.dart';
import 'home_customize_screen.dart';
import 'home_sky.dart';
import 'seasons.dart';
import 'wall_panel_screen.dart';
import 'what_now_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Left open in the evening and taken up again in the morning, it says
  /// good morning.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final bridge = scope.bridge;
    final preferences = scope.preferences;
    final l10n = context.l10n;
    return Scaffold(
      // As the ground of the sky above.
      backgroundColor: Look.night,
      body: ListenableBuilder(
        listenable: Listenable.merge([bridge, preferences]),
        builder: (context, _) {
          final now = scope.clock();
          final askWhat = !preferences.homeHidden.contains('whatNow') &&
              !preferences.homePinned.contains('whatNow');
          final above = askWhat && !_hasOwnTime(now);
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Look.night,
                expandedHeight: _skyHeight(context),
                title: Text(l10n.appTitle),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      HomeSky(now: now),
                      _Greeting(hour: now.hour),
                    ],
                  ),
                ),
                actions: [
                  if (context.isWide)
                    IconButton(
                      tooltip: l10n.wallPanel,
                      icon: const Icon(Icons.tablet_outlined),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => const WallPanelScreen(),
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: l10n.searchEverything,
                    icon: const Icon(Icons.search),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) =>
                              const EffectSearchScreen(features: true)),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.settings,
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen()),
                    ),
                  ),
                ],
              ),
              SliverPadding(
                padding: context.pageInsets(maxWidth: 1000, top: 8),
                sliver: SliverList.list(
                  children: [
                    _BridgeBanner(controller: bridge),
                    if (_nowEntry(l10n, now, askWhat: askWhat)
                        case final entry?)
                      _NowCard(entry: entry),
                    if (festivalOf(now) case final festival?)
                      _EffectShelf(
                        title: switch (festival) {
                          Festival.diwali => l10n.festivalDiwali,
                          Festival.hanukkah => l10n.festivalHanukkah,
                          Festival.lunarNewYear => l10n.festivalLunarNewYear,
                        },
                        effectIds: [
                          for (final e in effectsOfFestival(festival)) e.id
                        ],
                      ),
                    if (seasonOf(now) case final season?)
                      _EffectShelf(
                        title: switch (season) {
                          Season.newYear => l10n.seasonNewYear,
                          Season.valentine => l10n.seasonValentine,
                          Season.carnival => l10n.seasonCarnival,
                          Season.easter => l10n.seasonEaster,
                          Season.halloween => l10n.seasonHalloween,
                          Season.christmas => l10n.seasonChristmas,
                        },
                        effectIds: [
                          for (final e in effectsOfSeason(season)) e.id
                        ],
                      ),
                    _EffectShelf(
                      title: l10n.favorites,
                      effectIds: preferences.favorites,
                    ),
                    _EffectShelf(
                      title: l10n.recentlyPlayed,
                      effectIds: preferences.recents,
                    ),
                    const SizedBox(height: 12),
                    _Sections(
                      children: [
                        _SectionCard(
                          title: l10n.scenes,
                          subtitle: l10n.scenesSubtitle,
                          kind: EffectKind.scene,
                          motif: LightMotif.aurora,
                          lights: const [
                            Color(0xFF2BF0A0),
                            Color(0xFF3FC8FF),
                            Color(0xFF9B6BFF)
                          ],
                        ),
                        _SectionCard(
                          title: l10n.stories,
                          subtitle: l10n.storiesSubtitle,
                          kind: EffectKind.story,
                          motif: LightMotif.castle,
                          lights: const [
                            Color(0xFFFF9A5C),
                            Color(0xFFB36BFF),
                            Color(0xFFFFD27A)
                          ],
                        ),
                        _SectionCard(
                          title: l10n.lightShows,
                          subtitle: l10n.lightShowsSubtitle,
                          kind: EffectKind.show,
                          motif: LightMotif.stage,
                          lights: const [
                            Color(0xFFFF4FA3),
                            Color(0xFF35C9FF),
                            Color(0xFFFFD23F),
                            Color(0xFF9B6BFF)
                          ],
                        ),
                        _SectionCard(
                          title: l10n.interactive,
                          subtitle: l10n.interactiveSubtitle,
                          kind: EffectKind.interactive,
                          motif: LightMotif.bars,
                          lights: const [
                            Color(0xFFFF5C7A),
                            Color(0xFFFFB03D),
                            Color(0xFF3DE0C0),
                            Color(0xFF4D8BFF)
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _HomeGroup(
                      title: l10n.homePinned,
                      features: [
                        for (final id in preferences.homePinned)
                          if (AppFeature.byId(id) case final feature?)
                            if (feature.isAvailable(scope)) feature,
                      ],
                    ),
                    for (final (group, title, color) in [
                      (
                        FeatureGroup.family,
                        l10n.homeFamily,
                        const Color(0xFFFFA48F)
                      ),
                      (
                        FeatureGroup.more,
                        l10n.homeMore,
                        const Color(0xFFC4AEFF)
                      ),
                      (
                        FeatureGroup.house,
                        l10n.homeYourHome,
                        const Color(0xFF7FDCC8)
                      ),
                    ])
                      _HomeGroup(
                        title: title,
                        color: color,
                        features: [
                          for (final feature in appFeatures)
                            if (feature.group == group &&
                                feature.isAvailable(scope) &&
                                !preferences.homePinned.contains(feature.id) &&
                                !preferences.homeHidden.contains(feature.id) &&
                                !(above && feature.id == 'whatNow'))
                              feature,
                        ],
                      ),
                    Center(
                      child: TextButton.icon(
                        icon: const Icon(Icons.tune),
                        label: Text(l10n.homeCustomize),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const HomeCustomizeScreen()),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Less of it on a phone held sideways.
  static double _skyHeight(BuildContext context) =>
      math.min(236, MediaQuery.sizeOf(context).height * 0.42);
}

/// "Good evening", on the sky.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.hour});

  final int hour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final insets = context.pageInsets(maxWidth: 1000);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            insets.left, kToolbarHeight + 2, insets.right, 84),
        child: Align(
          alignment: Alignment.topLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              switch (hour) {
                >= 5 && < 12 => l10n.homeMorning,
                >= 12 && < 18 => l10n.homeAfternoon,
                >= 18 && < 22 => l10n.homeEvening,
                _ => l10n.homeNight,
              },
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Look.paper,
                shadows: const [
                  Shadow(blurRadius: 14, color: Color(0x66000000)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What fits the time of day: the morning routine from 6 to 10, the
/// bedtime ritual from half past six to ten in the evening; at any other
/// time, three ideas to choose from, if [askWhat].
_HomeEntry? _nowEntry(AppLocalizations l10n, DateTime now,
    {required bool askWhat}) {
  final minutes = now.hour * 60 + now.minute;
  if (minutes >= 6 * 60 && minutes < 10 * 60) {
    return _HomeEntry(
      Icons.wb_sunny_outlined,
      KidRoutine.morning.title(l10n),
      l10n.nowMorning,
      () => const RoutineScreen(routine: KidRoutine.morning),
    );
  }
  if (minutes >= 18 * 60 + 30 && minutes < 22 * 60) {
    return _HomeEntry(
      Icons.nights_stay_outlined,
      l10n.ritual,
      l10n.nowEvening,
      () => const BedtimeRitualScreen(),
    );
  }
  return askWhat
      ? _HomeEntry(
          Icons.lightbulb_outline,
          l10n.whatNow,
          l10n.whatNowSubtitle,
          () => const WhatNowScreen(),
        )
      : null;
}

/// Whether the hour has something of its own to suggest.
bool _hasOwnTime(DateTime now) {
  final minutes = now.hour * 60 + now.minute;
  return (minutes >= 6 * 60 && minutes < 10 * 60) ||
      (minutes >= 18 * 60 + 30 && minutes < 22 * 60);
}

/// The one thing suggested for now, at the top of the home.
class _NowCard extends StatelessWidget {
  const _NowCard({required this.entry});

  final _HomeEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Ink(
          decoration: const BoxDecoration(gradient: Look.glow),
          child: ListTile(
            minVerticalPadding: 14,
            leading: LampIcon(entry.icon),
            title: Text(entry.title),
            subtitle: Text(entry.subtitle),
            trailing: const Icon(Icons.arrow_forward, color: Look.lamp),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => entry.screen()),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeEntry {
  const _HomeEntry(this.icon, this.title, this.subtitle, this.screen);

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget Function() screen;
}

/// A titled group of [features] in one card, so the home stays short;
/// nothing without any.
class _HomeGroup extends StatelessWidget {
  const _HomeGroup({
    required this.title,
    required this.features,
    this.color = Look.lamp,
  });

  final String title;

  /// Of the light behind each icon.
  final Color color;
  final List<AppFeature> features;

  @override
  Widget build(BuildContext context) {
    if (features.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 10),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, feature) in features.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 76),
                  ListTile(
                    minVerticalPadding: 14,
                    leading: LampIcon(feature.icon, color: color),
                    title: Text(feature.title(l10n)),
                    subtitle: Text(feature.subtitle(l10n)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => feature.open(context),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The four kinds of effects, two by two, or in one row on a large tablet;
/// each as tall as the tallest of its row.
class _Sections extends StatelessWidget {
  const _Sections({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // One above the other when the words are very large.
    final large = MediaQuery.textScalerOf(context).scale(10) > 16;
    final columns = width >= 1000
        ? children.length
        : large && width < 500
            ? 1
            : 2;
    return Column(
      children: [
        for (var row = 0; row < children.length; row += columns) ...[
          if (row > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, child)
                    in children.skip(row).take(columns).indexed) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: context.isWide ? 240 : 196),
                      child: child,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A horizontal row of effects; hidden when empty.
class _EffectShelf extends StatelessWidget {
  const _EffectShelf({required this.title, required this.effectIds});

  final String title;
  final List<String> effectIds;

  @override
  Widget build(BuildContext context) {
    final effects = [
      for (final id in effectIds)
        if (AppScope.of(context).library.byId(id) case final effect?) effect,
    ];
    if (effects.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    // Larger tiles on a tablet, where there is room for them.
    // They grow with the user's font size, so that names still fit.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    final tileWidth = scaler.scale(context.isWide ? 188 : 146);
    final tileHeight = scaler.scale(context.isWide ? 204 : 168);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          SizedBox(
            height: tileHeight,
            child: ListView.separated(
              // Out to the edges of the page.
              clipBehavior: Clip.none,
              scrollDirection: Axis.horizontal,
              itemCount: effects.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: tileWidth,
                child: EffectCover(
                  effect: effects[index],
                  onTap: () => openPlayer(context, effects[index]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BridgeBanner extends StatelessWidget {
  const _BridgeBanner({required this.controller});

  final BridgeController controller;

  void _openSetup(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const BridgeSetupScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    switch (controller.status) {
      case BridgeStatus.initializing:
        return const LinearProgressIndicator();
      case BridgeStatus.unpaired:
      case BridgeStatus.pairing:
        final lamps = AppScope.of(context).preferences.lamps;
        if (lamps.isNotEmpty) {
          // Who has no bridge is not told to get one on every visit.
          return Card(
            child: ListTile(
              leading: const LampIcon(Icons.lightbulb_outline,
                  color: Color(0xFF7FDCC8)),
              title: Text(l10n.otherLampsTarget(lamps.length)),
              subtitle: Text([for (final l in lamps) l.name].join(', ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LampsScreen()),
              ),
            ),
          );
        }
        return Card(
          color: colors.primaryContainer,
          child: ListTile(
            leading: const LampIcon(Icons.lightbulb_outline),
            title: Text(l10n.connectYourBridge),
            subtitle: Text(l10n.connectYourBridgeSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openSetup(context),
          ),
        );
      case BridgeStatus.unreachable:
        final problem = controller.problem;
        return Card(
          color: colors.errorContainer,
          child: ListTile(
            leading: const Icon(Icons.wifi_off),
            title: Text(l10n.bridgeNotReachable),
            subtitle: Text(
              problem == null ? '' : describeBridgeProblem(l10n, problem),
            ),
            trailing: IconButton(
              tooltip: l10n.retry,
              icon: const Icon(Icons.refresh),
              onPressed: controller.refresh,
            ),
            // Tapping the card offers to set the bridge up again.
            onTap: () => _openSetup(context),
          ),
        );
      case BridgeStatus.connected:
        final home = controller.home;
        return Card(
          child: ListTile(
            leading: LampIcon(
              controller.isAway ? Icons.public : Icons.lightbulb_outline,
              color: const Color(0xFF7FDCC8),
            ),
            title: Text(
                controller.credentials?.bridge.displayName ?? l10n.hueBridge),
            subtitle: Text([
              if (controller.isAway) l10n.remoteNow,
              l10n.lightCount(home?.lights.length ?? 0),
              l10n.roomCount(home?.rooms.length ?? 0),
              l10n.zoneCount(home?.zones.length ?? 0),
            ].join(' · ')),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'refresh') {
                  controller.refresh();
                } else if (value == 'forget') {
                  confirmForgetBridge(context, controller);
                } else if (value.startsWith('bridge:')) {
                  switchBridge(
                      context, controller, value.substring('bridge:'.length));
                }
              },
              itemBuilder: (_) => [
                for (final other in controller.otherBridges)
                  PopupMenuItem(
                    value: 'bridge:${other.bridge.id}',
                    child: Text(l10n.switchToBridge(other.bridge.displayName)),
                  ),
                PopupMenuItem(value: 'refresh', child: Text(l10n.refresh)),
                PopupMenuItem(value: 'forget', child: Text(l10n.forgetBridge)),
              ],
            ),
          ),
        );
    }
  }
}

/// One of the four kinds of effects: the picture of one of them.
class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.motif,
    required this.lights,
  });

  final String title;
  final String subtitle;
  final EffectKind kind;
  final LightMotif motif;
  final List<Color> lights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PictureTile(
      radius: Look.cardRadius,
      picture: CustomPaint(
        isComplex: true,
        painter: LightArtPainter(motif: motif, lights: lights, seed: 3),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EffectListScreen(kind: kind, title: title),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              style: theme.textTheme.titleLarge?.copyWith(color: Look.paper)),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: Look.paper.withValues(alpha: 0.86)),
          ),
        ],
      ),
    );
  }
}
