import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/look.dart';
import '../effects/player_route.dart';
import '../home/app_features.dart';
import '../kids/kids_mode.dart';
import '../routines/child_picker.dart';
import 'sticker_art.dart';
import 'stickers.dart';

/// Opens the album, over kids mode too.
Future<void> openStickerAlbum(NavigatorState navigator, {required bool kids}) =>
    navigator.push(MaterialPageRoute<void>(
      settings: kids
          ? RouteSettings(
              name: '$kidsModeRouteName/${KidsActivity.stickers.name}')
          : null,
      builder: (_) => const StickerAlbumScreen(),
    ));

/// The stickers each child won, on their pages, and those still to win.
class StickerAlbumScreen extends StatefulWidget {
  const StickerAlbumScreen({super.key});

  @override
  State<StickerAlbumScreen> createState() => _StickerAlbumScreenState();
}

class _StickerAlbumScreenState extends State<StickerAlbumScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // "A sticker for Mia!" brought here: it has said its part.
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        unawaited(AppScope.of(context).preferences.setStickersSeen());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scope = AppScope.of(context);
    final preferences = scope.preferences;
    // Nothing on it may lead out of kids mode.
    final kids = isKidsModeRoute(ModalRoute.of(context)?.settings.name);
    final all = Sticker.all(scope.library);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.stickers)),
      body: ListenableBuilder(
        listenable: preferences,
        builder: (context, _) {
          final child = preferences.activeChildId;
          final uid = preferences.activeChild?.uid ?? '';
          final won = preferences.stickersOf(child);
          final sealed = preferences.stickerPacketsOf(child);
          final packets = [
            for (final sticker in all)
              if (sealed.contains(sticker.id)) sticker,
          ];
          bool shows(Sticker s) =>
              won.containsKey(s.id) && !sealed.contains(s.id);
          final have = all.where(shows).length;
          final insets = context.pageInsets(maxWidth: 900, top: 8);
          final columns = context.isWide
              ? 6
              : context.hasLargeText
                  ? 2
                  : 3;
          Widget box(Widget child) => SliverToBoxAdapter(child: child);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: insets,
                sliver: SliverMainAxisGroup(
                  slivers: [
                    if (!kids || preferences.children.length > 1)
                      box(ChildPicker(editable: !kids)),
                    box(const SizedBox(height: 14)),
                    box(Text(l10n.stickersDescription,
                        style: theme.textTheme.bodyMedium)),
                    box(const SizedBox(height: 14)),
                    if (packets.isNotEmpty)
                      box(_Packets(
                        count: packets.length,
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            settings: ModalRoute.of(context)?.settings,
                            fullscreenDialog: true,
                            builder: (_) =>
                                _PacketScreen(packets, child: child, uid: uid),
                          ),
                        ),
                      )),
                    box(Row(
                      children: [
                        Expanded(
                          child: ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: have / all.length,
                                minHeight: 10,
                                backgroundColor: Look.lifted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(l10n.stickersCount(have, all.length),
                            style: theme.textTheme.titleMedium),
                      ],
                    )),
                    for (final page in StickerPage.values) ...[
                      box(Padding(
                        padding: const EdgeInsets.only(top: 26, bottom: 10),
                        child: Semantics(
                          header: true,
                          child: Text(page.title(l10n),
                              style: theme.textTheme.headlineSmall),
                        ),
                      )),
                      SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: (MediaQuery.sizeOf(context).width -
                                      insets.horizontal -
                                      10 * (columns - 1)) /
                                  columns +
                              MediaQuery.textScalerOf(context).scale(44),
                        ),
                        delegate: SliverChildListDelegate([
                          for (final sticker in all)
                            if (sticker.page == page)
                              _Slot(
                                sticker: sticker,
                                child: uid,
                                times: shows(sticker) ? won[sticker.id]! : 0,
                                onTap: () => _show(context, sticker, uid,
                                    times:
                                        shows(sticker) ? won[sticker.id]! : 0,
                                    kids: kids),
                              ),
                        ]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _show(BuildContext context, Sticker sticker, String uid,
      {required int times, required bool kids}) async {
    final scope = AppScope.of(context);
    final effect = switch (sticker.effectId) {
      final id? => scope.library.byId(id),
      null => null,
    };
    final feature =
        appFeatures.where((f) => f.id == sticker.featureId).firstOrNull;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        final theme = Theme.of(context);
        final left = Sticker.golden - times;
        return AlertDialog(
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 210,
                child: _StickerPicture(sticker, uid, times: times),
              ),
              const SizedBox(height: 14),
              Text(sticker.title(l10n),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                times == 0
                    ? sticker.page.how(l10n)
                    : left > 0
                        ? '${l10n.stickerTimes(times)}. '
                            '${l10n.stickerGoldIn(left)}'
                        : l10n.stickerTimes(times),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.close),
            ),
            if (!kids && (effect != null || feature != null))
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.stickerGo),
              ),
          ],
        );
      },
    );
    if (go == true && context.mounted) {
      if (effect != null) {
        await openPlayer(context, effect);
      } else {
        feature!.open(context);
      }
    }
  }
}

