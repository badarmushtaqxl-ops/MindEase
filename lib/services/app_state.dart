// lib/services/app_state.dart
// MindEase – Supabase-backed state management (replaces SharedPreferences lists)

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_models.dart';

abstract class AppointmentTransport {
  Future<void> insertAppointment(Map<String, dynamic> payload);
  Future<void> updateAppointmentStatus(String appointmentId, String status);
  Future<void> insertNotification(Map<String, dynamic> payload);
  Future<List<Map<String, dynamic>>> fetchAppointments();
  Future<bool> hasConflictingAppointment({
    required String studentId,
    required String counsellorId,
    required String scheduledAtIso,
  });
}

class _SupabaseAppointmentTransport implements AppointmentTransport {
  final SupabaseClient Function() _client;
  _SupabaseAppointmentTransport(this._client);

  @override
  Future<void> insertAppointment(Map<String, dynamic> payload) async {
    await _client().from('appointments').insert(payload);
  }

  @override
  Future<void> updateAppointmentStatus(
      String appointmentId, String status) async {
    await _client()
        .from('appointments')
        .update({'status': status}).eq('id', appointmentId);
  }

  @override
  Future<void> insertNotification(Map<String, dynamic> payload) async {
    await _client().from('notifications').insert(payload);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchAppointments() async {
    final rows = await _client()
        .from('appointments')
        .select(
            '*, student:profiles!appointments_student_id_fkey(full_name), counsellor:profiles!appointments_counselor_id_fkey(full_name)')
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }

  @override
  Future<bool> hasConflictingAppointment({
    required String studentId,
    required String counsellorId,
    required String scheduledAtIso,
  }) async {
    final rows = await _client()
        .from('appointments')
        .select('id')
        .eq('student_id', studentId)
        .eq('counselor_id', counsellorId)
        .eq('scheduled_at', scheduledAtIso)
        .inFilter('status', ['pending', 'confirmed']).limit(1);
    return (rows as List<dynamic>).isNotEmpty;
  }
}

/// Parses `YYYY-MM-DD` and `HH:mm` into a local [DateTime].
/// Throws [ArgumentError] if the format or calendar date/time is invalid.
DateTime parseLocalAppointmentDateTime(String dateStr, String timeStr) {
  final dateMatch =
      RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(dateStr.trim());
  final timeMatch = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(timeStr.trim());
  if (dateMatch == null) {
    throw ArgumentError('Please choose a valid appointment date.');
  }
  if (timeMatch == null) {
    throw ArgumentError('Please choose a valid appointment time.');
  }
  final year = int.parse(dateMatch.group(1)!);
  final month = int.parse(dateMatch.group(2)!);
  final day = int.parse(dateMatch.group(3)!);
  final hour = int.parse(timeMatch.group(1)!);
  final minute = int.parse(timeMatch.group(2)!);

  if (month < 1 || month > 12 || day < 1 || day > 31) {
    throw ArgumentError('Please choose a valid appointment date.');
  }
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
    throw ArgumentError('Please choose a valid appointment time.');
  }
  final parsed = DateTime(year, month, day, hour, minute);
  if (parsed.year != year ||
      parsed.month != month ||
      parsed.day != day ||
      parsed.hour != hour ||
      parsed.minute != minute) {
    throw ArgumentError('Please choose a valid calendar date and time.');
  }
  return parsed;
}

abstract class HabitTransport {
  Future<void> upsertHabitLog(Map<String, dynamic> payload);
  Future<List<Map<String, dynamic>>> fetchHabitLogs();
  Future<void> insertStressResult(Map<String, dynamic> payload);
  Future<List<Map<String, dynamic>>> fetchStressResults();
}

class _SupabaseHabitTransport implements HabitTransport {
  final SupabaseClient Function() _client;
  _SupabaseHabitTransport(this._client);

