import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api_client.dart';

const enLocale = Locale('en');
const urLocale = Locale('ur');
const romanLocale = Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn');

/// A GoRouter app with [routes], a fake backend and the MindEase theme.
/// Unknown paths open a page that shows the path ("went to /home").
Future<GoRouter> pumpRoutes(
  WidgetTester tester, {
  required String initial,
  required List<RouteBase> routes,
  RoutedApiClient? api,
  List<Override> overrides = const [],
  Locale locale = enLocale,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final router = GoRouter(
    initialLocation: initial,
    routes: routes,
    errorBuilder: (_, state) => Scaffold(body: Text('went to ${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        apiClientProvider.overrideWithValue(api ?? RoutedApiClient()),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(useGoogleFonts: false),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Taps [key] after scrolling it into view.
Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  if (f.evaluate().isEmpty) {
    // Not built yet: further down a lazy list.
    await tester.scrollUntilVisible(
      f,
      200,
      // The page's list (text fields have their own sideways Scrollable).
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// One plain page for a test router.
class GoRouteHelper {
  static GoRoute page(String path, Widget child) =>
      GoRoute(path: path, builder: (_, _) => child);
}
