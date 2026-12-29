import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Shared responsive rules. Widths are logical pixels.
abstract final class Breakpoints {
  /// Tablets and iPads, in portrait too: lists become grids and the
  /// player splits into two panes. Phones in landscape stay below it.
  static const double wide = 720;
}

extension LayoutContext on BuildContext {
  /// Whether the window is wide enough for the tablet layouts.
  bool get isWide => MediaQuery.sizeOf(this).width >= Breakpoints.wide;

  /// Whether the text is so large that two columns of pictures on a phone
  /// would break its words.
  bool get hasLargeText => MediaQuery.textScalerOf(this).scale(10) > 15;

  /// Pictures side by side: fewer when the text is large.
  int get pictureColumns => isWide
      ? hasLargeText
          ? 3
          : 4
      : hasLargeText
          ? 1
          : 2;

  /// Padding for a scrolling page whose content should not stretch
  /// wider than [maxWidth]: the list still fills the window (so it
  /// scrolls from its edges), but the content sits centred.
  EdgeInsets pageInsets({
    double maxWidth = 720,
    double horizontal = 20,
    double top = 20,
    double bottom = 20,
  }) {
    final width = MediaQuery.sizeOf(this).width;
    final side = math.max(horizontal, (width - maxWidth) / 2 + horizontal);
    return EdgeInsets.fromLTRB(side, top, side, bottom);
  }
}

/// A picture and its label, one above the other, in a tile of a fixed
/// size: made smaller when they do not fit (large text, a small phone,
/// long words), never cut off.
class FitTile extends StatelessWidget {
  const FitTile({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
          ),
        ),
      );
}
