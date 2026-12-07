// lib/screens/student/stress_result_screen.dart
// MindEase – XAI Stress Result breakdown (mirrors StressResultScreen)

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../config/scoring_config.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/stress_gauge.dart';

class StressResultScreen extends StatelessWidget {
  final CompoundStressResult result;
  final VoidCallback onNavigateToLibrary;
  final VoidCallback onReturnHome;

  const StressResultScreen({
    super.key,
    required this.result,
    required this.onNavigateToLibrary,
    required this.onReturnHome,
  });

  @override
  Widget build(BuildContext context) {
    final catColor = result.category == 'Low'
        ? AppColors.teal
        : result.category == 'Moderate'
            ? const Color(0xFFB87A28)
            : const Color(0xFFC95B50);
    final assessedDate = DateFormat('EEE dd MMM yyyy • hh:mm a')
        .format((result.assessedAt ?? DateTime.now()).toLocal());
    final summaryText = stressSummaryExplanation(result);
    final actions = recommendedNextActions(result);

    return SingleChildScrollView(
      child: Column(
        children: [
          // Top banner
          const Text(
            'Assessment & Habit Analysis',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.green,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const Text(
            'Your Stress Evaluation',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Assessed on $assessedDate',
            style: const TextStyle(fontSize: 11, color: AppColors.textMid),
          ),
          const SizedBox(height: 16),

          // Gauge card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: [
                StressGauge(
                  score: result.finalScore,
                  category: result.category,
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: catColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: catColor.withAlpha(80)),
                  ),
                  child: Text(
                    'Threshold: ${result.category == 'Low' ? '0–33 (Low)' : result.category == 'Moderate' ? '34–66 (Moderate)' : '67–100 (High)'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: catColor,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  summaryText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Project-defined wellbeing estimate, not a clinical diagnosis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: AppColors.textGray),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // XAI Factor Breakdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.layers_outlined,
                            color: AppColors.teal, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'XAI Factor Breakdown',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Weight Sum = 100%',
                      style: TextStyle(fontSize: 10, color: AppColors.textGray),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(color: Color(0xFFF0F5F2)),
                const SizedBox(height: 8),
                ...result.subScores.values.map((factor) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              factor.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: factor.skipped
                                    ? AppColors.textGray
                                    : AppColors.textDark,
                                decoration: factor.skipped
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  factor.skipped
                                      ? 'Skipped'
                                      : '${factor.effectiveWeight.toStringAsFixed(1)}% weight',
                                  style: const TextStyle(
                                      fontSize: 10, color: AppColors.textMid),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  factor.skipped
                                      ? '--'
                                      : '${factor.subScore}/100',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.teal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (!factor.skipped) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: factor.subScore / 100.0,
                              backgroundColor: AppColors.bgGreen,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                factor.subScore > 65
                                    ? AppColors.red
                                    : factor.subScore > 35
                                        ? AppColors.amber
                                        : AppColors.green,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                const Divider(color: Color(0xFFF0F5F2)),
                const SizedBox(height: 8),
                const Text(
                  'WHY THIS SCORE? (EXPLAINABLE AI):',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textGray,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                ...result.xaiExplanations.map((exp) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '• ',
                            style: TextStyle(
                              color: AppColors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              exp,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF4F6862),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Recommended Next Actions
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.bgGreen,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderGreen),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_outline,
                        color: AppColors.teal, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Recommended Next Actions',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...actions.map(
                  (act) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ',
                            style: TextStyle(
                                color: AppColors.teal,
                                fontWeight: FontWeight.bold)),
                        Expanded(
                          child: Text(
                            act,
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFF4F6862)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Action buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onNavigateToLibrary,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                'View Recommended Content for ${result.category} Stress',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onReturnHome,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.borderGreen),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Return to Dashboard',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMid,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
