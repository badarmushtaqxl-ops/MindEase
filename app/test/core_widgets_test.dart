import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindease/core/api/api_client.dart';
import 'package:mindease/core/theme/app_colors.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/core/widgets/not_diagnosis_note.dart';
import 'package:mindease/core/widgets/primary_button.dart';
import 'package:mindease/core/widgets/state_views.dart';

Widget host(Widget child) => MaterialApp(
  theme: AppTheme.light(useGoogleFonts: false),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

void main() {
  testWidgets('primary button is full-width dark green and tappable', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(PrimaryButton(label: 'Start check-in', onPressed: () => taps++)),
    );

    await tester.tap(find.text('Start check-in'));
    expect(taps, 1);

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final bg =
        button.style?.backgroundColor?.resolve({}) ??
        Theme.of(tester.element(find.byType(FilledButton)))
            .filledButtonTheme
            .style!
            .backgroundColor!
            .resolve({});
    expect(bg, AppColors.primary);
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('primary button shows a spinner and ignores taps while loading', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        PrimaryButton(label: 'Submit', loading: true, onPressed: () => taps++),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
  });

  testWidgets('not-a-diagnosis line has the exact required text', (
    tester,
  ) async {
    await tester.pumpWidget(host(const NotDiagnosisNote()));
    expect(
      find.text(
        'MindEase gives general support and is not a medical diagnosis.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('error view shows the backend message and a retry button', (
    tester,
  ) async {
    var retried = false;
    await tester.pumpWidget(
      host(
        ErrorView(
          error: const ApiException(
            code: 'wrong_role',
            message: 'Not for your role.',
          ),
          onRetry: () => retried = true,
        ),
      ),
    );

    expect(find.text('Not for your role.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });
}
