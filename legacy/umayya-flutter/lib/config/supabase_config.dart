// lib/config/supabase_config.dart

class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '', // from --dart-define / env file only
  );

  // Supports the new variable and the older variable for compatibility.
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: '', // from --dart-define / env file only
    ),
  );

  static bool get isConfigured =>
      url.startsWith('https://') &&
      !url.contains('YOUR_PROJECT') &&
      publishableKey.isNotEmpty &&
      publishableKey != 'YOUR_SUPABASE_PUBLISHABLE_KEY';
}
