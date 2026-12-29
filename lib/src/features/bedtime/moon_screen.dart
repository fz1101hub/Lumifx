import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../../core/speech/speaker.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../common/live_stage.dart';
import '../common/look.dart';
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import 'moon.dart';

/// Tonight's moon: its phase drawn and named, how much is lit, when the
/// next full moon is, and the lamps showing it with a sentence before bed.
class MoonScreen extends StatelessWidget {
  const MoonScreen({super.key});

  static String phaseName(AppLocalizations l10n, MoonPhase phase) =>
      switch (phase) {
        MoonPhase.newMoon => l10n.moonNew,
        MoonPhase.waxingCrescent => l10n.moonWaxingCrescent,
        MoonPhase.firstQuarter => l10n.moonFirstQuarter,
        MoonPhase.waxingGibbous => l10n.moonWaxingGibbous,
        MoonPhase.full => l10n.moonFull,
        MoonPhase.waningGibbous => l10n.moonWaningGibbous,
        MoonPhase.lastQuarter => l10n.moonLastQuarter,
        MoonPhase.waningCrescent => l10n.moonWaningCrescent,
      };

  /// South of the equator, by the place chosen for the weather or for
  /// coming home (asked for nothing else).
  static bool _isSouth(BuildContext context) {
    final preferences = AppScope.of(context).preferences;
    final latitude =
        preferences.weatherPlace?.latitude ?? preferences.homeAway?.latitude;
    return latitude != null && latitude < 0;
  }

  Future<void> _show(BuildContext context, DateTime now) async {
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    final playback = scope.playback;
    final phase = phaseName(l10n, Moon.phaseOf(now));
    if (scope.preferences.soundOn) {
      final language =
          speechLanguage(Localizations.localeOf(context).languageCode);
      unawaited(() async {
        await scope.speaker.stop();
        await scope.speaker
            .speak(l10n.moonTonight(phase), language, style: SpeechStyle.story);
      }());
    }
    playback.setSleepTimer(null);
    await playback
        .switchEffect(Moon.effect(l10n.moon, now, south: _isSouth(context)));
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Tonight: at 9 in the evening of today.
    final today = AppScope.of(context).clock();
    final now = DateTime(today.year, today.month, today.day, 21);
    final lit = Moon.litOf(now);
    final phase = Moon.phaseOf(now);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moon)),
      body: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(painter: NightSkyPainter(moonlight: lit)),
              ),
            ),
          ),
          ListView(
            padding: context.pageInsets(),
            children: [
              Center(
                child: Semantics(
                  label: phaseName(l10n, phase),
                  excludeSemantics: true,
                  child: CustomPaint(
                    size: Size.square(LiveStage.heightOf(context) * 0.94),
                    painter: MoonPainter(
                      lit: lit,
                      onRight: Moon.isLitOnRight(now, south: _isSouth(context)),
                      light: LightColor.fromHex(Moon.moonlight).toColor(),
                      dark: LightColor.fromHex(Moon.night).toColor(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                phaseName(l10n, phase),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.moonLit((lit * 100).round())} · '
                '${l10n.moonFullIn(Moon.daysToFull(now))}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56)),
                onPressed: () => _show(context, now),
                icon: const Icon(Icons.nightlight_round),
                label: Text(l10n.moonShow),
              ),
              const SizedBox(height: 20),
              Text(l10n.moonDescription,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium),
              // Above the roofs.
              const SizedBox(height: 120),
            ],
          ),
        ],
      ),
    );
  }
}

/// The night the moon is in: stars, fewer when it is bright, and the roofs
/// of a village asleep.
class NightSkyPainter extends CustomPainter {
  const NightSkyPainter({required this.moonlight});

  /// How much of the moon is lit, 0 to 1.
  final double moonlight;

