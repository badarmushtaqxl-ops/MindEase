// lib/widgets/common/stress_gauge.dart
// Semi-circular stress gauge matching the web StressGauge component.

import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../theme/app_theme.dart';

class StressGauge extends StatelessWidget {
  final int score;
  final String category;
  final VoidCallback? onTakeAssessment;

  const StressGauge({
    super.key,
    required this.score,
    required this.category,
    this.onTakeAssessment,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 130,
          child: CustomPaint(
            painter: _GaugePainter(score: score),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 60),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textDark,
                        height: 1,
                      ),
                    ),
                    const Text(
                      '/ 100',
                      style: TextStyle(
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
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: category == 'Low'
                ? AppColors.bgGreen
                : category == 'Moderate'
                    ? const Color(0xFFFAF0E2)
                    : const Color(0xFFFAECE8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: category == 'Low'
                  ? AppColors.borderGreen
                  : category == 'Moderate'
                      ? const Color(0xFFECD5B8)
                      : const Color(0xFFEFC6BF),
            ),
          ),
          child: Text(
            '$category Stress',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: category == 'Low'
                  ? AppColors.teal
                  : category == 'Moderate'
                      ? const Color(0xFFB87A28)
                      : const Color(0xFFC95B50),
            ),
          ),
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  final int score;

  _GaugePainter({required this.score});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.75);
    final radius = size.width * 0.42;
    const startAngle = pi;

    // Background arc segments: green → amber → red
    final segmentPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    // Low (green) 0-34%
    segmentPaint.color = AppColors.green.withAlpha(80);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      pi,
      pi * 0.34,
      false,
      segmentPaint,
    );

    // Moderate (amber) 34-65%
    segmentPaint.color = AppColors.amber.withAlpha(80);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      pi + pi * 0.34,
      pi * 0.31,
      false,
      segmentPaint,
    );

    // High (red) 65-100%
    segmentPaint.color = AppColors.red.withAlpha(80);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      pi + pi * 0.65,
      pi * 0.35,
      false,
      segmentPaint,
    );

    // Active filled arc
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = score >= 66
          ? AppColors.red
          : score >= 35
              ? AppColors.amber
              : AppColors.green;

    final activeSweep = pi * (score / 100.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );

    // Needle
    final needleAngle = pi + pi * (score / 100.0);
    const needleLen = 0.35;
    final needlePaint = Paint()
      ..color = AppColors.textDark
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * needleLen * cos(needleAngle),
        center.dy + radius * needleLen * sin(needleAngle),
      ),
      needlePaint,
    );

    // Center dot
    canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = AppColors.textDark
          ..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) => oldDelegate.score != score;
}
