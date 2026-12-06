import 'package:intl/intl.dart';
// lib/models/app_models.dart
// MindEase – shared data models mirroring the Supabase PostgreSQL schema

enum UserRole { admin, student, counsellor }

enum StressCategory { low, moderate, high }

enum AppointmentStatus { pending, confirmed, rejected, completed, cancelled }

String appointmentStatusLabel(AppointmentStatus status) {
  switch (status) {
    case AppointmentStatus.pending:
      return 'Pending';
    case AppointmentStatus.confirmed:
      return 'Confirmed';
    case AppointmentStatus.rejected:
      return 'Rejected';
    case AppointmentStatus.completed:
      return 'Completed';
    case AppointmentStatus.cancelled:
      return 'Cancelled';
  }
}

StressCategory stressCategoryFromScore(int score) {
  if (score >= 67) return StressCategory.high;
  if (score >= 34) return StressCategory.moderate;
  return StressCategory.low;
}

String stressCategoryLabel(StressCategory cat) {
  switch (cat) {
    case StressCategory.low:
      return 'Low';
    case StressCategory.moderate:
      return 'Moderate';
    case StressCategory.high:
      return 'High';
  }
}

/// Returns YYYY-MM-DD in the device's local timezone (avoids UTC date drift).
String localDateStr([DateTime? dt]) {
  final d = (dt ?? DateTime.now()).toLocal();
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? department;
  final String? title;
  final String fee;
  bool shareDataWithCounsellor;
  bool isActive;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.department,
    this.title,
    this.fee = 'Free',
    this.shareDataWithCounsellor = false,
    this.isActive = true,
  });

  factory UserProfile.fromSupabase(Map<String, dynamic> row) {
    final rawRole = row['role']?.toString().toLowerCase();
    final UserRole role;
    if (rawRole == 'admin') {
      role = UserRole.admin;
    } else if (rawRole == 'counsellor' || rawRole == 'counselor') {
      role = UserRole.counsellor;
    } else if (rawRole == 'student') {
      role = UserRole.student;
    } else {
      throw FormatException('Unsupported MindEase account role: $rawRole');
    }
    return UserProfile(
      id: row['id'] as String,
      name: (row['full_name'] ?? row['name'] ?? 'User') as String,
      email: (row['email'] ?? '') as String,
      role: role,
      department: row['department'] as String?,
      title: row['title'] as String?,
      fee: (row['fee'] as String?) ?? 'Free',
      shareDataWithCounsellor:
          (row['share_data_with_counsellor'] as bool?) ?? false,
      isActive: row['is_active'] == true,
    );
  }
}

class StressAssessment {
  final String id;
  final String studentId;
  final int score;
  final StressCategory category;
  final String date;
  final String kind; // 'questionnaire' | 'combined'
  final List<String> factors;
  final Map<String, dynamic>? subScores;

  const StressAssessment({
    required this.id,
    required this.studentId,
    required this.score,
    required this.category,
    required this.date,
    this.kind = 'combined',
    this.factors = const [],
    this.subScores,
  });

