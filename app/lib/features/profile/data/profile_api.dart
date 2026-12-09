import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/me.dart';
import '../../../core/providers.dart';
import '../../../core/validation/credentials.dart';

/// The student's own profile (GET / PATCH /api/v1/me/profile). The backend
/// checks the same rules again (DECISIONS 2026-12-09).
class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.email,
    required this.age,
    required this.department,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> j) => StudentProfile(
    fullName: '${j['full_name'] ?? ''}',
    email: j['email'] as String?,
    age: (j['age'] as num?)?.toInt(),
    department: j['department'] as String?,
  );

  final String fullName;
  final String? email;
  final int? age;

  /// A code from credentials.dart `departments` (e.g. "cs").
  final String? department;

  bool get complete =>
      isValidName(fullName) && isValidAge(age) && isValidDepartment(department);
}

final profileProvider = FutureProvider<StudentProfile>((ref) async {
  final data = await ref.watch(apiClientProvider).get('/api/v1/me/profile');
  return StudentProfile.fromJson(Map<String, dynamic>.from(data as Map));
});

Future<StudentProfile> saveProfile(
  WidgetRef ref, {
  required String fullName,
  required int age,
  required String department,
}) async {
  final data = await ref
      .read(apiClientProvider)
      .patch(
        '/api/v1/me/profile',
        body: {
          'full_name': normalizeName(fullName),
          'age': age,
          'department': department,
        },
      );
  final saved = StudentProfile.fromJson(Map<String, dynamic>.from(data as Map));
  ref.invalidate(profileProvider);
  // The header greets by the first name (from /me).
  ref.invalidate(meProvider);
  return saved;
}
