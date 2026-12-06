import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/auth/dev_token_source.dart';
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
  // Umayya's splash while the login session and settings load.
  runApp(const _SplashApp());
  final prefs = await SharedPreferences.getInstance();
  if (!AppConfig.devFakeLogin) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
  }
  runApp(
    ProviderScope(
      // No silent automatic retries: errors show "Try again" (§20.4).
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        if (AppConfig.devFakeLogin) ...[
          tokenSourceProvider.overrideWithValue(
            const DevTokenSource(AppConfig.devStudentToken),
          ),
          authGatewayProvider.overrideWithValue(const DevAuthGateway()),
        ],
      ],
      child: const MindEaseApp(),
    ),
  );
}

/// Flutter makes every "ur" locale right-to-left; Roman Urdu is LTR.
Widget _direction(BuildContext context, Widget? child) {
  final latin = Localizations.localeOf(context).scriptCode == 'Latn';
  return latin
      ? Directionality(textDirection: TextDirection.ltr, child: child!)
      : child!;
}

class MindEaseApp extends ConsumerStatefulWidget {
  const MindEaseApp({super.key});

  @override
  ConsumerState<MindEaseApp> createState() => _MindEaseAppState();
}

class _MindEaseAppState extends ConsumerState<MindEaseApp> {
  late final RouterRefresh _refresh;
  late final _router = buildHostRouter(
    RouterGate(
      isLoggedIn: AppConfig.devFakeLogin
          ? null
          : () => ref.read(authServiceProvider).isLoggedIn,
      introSeen: () => ref.read(introSeenProvider),
      me: () => ref.read(meProvider).value,
    ),
    refresh: _refresh,
  );

  @override
  void initState() {
    super.initState();
    _refresh = RouterRefresh(
      AppConfig.devFakeLogin
          ? null
          : ref.read(authServiceProvider).changes.map((change) {
              // New login or log out: ask the backend again who this is.
              if (change.event != AuthChangeEvent.tokenRefreshed) {
                ref.invalidate(meProvider);
              }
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
      theme: AppTheme.light(),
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
