import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/effects/effect.dart';
import '../effects/playback_controller.dart';
import 'app_text.dart';
import 'layout.dart';
import 'light_art.dart';
import 'look.dart';

/// The picture of an effect with its name on it, to tap.
class EffectCover extends StatelessWidget {
  const EffectCover({
    required this.effect,
    required this.onTap,
    this.style,
    this.radius = Look.tileRadius,
    this.selected = false,
    super.key,
  });

  final LightingEffect effect;
  final VoidCallback onTap;

  /// Of the name; a small title by default.
  final TextStyle? style;
  final double radius;

  /// With a frame of light around it.
  final bool selected;

  @override
  Widget build(BuildContext context) => PictureTile(
        picture: LightArt(effect),
        radius: radius,
        selected: selected,
        onTap: onTap,
        child: Text(
          context.l10n.effectName(effect),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: (style ?? Theme.of(context).textTheme.titleSmall)
              ?.copyWith(color: Look.paper),
        ),
      );
}

/// A [picture] with words at its foot, on a fade that keeps them readable
/// whatever the colours above. As tall as it is told to be, or as the words
/// need.
class PictureTile extends StatelessWidget {
  const PictureTile({
    required this.picture,
    required this.child,
    required this.onTap,
    this.radius = Look.tileRadius,
    this.selected = false,
    super.key,
  });

  final Widget picture;
  final Widget child;
  final VoidCallback onTap;
  final double radius;
  final bool selected;

  @override
  Widget build(BuildContext context) => Material(
        color: Look.wall,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: selected
              ? const BorderSide(color: Look.lamp, width: 4)
              : BorderSide.none,
        ),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            // A little above the foot, where the words hide less of it.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: 34,
              child: ExcludeSemantics(child: picture),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 104,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: Look.fade),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: DecoratedBox(
                    // Behind the words, however many.
                    decoration: const BoxDecoration(gradient: Look.veil),
                    child: SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 30, 14, 13),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// A face to tap, with its name below, on a light of its own.
class FaceTile extends StatelessWidget {
  const FaceTile({
    required this.painter,
    required this.label,
    required this.color,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  final CustomPainter painter;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: Look.wall,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Look.tileRadius),
            side: selected
                ? const BorderSide(color: Look.lamp, width: 4)
                : BorderSide.none,
          ),
          child: Ink(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.25),
                radius: 0.95,
                colors: [
                  color.withValues(alpha: selected ? 0.62 : 0.36),
                  color.withValues(alpha: selected ? 0.20 : 0.08),
                ],
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                child: Column(
                  children: [
                    Expanded(
                      child: CustomPaint(size: Size.infinite, painter: painter),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      flex: 0,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(color: Look.paper),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// A small picture of an effect, beside its name.
class EffectThumb extends StatelessWidget {
  const EffectThumb(this.effect, {this.size = 48, super.key});

  final LightingEffect effect;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: SizedBox.square(dimension: size, child: LightArt(effect)),
        ),
      );
}

/// An icon with a light behind it.
class LampIcon extends StatelessWidget {
  const LampIcon(this.icon,
      {this.color = Look.lamp, this.size = 44, super.key});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.34),
              color.withValues(alpha: 0.12),
            ],
          ),
        ),
        child: Icon(icon, size: size * 0.52, color: color),
      );
}

/// The picture at the top of a page about one thing to do. It makes room
/// for the controls while the lights play.
class PageBanner extends StatelessWidget {
  const PageBanner(this.motif, this.lights, {this.tall = false, super.key});

  final LightMotif motif;
  final List<Color> lights;

  /// For a page with little else on it: larger, and always in sight.
  final bool tall;

  @override
  Widget build(BuildContext context) {
    if (tall) {
      return _picture(context);
    }
    final playback = AppScope.of(context).playback;
    return ListenableBuilder(
      listenable: playback,
      child: _picture(context),
      builder: (context, picture) => AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: Alignment.bottomCenter,
        child: playback.status == PlaybackStatus.idle
            ? picture
            : const SizedBox(width: double.infinity),
      ),
    );
  }

  Widget _picture(BuildContext context) {
    // Lower on small screens and with very large text: the controls
    // matter more.
    final large = context.hasLargeText;
    final page = MediaQuery.sizeOf(context).height;
    final height = tall
        ? math.min(context.isWide ? 380.0 : 290.0, page * (large ? 0.18 : 0.34))
        : math.min(
            context.isWide ? 220.0 : 158.0, page * (large ? 0.11 : 0.19));
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Look.cardRadius),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                isComplex: true,
                painter: LightArtPainter(motif: motif, lights: lights, seed: 3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
