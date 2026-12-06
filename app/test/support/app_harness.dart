import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindease/core/auth/auth_service.dart';
import 'package:mindease/core/l10n/app_localizations.dart';
import 'package:mindease/core/providers.dart';
import 'package:mindease/core/theme/app_theme.dart';
import 'package:mindease/host/host_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_backend.dart';
import 'fake_api_client.dart';
import 'test_app.dart';

/// The whole app router (DEV mode: no login redirect) on a tall phone.
Future<GoRouter> pumpWholeApp(
  WidgetTester tester, {
  required String path,
  RoutedApiClient? api,
  List<Override> overrides = const [],
  Locale locale = enLocale,
  AuthGateway? auth,
}) async {
  tester.view.physicalSize = const Size(400, 900) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final sp = await SharedPreferences.getInstance();
  final router = buildHostRouter(
    RouterGate(isLoggedIn: null, introSeen: () => true, me: () => null),
    initialLocation: path,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        apiClientProvider.overrideWithValue(api ?? demoBackend()),
        authGatewayProvider.overrideWithValue(auth ?? FakeAuthGateway()),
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

/// The ProviderContainer of the pumped app.
class ProviderScopeHelper {
  static ProviderContainer of(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}
