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

  /// DEV ONLY, until Supabase login is ready: skip the login screen and use
  /// the dev student's token made by scripts/dev_token.py (local database
  /// only). Always OFF in a release build, whatever env/dev.json says.
  static const devFakeLogin =
      bool.fromEnvironment('DEV_FAKE_LOGIN') && !kReleaseMode;
  static const devStudentToken = String.fromEnvironment('DEV_STUDENT_TOKEN');

  /// M11 community: hidden for now (DECISIONS 2026-12-06). Off unless built
  /// with FEATURE_COMMUNITY=true; the backend routes are off too.
  static const featureCommunity = bool.fromEnvironment('FEATURE_COMMUNITY');

  static bool get isConfigured => devFakeLogin
      ? devStudentToken.isNotEmpty
      : supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
