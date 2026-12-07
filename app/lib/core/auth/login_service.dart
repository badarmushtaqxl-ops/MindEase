import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../config/app_config.dart';
import 'auth_service.dart';
import 'dev_auth_service.dart';
import 'session_store.dart';

/// The ONE login service for both apps (phone and admin web): the backend's
/// dev-only provider (AUTH_PROVIDER=dev, until Supabase is connected) or
/// Supabase Auth. Screens never know which.
Future<AuthService> createLoginService({
  bool testStudentAllowed = false,
}) async {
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
      testStudentAllowed: testStudentAllowed,
    );
  }
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  return SupabaseAuthService(Supabase.instance.client.auth);
}
