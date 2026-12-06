import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Who is logged in, from GET /api/v1/me (the backend's app.users row).
/// The app routes by [role]; Supabase is used only for the login itself.
class Me {
  const Me({
    required this.id,
    required this.role,
    required this.preferredLanguage,
  });

  factory Me.fromJson(Map<String, dynamic> j) => Me(
    id: '${j['id']}',
    role: '${j['role']}',
    preferredLanguage: '${j['preferred_language'] ?? 'en'}',
  );

  final String id;

  /// student / counselor / admin
  final String role;
  final String preferredLanguage;

  bool get isStudent => role == 'student';
  bool get isCounselor => role == 'counselor';
}

/// Invalidate after log in / log out.
final meProvider = FutureProvider<Me>((ref) async {
  final data = await ref.watch(apiClientProvider).get('/api/v1/me');
  return Me.fromJson(Map<String, dynamic>.from(data as Map));
});