class _StickerPicture extends StatelessWidget {
  const _StickerPicture(this.sticker, this.child, {required this.times});

  final Sticker sticker;
  final String child;
  final int times;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          size: Size.infinite,
          painter: times == 0
              ? StickerGapPainter(sticker, child)
              : StickerPainter(sticker, child, gold: times >= Sticker.golden),
        ),
      );
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.sticker,
    required this.child,
    required this.times,
    required this.onTap,
  });

  final Sticker sticker;
  final String child;
  final int times;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = sticker.title(l10n);
    return Semantics(
      button: true,
      label: title,
      value: times == 0 ? l10n.stickerMissing : l10n.stickerTimes(times),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(Look.tileRadius),
          onTap: onTap,
          child: Column(
            children: [
              Expanded(child: _StickerPicture(sticker, child, times: times)),
              const SizedBox(height: 4),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(36),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      height: 1.25, color: times == 0 ? null : Look.paper),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The packets waiting to be opened.
class _Packets extends StatelessWidget {
  const _Packets({required this.count, required this.onOpen});

  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: MergeSemantics(
          child: Semantics(
            button: true,
            child: Card(
              margin: EdgeInsets.zero,
              color: Look.lifted,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 76,
                        height: 96,
                        child: CustomPaint(painter: StickerPacketPainter(0)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(context.l10n.stickerPackets(count),
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// One packet after another, each to tear open.
class _PacketScreen extends StatefulWidget {
  const _PacketScreen(this.packets, {required this.child, required this.uid});

  final List<Sticker> packets;
  final String child;
  final String uid;

  @override
  State<_PacketScreen> createState() => _PacketScreenState();
}

class _PacketScreenState extends State<_PacketScreen>
    with SingleTickerProviderStateMixin {
  late final _tear = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300));
  var _index = 0;
  var _open = false;

  @override
  void dispose() {
    _tear.dispose();
    super.dispose();
  }

  Sticker get _sticker => widget.packets[_index];

  void _tearOpen() {
    if (_open) {
      return;
    }
    unawaited(HapticFeedback.heavyImpact());
    final scope = AppScope.of(context);
    unawaited(
        scope.preferences.openStickerPacket(_sticker.id, child: widget.child));
    setState(() => _open = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _tear.value = 1;
    } else {
      unawaited(_tear.forward(from: 0));
    }
  }

  void _next() {
    if (_index + 1 >= widget.packets.length) {
      Navigator.of(context).pop();
      return;
    }
    _tear.value = 0;
    setState(() {
      _index++;
      _open = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final times = AppScope.of(context)
            .preferences
            .stickersOf(widget.child)[_sticker.id] ??
        1;
    final gold = times >= Sticker.golden;
    final last = _index + 1 >= widget.packets.length;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.stickers)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Expanded(
                    child: Semantics(
                      button: !_open,
                      label: _open ? _sticker.title(l10n) : l10n.stickerTear,
                      onTap: _open ? null : _tearOpen,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tearOpen,
                        onVerticalDragEnd: (_) => _tearOpen(),
                        onHorizontalDragEnd: (_) => _tearOpen(),
                        child: AnimatedBuilder(
                          animation: _tear,
                          builder: (context, _) => Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_tear.value < 1)
                                CustomPaint(
                                    painter: StickerPacketPainter(_tear.value)),
                              if (_tear.value > 0.4)
                                Transform.scale(
                                  scale: Curves.elasticOut.transform(
                                      ((_tear.value - 0.4) / 0.6).clamp(0, 1)),
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                          maxWidth: 380, maxHeight: 380),
                                      child: _StickerPicture(
                                          _sticker, widget.uid,
                                          times: times),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      !_open
                          ? l10n.stickerTear
                          : gold
                              ? l10n.stickerGolden
                              : l10n.stickerNew,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: _open ? Look.lamp : null),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(_open ? _sticker.title(l10n) : '',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 18),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56)),
                    onPressed: _open ? _next : _tearOpen,
                    child: Text(!_open
                        ? l10n.stickerOpen
                        : last
                            ? l10n.close
                            : l10n.next),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
