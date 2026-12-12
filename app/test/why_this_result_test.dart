import 'dart:convert';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/theme/app_colors.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/features/result_explain/data/explanation_api.dart';
import 'package:mindease/features/result_explain/data/explanation_models.dart';
import 'package:mindease/features/result_explain/result_explain.dart';

/// The fixture is made by the REAL backend explain() (Q 72.5, D 70,
/// sleep 0 / screen 75 / steps 62.5), so the shapes match the API.
Explanation sample() => Explanation.fromJson(
  jsonDecode(File('test/fixtures/explanation_sample.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// The same result with a CALM diary (D below the middle: it lowered S).
Explanation calmSample() {
  final j = jsonDecode(
    File('test/fixtures/explanation_sample.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final e = j['explanation'] as Map<String, dynamic>;
  for (final p in e['pieces'] as List) {
    if ((p as Map)['key'] == 'diary') p['phi'] = -6.0;
  }
  e['diary_effect_i18n'] = {
    'en': 'Your diary sounded calm, so it lowered your score.',
    'ur': 'آپ کی ڈائری پرسکون لگی، اس لیے اس نے آپ کا اسکور کم کیا۔',
    'ur_latn':
        'Aap ki diary pursukoon lagi, is liye us ne aap ka score kam kiya.',
  };
  return Explanation.fromJson(j);
}

class FakeExplanationApi implements ExplanationApi {
  FakeExplanationApi({this.calm = false});

  final bool calm;

  @override
  Future<Explanation> get(String resultId) async =>
      calm ? calmSample() : sample();
}

Future<void> pumpCard(
  WidgetTester tester, {
  String? language,
  bool calm = false,
}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        explanationApiProvider.overrideWithValue(
          FakeExplanationApi(calm: calm),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(useGoogleFonts: false),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: WhyThisResultCard(resultId: 'r-1', language: language),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the headline, top 3 reasons, what helped and the chart', (
    tester,
  ) async {
    await pumpCard(tester);
    final e = sample();
    expect(find.text('Why this result?'), findsOneWidget);
    expect(find.text(e.headline.of('en')), findsOneWidget);
    expect(e.reasons, hasLength(3));
    for (final r in e.reasons) {
      expect(find.text(r.text.of('en')), findsOneWidget);
    }
    expect(
      find.text('Your sleep helped keep your stress lower today.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('bars: red goes up (added), green goes down (helped)', (
    tester,
  ) async {
    await pumpCard(tester);
    final chart = tester.widget<BarChart>(
      find.byKey(const ValueKey('why-chart')),
    );
    final rods = [for (final g in chart.data.barGroups) g.barRods.single];
    final e = sample();
    expect(rods, hasLength(e.pieces.length));
    for (final (i, rod) in rods.indexed) {
      expect(rod.toY, e.pieces[i].phi);
      if (rod.toY > 0) expect(rod.color, AppColors.levelHigh);
      if (rod.toY < 0) expect(rod.color, AppColors.levelLow);
    }
    // Never colour alone: each bar has a numbered row with a sign.
    expect(find.text('+6.0'), findsOneWidget); // diary
    expect(
      find.text('−3.3'),
      findsOneWidget,
    ); // sleep 0 h: 0.2 × 1/3 × (0 − 50)
  });

  testWidgets('"Why this diary score?" shows the word chips', (tester) async {
    await pumpCard(tester);
    expect(find.text('Why this diary score?'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'exam'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'نیند'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'shukar'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsWidgets);
  });

  testWidgets('a stressed diary is shown as raising the score', (tester) async {
    await pumpCard(tester);
    final row = find.byKey(const ValueKey('why-diary-effect'));
    expect(row, findsOneWidget);
    expect(
      find.text('Your diary showed signs of stress, so it raised your score.'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.byIcon(Icons.arrow_upward_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a calm diary is shown as lowering the score (3 languages)', (
    tester,
  ) async {
    await pumpCard(tester, calm: true);
    final row = find.byKey(const ValueKey('why-diary-effect'));
    expect(
      find.text('Your diary sounded calm, so it lowered your score.'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.byIcon(Icons.arrow_downward_rounded),
      ),
      findsOneWidget,
    );
    await pumpCard(tester, calm: true, language: 'ur');
    expect(
      find.text('آپ کی ڈائری پرسکون لگی، اس لیے اس نے آپ کا اسکور کم کیا۔'),
      findsOneWidget,
    );
    await pumpCard(tester, calm: true, language: 'ur_latn');
    expect(find.textContaining('Aap ki diary pursukoon lagi'), findsOneWidget);
  });

  testWidgets('works in Urdu (right-to-left) and Roman Urdu', (tester) async {
    final e = sample();
    await pumpCard(tester, language: 'ur');
    final ur = find.text(e.headline.of('ur'));
    expect(ur, findsOneWidget);
    expect(Directionality.of(tester.element(ur)), TextDirection.rtl);
    expect(e.headline.of('ur'), startsWith('آج کا ذہنی دباؤ'));

    await pumpCard(tester, language: 'ur_latn');
    final roman = find.text(e.headline.of('ur_latn'));
    expect(roman, findsOneWidget);
    expect(Directionality.of(tester.element(roman)), TextDirection.ltr);
    expect(find.text(e.reasons.first.text.of('ur_latn')), findsOneWidget);
  });
}
