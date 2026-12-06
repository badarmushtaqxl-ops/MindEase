// lib/screens/counsellor/counsellor_dashboard.dart
// MindEase – Counsellor Dashboard (Step 5: RLS-only clients, "No assessment yet",
// real session_notes editor, free/paid + chat/voice/video details).

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/mindease_header.dart';

class CounsellorDashboard extends StatefulWidget {
  final UserProfile counsellor;
  final VoidCallback onLogout;

  const CounsellorDashboard({
    super.key,
    required this.counsellor,
    required this.onLogout,
  });

  @override
  State<CounsellorDashboard> createState() => _CounsellorDashboardState();
}

class _CounsellorDashboardState extends State<CounsellorDashboard> {
  int _tab = 0;
  String? _toastMessage;
  bool _showNotifs = false;
  final _noteCtrl = TextEditingController();
  String? _noteStudentId;
  String? _editingNoteId;
  final Set<String> _updatingAppointmentIds = {};
  Timer? _toastTimer;

  AppState get _state => AppState();
  UserProfile get _counsellor => widget.counsellor;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  List<Appointment> get _pendingRequests => _state.appointments
      .where((a) =>
          a.counsellorId == _counsellor.id &&
          a.status == AppointmentStatus.pending)
      .toList();

  /// Confirmed appointments scheduled for today.
  List<Appointment> get _todaySessions {
    final now = DateTime.now();

    return _state.appointments.where((a) {
      final scheduled = a.scheduledAt;

      return a.counsellorId == _counsellor.id &&
          a.status == AppointmentStatus.confirmed &&
          scheduled != null &&
          scheduled.year == now.year &&
          scheduled.month == now.month &&
          scheduled.day == now.day;
    }).toList()
      ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
  }

  /// Confirmed appointments that are still in the future.
  List<Appointment> get _upcomingSessions {
    final now = DateTime.now();

    return _state.appointments.where((a) {
      final scheduled = a.scheduledAt;

      return a.counsellorId == _counsellor.id &&
          a.status == AppointmentStatus.confirmed &&
          scheduled != null &&
          scheduled.isAfter(now);
    }).toList()
      ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
  }

  /// Completed appointments and confirmed appointments from past dates.
  List<Appointment> get _sessionHistory {
    final now = DateTime.now();

    return _state.appointments.where((a) {
      final scheduled = a.scheduledAt;

      if (a.counsellorId != _counsellor.id || scheduled == null) {
        return false;
      }

      return a.status == AppointmentStatus.completed ||
          (a.status == AppointmentStatus.confirmed &&
              scheduled.isBefore(DateTime(now.year, now.month, now.day)));
    }).toList()
      ..sort((a, b) => b.scheduledAt!.compareTo(a.scheduledAt!));
  }

  /// Queries through RLS only (no client-side shareDataWithCounsellor filter).
  /// Missing assessments show null ("No assessment yet") instead of a fake 31.
  List<({UserProfile student, StressAssessment? assessment})> get _clients {
    return _state.clients.map((student) {
      final asm = _state.assessments.cast<StressAssessment?>().firstWhere(
            (a) => a?.studentId == student.id,
            orElse: () => null,
          );
      return (student: student, assessment: asm);
    }).toList();
  }

  bool get _hasUnread =>
      _pendingRequests.isNotEmpty || _state.notifications.any((n) => !n.isRead);

