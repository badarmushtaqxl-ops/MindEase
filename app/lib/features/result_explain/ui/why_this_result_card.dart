import 'package:fl_chart/fl_chart.dart';

import '../../../core/motion/motion.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/not_diagnosis_note.dart';
import '../../../core/widgets/state_views.dart';
import '../data/explanation_api.dart';
import '../data/explanation_models.dart';

/// "Why this result?" (M5): headline, a bar chart of what added to the score
/// (red, up) or helped lower it (green, down), the top 3 reasons with a small
/// action, and "Why this diary score?" word chips. Colour is never the only
/// signal: every bar also has a label, a sign and an arrow.
///
/// Reusable: Umayya's result screen puts `WhyThisResultCard(resultId: …)`
/// under her level card.
class WhyThisResultCard extends ConsumerWidget {
  const WhyThisResultCard({super.key, required this.resultId, this.language});

  final String resultId;

  /// 'en' | 'ur' | 'ur_latn'. Default: the app's language.
  final String? language;

  static String languageOf(BuildContext context) {
    final locale = Localizations.localeOf(context);
    if (locale.languageCode != 'ur') return 'en';
    return locale.scriptCode == 'Latn' ? 'ur_latn' : 'ur';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = language ?? languageOf(context);
    final expl = ref.watch(explanationProvider(resultId));
    // The card opens smoothly from the loading space to its full height.
    return AnimatedSize(
      duration: Motion.of(context, Motion.slow),
      curve: Motion.move,
      alignment: Alignment.topCenter,
      child: expl.when(
        loading: () =>
            const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(explanationProvider(resultId)),
        ),
        data: (x) => FadeSlideIn(
          child: Directionality(
            textDirection: lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
            child: _ExplanationBody(explanation: x, lang: lang),
          ),
        ),
      ),
    );
  }
}

class _ExplanationBody extends StatelessWidget {
  const _ExplanationBody({required this.explanation, required this.lang});

  final Explanation explanation;
  final String lang;

  TextStyle? _style(TextStyle? base) =>
      lang == 'ur' ? AppTheme.urdu(base).copyWith(height: 1.8) : base;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final x = explanation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          key: const ValueKey('why-result'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.explainTitle, style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                x.headline.of(lang),
                key: const ValueKey('why-headline'),
                style: _style(text.titleMedium),
              ),
              const SizedBox(height: 4),
              Text(
                x.referenceNote.of(lang),
                style: _style(
                  text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 16),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SizedBox(
                  height: 180,
                  child: _ContributionChart(pieces: x.pieces),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.explainChartHint,
                style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 10),
              for (final (i, p) in x.pieces.indexed)
                _PieceRow(number: i + 1, piece: p, lang: lang, style: _style),
              if (x.reasons.isNotEmpty) const Divider(height: 28),
              for (final r in x.reasons.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.arrow_upward_rounded,
                        size: 20,
                        color: AppColors.levelHigh,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.text.of(lang),
                              style: _style(text.bodyMedium),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              r.action.of(lang),
                              style: _style(
                                text.bodySmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (!x.helped.isEmpty)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.arrow_downward_rounded,
                      size: 20,
                      color: AppColors.levelLow,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        x.helped.of(lang),
                        style: _style(text.bodyMedium),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          key: const ValueKey('why-diary'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.explainDiaryTitle, style: text.titleMedium),
              const SizedBox(height: 10),
              if (!x.diaryEffect.isEmpty) ...[
                _DiaryEffect(
                  text: x.diaryEffect.of(lang),
                  phi: [
                    for (final p in x.pieces)
                      if (p.key == 'diary') p.phi,
                  ].fold(0.0, (a, b) => a + b),
                  style: _style(text.bodyMedium),
                ),
                const SizedBox(height: 10),
              ],
              if (x.diaryWords.isEmpty)
                Text(
                  l10n.explainNoWords,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                )
              else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final w in x.diaryWords) _WordChip(word: w)],
                ),
                for (final line in [x.diaryRaisedLine, x.diaryLoweredLine])
                  if (!line.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(line.of(lang), style: _style(text.bodySmall)),
                    ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        NotDiagnosisNote(text: l10n.notDiagnosis),
      ],
    );
  }
}