  @override
  Future<void> upsertHabitLog(Map<String, dynamic> payload) async {
    await _client()
        .from('habit_logs')
        .upsert(payload, onConflict: 'user_id,log_date');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchHabitLogs() async {
    final rows = await _client()
        .from('habit_logs')
        .select()
        .order('log_date', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }

  @override
  Future<void> insertStressResult(Map<String, dynamic> payload) async {
    await _client().from('stress_results').insert(payload);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchStressResults() async {
    final rows = await _client()
        .from('stress_results')
        .select()
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }
}

abstract class ContentTransport {
  Future<List<Map<String, dynamic>>> fetchActiveContentItems();
  Future<List<String>> fetchFavoriteIds(String userId);
  Future<void> addFavorite(String userId, String contentId);
  Future<void> removeFavorite(String userId, String contentId);
  Future<List<Map<String, dynamic>>> fetchActivityRatings(String userId);
  Future<void> insertActivityRating(Map<String, dynamic> payload);
  Future<List<Map<String, dynamic>>> fetchContentAvgImprovement();
}

class _SupabaseContentTransport implements ContentTransport {
  final SupabaseClient Function() _client;
  _SupabaseContentTransport(this._client);

  @override
  Future<List<Map<String, dynamic>>> fetchActiveContentItems() async {
    final rows =
        await _client().from('content_items').select().eq('is_active', true);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }

  @override
  Future<List<String>> fetchFavoriteIds(String userId) async {
    final rows = await _client()
        .from('favorites')
        .select('content_id')
        .eq('user_id', userId);
    return (rows as List<dynamic>)
        .map((r) => (r as Map<String, dynamic>)['content_id'].toString())
        .toList();
  }

  @override
  Future<void> addFavorite(String userId, String contentId) async {
    await _client()
        .from('favorites')
        .insert({'user_id': userId, 'content_id': contentId});
  }

  @override
  Future<void> removeFavorite(String userId, String contentId) async {
    await _client()
        .from('favorites')
        .delete()
        .eq('user_id', userId)
        .eq('content_id', contentId);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchActivityRatings(String userId) async {
    final rows =
        await _client().from('activity_ratings').select().eq('user_id', userId);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }

  @override
  Future<void> insertActivityRating(Map<String, dynamic> payload) async {
    await _client().from('activity_ratings').insert(payload);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchContentAvgImprovement() async {
    final rows = await _client().rpc('mindease_content_avg_improvement');
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }
}

abstract class DiaryTransport {
  Future<List<Map<String, dynamic>>> fetchDiaryEntries(String userId);
  Future<void> insertDiaryEntry(Map<String, dynamic> payload);
  Future<void> updateDiaryEntry(String entryId, String userId, String body);
  Future<void> deleteDiaryEntry(String entryId, String userId);
}

class _SupabaseDiaryTransport implements DiaryTransport {
  final SupabaseClient Function() _client;
  _SupabaseDiaryTransport(this._client);

  @override
  Future<List<Map<String, dynamic>>> fetchDiaryEntries(String userId) async {
    final rows = await _client()
        .from('diary_entries')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => r as Map<String, dynamic>)
        .toList();
  }

  @override
  Future<void> insertDiaryEntry(Map<String, dynamic> payload) async {
    await _client().from('diary_entries').insert(payload);
  }

  @override
  Future<void> updateDiaryEntry(
      String entryId, String userId, String body) async {
    await _client()
        .from('diary_entries')
        .update({'body': body})
        .eq('id', entryId)
        .eq('user_id', userId);
  }

  @override
  Future<void> deleteDiaryEntry(String entryId, String userId) async {
    await _client()
        .from('diary_entries')
        .delete()
        .eq('id', entryId)
        .eq('user_id', userId);
  }
}

abstract class AuthTransport {
  String? get currentUserId;
  Future<String?> signInWithPassword(String email, String password);
  Future<({String? userId, bool hasSession})> signUpStudent({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  });
  Future<Map<String, dynamic>?> fetchProfileById(String userId);
  Future<void> signOut();
  Future<void> resetPasswordForEmail(String email);
}

class _SupabaseAuthTransport implements AuthTransport {
  final SupabaseClient Function() _client;
  _SupabaseAuthTransport(this._client);

  @override
  String? get currentUserId => _client().auth.currentSession?.user.id;

  @override
  Future<String?> signInWithPassword(String email, String password) async {
    final res = await _client().auth.signInWithPassword(
          email: email,
          password: password,
        );
    return res.user?.id;
  }

  @override
  Future<({String? userId, bool hasSession})> signUpStudent({
    required String email,
    required String password,
    required Map<String, dynamic> data,
  }) async {
    final res = await _client().auth.signUp(
          email: email,
          password: password,
          data: data,
        );
    return (userId: res.user?.id, hasSession: res.session != null);
  }

  @override
  Future<Map<String, dynamic>?> fetchProfileById(String userId) async {
    return await _client()
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
  }

  @override
  Future<void> signOut() async {
    await _client().auth.signOut();
  }

  @override
  Future<void> resetPasswordForEmail(String email) async {
    await _client().auth.resetPasswordForEmail(email);
  }
}

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal();

  SupabaseClient get _db => Supabase.instance.client;
  AppointmentTransport? _appointmentTransportOverride;
  HabitTransport? _habitTransportOverride;
  ContentTransport? _contentTransportOverride;
  DiaryTransport? _diaryTransportOverride;
  AuthTransport? _authTransportOverride;
  bool _isBookingAppointment = false;
  bool _isAuthenticating = false;
  UserRole? _pendingExpectedRole;
  Future<void>? _loadFuture;

  bool get isAuthenticating => _isAuthenticating;

  AppointmentTransport get _appointmentTransport =>
      _appointmentTransportOverride ?? _SupabaseAppointmentTransport(() => _db);

  HabitTransport get _habitTransport =>
      _habitTransportOverride ?? _SupabaseHabitTransport(() => _db);

  ContentTransport get _contentTransport =>
      _contentTransportOverride ?? _SupabaseContentTransport(() => _db);

  DiaryTransport get _diaryTransport =>
      _diaryTransportOverride ?? _SupabaseDiaryTransport(() => _db);

  AuthTransport get _authTransport =>
      _authTransportOverride ?? _SupabaseAuthTransport(() => _db);

  @visibleForTesting
  void setAppointmentTransportForTesting(AppointmentTransport? transport) {
    _appointmentTransportOverride = transport;
  }

  @visibleForTesting
  void setHabitTransportForTesting(HabitTransport? transport) {
    _habitTransportOverride = transport;
  }

  @visibleForTesting
  void setContentTransportForTesting(ContentTransport? transport) {
    _contentTransportOverride = transport;
  }

  @visibleForTesting
  void setDiaryTransportForTesting(DiaryTransport? transport) {
    _diaryTransportOverride = transport;
  }

  @visibleForTesting
  void setAuthTransportForTesting(AuthTransport? transport) {
    _authTransportOverride = transport;
  }

  @visibleForTesting
  void resetForTesting() {
    _appointmentTransportOverride = null;
    _habitTransportOverride = null;
    _contentTransportOverride = null;
    _diaryTransportOverride = null;
    _authTransportOverride = null;
    _isBookingAppointment = false;
    _isAuthenticating = false;
    _pendingExpectedRole = null;
    _loadFuture = null;
    _refreshFuture = null;
    isRefreshing = false;
    _clearUserScopedData();
  }

  UserProfile? currentUser;
  List<UserProfile> counsellors = [];
  List<UserProfile> clients = []; // RLS-filtered students for counsellor
  List<StressAssessment> assessments = [];
  List<DailyHabit> habits = [];
  List<Appointment> appointments = [];
  List<ContentItem> contentItems = [];
  List<ActivityRating> myRatings = [];
  Set<String> favouriteIds = {};
  Map<String, ({double avg, int count})> communityAvgDrops = {};
  List<SessionNote> sessionNotes = [];
  List<AppNotification> notifications = [];
  List<DiaryEntry> diaryEntries = [];

  final Map<String, String> loadErrors = {};
  bool isRefreshing = false;
  Future<void>? _refreshFuture;

  void _clearUserScopedData() {
    currentUser = null;
    counsellors = [];
    clients = [];
    assessments = [];
    habits = [];
    appointments = [];
    contentItems = [];
    myRatings = [];
    favouriteIds = {};
    communityAvgDrops = {};
    sessionNotes = [];
    notifications = [];
    diaryEntries = [];
    loadErrors.clear();
  }

  void handleExternalSignOut() {
    _clearUserScopedData();
    notifyListeners();
  }

  Future<void> load() {
    if (_isAuthenticating) return Future.value();
    if (_loadFuture != null) return _loadFuture!;
    final future = _performLoad();
    _loadFuture = future;
    return future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
  }

  Future<void> _performLoad() async {
    final userId = _authTransport.currentUserId;
    if (userId == null) {
      _clearUserScopedData();
      notifyListeners();
      return;
    }
    await _loadProfileAndData(userId, expectedRole: _pendingExpectedRole);
  }

  Future<void> _loadProfileAndData(
    String userId, {
    UserRole? expectedRole,
  }) async {
    // Never leave the previous account's private data visible during account restoration.
    _clearUserScopedData();
    try {
      final profileRow = await _authTransport.fetchProfileById(userId);
      if (profileRow == null) {
        await _authTransport.signOut();
        _clearUserScopedData();
        notifyListeners();
        return;
      }
      final profile = UserProfile.fromSupabase(profileRow);
      if (!profile.isActive ||
          profile.role == UserRole.admin ||
          (expectedRole != null && profile.role != expectedRole)) {
        await _authTransport.signOut();
        _clearUserScopedData();
        notifyListeners();
        return;
      }
      currentUser = profile;
      await refreshAll();
    } catch (e) {
      debugPrint('Error loading profile: $e');
      await _authTransport.signOut();
      _clearUserScopedData();
      loadErrors['profile'] =
          'Unable to load your account. Check your connection and try again.';
      notifyListeners();
    }
  }

  Future<void> refreshAll() {
    if (_refreshFuture != null) return _refreshFuture!;
    final future = _doRefreshAll();
    _refreshFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    });
  }

  Future<void> _doRefreshAll() async {
    final user = currentUser;
    if (user == null) return;
    isRefreshing = true;
    loadErrors.clear();
    notifyListeners();
    try {
      if (user.role != UserRole.counsellor) {
        clients = [];
        sessionNotes = [];
      }
      await Future.wait([
        _fetchAssessments(),
        _fetchHabits(),
        _fetchAppointments(),
        _fetchCounsellors(),
        _fetchContentAndRatings(),
        _fetchNotifications(user.id),
        if (user.role == UserRole.student) _fetchDiaryEntries(user.id),
        if (user.role == UserRole.counsellor) ...[
          _fetchClients(),
          _fetchSessionNotes(user.id),
        ],
      ]);
    } finally {
      isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> _fetchAssessments() async {
    try {
      final rows = await _habitTransport.fetchStressResults();
      assessments = rows.map(StressAssessment.fromSupabase).toList();
    } catch (e) {
      assessments = [];
      loadErrors['assessments'] = 'Unable to load assessment history.';
      debugPrint('Fetch assessments error: $e');
    }
  }

  Future<void> _fetchHabits() async {
    try {
      final rows = await _habitTransport.fetchHabitLogs();
      habits = rows.map(DailyHabit.fromSupabase).toList();
    } catch (e) {
      habits = [];
      loadErrors['habits'] = 'Unable to load habit history.';
      debugPrint('Fetch habits error: $e');
    }
  }

  Future<void> _fetchAppointments() async {
    try {
      final rows = await _appointmentTransport.fetchAppointments();
      appointments = rows.map(Appointment.fromSupabase).toList();
    } catch (e) {
      appointments = [];
      loadErrors['appointments'] = 'Unable to load appointments.';
      debugPrint('Fetch appointments error: $e');
    }
  }

  Future<void> _fetchCounsellors() async {
    try {
      final rows = await _db
          .from('profiles')
          .select()
          .inFilter('role', ['counsellor', 'counselor']).eq('is_active', true);
      counsellors = (rows as List<dynamic>)
          .map((r) => UserProfile.fromSupabase(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      counsellors = [];
      loadErrors['counsellors'] = 'Unable to load counsellors.';
      debugPrint('Fetch counsellors error: $e');
    }
  }

  Future<void> _fetchClients() async {
    try {
      // RLS "profiles read" + "counsellors read shared assessments" govern visibility
      final rows = await _db
          .from('profiles')
          .select()
          .eq('role', 'student')
          .eq('share_data_with_counsellor', true);
      clients = (rows as List<dynamic>)
          .map((r) => UserProfile.fromSupabase(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      clients = [];
      loadErrors['clients'] = 'Unable to load assigned students.';
      debugPrint('Fetch clients error: $e');
    }
  }

  Future<void> _fetchContentAndRatings() async {
    try {
      final uid = currentUser!.id;
      final itemRows = await _contentTransport.fetchActiveContentItems();
      final favList = await _contentTransport.fetchFavoriteIds(uid);
      favouriteIds = favList.toSet();

      final ratingRows = await _contentTransport.fetchActivityRatings(uid);
      myRatings = ratingRows.map(ActivityRating.fromSupabase).toList();

      try {
        final avgRows = await _contentTransport.fetchContentAvgImprovement();
        final map = <String, ({double avg, int count})>{};
        for (final m in avgRows) {
          map[m['content_id'].toString()] = (
            avg: (m['avg_drop'] as num?)?.toDouble() ?? 0.0,
            count: (m['n'] as num?)?.toInt() ?? 0,
          );
        }
        communityAvgDrops = map;
      } catch (e) {
        communityAvgDrops = {};
        debugPrint('RPC content_avg_improvement notice: $e');
      }

      contentItems = itemRows
          .map((row) {
            final id = row['id'].toString();
            final stats = communityAvgDrops[id];
            return ContentItem.fromSupabase(
              row,
              avgDropOverride:
                  stats != null && stats.count >= 3 ? stats.avg : null,
              isFavourite: favouriteIds.contains(id),
            );
          })
          .where((c) => c.isActive)
          .toList();
    } catch (e) {
      contentItems = [];
      favouriteIds = {};
      myRatings = [];
      loadErrors['content'] = 'Unable to load the wellness library.';
      debugPrint('Fetch content error: $e');
    }
  }

  Future<void> _fetchSessionNotes(String counsellorId) async {
    try {
      final rows = await _db
          .from('counselor_notes')
          .select()
          .eq('counselor_id', counsellorId)
          .order('updated_at', ascending: false);
      sessionNotes = (rows as List<dynamic>)
          .map((r) => SessionNote.fromSupabase(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      sessionNotes = [];
      loadErrors['sessionNotes'] = 'Unable to load private session notes.';
      debugPrint('Fetch session notes error: $e');
    }
  }

  Future<void> _fetchNotifications(String userId) async {
    try {
      final rows = await _db
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      notifications = (rows as List<dynamic>)
          .map((r) => AppNotification.fromSupabase(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      notifications = [];
      loadErrors['notifications'] = 'Unable to load notifications.';
      debugPrint('Fetch notifications error: $e');
    }
  }

  // ── Auth (Real Supabase Auth, role strictly from profiles) ────────────────

  Future<String?> signInWithPassword(
    String email,
    String password, {
    UserRole? expectedRole,
  }) async {
    if (_isAuthenticating) {
      return 'Sign in is already in progress. Please wait.';
    }
    _isAuthenticating = true;
    _pendingExpectedRole = expectedRole;
    // Clear any previous identity before authenticating another account.
    _clearUserScopedData();
    notifyListeners();
    try {
      // Only sign out an existing session when a genuine account switch is required.
      if (_authTransport.currentUserId != null) {
        await _authTransport.signOut();
      }

      final userId = await _authTransport.signInWithPassword(
        email.trim(),
        password,
      );
      if (userId == null) return 'Sign in failed. Please try again.';

      final profileRow = await _authTransport.fetchProfileById(userId);
      if (profileRow == null) {
        await _authTransport.signOut();
        return 'Account profile not found.';
      }
      final profile = UserProfile.fromSupabase(profileRow);
      if (!profile.isActive) {
        await _authTransport.signOut();
        return 'This account has been disabled by an administrator.';
      }
      if (profile.role == UserRole.admin) {
        await _authTransport.signOut();
        return 'The Admin Portal is web-only. Please sign in on a browser.';
      }
      if (expectedRole != null && profile.role != expectedRole) {
        await _authTransport.signOut();
        return expectedRole == UserRole.student
            ? 'This account is not registered as a student. Choose Counsellor Login if you are a counsellor.'
            : 'This account is not registered as a counsellor. Please use Student Login or contact the administrator.';
      }
      currentUser = profile;
      await _logActivity('A user signed in', 'auth');
      await refreshAll();
      return null;
    } on AuthException catch (e) {
      await _authTransport.signOut();
      _clearUserScopedData();
      notifyListeners();
      return e.message;
    } catch (e) {
      await _authTransport.signOut();
      _clearUserScopedData();
      notifyListeners();
      return 'Unable to sign in: $e';
    } finally {
      _isAuthenticating = false;
      _pendingExpectedRole = null;
    }
  }

  /// Students only: client sign-up always assigns role = 'student'.
  Future<String?> signUpStudent({
    required String email,
    required String password,
    required String fullName,
    String? department,
    bool shareDataWithCounsellor = false,
  }) async {
    if (_isAuthenticating) {
      return 'Authentication is already in progress. Please wait.';
    }
    _isAuthenticating = true;
    _pendingExpectedRole = UserRole.student;
    try {
      if (_authTransport.currentUserId != null) {
        await _authTransport.signOut();
      }
      final res = await _authTransport.signUpStudent(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'department': department?.trim() ?? '',
          'share_data_with_counsellor': shareDataWithCounsellor,
        },
      );
      final userId = res.userId;
      if (userId == null) return 'Registration failed. Please try again.';

      // A database trigger creates the profile securely, including when email
      // confirmation is enabled and the client has no authenticated session yet.
      if (res.hasSession) {
        await _loadProfileAndData(userId, expectedRole: UserRole.student);
        if (currentUser == null) {
          return 'Your account was created, but its MindEase profile could not be loaded. Please ask the administrator.';
        }
        await _logActivity('A new student account was created', 'auth');
      }
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Registration failed: $e';
    } finally {
      _isAuthenticating = false;
      _pendingExpectedRole = null;
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return 'Please enter your email address first.';
    }
    try {
      await _authTransport.resetPasswordForEmail(trimmed);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Could not send password reset email: $e';
    }
  }

  Future<void> logout() async {
    await _authTransport.signOut();
    _clearUserScopedData();
    notifyListeners();
  }

  // ── Assessments ───────────────────────────────────────────────────────────

  Future<void> addAssessment({
    required String studentId,
    required int score,
    required StressCategory category,
    required String kind, // 'questionnaire' | 'combined'
    List<String> factors = const [],
    Map<String, dynamic>? subScores,
  }) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student || user.id != studentId) {
      throw StateError(
          'Only the authenticated student can save an assessment.');
    }
    final catLabel = stressCategoryLabel(category);
    await _habitTransport.insertStressResult({
      'user_id': user.id,
      'final_score': score,
      'level': catLabel,
      'result_date': localDateStr(),
      'kind': kind,
      'factors': factors,
      if (subScores != null) 'sub_scores': subScores,
    });
    // Admin activity logs must not reveal an individual's stress category.
    await _logActivity('A student completed a stress check-in', 'assessment');
    await _fetchAssessments();
    notifyListeners();
  }

  // ── Habits (skipped = NULL, never 0) ──────────────────────────────────────

  Future<void> updateHabits({
    required String studentId,
    double? sleepHours,
    double? screenTimeHours,
    int? stepCount,
  }) async {
    if (sleepHours == null && screenTimeHours == null && stepCount == null) {
      return;
    }
    final user = currentUser;
    if (user == null || user.role != UserRole.student || user.id != studentId) {
      throw StateError('Only the authenticated student can log daily habits.');
    }
    final today = localDateStr();
    await _habitTransport.upsertHabitLog({
      'user_id': user.id,
      'log_date': today,
      'sleep_hours': sleepHours,
      'screen_hours': screenTimeHours,
      'steps': stepCount,
    });
    await _logActivity(
      'A student logged daily wellbeing metrics',
      'system',
    );
    await _fetchHabits();
    notifyListeners();
  }

  // ── Appointments ──────────────────────────────────────────────────────────

  Future<void> bookAppointment({
    required String studentId,
    required String studentName,
    required String counsellorId,
    required String dateStr,
    required String timeStr,
    required String sessionType,
    required String fee,
    String? notes,
  }) async {
    if (_isBookingAppointment) {
      throw StateError(
          'Your appointment request is already being submitted. Please wait.');
    }

    final user = currentUser;
    if (user == null || user.role != UserRole.student) {
      throw StateError('Please sign in as a student to book an appointment.');
    }
    final authenticatedStudentId = user.id;
    if (studentId.trim().isNotEmpty && studentId != authenticatedStudentId) {
      throw StateError('Appointment must use the authenticated student ID.');
    }

    final trimmedCounsellorId = counsellorId.trim();
    if (trimmedCounsellorId.isEmpty) {
      throw ArgumentError('Please select a counsellor.');
    }
    final validCounsellor = counsellors.any(
      (c) =>
          c.id == trimmedCounsellorId &&
          c.role == UserRole.counsellor &&
          c.isActive,
    );
    if (!validCounsellor) {
      throw ArgumentError(
          'Selected counsellor is unavailable or invalid. Please choose another counsellor.');
    }

    const allowedTypes = {'video', 'voice', 'chat'};
    if (!allowedTypes.contains(sessionType)) {
      throw ArgumentError(
          'Please select a valid session type (video, voice, or chat).');
    }

    final scheduledLocal = parseLocalAppointmentDateTime(dateStr, timeStr);
    if (!scheduledLocal.isAfter(DateTime.now().toLocal())) {
      throw ArgumentError(
          'Please select a future date and time for your appointment.');
    }
    final scheduledUtc = scheduledLocal.toUtc();
    final scheduledAtIso = scheduledUtc.toIso8601String();

    final hasLocalDuplicate = appointments.any(
      (a) =>
          a.studentId == authenticatedStudentId &&
          a.counsellorId == trimmedCounsellorId &&
          (a.status == AppointmentStatus.pending ||
              a.status == AppointmentStatus.confirmed) &&
          a.scheduledAt != null &&
          a.scheduledAt!.toUtc().isAtSameMomentAs(scheduledUtc),
    );
    if (hasLocalDuplicate) {
      throw StateError(
          'You already have an active request with this counsellor at that date and time.');
    }

    _isBookingAppointment = true;
    try {
      final hasRemoteDuplicate =
          await _appointmentTransport.hasConflictingAppointment(
        studentId: authenticatedStudentId,
        counsellorId: trimmedCounsellorId,
        scheduledAtIso: scheduledAtIso,
      );
      if (hasRemoteDuplicate) {
        throw StateError(
            'You already have an active request with this counsellor at that date and time.');
      }

      final feePkr = fee == 'Free'
          ? 0
          : (int.tryParse(fee.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0);
      final trimmedNotes = notes?.trim();

      await _appointmentTransport.insertAppointment({
        'student_id': authenticatedStudentId,
        'counselor_id': trimmedCounsellorId,
        'scheduled_at': scheduledAtIso,
        'mode': sessionType,
        'fee_pkr': feePkr,
        'share_results': user.shareDataWithCounsellor,
        'status': 'pending',
        'notes': (trimmedNotes == null || trimmedNotes.isEmpty)
            ? null
            : trimmedNotes,
      });

      // Best-effort notification & audit log: never fail a saved appointment.
      try {
        await _appointmentTransport.insertNotification({
          'user_id': trimmedCounsellorId,
          'title': 'New Session Request',
          'body':
              'Consultation requested by $studentName for $dateStr at $timeStr.',
          'is_read': false,
        });
      } catch (e) {
        debugPrint('Appointment notification notice: $e');
      }

      await _logActivity(
          'A student requested a counselling session', 'appointment');
      await _fetchAppointments();
      notifyListeners();
    } finally {
      _isBookingAppointment = false;
    }
  }

  Future<void> updateAppointmentStatus(
    Appointment apt,
    AppointmentStatus status,
  ) async {
    // Database trigger allows: pending -> confirmed|cancelled, confirmed -> completed|cancelled.
    final dbStatus = status == AppointmentStatus.rejected
        ? AppointmentStatus.cancelled.name
        : status.name;
    await _appointmentTransport.updateAppointmentStatus(apt.id, dbStatus);

    try {
      final title = status == AppointmentStatus.confirmed
          ? 'Session Confirmed'
          : status == AppointmentStatus.completed
              ? 'Session Completed'
              : 'Session Declined';
      await _appointmentTransport.insertNotification({
        'user_id': apt.studentId,
        'title': title,
        'body':
            'Your consultation with ${apt.counsellorName} for ${apt.date} has been $dbStatus.',
        'is_read': false,
      });
    } catch (e) {
      debugPrint('Appointment status notification notice: $e');
    }

    await _logActivity(
        'A counselling appointment status changed', 'appointment');
    await _fetchAppointments();
    if (currentUser?.role == UserRole.counsellor) {
      await _fetchClients();
    }
    notifyListeners();
  }

  // ── Privacy ───────────────────────────────────────────────────────────────

  Future<void> toggleStudentPermission(String studentId) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student || user.id != studentId) {
      return;
    }
    final next = !user.shareDataWithCounsellor;
    try {
      await _db
          .from('profiles')
          .update({'share_data_with_counsellor': next}).eq('id', user.id);
      user.shareDataWithCounsellor = next;
      await refreshAll();
    } catch (e) {
      debugPrint('Unable to update counsellor sharing consent: $e');
      loadErrors['privacy'] =
          'Your privacy setting could not be updated. Please try again.';
    }
    notifyListeners();
  }

  // ── Content Library (Module 6) ────────────────────────────────────────────

  Future<void> toggleFavourite(String contentId) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    if (favouriteIds.contains(contentId)) {
      await _contentTransport.removeFavorite(uid, contentId);
      favouriteIds.remove(contentId);
    } else {
      try {
        await _contentTransport.addFavorite(uid, contentId);
      } catch (e) {
        // Guard against duplicate-key races if already favourited in DB.
        if (!e.toString().toLowerCase().contains('duplicate')) {
          rethrow;
        }
      }
      favouriteIds.add(contentId);
    }
    contentItems = contentItems
        .map((c) => c.copyWith(isFavourite: favouriteIds.contains(c.id)))
        .toList();
    notifyListeners();
  }

  Future<void> refreshContentLibrary() async {
    if (currentUser == null) return;
    loadErrors.remove('content');
    await _fetchContentAndRatings();
    notifyListeners();
  }

  Future<void> saveActivityRating({
    required String contentId,
    required int beforeRating,
    required int afterRating,
  }) async {
    final uid = currentUser?.id;
    if (uid == null) {
      throw StateError('Please sign in to save activity feedback.');
    }
    if (beforeRating < 1 ||
        beforeRating > 5 ||
        afterRating < 1 ||
        afterRating > 5) {
      throw ArgumentError('Ratings must be between 1 and 5.');
    }
    await _contentTransport.insertActivityRating({
      'user_id': uid,
      'content_id': contentId,
      'stress_before': beforeRating,
      'stress_after': afterRating,
    });
    await _fetchContentAndRatings();
    notifyListeners();
  }

  // ── Private Diary Entries (Student only, RLS-enforced) ────────────────────

  Future<void> _fetchDiaryEntries(String userId) async {
    try {
      final rows = await _diaryTransport.fetchDiaryEntries(userId);
      diaryEntries = rows.map(DiaryEntry.fromSupabase).toList();
      loadErrors.remove('diary');
    } catch (e) {
      diaryEntries = [];
      loadErrors['diary'] = 'Unable to load your private diary entries.';
      debugPrint('Fetch diary entries error: $e');
    }
  }

  Future<void> refreshDiaryEntries() async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student) {
      diaryEntries = [];
      notifyListeners();
      return;
    }
    await _fetchDiaryEntries(user.id);
    notifyListeners();
  }

  Future<void> addDiaryEntry(String body) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student) {
      throw StateError('Only signed-in students can save diary entries.');
    }
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError(
          'Please write something before saving your diary entry.');
    }
    await _diaryTransport.insertDiaryEntry({
      'user_id': user.id,
      'body': trimmed,
    });
    await _fetchDiaryEntries(user.id);
    notifyListeners();
  }

  Future<void> updateDiaryEntry(String entryId, String body) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student) {
      throw StateError('Only signed-in students can edit diary entries.');
    }
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Diary entry cannot be empty.');
    }
    await _diaryTransport.updateDiaryEntry(entryId, user.id, trimmed);
    await _fetchDiaryEntries(user.id);
    notifyListeners();
  }

  Future<void> deleteDiaryEntry(String entryId) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.student) {
      throw StateError('Only signed-in students can delete diary entries.');
    }
    await _diaryTransport.deleteDiaryEntry(entryId, user.id);
    await _fetchDiaryEntries(user.id);
    notifyListeners();
  }

  // ── Session Notes (Counsellor only) ───────────────────────────────────────

  Future<void> saveSessionNote({
    String? noteId,
    required String studentId,
    required String text,
  }) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    if (noteId != null) {
      await _db.from('counselor_notes').update({
        'note': text,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', noteId);
    } else {
      await _db.from('counselor_notes').insert({
        'counselor_id': uid,
        'student_id': studentId,
        'note': text,
      });
    }
    await _fetchSessionNotes(uid);
    notifyListeners();
  }

  Future<void> deleteSessionNote(String noteId) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await _db.from('counselor_notes').delete().eq('id', noteId);
    await _fetchSessionNotes(uid);
    notifyListeners();
  }

  // ── Notifications ─────────────────────────────────────────────────────────

  Future<void> markAllNotificationsRead() async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await _db
        .from('notifications')
        .update({'is_read': true}).eq('user_id', uid);
    for (final n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  Future<void> _logActivity(String message, String category) async {
    try {
      final uid = currentUser?.id;
      if (uid == null) return;
      await _db.from('activity_logs').insert({
        'user_id': uid,
        'message': message,
        'category': category,
      });
    } catch (_) {}
  }
}
