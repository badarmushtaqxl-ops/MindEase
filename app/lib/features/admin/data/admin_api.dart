import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';

/// M10 admin portal data. Every call goes to /api/v1/admin/* (counts only,
/// rule 14): no diary, chat, counselor note or one student's result exists
/// in this API, so the portal cannot show them.

int? _n(Object? v) => v == null ? null : (v as num).toInt();
double? _d(Object? v) => v == null ? null : (v as num).toDouble();
DateTime _t(Object? v) => DateTime.parse('$v').toLocal();
Map<String, String> _langs(Object? v) =>
    v is Map ? v.map((k, t) => MapEntry('$k', '$t')) : const {};
List<String> _strings(Object? v) =>
    v is List ? v.map((e) => '$e').toList() : const [];

/// Dashboard cards: this week (last 7 days) and the week before. Health /
/// activity numbers are null when the group is smaller than [minGroupSize].
class Overview {
  const Overview(this.values);

  factory Overview.fromJson(Map<String, dynamic> j) =>
      Overview(j.map((k, v) => MapEntry(k, _n(v))));

  final Map<String, int?> values;
  int? operator [](String key) => values[key];

  /// 5 in real use; below 5 only in the dev demo.
  int get minGroupSize => values['min_group_size'] ?? 5;

  /// The "Demo mode" badge: only a dev setup may show groups below 3; the
  /// real setting (3 or more) never shows it.
  bool get demoMode => minGroupSize < 3;
}

class Counts {
  const Counts(this.values);

  factory Counts.fromJson(Map<String, dynamic> j) =>
      Counts(j.map((k, v) => MapEntry(k, _n(v) ?? 0)));

  final Map<String, int> values;
  int operator [](String key) => values[key] ?? 0;
}

/// Latest level per student in the period. null = fewer than the privacy limit (hidden).
class LevelTotals {
  const LevelTotals({
    required this.days,
    this.low,
    this.moderate,
    this.high,
    this.students,
  });

  factory LevelTotals.fromJson(Map<String, dynamic> j) => LevelTotals(
    days: _n(j['days']) ?? 7,
    low: _n(j['low']),
    moderate: _n(j['moderate']),
    high: _n(j['high']),
    students: _n(j['students']),
  );

  final int days;
  final int? low;
  final int? moderate;
  final int? high;
  final int? students;
}

class DayCount {
  const DayCount(this.day, this.students);

  factory DayCount.fromJson(Map<String, dynamic> j) =>
      DayCount(DateTime.parse('${j['day']}'), _n(j['students']));

  final DateTime day;

  /// null = fewer than the privacy limit (hidden).
  final int? students;
}

class ContentStat {
  const ContentStat({
    required this.contentId,
    required this.slug,
    this.views,
    this.favourites,
    this.ratings,
    this.avgBefore,
    this.avgAfter,
    this.avgImprovement,
  });

  factory ContentStat.fromJson(Map<String, dynamic> j) => ContentStat(
    contentId: '${j['content_id']}',
    slug: '${j['slug']}',
    views: _n(j['views']),
    favourites: _n(j['favourites']),
    ratings: _n(j['ratings']),
    avgBefore: _d(j['avg_before']),
    avgAfter: _d(j['avg_after']),
    avgImprovement: _d(j['avg_improvement']),
  );

  final String contentId;
  final String slug;
  final int? views;
  final int? favourites;
  final int? ratings;

  /// Stress rating 1–10 before / after the activity (null when few ratings).
  final double? avgBefore;
  final double? avgAfter;
  final double? avgImprovement;
}

/// Everything the dashboard shows for one period (7 / 14 / 30 days).
class Dashboard {
  const Dashboard({
    required this.overview,
    required this.levels,
    required this.byDay,
    required this.contentStats,
    required this.contentTitles,
    required this.recent,
    this.contentTypes = const {},
    this.appointments = const AppointmentCounts({}),
    this.fetchedAt,
  });

  final Overview overview;
  final LevelTotals levels;
  final List<DayCount> byDay;
  final List<ContentStat> contentStats;

