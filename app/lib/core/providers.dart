import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api/api_client.dart';
import 'auth/auth_service.dart';
import 'config/app_config.dart';

/// The core providers every feature may use. Features read these and nothing
/// from other features or from the host app.
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(Supabase.instance.client.auth),
);

final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authServiceProvider).changes,
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokens: ref.watch(authServiceProvider),
  ),
);
