import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api/api_client.dart';
import 'auth/auth_service.dart';
import 'config/app_config.dart';

/// The core providers every feature may use. Features read these and nothing
/// from other features or from the host app.
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(Supabase.instance.client.auth),
);

/// The login actions for the screens (tests override it with a fake).
final authGatewayProvider = Provider<AuthGateway>(
  (ref) => ref.watch(authServiceProvider),
);

final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authServiceProvider).changes,
);

/// Where the API client gets its token: Supabase login, or (dev only) the
/// dev student's token — main() overrides this when DEV_FAKE_LOGIN is on.
final tokenSourceProvider = Provider<TokenSource>(
  (ref) => ref.watch(authServiceProvider),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokens: ref.watch(tokenSourceProvider),
  ),
);

/// Small on-device settings (e.g. the chosen question language).
/// main() overrides it with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('override sharedPreferencesProvider in main()'),
);