  /// content id → English title (the stats only carry the slug).
  final Map<String, String> contentTitles;

  /// content id → type (exercise, recitation, video, music, article, story).
  final Map<String, String> contentTypes;

  /// The latest 5 audit lines (account events and admin actions).
  final List<AuditItem> recent;

  /// Appointments by status (no names).
  final AppointmentCounts appointments;

  /// When these numbers were read (the "Updated" label).
  final DateTime? fetchedAt;
}

class Account {
  const Account({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.createdAt,
    this.counselorVerified,
  });

  factory Account.fromJson(Map<String, dynamic> j) => Account(
    id: '${j['id']}',
    fullName: '${j['full_name']}',
    email: j['email'] as String?,
    role: '${j['role']}',
    status: '${j['status']}',
    createdAt: _t(j['created_at']),
    counselorVerified: j['counselor_verified'] as bool?,
  );

  final String id;
  final String fullName;
  final String? email;
  final String role;
  final String status;
  final DateTime createdAt;

  /// Counselors only.
  final bool? counselorVerified;

  bool get isCounselor => role == 'counselor';
  bool get isActive => status == 'active';
  bool get waitingForApproval => isCounselor && counselorVerified == false;
}

const contentTypes = [
  'exercise',
  'article',
  'story',
  'music',
  'video',
  'recitation',
];
const levelNames = ['low', 'moderate', 'high'];
const contentLanguages = {
  'en': 'English',
  'ur': 'Urdu',
  'ur_latn': 'Roman Urdu',
};

class AdminContent {
  const AdminContent({
    required this.id,
    required this.slug,
    required this.type,
    required this.title,
    this.description = const {},
    this.body = const {},
    this.url,
    this.appRoute,
    this.durationMinutes = 5,
    this.tags = const [],
    this.targetLevels = const [],
    this.topics = const [],
    this.isActive = true,
    this.hasThumbnail = false,
  });

  factory AdminContent.fromJson(Map<String, dynamic> j) => AdminContent(
    id: '${j['id']}',
    slug: '${j['slug']}',
    type: '${j['type']}',
    title: _langs(j['title']),
    description: _langs(j['description']),
    body: _langs(j['body']),
    url: j['url'] as String?,
    appRoute: j['app_route'] as String?,
    durationMinutes: _n(j['duration_minutes']) ?? 5,
    tags: _strings(j['tags']),
    targetLevels: _strings(j['target_levels']),
    topics: _strings(j['topics']),
    isActive: j['is_active'] as bool? ?? true,
    hasThumbnail: j['has_thumbnail'] as bool? ?? false,
  );

  final String id;
  final String slug;
  final String type;
  final Map<String, String> title;
  final Map<String, String> description;
  final Map<String, String> body;
  final String? url;
  final String? appRoute;
  final int durationMinutes;
  final List<String> tags;
  final List<String> targetLevels;
  final List<String> topics;
  final bool isActive;
  final bool hasThumbnail;

  String get titleEn => title['en'] ?? slug;
}

/// What the add / edit form sends (backend ContentWrite).
class ContentDraft {
  ContentDraft({
    required this.slug,
    required this.type,
    required this.title,
    this.description = const {},
    this.body = const {},
    this.url,
    this.appRoute,
    this.durationMinutes = 5,
    this.tags = const [],
    this.targetLevels = const [],
    this.topics = const [],
    this.isActive = true,
  });

  factory ContentDraft.from(AdminContent c) => ContentDraft(
    slug: c.slug,
    type: c.type,
    title: c.title,
    description: c.description,
    body: c.body,
    url: c.url,
    appRoute: c.appRoute,
    durationMinutes: c.durationMinutes,
    tags: c.tags,
    targetLevels: c.targetLevels,
    topics: c.topics,
    isActive: c.isActive,
  );

  final String slug;
  final String type;
  final Map<String, String> title;
  final Map<String, String> description;
  final Map<String, String> body;
  final String? url;
  final String? appRoute;
  final int durationMinutes;
  final List<String> tags;
  final List<String> targetLevels;
  final List<String> topics;
  final bool isActive;

