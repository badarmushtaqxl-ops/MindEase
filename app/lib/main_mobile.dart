import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'core/auth/auth_service.dart';
import 'core/auth/dev_auth_service.dart';
import 'core/auth/session_store.dart';
import 'core/auth/me.dart';
import 'core/config/app_config.dart';
import 'core/l10n/app_language.dart';
import 'core/l10n/app_localizations.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding.dart';
import 'host/host_router.dart';

/// Student + Counselor app (Android).
///   flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.isConfigured) {
    runApp(const _ConfigMissingApp());
    return;
  }
  // Umayya's splash while the saved session and settings load.
  runApp(const _SplashApp());
  final shown = Stopwatch()..start();
  final prefs = await SharedPreferences.getInstance();
  final auth = await _loginService();
  await auth.restore(); // a saved session survives an app restart
  // Keep the splash on screen long enough to be seen.
  final rest = const Duration(milliseconds: 1200) - shown.elapsed;
  if (rest > Duration.zero) await Future<void>.delayed(rest);
  runApp(
    ProviderScope(
      // No silent automatic retries: errors show "Try again" (§20.4).
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(auth),
      ],
      child: const MindEaseApp(),
    ),
  );
}

/// The ONE login service: the backend's dev-only provider (AUTH_PROVIDER=dev,
/// until Supabase is connected) or Supabase Auth. Screens never know which.
Future<AuthService> _loginService() async {
  if (AppConfig.useDevAuth) {
    return DevAuthService(
      dio: Dio(
        BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      ),
      store: SecureSessionStore(),
      testStudentAllowed: AppConfig.devTools,
    );
  }
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  return SupabaseAuthService(Supabase.instance.client.auth);
}

/// Flutter makes every "ur" locale right-to-left; Roman Urdu is LTR.
Widget _direction(BuildContext context, Widget? child) {
  final latin = Localizations.localeOf(context).scriptCode == 'Latn';
  return latin
      ? Directionality(textDirection: TextDirection.ltr, child: child!)
      : child!;
}

class MindEaseApp extends ConsumerStatefulWidget {
  const MindEaseApp({super.key, this.useGoogleFonts = true});

  /// Off in tests (no font download).
  final bool useGoogleFonts;

  @override
  ConsumerState<MindEaseApp> createState() => _MindEaseAppState();
}

class _MindEaseAppState extends ConsumerState<MindEaseApp> {
  late final RouterRefresh _refresh;
  late final _router = buildHostRouter(
    RouterGate(
      isLoggedIn: () => ref.read(authServiceProvider).isLoggedIn,
      introSeen: () => ref.read(introSeenProvider),
      me: () => ref.read(meProvider).value,
    ),
    refresh: _refresh,
  );

  @override
  void initState() {
    super.initState();
    _refresh = RouterRefresh(
      ref.read(authServiceProvider).changes.map((change) {
        // New login or log out: ask the backend again who this is.
        ref.invalidate(meProvider);
        return change;
      }),
    );
    ref.listenManual(meProvider, (_, _) => _refresh.ping());
  }

  @override
  void dispose() {
    _router.dispose();
    _refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    return MaterialApp.router(
      title: 'MindEase',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
      routerConfig: _router,
      locale: language?.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: _direction,
    );
  }
}

class _SplashApp extends StatelessWidget {
  const _SplashApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(useGoogleFonts: false),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: _direction,
      home: const SplashScreen(),
    );
  }
}

class _ConfigMissingApp extends StatelessWidget {
  const _ConfigMissingApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(useGoogleFonts: false),
      home: const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Missing settings.\n\nRun with:\nflutter run -t lib/main_mobile.dart '
              '--dart-define-from-file=env/dev.json\n\n(copy env/dev.example.json to env/dev.json first)',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
