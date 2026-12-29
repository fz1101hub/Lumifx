import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/cast/cast.dart';
import '../../core/effects/effect.dart';
import '../../core/problems.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/effect_list_screen.dart';
import '../home/feature_art.dart';
import 'story_tv.dart';

/// Turns the pictures on the television on and off. They stay on when this
/// page is left: a story is chosen next.
class StoryTvScreen extends StatefulWidget {
  const StoryTvScreen({super.key});

  @override
  State<StoryTvScreen> createState() => _StoryTvScreenState();
}

class _StoryTvScreenState extends State<StoryTvScreen> {
  var _noWifi = false;
  var _searching = false;
  final _found = <CastDevice>[];
  StreamSubscription<CastDevice>? _search;

  StoryTv get _tv => AppScope.of(context).storyTv!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tv.isOn && _search == null) {
      _look();
    }
  }

  @override
  void dispose() {
    unawaited(_search?.cancel());
    super.dispose();
  }

  Future<void> _start() async {
    var on = false;
    try {
      on = await _tv.open();
    } on Object catch (error, stack) {
      noteProblem('Stories on TV', error, stack);
    }
    if (!mounted) {
      return;
    }
    setState(() => _noWifi = !on);
    if (on) {
      _look();
    }
  }

  void _look() {
    unawaited(_search?.cancel());
    _found.clear();
    _searching = true;
    _search = AppScope.of(context).castDiscovery.discover().listen(
          (device) => setState(() => _found.add(device)),
          onError: (Object _) {},
          onDone: () => setState(() => _searching = false),
        );
    setState(() {});
  }

  Future<void> _cast(CastDevice device) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (!await _tv.castTo(device) &&
        mounted &&
        _tv.isOn &&
        _tv.castingTo == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: Text(l10n.storyTvCastFailed(device.name))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tv = _tv;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.storyTv)),
      body: ListenableBuilder(
        listenable: tv,
        builder: (context, _) => ListView(
          padding: context.pageInsets(),
          children: [
            const FeatureBanner('storyTv'),
            Text(l10n.storyTvAbout, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            if (!tv.isOn) ...[
              if (_noWifi)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off, color: theme.colorScheme.error),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l10n.storyTvNoWifi)),
                    ],
                  ),
                ),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.connected_tv),
                label: Text(l10n.storyTvStart),
              ),
            ] else ...[
              if (tv.screens > 0 || (tv.castingTo != null && !tv.castStarting))
                ..._ready(context),
              ..._casts(context, tv),
              const SizedBox(height: 20),
              _browser(context, tv.link!),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: tv.close,
                icon: const Icon(Icons.tv_off),
                label: Text(l10n.storyTvStop),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _ready(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return [
      Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.check_circle, color: theme.colorScheme.tertiary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(l10n.storyTvConnected,
                  style: theme.textTheme.titleMedium),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                EffectListScreen(kind: EffectKind.story, title: l10n.stories),
          ),
        ),
        icon: const Icon(Icons.auto_stories_outlined),
        label: Text(l10n.storyTvChoose),
      ),
      const SizedBox(height: 24),
    ];
  }

  List<Widget> _casts(BuildContext context, StoryTv tv) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return [
      Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              // Names of products: the same in every language.
              child: Text('Chromecast · Google TV',
                  style: theme.textTheme.titleMedium),
            ),
          ),
          if (!_searching)
            IconButton(
              tooltip: l10n.retry,
              onPressed: _look,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      for (final device in _found)
        Card(
          child: ListTile(
            leading: Icon(tv.castingTo?.id == device.id
                ? Icons.cast_connected
                : Icons.cast),
            title: Text(device.name),
            selected: tv.castingTo?.id == device.id,
            trailing: tv.castingTo?.id != device.id
                ? null
                : tv.castStarting
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : IconButton(
                        tooltip: l10n.stop,
                        onPressed: tv.stopCasting,
                        icon: const Icon(Icons.close),
                      ),
            onTap: tv.castingTo?.id == device.id ? null : () => _cast(device),
          ),
        ),
      if (_searching)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.storyTvCastSearching)),
            ],
          ),
        )
      else if (_found.isEmpty)
        Text(l10n.storyTvCastNone,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
    ];
  }

  /// The address and the code, large: they are read from the sofa's other
  /// end while typing them.
  Widget _browser(BuildContext context, Uri link) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final code = link.queryParameters['c']!;
    Widget toType(String text, {String? spoken}) => Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              text,
              semanticsLabel: spoken,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.headlineMedium
                  ?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.storyTvBrowser, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 8),
        Text(l10n.storyTvAddress),
        toType('${link.host}:${link.port}'),
        Text(l10n.storyTvCode),
        toType('${code.substring(0, 3)} ${code.substring(3)}',
            spoken: code.split('').join(' ')),
      ],
    );
  }
}
