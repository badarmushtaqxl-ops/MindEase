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

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
