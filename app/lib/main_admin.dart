import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/login_service.dart';
import 'core/config/app_config.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/admin/admin.dart';

/// Admin portal (web, M10). Same login as the app; only role = admin gets in.
///   flutter run -t lib/main_admin.dart -d chrome --web-port 5555 --dart-define-from-file=env/admin.json
///   flutter build web -t lib/main_admin.dart --dart-define-from-file=env/admin.json
/// env/admin.json: like env/dev.json, but API_BASE_URL is http://localhost:8000
/// (Chrome runs on this computer) — copy env/admin.example.json.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!AppConfig.isConfigured) {
    runApp(const _ConfigMissingApp());
    return;
  }
  final auth = await createLoginService();
  await auth.restore(); // a saved session survives a page reload
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [authServiceProvider.overrideWithValue(auth)],
      child: const AdminPortalApp(),
    ),
  );
}

class _ConfigMissingApp extends StatelessWidget {
  const _ConfigMissingApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(useGoogleFonts: false),
      home: const Scaffold(
        body: Center(
          child: Text(
            'Missing settings.\n\nRun with:\nflutter run -t lib/main_admin.dart -d chrome '
            '--web-port 5555 --dart-define-from-file=env/admin.json\n\n'
            '(copy env/admin.example.json to env/admin.json first)',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
