// lib/config/supabase_config.dart

class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://aphiulrzclnzqybrvgok.supabase.co',
  );

  // Supports the new variable and the older variable for compatibility.
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue: 'sb_publishable_T9FSWcPyMimR0KRDQXhVQQ_NEamSq9E',
    ),
  );

  static bool get isConfigured =>
      url.startsWith('https://') &&
      !url.contains('YOUR_PROJECT') &&
      publishableKey.isNotEmpty &&
      publishableKey != 'YOUR_SUPABASE_PUBLISHABLE_KEY';
}