  ContentDraft withActive(bool active) => ContentDraft(
    slug: slug,
    type: type,
    title: title,
    description: description,
    body: body,
    url: url,
    appRoute: appRoute,
    durationMinutes: durationMinutes,
    tags: tags,
    targetLevels: targetLevels,
    topics: topics,
    isActive: active,
  );

  Map<String, Object?> toJson() => {
    'slug': slug,
    'type': type,
    'title': title,
    'description': description,
    'body': body,
    'url': url,
    'app_route': appRoute,
    'duration_minutes': durationMinutes,
    'tags': tags,
    'target_levels': targetLevels,
    'topics': topics,
    'is_active': isActive,
  };
}

class AppointmentCounts {
  const AppointmentCounts(this.values);

  factory AppointmentCounts.fromJson(Map<String, dynamic> j) =>
      AppointmentCounts(j.map((k, v) => MapEntry(k, _n(v) ?? 0)));

  final Map<String, int> values;
  int operator [](String key) => values[key] ?? 0;
}

/// No student name, no notes, no results (§17.1).
class AdminAppointment {
  const AdminAppointment({
    required this.id,
    required this.startsAt,
    required this.counselorName,
    required this.sessionType,
    required this.status,
  });

  factory AdminAppointment.fromJson(Map<String, dynamic> j) => AdminAppointment(
    id: '${j['id']}',
    startsAt: _t(j['starts_at']),
    counselorName: j['counselor_name'] as String?,
    sessionType: '${j['session_type']}',
    status: '${j['status']}',
  );

  final String id;
  final DateTime startsAt;
  final String? counselorName;
  final String sessionType;
  final String status;
}

class Appointments {
  const Appointments(this.counts, this.items);

  final AppointmentCounts counts;
  final List<AdminAppointment> items;
}

/// A reported post or reply: the alias and the public text only — never who
/// wrote or reported it.
class ReportedItem {
  const ReportedItem({
    required this.kind,
    required this.id,
    required this.alias,
    required this.text,
    required this.status,
    required this.reportCount,
    required this.reasons,
    required this.lastReportedAt,
  });

  factory ReportedItem.fromJson(Map<String, dynamic> j) => ReportedItem(
    kind: '${j['kind']}',
    id: '${j['id']}',
    alias: '${j['alias'] ?? ''}',
    text: '${j['text'] ?? ''}',
    status: '${j['status']}',
    reportCount: _n(j['report_count']) ?? 0,
    reasons: (j['reasons'] as Map? ?? const {}).map(
      (k, v) => MapEntry('$k', _n(v) ?? 0),
    ),
    lastReportedAt: _t(j['last_reported_at']),
  );

  final String kind;
  final String id;
  final String alias;
  final String text;
  final String status;
  final int reportCount;
  final Map<String, int> reasons;
  final DateTime lastReportedAt;
}

/// A row of Users & roles: no wellbeing data at all.
class AdminUser extends Account {
  const AdminUser({
    required super.id,
    required super.fullName,
    required super.email,
    required super.role,
    required super.status,
    required super.createdAt,
    super.counselorVerified,
    this.lastSignInAt,
    this.emailConfirmed = true,
    this.hasData = false,
  });

  factory AdminUser.fromJson(Map<String, dynamic> j) {
    final a = Account.fromJson(j);
    return AdminUser(
      id: a.id,
      fullName: a.fullName,
      email: a.email,
      role: a.role,
      status: a.status,
      createdAt: a.createdAt,
      counselorVerified: a.counselorVerified,
      lastSignInAt: j['last_sign_in_at'] == null
          ? null
          : _t(j['last_sign_in_at']),
      emailConfirmed: j['email_confirmed'] as bool? ?? true,
      hasData: j['has_data'] as bool? ?? false,
    );
  }

  /// null = never logged in.
  final DateTime? lastSignInAt;
  final bool emailConfirmed;

  /// Has check-ins or appointments: the role can no longer change.
  final bool hasData;

