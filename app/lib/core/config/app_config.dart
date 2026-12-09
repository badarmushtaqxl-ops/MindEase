import 'package:flutter/foundation.dart';

/// Build-time settings, passed with:
///   flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json
/// env/dev.json is NOT in git (copy env/dev.example.json). It holds only public
/// values: the Supabase URL, the publishable key and the backend URL.
/// No AI key, service key or model file is ever in the app (CLAUDE.md rule 8).
class AppConfig {
  const AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// 10.0.2.2 is "my computer" as seen from the Android emulator.
  /// On a real phone use your computer's LAN IP (e.g. http://192.168.1.5:8000).
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// Which login provider: "dev" = the backend's dev-only /api/v1/dev-auth
  /// (until the Supabase project is connected; it works only against a
  /// backend running with APP_ENV=dev), anything else = Supabase Auth.
  static const authProvider = String.fromEnvironment(
    'AUTH_PROVIDER',
    defaultValue: 'supabase',
  );
  static const useDevAuth = authProvider == 'dev';

  /// Developer helpers ("Continue as test student", reset today's check-in):
  /// dev login AND a debug/profile build — never in a release build.
  static const devTools = useDevAuth && !kReleaseMode;

  /// M11 community: hidden for now (DECISIONS 2026-12-06). Off unless built
  /// with FEATURE_COMMUNITY=true; the backend routes are off too.
  static const featureCommunity = bool.fromEnvironment('FEATURE_COMMUNITY');

  /// Where new students and counsellors sign up (admin "Add user" shares
  /// it): the student app in Chrome for the demo, or the APK's download page.
  static const signupLink = String.fromEnvironment(
    'SIGNUP_LINK',
    defaultValue: 'http://localhost:3000/',
  );

  static bool get isConfigured => useDevAuth
      ? apiBaseUrl.isNotEmpty
      : supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