  @override
  bool shouldRepaint(NightSkyPainter old) => old.moonlight != moonlight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x000B1020), Color(0xFF131D46), Color(0xFF2B3A7A)],
            stops: [0, 0.45, 1],
          ).createShader(Offset.zero & size));
    final random = math.Random(29);
    for (var i = 0; i < 130 - (70 * moonlight).round(); i++) {
      final y = random.nextDouble() * 0.86;
      canvas.drawCircle(
          Offset(random.nextDouble() * w, y * h),
          0.5 + random.nextDouble() * 1.2,
          Paint()
            ..color = Look.paper.withValues(
                // Fainter behind the words.
                alpha:
                    (0.2 + 0.6 * random.nextDouble()) * (y < 0.4 ? 1 : 0.4)));
    }
    void hills(double y, double rise, Color color, double turn) {
      final path = Path()..moveTo(0, h);
      for (var i = 0; i <= 40; i++) {
        path.lineTo(
            w * i / 40, y - rise * (0.5 + 0.5 * math.sin(turn + i / 40 * 7)));
      }
      canvas.drawPath(path..lineTo(w, h), Paint()..color = color);
    }

    hills(h - 58, 34, const Color(0xFF1D2A5C), 1.2);
    var x = -10.0;
    while (x < w) {
      final wide = 34 + random.nextDouble() * 26;
      final tall = 26 + random.nextDouble() * 26;
      final top = h - 24 - tall;
      canvas.drawPath(
          Path()
            ..addRect(Rect.fromLTRB(x, top, x + wide, h))
            ..moveTo(x - 4, top)
            ..lineTo(x + wide / 2, top - wide * 0.48)
            ..lineTo(x + wide + 4, top)
            ..close(),
          Paint()..color = const Color(0xFF0A1024));
      if (random.nextDouble() < 0.45) {
        final pane = Rect.fromLTWH(x + wide * 0.36, top + 8, 8, 10);
        final glow = Rect.fromCircle(center: pane.center, radius: 22);
        canvas
          ..drawRect(
              glow,
              Paint()
                ..shader = const RadialGradient(
                  colors: [Color(0x80FFC46B), Color(0x00FFC46B)],
                ).createShader(glow))
          ..drawRect(pane, Paint()..color = const Color(0xFFFFDC9C));
      }
      x += wide + random.nextDouble() * 22;
    }
    hills(h - 8, 16, const Color(0xFF070B18), 3.4);
  }
}

/// The moon with [lit] of it lit (0..1), on the right or on the left.
class MoonPainter extends CustomPainter {
  const MoonPainter({
    required this.lit,
    required this.onRight,
    required this.light,
    required this.dark,
  });

  final double lit;
  final bool onRight;
  final Color light;
  final Color dark;

  @override
  void paint(Canvas canvas, Size size) {
    // The glow takes the rest of the room.
    final r = size.shortestSide * 0.36;
    final center = size.center(Offset.zero);
    final disc = Rect.fromCircle(center: center, radius: r);
    final halo = Rect.fromCircle(center: center, radius: size.shortestSide / 2);
    canvas.drawRect(
        halo,
        Paint()
          ..shader = RadialGradient(colors: [
            light.withValues(alpha: 0.12 + 0.48 * lit),
            light.withValues(alpha: 0.05 + 0.14 * lit),
            light.withValues(alpha: 0),
          ], stops: const [
            0.62,
            0.8,
            1
          ]).createShader(halo));
    canvas.drawCircle(
        center, r, Paint()..color = Color.lerp(dark, light, 0.13)!);
    // The lit half, then the terminator as half an ellipse: added for a
    // gibbous moon, taken away for a crescent.
    final side = onRight ? 1.0 : -1.0;
    final half = Path()
      ..addArc(disc, -math.pi / 2, side * math.pi)
      ..close();
    final width = r * (1 - 2 * lit).abs();
    final ellipse = Path()
      ..addOval(
          Rect.fromCenter(center: center, width: width * 2, height: r * 2));
    final shining = Path.combine(
        lit > 0.5 ? PathOperation.union : PathOperation.difference,
        half,
        ellipse);
    canvas
      ..drawPath(
          shining,
          Paint()
            ..shader = RadialGradient(colors: [
              Color.lerp(light, Colors.white, 0.55)!,
              light,
            ]).createShader(disc))
      ..save()
      ..clipPath(Path()..addOval(disc));
    // Seas and craters, where the sun does not reach as well.
    for (final (x, y, size) in const [
      (-0.36, -0.34, 0.27), (0.05, -0.52, 0.17), (0.32, -0.20, 0.20), //
      (-0.12, 0.02, 0.16), (-0.52, 0.18, 0.15), (0.12, 0.42, 0.22),
      (0.56, 0.24, 0.12), (-0.26, 0.58, 0.13), (0.62, -0.46, 0.09),
    ]) {
      final at = center + Offset(x * r, y * r);
      canvas
        ..drawCircle(at, size * r,
            Paint()..color = const Color(0xFF6D6A8A).withValues(alpha: 0.20))
        ..drawArc(
            Rect.fromCircle(center: at, radius: size * r),
            math.pi * 0.9,
            math.pi * 0.8,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.018
              ..color = const Color(0xFF3A3860).withValues(alpha: 0.22));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MoonPainter old) =>
      old.lit != lit || old.onRight != onRight;
}