  factory StressAssessment.fromSupabase(Map<String, dynamic> row) {
    final rawCat = (row['level'] ?? row['category'] ?? 'Low').toString();
    final cat = rawCat == 'High' || rawCat == 'Severe'
        ? StressCategory.high
        : rawCat == 'Moderate'
            ? StressCategory.moderate
            : StressCategory.low;
    return StressAssessment(
      id: row['id'].toString(),
      studentId: (row['user_id'] ?? row['student_id']).toString(),
      score: ((row['final_score'] ?? row['score'] ?? 0) as num).round(),
      category: cat,
      date: (row['created_at'] ??
              row['result_date'] ??
              DateTime.now().toIso8601String())
          .toString(),
      kind: (row['kind'] as String?) ?? 'combined',
      factors: (row['factors'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      subScores: row['sub_scores'] as Map<String, dynamic>?,
    );
  }
}

class DailyHabit {
  final String id;
  final String studentId;
  final String date; // YYYY-MM-DD
  final double? sleepHours;
  final double? screenTimeHours;
  final int? stepCount;

  const DailyHabit({
    required this.id,
    required this.studentId,
    required this.date,
    this.sleepHours,
    this.screenTimeHours,
    this.stepCount,
  });

  factory DailyHabit.fromSupabase(Map<String, dynamic> row) {
    final sleep = row['sleep_hours'];
    final screen = row['screen_hours'] ?? row['screen_time_hours'];
    final steps = row['steps'] ?? row['step_count'];
    return DailyHabit(
      id: row['id'].toString(),
      studentId: (row['user_id'] ?? row['student_id']).toString(),
      date: (row['log_date'] ?? row['date']).toString().substring(0, 10),
      sleepHours: sleep == null ? null : (sleep as num).toDouble(),
      screenTimeHours: screen == null ? null : (screen as num).toDouble(),
      stepCount: steps == null ? null : (steps as num).toInt(),
    );
  }
}

class Appointment {
  final String id;
  final String studentId;
  final String studentName;
  final String counsellorId;
  final String counsellorName;
  final String date;
  final String time;
  final DateTime? scheduledAt;
  final String sessionType; // 'video' | 'voice' | 'chat'
  final String fee;
  AppointmentStatus status;
  final String? notes;

  Appointment({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.counsellorId,
    required this.counsellorName,
    required this.date,
    required this.time,
    this.scheduledAt,
    required this.sessionType,
    this.fee = 'Free',
    this.status = AppointmentStatus.pending,
    this.notes,
  });

  factory Appointment.fromSupabase(Map<String, dynamic> row) {
    final studentMap = row['student'] as Map<String, dynamic>?;
    final counsellorMap = row['counsellor'] as Map<String, dynamic>?;
    final rawStatus = (row['status'] as String?) ?? 'pending';
    final scheduledRaw = row['scheduled_at']?.toString();
    final scheduled = scheduledRaw == null
        ? null
        : DateTime.tryParse(scheduledRaw)?.toLocal();
    final feeValue = (row['fee_pkr'] as num?)?.toInt() ?? 0;
    return Appointment(
      id: row['id'].toString(),
      studentId: row['student_id'] as String,
      studentName: (studentMap?['full_name'] as String?) ?? 'Student',
      counsellorId: (row['counselor_id'] ?? row['counsellor_id']).toString(),
      counsellorName: (counsellorMap?['full_name'] as String?) ?? 'Counsellor',
      date: scheduled == null
          ? ''
          : DateFormat('EEE dd MMM yyyy').format(scheduled),
      time: scheduled == null ? '' : DateFormat('hh:mm a').format(scheduled),
      scheduledAt: scheduled,
      sessionType: (row['mode'] ?? row['session_type'] ?? 'video').toString(),
      fee: feeValue <= 0 ? 'Free' : 'PKR $feeValue',
      status: AppointmentStatus.values.firstWhere(
        (s) => s.name == rawStatus,
        orElse: () => AppointmentStatus.pending,
      ),
      notes: row['notes'] as String?,
    );
  }
}

class ContentItem {
  final String id;
  final String title;
  final String type; // music, story, video, recitation, exercise
  final String language;
  final int durationMinutes;
  final String url;
  final String? thumbnail;
  final List<String> tags;
  final List<String> targetStressLevel;
  final String description;
  final double averageRatingDrop;
  final bool isFavourite;
  final bool isActive;
  final String? createdAt;

  const ContentItem({
    required this.id,
    required this.title,
    required this.type,
    this.language = 'English',
    required this.durationMinutes,
    required this.url,
    this.thumbnail,
    this.tags = const [],
    this.targetStressLevel = const [],
    this.description = '',
    this.averageRatingDrop = 0,
    this.isFavourite = false,
    this.isActive = true,
    this.createdAt,
  });

  factory ContentItem.fromSupabase(
    Map<String, dynamic> row, {
    double? avgDropOverride,
    bool isFavourite = false,
  }) {
    return ContentItem(
      id: row['id'].toString(),
      title: (row['title'] as String?) ?? '',
      type: (row['type'] as String?) ?? 'exercise',
      language: (row['language'] as String?) ?? 'English',
      durationMinutes:
          ((row['duration_min'] ?? row['duration_minutes']) as num?)?.toInt() ??
              5,
      url: (row['url'] as String?) ?? '',
      thumbnail: row['thumbnail'] as String?,
      tags:
          (row['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
              const [],
      targetStressLevel: (row['target_stress_level'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: (row['description'] as String?) ?? '',
      averageRatingDrop:
          avgDropOverride ?? (row['avg_improvement'] as num?)?.toDouble() ?? 0,
      isFavourite: isFavourite,
      isActive: row['is_active'] != false,
      createdAt: row['created_at']?.toString(),
    );
  }

  ContentItem copyWith({
    double? averageRatingDrop,
    bool? isFavourite,
    bool? isActive,
  }) {
    return ContentItem(
      id: id,
      title: title,
      type: type,
      language: language,
      durationMinutes: durationMinutes,
      url: url,
      thumbnail: thumbnail,
      tags: tags,
      targetStressLevel: targetStressLevel,
      description: description,
      averageRatingDrop: averageRatingDrop ?? this.averageRatingDrop,
      isFavourite: isFavourite ?? this.isFavourite,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}

class ActivityRating {
  final String id;
  final String userId;
  final String contentId;
  final int beforeRating;
  final int afterRating;
  final int dropScore;
  final String createdAt;

  const ActivityRating({
    required this.id,
    required this.userId,
    required this.contentId,
    required this.beforeRating,
    required this.afterRating,
    required this.dropScore,
    required this.createdAt,
  });

  factory ActivityRating.fromSupabase(Map<String, dynamic> row) {
    final before =
        ((row['stress_before'] ?? row['before_rating'] ?? 0) as num).toInt();
    final after =
        ((row['stress_after'] ?? row['after_rating'] ?? before) as num).toInt();
    return ActivityRating(
      id: row['id'].toString(),
      userId: row['user_id'] as String,
      contentId: row['content_id'].toString(),
      beforeRating: before,
      afterRating: after,
      dropScore: before - after,
      createdAt: (row['rated_at'] ?? row['created_at'] ?? '').toString(),
    );
  }
}

class SessionNote {
  final String id;
  final String counsellorId;
  final String studentId;
  final String text;
  final String createdAt;
  final String updatedAt;

  const SessionNote({
    required this.id,
    required this.counsellorId,
    required this.studentId,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SessionNote.fromSupabase(Map<String, dynamic> row) {
    return SessionNote(
      id: row['id'].toString(),
      counsellorId: (row['counselor_id'] ?? row['counsellor_id']).toString(),
      studentId: row['student_id'] as String,
      text: (row['note'] ?? row['text'] ?? '').toString(),
      createdAt: row['created_at'].toString(),
      updatedAt: (row['updated_at'] ?? row['created_at']).toString(),
    );
  }
}

class AppNotification {
  final String id;
  final String title;
  final String? body;
  bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    this.body,
    this.isRead = false,
  });

  factory AppNotification.fromSupabase(Map<String, dynamic> row) {
    return AppNotification(
      id: row['id'].toString(),
      title: (row['title'] as String?) ?? '',
      body: row['body'] as String?,
      isRead: (row['is_read'] as bool?) ?? false,
    );
  }
}

class DiaryEntry {
  final String id;
  final String userId;
  final String body;
  final String createdAt;

  const DiaryEntry({
    required this.id,
    required this.userId,
    required this.body,
    required this.createdAt,
  });

  DateTime? get createdAtLocal => DateTime.tryParse(createdAt)?.toLocal();

  factory DiaryEntry.fromSupabase(Map<String, dynamic> row) {
    return DiaryEntry(
      id: row['id'].toString(),
      userId: row['user_id'].toString(),
      body: (row['body'] as String?) ?? '',
      createdAt: (row['created_at'] ?? '').toString(),
    );
  }
}