/// The diary's own effect: down (green) when a calm diary lowered the
/// score, up (red) when a stressed one raised it, flat for an ordinary day.
class _DiaryEffect extends StatelessWidget {
  const _DiaryEffect({required this.text, required this.phi, this.style});

  final String text;
  final double phi;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = phi.abs() < 2
        ? (Icons.remove_rounded, AppColors.textMuted)
        : phi < 0
        ? (Icons.arrow_downward_rounded, AppColors.levelLow)
        : (Icons.arrow_upward_rounded, AppColors.levelHigh);
    return Row(
      key: const ValueKey('why-diary-effect'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// Bars in the same order as the numbered list under them.
class _ContributionChart extends StatelessWidget {
  const _ContributionChart({required this.pieces});

  final List<ExplanationPiece> pieces;

  @override
  Widget build(BuildContext context) {
    final maxAbs = pieces.fold<double>(
      1,
      (m, p) => p.phi.abs() > m ? p.phi.abs() : m,
    );
    // The bars grow from the middle line to their value once; the scale is
    // fixed from the start so nothing jumps.
    return GrowIn(
      value: 1,
      delay: Motion.fast,
      builder: (context, t) => _chart(maxAbs, t),
    );
  }

  Widget _chart(double maxAbs, double t) {
    return BarChart(
      key: const ValueKey('why-chart'),
      duration: Duration.zero,
      BarChartData(
        minY: -maxAbs * 1.15,
        maxY: maxAbs * 1.15,
        alignment: BarChartAlignment.spaceAround,
        barTouchData: BarTouchData(enabled: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxAbs,
          getDrawingHorizontalLine: (v) => FlLine(
            color: v == 0 ? AppColors.textMuted : AppColors.border,
            strokeWidth: v == 0 ? 1.2 : 0.6,
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) => Text(
                '${v.toInt() + 1}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
        barGroups: [
          for (final (i, p) in pieces.indexed)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: p.phi * t,
                  width: 14,
                  color: p.phi >= 0 ? AppColors.levelHigh : AppColors.levelLow,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PieceRow extends StatelessWidget {
  const _PieceRow({
    required this.number,
    required this.piece,
    required this.lang,
    required this.style,
  });

  final int number;
  final ExplanationPiece piece;
  final String lang;
  final TextStyle? Function(TextStyle?) style;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final up = piece.phi > 0;
    final down = piece.phi < 0;
    final color = up
        ? AppColors.levelHigh
        : down
        ? AppColors.levelLow
        : AppColors.textMuted;
    final sign = up ? '+' : (down ? '−' : '');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 22, child: Text('$number', style: text.bodySmall)),
          Icon(
            up
                ? Icons.arrow_upward_rounded
                : down
                ? Icons.arrow_downward_rounded
                : Icons.remove_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(piece.label.of(lang), style: style(text.bodyMedium)),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '$sign${piece.phi.abs().toStringAsFixed(1)}',
              style: text.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({required this.word});

  final DiaryWord word;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = word.raised ? AppColors.levelHigh : AppColors.levelLow;
    final isUrdu = RegExp(r'[؀-ۿ]').hasMatch(word.word);
    return Chip(
      avatar: Icon(
        word.raised ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
        size: 16,
        color: color,
      ),
      label: Text(
        word.word,
        style: isUrdu ? AppTheme.urdu(null).copyWith(height: 1.3) : null,
        semanticsLabel:
            '${word.word}, ${word.raised ? l10n.explainRaised : l10n.explainLowered}',
      ),
      backgroundColor: color.withValues(alpha: 0.10),
      side: BorderSide(color: color.withValues(alpha: 0.45)),
    );
  }
}