  bool get isAdmin => role == 'admin';
}

class UserPage {
  const UserPage(this.items, this.total, this.fetchedAt);

  final List<AdminUser> items;
  final int total;
  final DateTime fetchedAt;
}

/// One audit line: who, what, when. Never results, answers, diaries, chats,
/// notes or IP addresses (the backend has no such field).
class AuditItem {
  const AuditItem({
    required this.id,
    required this.createdAt,
    required this.action,
    this.userName,
    this.userEmail,
    this.userRole,
    this.target,
    this.details = const {},
  });

  factory AuditItem.fromJson(Map<String, dynamic> j) => AuditItem(
    id: '${j['id']}',
    createdAt: _t(j['created_at']),
    action: '${j['action']}',
    userName: j['user_name'] as String?,
    userEmail: j['user_email'] as String?,
    userRole: j['user_role'] as String?,
    target: j['target'] as String?,
    details: Map<String, dynamic>.from(j['details'] as Map? ?? const {}),
  );

  final String id;
  final DateTime createdAt;
  final String action;
  final String? userName;
  final String? userEmail;
  final String? userRole;
  final String? target;
  final Map<String, dynamic> details;

  /// "Name" or the email when there is no name.
  String get who =>
      (userName ?? '').isNotEmpty ? userName! : (userEmail ?? 'System');
}

class AuditPage {
  const AuditPage(this.items, this.total, this.fetchedAt);

  final List<AuditItem> items;
  final int total;
  final DateTime fetchedAt;
}

/// The signed-in admin's own account (profile menu).
class MyAccount {
  const MyAccount({required this.fullName, this.email, required this.role});

  factory MyAccount.fromJson(Map<String, dynamic> j) => MyAccount(
    fullName: '${j['full_name'] ?? ''}',
    email: j['email'] as String?,
    role: '${j['role']}',
  );

  final String fullName;
  final String? email;
  final String role;
}

