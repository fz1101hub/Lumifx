import 'package:flutter/material.dart';

/// Words that change on their own: a screen reader says each new one as it
/// comes.
///
/// Not when the app's own voice is saying it already ([spoken]): of two
/// voices at once neither is understood. The words can still be found and
/// read by touch.
class Announced extends StatelessWidget {
  const Announced({required this.child, this.spoken = false, super.key});

  final bool spoken;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Semantics(liveRegion: !spoken, child: child);
}
