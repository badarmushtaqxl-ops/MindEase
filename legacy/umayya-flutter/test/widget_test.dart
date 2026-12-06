import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindease/main.dart';
import 'package:mindease/screens/onboarding_screens.dart';

void main() {
  testWidgets('MindEase application shell loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MindEaseApp(isConfigured: false));

    expect(find.byType(MindEaseApp), findsOneWidget);
  });

  testWidgets('Splash, Loading, and Transition screens render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: MindEaseSplashScreen()));
    expect(find.text('MindEase'), findsOneWidget);
    expect(find.text('Breathe'), findsOneWidget);
    expect(find.text('Reflect'), findsOneWidget);
    expect(find.text('Heal'), findsOneWidget);
    expect(find.text('Your Mental Wellness Companion ♡'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: MindEaseLoadingScreen()));
    expect(find.text('Taking a moment for your mind...'), findsOneWidget);
    expect(find.text("You're not alone ♡"), findsOneWidget);

    var started = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MindEaseTransitionScreen(onGetStarted: () => started = true),
      ),
    );
    expect(find.text('Good things take time...'), findsOneWidget);
    await tester.ensureVisible(find.text("Let's get started"));
    await tester.tap(find.text("Let's get started"));
    expect(started, isTrue);
  });
}
