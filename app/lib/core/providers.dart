import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/api_client.dart';
import 'auth/auth_service.dart';
import 'config/app_config.dart';
import 'network/network_status.dart';

/// The core providers every feature may use. Features read these and nothing
/// from other features or from the host app.
/// THE login service (one interface, see auth_service.dart). main() overrides
/// it with the dev provider or Supabase; tests override it with a fake.
final authServiceProvider = Provider<AuthService>(
  (ref) => throw UnimplementedError('override authServiceProvider in main()'),
);

/// Where the API client gets its token: the login service.
final tokenSourceProvider = Provider<TokenSource>(
  (ref) => ref.watch(authServiceProvider),
);

/// Every request reports to the network status (banner, "offline" at once).
final apiClientProvider = Provider<ApiClient>((ref) {
  final net = ref.read(networkStatusProvider.notifier);
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokens: ref.watch(tokenSourceProvider),
    isOffline: () => ref.read(networkStatusProvider) == NetworkStatus.offline,
    onReached: net.reportReached,
    onUnreachable: net.reportUnreachable,
  );
});

/// Small on-device settings (e.g. the chosen question language).
/// main() overrides it with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('override sharedPreferencesProvider in main()'),
);
