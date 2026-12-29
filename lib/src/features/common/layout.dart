import 'dart:math' as math;

import 'package:flutter/material.dart';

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

/// A button of the top bar written in words. It grows with the text only as
/// far as the bar's own title does: beyond that the bar has no room for it.
class BarButton extends StatelessWidget {
  const BarButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Shows that what it does is under way.
  final bool busy;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.34,
        child: TextButton(
          onPressed: onPressed,
          child: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        ),
      );
}

/// A [ListTile] with a button at its end, which goes below the words when
/// the text is large: beside them it would leave no room for either.
class ButtonTile extends StatelessWidget {
  const ButtonTile({
    required this.title,
    required this.button,
    this.leading,
    this.subtitle,
    this.onLongPress,
    this.minVerticalPadding,
    super.key,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget button;
  final VoidCallback? onLongPress;
  final double? minVerticalPadding;

  @override
  Widget build(BuildContext context) {
    final below = context.hasLargeText;
    final tile = ListTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: below ? null : button,
      onLongPress: onLongPress,
      minVerticalPadding: minVerticalPadding,
    );
    if (!below) {
      return tile;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: button,
          ),
        ),
      ],
    );
  }
}

/// A time of the day to choose: beside what it is for, or below it when the
/// text is large.
class TimeTile extends StatelessWidget {
  const TimeTile({
    required this.icon,
    required this.title,
    required this.time,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final TimeOfDay time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final below = context.hasLargeText;
    final shown = Text(
      MaterialLocalizations.of(context).formatTimeOfDay(time,
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context)),
      style: Theme.of(context).textTheme.titleMedium,
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: below ? shown : null,
      trailing: below ? null : shown,
      onTap: onTap,
    );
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
