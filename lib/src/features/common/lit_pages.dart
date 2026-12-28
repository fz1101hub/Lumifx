import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'look.dart';

/// Puts every page in the same room: night all around and, from above, the
/// soft light of a lamp. The pages move as [_inner] moves them.
class LitPages extends PageTransitionsBuilder {
  const LitPages(this._inner);

  final PageTransitionsBuilder _inner;

  static const theme = PageTransitionsTheme(builders: {
    TargetPlatform.android: LitPages(PredictiveBackPageTransitionsBuilder()),
    TargetPlatform.iOS: LitPages(CupertinoPageTransitionsBuilder()),
    TargetPlatform.macOS: LitPages(CupertinoPageTransitionsBuilder()),
    TargetPlatform.windows: LitPages(ZoomPageTransitionsBuilder()),
    TargetPlatform.linux: LitPages(ZoomPageTransitionsBuilder()),
  });

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _inner.delegatedTransition;

  @override
  Duration get transitionDuration => _inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _inner.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      _inner.buildTransitions<T>(
        route,
        context,
        animation,
        secondaryAnimation,
        DecoratedBox(
          decoration: const BoxDecoration(color: Look.night),
          child: DecoratedBox(
            decoration: const BoxDecoration(gradient: Look.lamplight),
            child: child,
          ),
        ),
      );
}