  void _showToast(String msg) {
    _toastTimer?.cancel();
    setState(() => _toastMessage = msg);
    _toastTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  Future<void> _accept(Appointment req) async {
    if (_updatingAppointmentIds.contains(req.id)) return;
    setState(() => _updatingAppointmentIds.add(req.id));
    try {
      await _state.updateAppointmentStatus(req, AppointmentStatus.confirmed);
      if (mounted) _showToast('Accepted session with ${req.studentName}');
    } catch (e) {
      debugPrint('Accept appointment error: $e');
      if (mounted) _showToast('Could not accept session. Please try again.');
    } finally {
      if (mounted) setState(() => _updatingAppointmentIds.remove(req.id));
    }
  }

  Future<void> _decline(Appointment req) async {
    if (_updatingAppointmentIds.contains(req.id)) return;
    setState(() => _updatingAppointmentIds.add(req.id));
    try {
      await _state.updateAppointmentStatus(req, AppointmentStatus.cancelled);
      if (mounted) _showToast('Declined session with ${req.studentName}');
    } catch (e) {
      debugPrint('Decline appointment error: $e');
      if (mounted) _showToast('Could not decline session. Please try again.');
    } finally {
      if (mounted) setState(() => _updatingAppointmentIds.remove(req.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _state,
      builder: (ctx, _) {
        return Scaffold(
          backgroundColor: AppColors.bgCream,
          body: Column(
            children: [
              MindEaseHeader(
                title: _counsellor.name,
                subtitle: 'Counsellor dashboard',
                hasUnread: _hasUnread,
                onNotifTap: () async {
                  final next = !_showNotifs;
                  setState(() => _showNotifs = next);
                  if (next) await _state.markAllNotificationsRead();
                },
              ),
              if (_showNotifs) _buildNotifsPanel(),
              if (_toastMessage != null) _buildToast(),
              if (_state.loadErrors.isNotEmpty) _buildLoadErrorBanner(),
              Expanded(child: _buildTabContent()),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_today_outlined),
                activeIcon: Icon(Icons.calendar_today),
                label: 'Sessions',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_alt_outlined),
                activeIcon: Icon(Icons.people_alt),
                label: 'Clients',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.description_outlined),
                activeIcon: Icon(Icons.description),
                label: 'Notes',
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

  Widget _buildToast() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              _toastMessage!,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _toastMessage = null),
            child: const Icon(Icons.close, color: Colors.white, size: 16),
          ),
        ],
      ),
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
                      .map(
                        (n) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.bgCream,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(n.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      )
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
        return _buildSessionsTab();
      case 2:
        return _buildClientsTab();
      case 3:
        return _buildNotesTab();
      case 4:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    final pending = _pendingRequests;
    final upcoming = _upcomingSessions;
    final clients = _clients;

    return RefreshIndicator(
      onRefresh: () => _state.refreshAll(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: _statCard(
                  icon: Icons.calendar_today_outlined,
                  value: '${_todaySessions.length}',
                  label: 'Today',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statCard(
                  icon: Icons.access_time_outlined,
                  value: '${pending.length}',
                  label: 'Pending',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statCard(
                  icon: Icons.people_alt_outlined,
                  value: '${clients.length}',
                  label: 'Clients',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Pending Requests
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PENDING REQUESTS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      '${pending.length} waiting',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                pending.isEmpty
                    ? _emptyBox('No pending counselling requests.')
                    : Column(
                        children: pending
                            .map((req) => _buildRequestCard(req))
                            .toList(),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Upcoming Sessions
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'UPCOMING SESSIONS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                upcoming.isEmpty
                    ? _emptyBox(
                        'No upcoming sessions. New bookings will appear here.')
                    : Column(
                        children:
                            upcoming.map((s) => _buildSessionRow(s)).toList(),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Shared With You (RLS-governed)
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SHARED WITH YOU',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                const Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: AppColors.green, size: 13),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Only students who booked with you and gave permission appear here.',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.textGray),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                clients.isEmpty
                    ? _emptyBox('You don\'t have any assigned students yet.')
                    : Column(
                        children: clients
                            .map((c) => _buildSharedStudentRow(c))
                            .toList(),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsTab() {
    final upcoming = _upcomingSessions;
    final history = _sessionHistory;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'All Consultations',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 14),

        // Upcoming sessions
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Upcoming Sessions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(height: 10),
              if (upcoming.isEmpty)
                _emptyBox('No upcoming sessions.')
              else
                ...upcoming.map((s) => _buildSessionRow(s)),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Previous sessions
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Session History',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(height: 10),
              if (history.isEmpty)
                _emptyBox('No previous sessions yet.')
              else
                ...history.map((s) => _buildSessionRow(s)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClientsTab() {
    final clients = _clients;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Assigned Students',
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
              const Text(
                'Students consulting with you (filtered by database RLS).',
                style: TextStyle(fontSize: 12, color: AppColors.textMid),
              ),
              const SizedBox(height: 10),
              ...clients.map((e) {
                final student = e.student;
                final asm = e.assessment;
                return InkWell(
                  onTap: () => _openClientDetails(student, asm),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.bgCream,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(student.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                              Text(student.email,
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.textGray)),
                            ],
                          ),
                        ),
                        asm != null
                            ? _categoryBadge(
                                'Score ${asm.score} (${stressCategoryLabel(asm.category)})',
                                stressCategoryLabel(asm.category),
                              )
                            : const Text(
                                'No assessment yet',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.textGray),
                              ),
                      ],
                    ),
                  ),
                );
              }),
              if (clients.isEmpty) _emptyBox('No assigned students yet.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotesTab() {
    final clients = _clients;
    final notes = _state.sessionNotes;
    final studentNames = {
      for (final c in clients) c.student.id: c.student.name,
    };
    if (_noteStudentId == null && clients.isNotEmpty) {
      _noteStudentId = clients.first.student.id;
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Confidential Session Notes',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Private case notes readable only by you.',
          style: TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _editingNoteId == null ? 'New Case Note' : 'Edit Case Note',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.teal),
              ),
              const SizedBox(height: 10),
              if (clients.isEmpty)
                _emptyBox('Accept a student booking to add session notes.')
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: _noteStudentId,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.bgCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.borderGreen),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  items: clients
                      .map((c) => DropdownMenuItem(
                            value: c.student.id,
                            child: Text(c.student.name,
                                style: const TextStyle(fontSize: 12)),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _noteStudentId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Write confidential session observations...',
                    hintStyle: const TextStyle(
                        fontSize: 11, color: AppColors.textGray),
                    filled: true,
                    fillColor: AppColors.bgCream,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: AppColors.borderGreen),
                    ),
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final text = _noteCtrl.text.trim();
                          final sid = _noteStudentId;
                          if (text.isEmpty || sid == null) return;
                          await _state.saveSessionNote(
                            noteId: _editingNoteId,
                            studentId: sid,
                            text: text,
                          );
                          _noteCtrl.clear();
                          setState(() => _editingNoteId = null);
                          _showToast('Session note saved');
                        },
                        child: Text(_editingNoteId == null
                            ? 'Save Note'
                            : 'Update Note'),
                      ),
                    ),
                    if (_editingNoteId != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          _noteCtrl.clear();
                          setState(() => _editingNoteId = null);
                        },
                        child: const Text('Cancel'),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (notes.isEmpty)
          _emptyBox('No session notes recorded yet.')
        else
          ...notes.map(
            (n) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        studentNames[n.studentId] ?? 'Student',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.teal),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            onPressed: () {
                              _noteCtrl.text = n.text;
                              setState(() {
                                _editingNoteId = n.id;
                                _noteStudentId = n.studentId;
                              });
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 16, color: AppColors.redText),
                            onPressed: () => _state.deleteSessionNote(n.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(n.text,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textDark)),
                ],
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
          'Counsellor Profile',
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
                _counsellor.name,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(_counsellor.email,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textMid)),
              Text(
                '${_counsellor.title ?? 'Senior Clinical Psychologist'} • Fee: ${_counsellor.fee}',
                style: const TextStyle(fontSize: 12, color: AppColors.textMid),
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

  Widget _statCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.bgGreen,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.teal, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textDark,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textMid,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(Appointment req) {
    final feeBadge = req.fee == 'Free' ? 'Free' : 'Paid • ${req.fee}';
    final isUpdating = _updatingAppointmentIds.contains(req.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5EC).withAlpha(178),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E2D5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(req.studentName, AppColors.bgBlue, AppColors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.studentName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      '${req.date}, ${req.time} • ${req.sessionType.toUpperCase()} • $feeBadge',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMid),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (req.notes != null && req.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${req.notes!}',
              style: const TextStyle(fontSize: 11, color: AppColors.textMid),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isUpdating ? null : () => _accept(req),
                  icon: const Icon(Icons.check, size: 14),
                  label: Text(isUpdating ? 'Updating...' : 'Accept',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isUpdating ? null : () => _decline(req),
                  icon: const Icon(Icons.close,
                      size: 14, color: AppColors.textMid),
                  label: const Text('Decline',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMid)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: const BorderSide(color: AppColors.borderGreen),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionRow(Appointment s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5EC).withAlpha(150),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E2D5)),
      ),
      child: Row(
        children: [
          _avatar(s.studentName, AppColors.bgPurple, const Color(0xFF9B7FA9)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.studentName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  '${s.date}, ${s.time} • ${s.sessionType} • ${s.fee}',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textMid),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textGray, size: 18),
        ],
      ),
    );
  }

  void _openClientDetails(UserProfile student, StressAssessment? asm) {
    final studentApts = _state.appointments
        .where((a) =>
            a.studentId == student.id && a.counsellorId == _counsellor.id)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _avatar(student.name, AppColors.bgBlue, AppColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                        Text(
                          student.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMid,
                          ),
                        ),
                        if (student.department != null &&
                            student.department!.trim().isNotEmpty)
                          Text(
                            student.department!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.bgCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CONSENTED WELLNESS SUMMARY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                        color: AppColors.textMid,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (asm != null) ...[
                      Text(
                        'Latest score: ${asm.score} (${stressCategoryLabel(asm.category)})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      if (asm.factors.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Factors: ${asm.factors.join(', ')}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMid,
                          ),
                        ),
                      ],
                    ] else
                      const Text(
                        'No shared stress assessment yet.',
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textGray,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'Appointments with you: ${studentApts.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _noteStudentId = student.id;
                      _tab = 3;
                    });
                  },
                  icon: const Icon(Icons.note_add_outlined, size: 18),
                  label: const Text('Add Confidential Session Note'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSharedStudentRow(
      ({UserProfile student, StressAssessment? assessment}) entry) {
    final student = entry.student;
    final asm = entry.assessment;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5EC).withAlpha(150),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E2D5)),
      ),
      child: Row(
        children: [
          _avatar(student.name, AppColors.bgBlue, AppColors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  asm != null ? 'Score ${asm.score}' : 'No assessment yet',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textMid),
                ),
              ],
            ),
          ),
          if (asm != null)
            _categoryBadge(stressCategoryLabel(asm.category),
                stressCategoryLabel(asm.category)),
        ],
      ),
    );
  }

  Widget _avatar(String name, Color bg, Color fg) {
    final initials =
        name.split(' ').take(2).map((n) => n.isNotEmpty ? n[0] : '').join('');
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _categoryBadge(String text, String category) {
    final color = category == 'Low'
        ? AppColors.teal
        : category == 'Moderate'
            ? const Color(0xFFB87A28)
            : const Color(0xFFC95B50);
    final bg = category == 'Low'
        ? AppColors.bgGreen
        : category == 'Moderate'
            ? const Color(0xFFFAF0E2)
            : const Color(0xFFFAECE8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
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

  Widget _emptyBox(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGreen),
      ),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: AppColors.textGray),
      ),
    );
  }
}