/// A picture chosen for a thumbnail (name only to help the server; the
/// server checks the real type from the bytes).
class PickedImage {
  const PickedImage(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

class AdminApi {
  const AdminApi(this._api);

  final ApiClient _api;
  static const _base = '/api/v1/admin';

  static List<Map<String, dynamic>> _list(Object? data) =>
      (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  static Map<String, dynamic> _map(Object? data) =>
      Map<String, dynamic>.from(data as Map);

  Future<Counts> counts() async =>
      Counts.fromJson(_map(await _api.get('$_base/counts')));

  Future<Dashboard> dashboard(int days) async {
    final q = {'days': '$days'};
    final results = await Future.wait([
      _api.get('$_base/overview'),
      _api.get('$_base/level-totals', query: q),
      _api.get('$_base/active-by-day', query: q),
      _api.get('$_base/content-stats'),
      _api.get('$_base/content'),
      _api.get('$_base/audit', query: {'limit': '5', 'days': '90'}),
      _api.get('$_base/appointment-counts'),
    ]);
    final content = _list(results[4]).map(AdminContent.fromJson).toList();
    return Dashboard(
      overview: Overview.fromJson(_map(results[0])),
      levels: LevelTotals.fromJson(_map(results[1])),
      byDay: _list(results[2]).map(DayCount.fromJson).toList(),
      contentStats: _list(results[3]).map(ContentStat.fromJson).toList(),
      contentTitles: {for (final c in content) c.id: c.titleEn},
      contentTypes: {for (final c in content) c.id: c.type},
      recent: _list(_map(results[5])['items']).map(AuditItem.fromJson).toList(),
      appointments: AppointmentCounts.fromJson(_map(results[6])),
      fetchedAt: DateTime.now(),
    );
  }

  /// Users & roles: one page of accounts (name, email, role, status, last
  /// login, joined). [sort]: joined, name or last_login.
  Future<UserPage> users({
    String? q,
    String? role,
    String? status,
    bool pending = false,
    String sort = 'joined',
    int limit = 25,
    int offset = 0,
  }) async {
    final data = _map(
      await _api.get(
        '$_base/users',
        query: {
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          'role': ?role,
          'status': ?status,
          if (pending) 'pending': 'true',
          'sort': sort,
          'limit': '$limit',
          'offset': '$offset',
        },
      ),
    );
    return UserPage(
      _list(data['items']).map(AdminUser.fromJson).toList(),
      _n(data['total']) ?? 0,
      DateTime.now(),
    );
  }

  /// disable / enable / approve / reject (reject = disable a waiting
  /// counselor). The backend logs each one in the audit log.
  Future<AdminUser> userAction(String id, String action) async =>
      AdminUser.fromJson(_map(await _api.post('$_base/users/$id/$action')));

  /// Name, and role student <-> counselor (refused once the account has
  /// check-ins or appointments).
  Future<AdminUser> editUser(
    String id, {
    required String fullName,
    required String role,
  }) async => AdminUser.fromJson(
    _map(
      await _api.patch(
        '$_base/users/$id',
        body: {'full_name': fullName, 'role': role},
      ),
    ),
  );

  /// Sends Supabase's "Reset your MindEase password" email to the user.
  Future<void> sendPasswordReset(String id) =>
      _api.post('$_base/users/$id/reset-password');

  /// The audit log, newest first. [days]: 7, 30 or 90.
  Future<AuditPage> audit({
    String? action,
    String? q,
    int days = 30,
    int limit = 25,
    int offset = 0,
  }) async {
    final data = _map(
      await _api.get(
        '$_base/audit',
        query: {
          'action': ?action,
          if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
          'days': '$days',
          'limit': '$limit',
          'offset': '$offset',
        },
      ),
    );
    return AuditPage(
      _list(data['items']).map(AuditItem.fromJson).toList(),
      _n(data['total']) ?? 0,
      DateTime.now(),
    );
  }

  Future<MyAccount> myAccount() async =>
      MyAccount.fromJson(_map(await _api.get('/api/v1/me/account')));

  Future<MyAccount> renameMe(String fullName) async => MyAccount.fromJson(
    _map(await _api.patch('/api/v1/me/account', body: {'full_name': fullName})),
  );

  Future<List<AdminContent>> content() async =>
      _list(await _api.get('$_base/content'))
          .map(AdminContent.fromJson)
          .toList();

  Future<AdminContent> createContent(ContentDraft d) async =>
      AdminContent.fromJson(
        _map(await _api.post('$_base/content', body: d.toJson())),
      );

  Future<AdminContent> updateContent(String id, ContentDraft d) async =>
      AdminContent.fromJson(
        _map(await _api.put('$_base/content/$id', body: d.toJson())),
      );

  /// Soft delete: hidden from students, favourites and ratings are kept.
  Future<void> hideContent(String id) => _api.delete('$_base/content/$id');

  Future<void> uploadThumbnail(String id, PickedImage image) => _api.putForm(
    '$_base/content/$id/thumbnail',
    FormData.fromMap({
      'file': MultipartFile.fromBytes(image.bytes, filename: image.name),
    }),
  );

  Future<Uint8List> thumbnail(String id) async =>
      Uint8List.fromList(await _api.getBytes('$_base/content/$id/thumbnail'));

  Future<void> removeThumbnail(String id) =>
      _api.delete('$_base/content/$id/thumbnail');

  Future<Appointments> appointments() async {
    final results = await Future.wait([
      _api.get('$_base/appointment-counts'),
      _api.get('$_base/appointments'),
    ]);
    return Appointments(
      AppointmentCounts.fromJson(_map(results[0])),
      _list(results[1]).map(AdminAppointment.fromJson).toList(),
    );
  }

  Future<List<ReportedItem>> reports(String status) async =>
      _list(await _api.get('$_base/reports', query: {'status': status}))
          .map(ReportedItem.fromJson)
          .toList();

  /// action: hide or restore. Closes the item's open reports.
  Future<void> moderate(ReportedItem item, String action) =>
      _api.post('$_base/reports/${item.kind}/${item.id}/$action');
}
