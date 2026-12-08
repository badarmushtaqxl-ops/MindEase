import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/models/stress_level.dart';
import 'package:mindease/core/motion/motion.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/core/widgets/state_views.dart';
import 'package:mindease/core/widgets/stress_gauge.dart';

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(useGoogleFonts: false),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: c!,
    ),
    home: Scaffold(body: Center(child: child)),
  ),
);

String gaugeText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('gauge-score'))).data!;

void main() {
  test('every motion stays within 150–400 ms', () {
    for (final d in [Motion.fast, Motion.medium, Motion.slow]) {
      expect(d.inMilliseconds, inInclusiveRange(150, 400));
    }
    expect(StressGauge.fill, Motion.slow);
  });

  testWidgets('the gauge counts up and ends on the exact score', (
    tester,
  ) async {
    await pump(
      tester,
      const StressGauge(
        score: 67.49,
        level: StressLevel.moderate,
        outOfLabel: '/ 100',
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(gaugeText(tester), isNot('67.49')); // still rising
    await tester.pumpAndSettle();
    expect(gaugeText(tester), '67.49'); // never rounded to 67.5
  });

  testWidgets('reduce motion: the score is there at once', (tester) async {
    await pump(
      tester,
      const StressGauge(
        score: 72.5,
        level: StressLevel.high,
        outOfLabel: '/ 100',
      ),
      reduceMotion: true,
    );
    await tester.pump();
    expect(gaugeText(tester), '72.5');
    await tester.pumpAndSettle();
  });

  testWidgets('count-up ends on the number and reads it whole', (
    tester,
  ) async {
    await pump(
      tester,
      CountUp(value: 18, format: (v) => v.round().toString()),
    );
    await tester.pumpAndSettle();
    expect(find.text('18'), findsOneWidget);
    expect(find.bySemanticsLabel('18'), findsOneWidget);
  });

  testWidgets('skeletons pulse while loading and stay still with reduce '
      'motion', (tester) async {
    await pump(tester, const SkeletonList(count: 2));
    expect(find.byKey(const ValueKey('skeleton-list')), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
    await pump(tester, const SkeletonList(count: 2), reduceMotion: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the success check draws itself', (tester) async {
    await pump(tester, const SuccessCheck());
    expect(find.byKey(const ValueKey('success-check')), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('empty view shows its message after a short rise', (
    tester,
  ) async {
    await pump(tester, const EmptyView(message: 'Nothing here yet.'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet.'), findsOneWidget);
  });
}
