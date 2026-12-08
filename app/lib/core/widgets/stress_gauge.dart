import 'dart:math';

import '../motion/motion.dart';

import 'package:flutter/material.dart';

import '../models/stress_level.dart';
import '../theme/app_colors.dart';
import 'level_badge.dart';

/// Half-circle stress gauge (Umayya's design). The score AND the level both
/// come from the backend; the colour follows the level it gave, so the app
/// never applies cut-offs itself (rule 5).
class StressGauge extends StatelessWidget {
  const StressGauge({
    super.key,
    required this.score,
    required this.level,
    required this.outOfLabel,
  });

  /// 0–100, from the backend.
  final double score;
  final StressLevel level;

  /// "/ 100" in the app language.
  final String outOfLabel;

  /// Up to 2 decimals, no needless zeros (72.5, 69.75, 40). Never rounded to
  /// 1 decimal: 67.49 is Moderate and must not look like 67.5 (High).
  static String format(double v) => v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');

  static Color colorFor(StressLevel level) => switch (level) {
    StressLevel.low => AppColors.green,
    StressLevel.moderate => AppColors.amber,
    StressLevel.high => AppColors.red,
  };

  /// How long the arc and the number take to reach the score.
  static const fill = Motion.slow;

  @override
  Widget build(BuildContext context) {
    // The arc and the number rise together from 0 to the score once; the
    // last frame shows exactly the backend's score (never a rounded one).
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: score),
          duration: Motion.of(context, fill),
          curve: Motion.enter,
          builder: (context, v, _) => SizedBox(
            height: 130,
            width: 220,
            child: CustomPaint(
              painter: _GaugePainter(
                fraction: (v / 100).clamp(0.0, 1.0),
                color: colorFor(level),
              ),
              child: Align(
                alignment: const Alignment(0, 0.55),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: format(score),
                      excludeSemantics: true,
                      child: Text(
                        v == score ? format(score) : v.toStringAsFixed(0),
                        key: const ValueKey('gauge-score'),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textDark,
                          height: 1,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      outOfLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMid,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // The level arrives right after the number.
        FadeSlideIn(
          delay: fill,
          child: LevelBadge(level: level),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.92);
    final radius = min(size.width / 2, size.height) * 0.82;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, pi, pi, false, stroke..color = AppColors.bgGreen);
    canvas.drawArc(rect, pi, pi * fraction, false, stroke..color = color);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction || old.color != color;
}
