import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/engine/light_frame.dart';
import '../effects/playback_controller.dart';
import 'lamp_row.dart';
import 'layout.dart';
import 'light_art.dart';
import 'look.dart';

/// A picture that stays while the lights play, with the lamps of the room
/// before it, each showing what it shows at this instant.
class LiveStage extends StatelessWidget {
  const LiveStage(this.motif, this.lights,
      {this.height, this.child, super.key});

  final LightMotif motif;
  final List<Color> lights;

  /// A third of the page by default, less with very large text.
  final double? height;

  /// In front of it all.
  final Widget? child;

  static double heightOf(BuildContext context) {
    final page = MediaQuery.sizeOf(context).height;
    final large = context.hasLargeText;
    return (page * (large ? 0.18 : 0.33)).clamp(110.0, 380.0);
  }

  @override
  Widget build(BuildContext context) {
    final playback = AppScope.of(context).playback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Look.cardRadius),
      child: SizedBox(
        height: height ?? heightOf(context),
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  isComplex: true,
                  painter:
                      LightArtPainter(motif: motif, lights: lights, seed: 3),
                ),
              ),
            ),
            ExcludeSemantics(
              child: ListenableBuilder(
                listenable: playback,
                builder: (context, _) {
                  final player = playback.player;
                  if (player == null ||
                      playback.status == PlaybackStatus.idle) {
                    return const SizedBox.shrink();
                  }
                  return StreamBuilder<List<LightFrame>>(
                    stream: player.frames,
                    builder: (context, _) => RepaintBoundary(
                      child: CustomPaint(
                        painter:
                            LampRowPainter(player.currentFrames, floor: 16),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (child case final child?) child,
          ],
        ),
      ),
    );
  }
}
