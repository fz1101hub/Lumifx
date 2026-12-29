import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../common/app_text.dart';
import '../effects/player_route.dart';
import '../fun/countdown_art.dart';
import '../library/effect_library.dart';
import '../library/preferences_controller.dart';
import '../effects/effect_palette.dart';
import '../links/app_link.dart';
import 'app_shortcuts.dart';
import 'home_widgets.dart';

/// Keeps the home-screen shortcuts and the home-screen widget in sync with
/// the user's favourites (or, without any, the recently played effects)
/// and opens the player when a shortcut is tapped (widget taps arrive as
/// lumifx:// links). Lives inside the MaterialApp so the titles follow the
/// app's language.
class ShortcutsBridge extends StatefulWidget {
  const ShortcutsBridge({
    required this.shortcuts,
    this.widgets = const NoHomeWidgets(),
    required this.preferences,
    required this.library,
    required this.navigatorKey,
    this.clock = DateTime.now,
    required this.child,
    super.key,
  });

  final AppShortcuts shortcuts;
  final HomeWidgets widgets;
  final PreferencesController preferences;
  final EffectLibrary library;
  final GlobalKey<NavigatorState> navigatorKey;
  final DateTime Function() clock;
  final Widget child;

  /// At most this many shortcuts; both platforms show about four.
  static const maxShortcuts = 4;

  /// The widget shows as many as fit; a watch scrolls through them all.
  static const maxWidgetEffects = 12;

  /// The widget shows the next one, then the one after it, and so on.
  static const maxWidgetCountdowns = 5;
  static const _prefix = 'effect:';

  @override
  State<ShortcutsBridge> createState() => _ShortcutsBridgeState();
}

class _ShortcutsBridgeState extends State<ShortcutsBridge> {
  List<String>? _published;
  String? _publishedCountdowns;
  String? _pendingLaunch;

  @override
  void initState() {
    super.initState();
    widget.preferences.addListener(_publish);
    widget.shortcuts.initialize(_onLaunch);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Also runs when the locale changes: titles are republished.
    _published = null;
    _publishedCountdowns = null;
    _publish();
  }

  @override
  void dispose() {
    widget.preferences.removeListener(_publish);
    super.dispose();
  }

  void _publish() {
    if (!mounted) {
      return;
    }
    final preferences = widget.preferences;
    if (_pendingLaunch != null && preferences.isLoaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _launchPending());
    }
    if (!preferences.isLoaded) {
      return;
    }
    _publishCountdowns();
    final ids = (preferences.favorites.isNotEmpty
            ? preferences.favorites
            : preferences.recents)
        .where((id) => widget.library.byId(id) != null)
        .take(ShortcutsBridge.maxWidgetEffects)
        .toList();
    final l10n = context.l10n;
    final specs = [
      for (final id in ids)
        ShortcutSpec(
          id: '${ShortcutsBridge._prefix}$id',
          title: l10n.effectName(widget.library.byId(id)!),
        ),
    ];
    final key = [for (final s in specs) '${s.id}=${s.title}'];
    if (listEquals(key, _published)) {
      return;
    }
    _published = key;
    widget.shortcuts
        .setShortcuts(specs.take(ShortcutsBridge.maxShortcuts).toList());
    widget.widgets.update(
      title: l10n.favorites,
      empty: l10n.widgetEmpty,
      effects: [
        for (final id in ids)
          if (widget.library.byId(id) case final effect?)
            WidgetEffect(
              id: id,
              name: l10n.effectName(effect),
              colors: [
                for (final color in effectPalette(effect).take(3))
                  color.toARGB32(),
              ],
              link: AppLink.play(id),
            ),
      ],
    );
  }

  /// The days still to come; the phone passes from one to the next.
  void _publishCountdowns() {
    final l10n = context.l10n;
    final today = widget.clock();
    final countdowns = [
      for (final countdown in widget.preferences.countdowns
          .where((c) => c.sleepsFrom(today) >= 0)
          .take(ShortcutsBridge.maxWidgetCountdowns))
        WidgetCountdown(
          id: countdown.id,
          name: countdown.name,
          date: countdown.day,
          link: AppLink.go(AppScreen.countdowns),
          art: countdownArt(countdown.name),
        ),
    ];
    final key = countdowns.map((c) => '${c.id}=${c.date}=${c.name}').join('\n');
    if (key == _publishedCountdowns) {
      return;
    }
    _publishedCountdowns = key;
    unawaited(widget.widgets.updateCountdowns((
      empty: l10n.widgetCountdownEmpty,
      one: l10n.widgetSleepOne,
      other: l10n.widgetSleepsOther,
      today: l10n.widgetSleepsToday,
    ), countdowns));
  }

  void _launchPending() {
    final pending = _pendingLaunch;
    _pendingLaunch = null;
    if (pending != null) {
      _onLaunch(pending);
    }
  }

  void _onLaunch(String id) {
    if (!id.startsWith(ShortcutsBridge._prefix)) {
      return;
    }
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null || !widget.preferences.isLoaded) {
      // Launched from the shortcut: the navigator is not built yet, or
      // whether kids mode is on is not known yet.
      _pendingLaunch = id;
      if (navigator == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _launchPending());
      }
      return;
    }
    final effect =
        widget.library.byId(id.substring(ShortcutsBridge._prefix.length));
    if (effect == null) {
      return;
    }
    // The player would open over kids mode, for any effect.
    if (widget.preferences.kidsLocked) {
      return;
    }
    navigator.push(playerRoute(effect));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
