// lib/screens/student/student_dashboard.dart
// MindEase – Student Dashboard (Modules 3 & 6 wired to Supabase)
// 5-tab bottom nav: Home | Habits | Library | Care | Profile

import 'package:material_ui/material_ui.dart';
import '../../config/scoring_config.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/mindease_header.dart';
import '../../widgets/common/stress_gauge.dart';
import '../../widgets/common/weekly_trend_chart.dart';
import 'book_appointment_screen.dart';
import 'content_library_screen.dart';
import 'diary_screen.dart';
import 'habit_entry_screen.dart';
import 'stress_assessment_screen.dart';
import 'stress_result_screen.dart';

class StudentDashboard extends StatefulWidget {
  final UserProfile student;
  final VoidCallback onLogout;

  const StudentDashboard({
    super.key,
    required this.student,
    required this.onLogout,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _tab = 0; // 0=Home 1=Habits 2=Library 3=Care 4=Profile
  CompoundStressResult? _xaiResult;
  bool _isHabitOpen = false;
  bool _showNotifs = false;

  AppState get _state => AppState();
  UserProfile get _student => widget.student;

  StressAssessment? get _latestAssessment =>
      _state.assessments.cast<StressAssessment?>().firstWhere(
            (a) => a?.studentId == _student.id,
            orElse: () => null,
          );

  StressAssessment? get _latestQuestionnaire =>
      _state.assessments.cast<StressAssessment?>().firstWhere(
            (a) => a?.studentId == _student.id && a?.kind == 'questionnaire',
            orElse: () => null,
          );

  DailyHabit? get _habit => _state.habits.cast<DailyHabit?>().firstWhere(
        (h) => h?.studentId == _student.id,
        orElse: () => null,
      );

  DailyHabit? get _todayHabit {
    final today = localDateStr();
    return _state.habits.cast<DailyHabit?>().firstWhere(
          (h) => h?.studentId == _student.id && h?.date == today,
          orElse: () => null,
        );
  }

  List<Appointment> get _myAppointments {
    final list =
        _state.appointments.where((a) => a.studentId == _student.id).toList();
    int priority(AppointmentStatus s) {
      switch (s) {
        case AppointmentStatus.confirmed:
          return 0;
        case AppointmentStatus.pending:
          return 1;
        case AppointmentStatus.completed:
          return 2;
        case AppointmentStatus.rejected:
        case AppointmentStatus.cancelled:
          return 3;
      }
    }

    list.sort((a, b) {
      final p = priority(a.status).compareTo(priority(b.status));
      if (p != 0) return p;
      if (a.scheduledAt != null && b.scheduledAt != null) {
        return b.scheduledAt!.compareTo(a.scheduledAt!);
      }
      return 0;
    });
    return list;
  }

  /// No fake defaults: passes actual nullable habit values + latest questionnaire score.
  CompoundStressResult? get _currentResult {
    if (_xaiResult != null) return _xaiResult;
    return calculateCompoundStress(
      sleepHours: _habit?.sleepHours,
      screenTimeHours: _habit?.screenTimeHours,
      stepCount: _habit?.stepCount,
      questionnaireScore: _latestQuestionnaire?.score,
    );
  }

  List<double?> _last7HabitSeries(double? Function(DailyHabit h) pick) {
    final now = DateTime.now().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final byDate = <String, DailyHabit>{
      for (final h in _state.habits.where((h) => h.studentId == _student.id))
        h.date: h,
    };
    return List.generate(7, (i) {
      final d = localDateStr(today.subtract(Duration(days: 6 - i)));
      final h = byDate[d];
      return h == null ? null : pick(h);
    });
  }

  bool get _hasUnread => _state.notifications.any((n) => !n.isRead);

  Future<void> _toggleNotifs() async {
    final next = !_showNotifs;
    setState(() => _showNotifs = next);
    if (next) {
      await _state.markAllNotificationsRead();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppColors.bgCream,
          body: Column(
            children: [
              MindEaseHeader(
                title: 'Hello, ${_student.name.split(' ').first}',
                subtitle: 'Take a slow breath. How are you today?',
                hasUnread: _hasUnread,
                onNotifTap: _toggleNotifs,
              ),
              if (_showNotifs) _buildNotifsPanel(),
              if (_state.loadErrors.isNotEmpty) _buildLoadErrorBanner(),
              Expanded(child: _buildTabContent()),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) {
              setState(() {
                _tab = i;
                if (i != 1) {
                  _xaiResult = null;
                  _isHabitOpen = false;
                }
              });
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.bar_chart_outlined),
                activeIcon: Icon(Icons.bar_chart),
                label: 'Habits',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.menu_book_outlined),
                activeIcon: Icon(Icons.menu_book),
                label: 'Library',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.favorite_outline),
                activeIcon: Icon(Icons.favorite),
                label: 'Care',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadErrorBanner() {
    final message = _state.loadErrors.values.join(' ');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4EA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8D2C1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined,
              color: Color(0xFF9B684B), size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style:
                      const TextStyle(fontSize: 11, color: Color(0xFF76543F)))),
          TextButton(
            onPressed: () => _state.refreshAll(),
            child: const Text('Retry',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildNotifsPanel() {
    final notifs = _state.notifications;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Notifications',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.teal,
                      fontSize: 13)),
              Text('${notifs.length} total',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textGray)),
            ],
          ),
          const SizedBox(height: 8),
          notifs.isEmpty
              ? const Text('No notifications yet.',
                  style: TextStyle(fontSize: 12, color: AppColors.textGray))
              : Column(
                  children: notifs
                      .take(5)
                      .map((n) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.bgCream,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11)),
                                if (n.body != null)
                                  Text(n.body!,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textGray)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_tab) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildHabitsTab();
      case 2:
        return ContentLibraryScreen(
          stressCategory: _latestAssessment != null
              ? stressCategoryLabel(_latestAssessment!.category)
              : 'Moderate',
        );
      case 3:
        return _buildCareTab();
      case 4:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    final assessment = _latestAssessment;
    final habit = _habit;
    final myAppointments = _myAppointments;
    final studentAssessments =
        _state.assessments.where((a) => a.studentId == _student.id).toList();

    return RefreshIndicator(
      onRefresh: () => _state.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // A: Stress Level Card
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'YOUR STRESS LEVEL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Row(
                      children: [
                        if (_currentResult != null)
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _xaiResult = _currentResult;
                                _tab = 1;
                              });
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.layers_outlined,
                                    size: 13, color: AppColors.blue),
                                SizedBox(width: 3),
                                Text('XAI Breakdown',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.blue,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        if (assessment != null) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: _openAssessment,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                            ),
                            child: const Text('Re-check',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.teal,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                assessment != null
                    ? StressGauge(
                        score: assessment.score,
                        category: stressCategoryLabel(assessment.category),
                      )
                    : _buildNoAssessmentPlaceholder(),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // B: Date-based 7d / 30d Trend Chart (gaps as gaps)
          _card(child: StressTrendChartCard(assessments: studentAssessments)),
          const SizedBox(height: 14),

          // C: Small Sleep, Screen, Steps 7-day Charts
          Row(
            children: [
              Expanded(
                child: MiniHabitChart(
                  title: 'Sleep (h)',
                  unit: 'h',
                  color: AppColors.purple,
                  values: _last7HabitSeries((h) => h.sleepHours),
                  maxY: 12,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MiniHabitChart(
                  title: 'Screen (h)',
                  unit: 'h',
                  color: AppColors.blue,
                  values: _last7HabitSeries((h) => h.screenTimeHours),
                  maxY: 14,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MiniHabitChart(
                  title: 'Steps',
                  unit: '',
                  color: AppColors.green,
                  values: _last7HabitSeries((h) => h.stepCount?.toDouble()),
                  maxY: 15000,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // D: Today's Habits
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "TODAY'S HABITS",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                  letterSpacing: 0.8,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _isHabitOpen = true;
                  _xaiResult = null;
                  _tab = 1;
                }),
                icon: const Icon(Icons.add, size: 13, color: AppColors.teal),
                label: const Text('Log',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.teal,
                        fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: Size.zero),
              ),
            ],
          ),
          const SizedBox(height: 8),
          habit != null ? _buildHabitCards(habit) : _buildNoHabitPlaceholder(),
          const SizedBox(height: 14),

          // E: Upcoming Counselling
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'COUNSELLING SESSIONS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                  letterSpacing: 0.8,
                ),
              ),
              TextButton(
                onPressed: _openBooking,
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: Size.zero),
                child: const Text('Book',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.teal,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          myAppointments.isNotEmpty
              ? Column(
                  children: myAppointments.map(_buildAppointmentCard).toList(),
                )
              : _buildNoAppointmentPlaceholder(),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _openDiary,
            child: _card(
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.bgGreen,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.auto_stories_outlined,
                        color: AppColors.teal, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Private Diary',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          _state.diaryEntries.isEmpty
                              ? 'Express your thoughts freely — visible only to you'
                              : '${_state.diaryEntries.length} private ${_state.diaryEntries.length == 1 ? 'entry' : 'entries'} saved',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textMid),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.teal),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitsTab() {
    if (_xaiResult != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: StressResultScreen(
          result: _xaiResult!,
          onNavigateToLibrary: () => setState(() {
            _xaiResult = null;
            _tab = 2;
          }),
          onReturnHome: () => setState(() {
            _xaiResult = null;
            _tab = 0;
          }),
        ),
      );
    }

    if (_isHabitOpen || _habit == null) {
      return HabitEntryScreen(
        studentId: _student.id,
        studentName: _student.name,
        latestQuestionnaireScore: _latestQuestionnaire?.score,
        initialHabit: _todayHabit,
        onFinish: (result) => setState(() {
          _xaiResult = result;
          _isHabitOpen = false;
        }),
      );
    }

    final habit = _habit!;
    final myHabits =
        _state.habits.where((h) => h.studentId == _student.id).toList();
    final myAssessments =
        _state.assessments.where((a) => a.studentId == _student.id).toList();

    return RefreshIndicator(
      onRefresh: () => _state.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MODULE 3: DAILY HABITS',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    'Lifestyle & Progress',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.teal,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Refresh records',
                    onPressed: () => _state.refreshAll(),
                    icon: const Icon(Icons.refresh, color: AppColors.teal),
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => _isHabitOpen = true),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      textStyle: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    child: const Text('Update Metrics'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your daily sleep duration, screen exposure, and physical steps directly inform MindEase\'s rule-based stress detection engine.',
                  style: TextStyle(fontSize: 11, color: AppColors.textMid),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _habitMiniCard(
                        icon: Icons.bedtime_outlined,
                        color: AppColors.purple,
                        bg: AppColors.bgPurple,
                        value: habit.sleepHours != null
                            ? '${habit.sleepHours}h'
                            : 'Skipped',
                        label: 'Sleep Duration',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _habitMiniCard(
                        icon: Icons.phone_android_outlined,
                        color: AppColors.blue,
                        bg: AppColors.bgBlue,
                        value: habit.screenTimeHours != null
                            ? '${habit.screenTimeHours}h'
                            : 'Skipped',
                        label: 'Screen Time',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _habitMiniCard(
                        icon: Icons.directions_walk_outlined,
                        color: AppColors.green,
                        bg: AppColors.bgGreen,
                        value: habit.stepCount != null
                            ? '${habit.stepCount}'
                            : 'Skipped',
                        label: 'Daily Steps',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _currentResult == null
                        ? null
                        : () => setState(() => _xaiResult = _currentResult),
                    icon: const Icon(Icons.layers_outlined, size: 16),
                    label: const Text(
                      'View Explainable AI (XAI) Factor Breakdown',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildProgressComparisonCard(myAssessments),
          const SizedBox(height: 14),
          _card(child: StressTrendChartCard(assessments: myAssessments)),
          const SizedBox(height: 14),
          _buildHabitHistoryCard(myHabits),
          const SizedBox(height: 14),
          _buildAssessmentHistoryCard(myAssessments),
        ],
      ),
    );
  }

  Widget _buildProgressComparisonCard(List<StressAssessment> assessments) {
    final now = DateTime.now().toLocal();
    final cutoff7 = now.subtract(const Duration(days: 7));
    final cutoff30 = now.subtract(const Duration(days: 30));

    double? avgSince(DateTime cutoff) {
      final matching = assessments.where((a) {
        final d = DateTime.tryParse(a.date)?.toLocal();
        return d != null && !d.isBefore(cutoff);
      }).toList();
      if (matching.isEmpty) return null;
      final sum = matching.fold<int>(0, (acc, a) => acc + a.score);
      return sum / matching.length;
    }

    final avg7 = avgSince(cutoff7);
    final avg30 = avgSince(cutoff30);

    String changeSummary = 'Log more check-ins to compare changes over time.';
    if (assessments.length >= 2) {
      final latest = assessments[0];
      final previous = assessments[1];
      final diff = latest.score - previous.score;
      final diffLabel = diff == 0
          ? 'No score change'
          : diff > 0
              ? '+$diff pts higher'
              : '${diff.abs()} pts lower';
      final prevCat = stressCategoryLabel(previous.category);
      final nextCat = stressCategoryLabel(latest.category);
      changeSummary = prevCat == nextCat
          ? 'Latest check-in: $diffLabel (stayed $nextCat).'
          : 'Category changed: $prevCat → $nextCat ($diffLabel).';
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PROGRESS & TRENDS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _miniStatBox(
                  label: '7-Day Avg',
                  value: avg7 == null ? '--' : '${avg7.round()}/100',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniStatBox(
                  label: '30-Day Avg',
                  value: avg30 == null ? '--' : '${avg30.round()}/100',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            changeSummary,
            style: const TextStyle(fontSize: 11, color: AppColors.textMid),
          ),
        ],
      ),
    );
  }

  Widget _miniStatBox({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppColors.textGray)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.teal)),
        ],
      ),
    );
  }

  Widget _buildHabitHistoryCard(List<DailyHabit> myHabits) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PREVIOUS HABIT ENTRIES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (myHabits.isEmpty)
            const Text('No habit entries recorded yet.',
                style: TextStyle(fontSize: 12, color: AppColors.textMid))
          else
            ...myHabits.take(10).map(
                  (h) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.bgCream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          h.date,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark),
                        ),
                        Text(
                          'Sleep: ${h.sleepHours != null ? '${h.sleepHours}h' : 'Skipped'} • '
                          'Screen: ${h.screenTimeHours != null ? '${h.screenTimeHours}h' : 'Skipped'} • '
                          'Steps: ${h.stepCount != null ? '${h.stepCount}' : 'Skipped'}',
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textMid),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildAssessmentHistoryCard(List<StressAssessment> myAssessments) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STRESS ASSESSMENT HISTORY',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (myAssessments.isEmpty)
            const Text('No stress assessments recorded yet.',
                style: TextStyle(fontSize: 12, color: AppColors.textMid))
          else
            ...List.generate(
              myAssessments.length > 10 ? 10 : myAssessments.length,
              (i) {
                final a = myAssessments[i];
                final prev =
                    i + 1 < myAssessments.length ? myAssessments[i + 1] : null;
                final catLabel = stressCategoryLabel(a.category);
                final prevLabel =
                    prev != null ? stressCategoryLabel(prev.category) : null;
                final parsedDate = DateTime.tryParse(a.date)?.toLocal();
                final dateLabel = parsedDate != null
                    ? localDateStr(parsedDate)
                    : a.date
                        .substring(0, a.date.length >= 10 ? 10 : a.date.length);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.bgCream,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$dateLabel • ${a.kind == 'questionnaire' ? 'Questionnaire' : 'Combined'}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark),
                            ),
                            if (prevLabel != null && prevLabel != catLabel)
                              Text(
                                'Category change: $prevLabel → $catLabel',
                                style: const TextStyle(
                                    fontSize: 10, color: AppColors.teal),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '${a.score}/100 ($catLabel)',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCareTab() {
    final counsellors = _state.counsellors;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Professional Support',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 14),
        if (counsellors.isEmpty)
          _card(
            child: const Text(
              'No counsellors available right now.',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
            ),
          )
        else
          ...counsellors.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          c.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.bgGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            c.fee,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.title ?? 'Campus Mental Health Counsellor',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMid),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _openBooking,
                        child: const Text(
                          'Schedule Confidential Consultation',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Student Profile & Privacy',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _student.name,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(_student.email,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textMid)),
              if (_student.department != null)
                Text(_student.department!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMid)),
              const Divider(height: 24, color: AppColors.borderLight),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share Wellness with Counsellor',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          'Allows your booked counsellor to see your stress category',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.textGray),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _student.shareDataWithCounsellor,
                    activeThumbColor: AppColors.teal,
                    onChanged: (_) async {
                      await _state.toggleStudentPermission(_student.id);
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Log Out'),
                        content: const Text('Log out of MindEase?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Log Out'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) widget.onLogout();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.redBg,
                    foregroundColor: AppColors.redText,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))
        ],
      ),
      child: child,
    );
  }

  Widget _habitMiniCard({
    required IconData icon,
    required Color color,
    required Color bg,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
            ),
          ),
          Text(label,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildHabitCards(DailyHabit habit) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _isHabitOpen = true;
              _xaiResult = null;
              _tab = 1;
            }),
            child: _habitMiniCard(
              icon: Icons.bedtime_outlined,
              color: AppColors.purple,
              bg: AppColors.bgPurple,
              value: habit.sleepHours != null ? '${habit.sleepHours}h' : '--',
              label: 'Sleep',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _isHabitOpen = true;
              _xaiResult = null;
              _tab = 1;
            }),
            child: _habitMiniCard(
              icon: Icons.phone_android_outlined,
              color: AppColors.blue,
              bg: AppColors.bgBlue,
              value: habit.screenTimeHours != null
                  ? '${habit.screenTimeHours}h'
                  : '--',
              label: 'Screen',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _isHabitOpen = true;
              _xaiResult = null;
              _tab = 1;
            }),
            child: _habitMiniCard(
              icon: Icons.directions_walk_outlined,
              color: AppColors.green,
              bg: AppColors.bgGreen,
              value: habit.stepCount != null ? '${habit.stepCount}' : '--',
              label: 'Steps',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoAssessmentPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCream.withAlpha(150),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.bgGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.favorite_outline,
                color: AppColors.teal, size: 24),
          ),
          const SizedBox(height: 10),
          const Text(
            'No assessment logged yet',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark),
          ),
          const SizedBox(height: 4),
          const Text(
            'Take your first assessment to see your stress score.',
            style: TextStyle(fontSize: 11, color: AppColors.textMid),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _openAssessment,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            child: const Text('Take First Assessment'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoHabitPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Column(
        children: [
          const Text('Start building small, healthy habits.',
              style: TextStyle(fontSize: 12, color: AppColors.textMid)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => setState(() {
              _isHabitOpen = true;
              _xaiResult = null;
              _tab = 1;
            }),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            child: const Text('Log Sleep, Screen & Steps'),
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentCard(Appointment apt) {
    final statusLabel = appointmentStatusLabel(apt.status);
    final (badgeBg, badgeText) = switch (apt.status) {
      AppointmentStatus.confirmed => (AppColors.bgGreen, AppColors.teal),
      AppointmentStatus.pending => (
          const Color(0xFFFFF4E5),
          const Color(0xFF9B684B)
        ),
      AppointmentStatus.completed => (AppColors.bgBlue, AppColors.blue),
      AppointmentStatus.rejected || AppointmentStatus.cancelled => (
          AppColors.redBg,
          AppColors.redText
        ),
    };
    final canCancel = apt.status == AppointmentStatus.pending ||
        apt.status == AppointmentStatus.confirmed;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC6DCED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  apt.sessionType == 'voice'
                      ? Icons.mic_outlined
                      : apt.sessionType == 'chat'
                          ? Icons.chat_bubble_outline
                          : Icons.videocam_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      apt.counsellorName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '${apt.date}, ${apt.time} • ${apt.sessionType} • ${apt.fee}',
                      style:
                          const TextStyle(fontSize: 11, color: AppColors.blue),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),
          if (apt.notes != null && apt.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${apt.notes!}',
              style: const TextStyle(fontSize: 11, color: AppColors.textMid),
            ),
          ],
          if (canCancel) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  try {
                    await _state.updateAppointmentStatus(
                        apt, AppointmentStatus.cancelled);
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not cancel appointment.'),
                      ),
                    );
                  }
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Cancel Request',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.redText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoAppointmentPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Column(
        children: [
          const Text('You haven\'t booked a counselling session yet.',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _openBooking,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            child: const Text('Book Counselling Session'),
          ),
        ],
      ),
    );
  }

  void _openAssessment() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StressAssessmentScreen(
          studentId: _student.id,
          shareWithCounsellor: _student.shareDataWithCounsellor,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _openBooking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookAppointmentScreen(
          studentId: _student.id,
          studentName: _student.name,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _openDiary() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DiaryScreen()),
    ).then((_) => setState(() {}));
  }
}
