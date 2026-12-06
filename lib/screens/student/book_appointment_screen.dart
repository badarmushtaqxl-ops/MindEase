// lib/screens/student/book_appointment_screen.dart
// MindEase – Book Counselling Session (Step 5: dynamic counsellors + next 7 days + fee/format)

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class BookAppointmentScreen extends StatefulWidget {
  final String studentId;
  final String studentName;

  const BookAppointmentScreen({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _notesCtrl = TextEditingController();
  String _sessionType = 'video';
  late String _date;
  String _time = '10:00';
  String? _selectedCounsellorId;
  bool _isBooked = false;
  bool _submitting = false;
  String? _errorMessage;

  late final List<String> _dates;
  late final List<String> _dateLabels;
  final _times = ['10:00', '11:30', '13:00', '15:30'];
  final _timeLabels = ['10:00 AM', '11:30 AM', '01:00 PM', '03:30 PM'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toLocal();
    final isoFmt = DateFormat('yyyy-MM-dd');
    final labelFmt = DateFormat('EEE dd MMM');
    final nextDays = List.generate(7, (i) => now.add(Duration(days: i + 1)));
    _dates = nextDays.map(isoFmt.format).toList();
    _dateLabels = nextDays.map(labelFmt.format).toList();
    _date = _dates.first;
    final counsellors = AppState().counsellors;
    if (counsellors.isNotEmpty) {
      _selectedCounsellorId = counsellors.first.id;
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  UserProfile? get _selectedCounsellor {
    final list = AppState().counsellors;
    if (list.isEmpty || _selectedCounsellorId == null) return null;
    for (final c in list) {
      if (c.id == _selectedCounsellorId) return c;
    }
    return null;
  }

  String get _effectiveFee {
    if (_sessionType == 'chat') return 'Free';
    return _selectedCounsellor?.fee ?? 'Free';
  }

  String? _validateForm() {
    if (_selectedCounsellor == null) {
      return 'Please select an available counsellor.';
    }
    if (!_dates.contains(_date)) {
      return 'Please select a valid future appointment date.';
    }
    if (!_times.contains(_time)) {
      return 'Please select a valid appointment time slot.';
    }
    try {
      final scheduledLocal = parseLocalAppointmentDateTime(_date, _time);
      if (!scheduledLocal.isAfter(DateTime.now().toLocal())) {
        return 'Appointment date and time must be in the future.';
      }
    } on ArgumentError catch (e) {
      return e.message?.toString() ?? 'Invalid appointment date or time.';
    }
    return null;
  }

  String _friendlyError(Object e) {
    if (e is ArgumentError) {
      return e.message?.toString() ?? 'Please check the appointment details.';
    }
    if (e is StateError) {
      return e.message;
    }
    if (e is PostgrestException) {
      if (e.message.isNotEmpty) return e.message;
    }
    return 'Could not submit your appointment request. Please check your connection and try again.';
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final validationError = _validateForm();
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    final counsellor = _selectedCounsellor!;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await AppState().bookAppointment(
        studentId: widget.studentId,
        studentName: widget.studentName,
        counsellorId: counsellor.id,
        dateStr: _date,
        timeStr: _time,
        sessionType: _sessionType,
        fee: _effectiveFee,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isBooked = true);
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) Navigator.pop(context, true);
    } catch (e, stackTrace) {
      debugPrint('Submit appointment error: $e\n$stackTrace');
      if (!mounted) return;
      final message = _friendlyError(e);
      setState(() => _errorMessage = message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counsellors = AppState().counsellors;
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        title: const Text('Book Counselling Session'),
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _isBooked ? _buildSuccess() : _buildForm(counsellors),
      ),
    );
  }

  Widget _buildSuccess() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 60),
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.bgGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: AppColors.teal, size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Appointment Request Sent!',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Your request was sent to ${_selectedCounsellor?.name ?? 'the counsellor'}.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
      ],
    );
  }

  Widget _buildForm(List<UserProfile> counsellors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Counsellor',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        if (counsellors.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Text(
              'No counsellors available right now.',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
            ),
          )
        else
          ...counsellors.map((c) {
            final selected = c.id == (_selectedCounsellor?.id);
            return GestureDetector(
              onTap: () => setState(() => _selectedCounsellorId = c.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? AppColors.bgGreen : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppColors.teal : AppColors.borderLight,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.bgBlue,
                      child: Text(
                        c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                        style: const TextStyle(
                            color: AppColors.blue, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          Text(
                            c.title ?? 'Campus Counsellor',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textMid),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF0E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        c.fee,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B642C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        const Text(
          'Session Type',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _sessionBtn('video', Icons.videocam_outlined, 'Video'),
            const SizedBox(width: 8),
            _sessionBtn('voice', Icons.mic_outlined, 'Voice'),
            const SizedBox(width: 8),
            _sessionBtn('chat', Icons.chat_bubble_outline, 'Chat (Free)'),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Preferred Date',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark)),
                  const SizedBox(height: 6),
                  _buildDropdown(
                    value: _date,
                    items: _dates,
                    labels: _dateLabels,
                    onChanged: (v) => setState(() => _date = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Time Slot',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark)),
                  const SizedBox(height: 6),
                  _buildDropdown(
                    value: _time,
                    items: _times,
                    labels: _timeLabels,
                    onChanged: (v) => setState(() => _time = v!),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Brief reason for visit (optional & private)',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
          decoration: InputDecoration(
            hintText:
                'e.g. Feeling overwhelmed with final year project deadlines...',
            hintStyle: const TextStyle(fontSize: 11, color: AppColors.textGray),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFDCE7E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFDCE7E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.teal),
            ),
            contentPadding: const EdgeInsets.all(12),
          ),
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF0E2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF3DFCA)),
          ),
          child: Text(
            'Fee: $_effectiveFee (${_effectiveFee == 'Free' ? 'Free student welfare session' : 'Paid consultation'})',
            style: const TextStyle(fontSize: 12, color: Color(0xFF8B642C)),
          ),
        ),
        const SizedBox(height: 12),
        if (_errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.redBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _errorMessage!,
              style: const TextStyle(fontSize: 12, color: AppColors.redText),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_submitting || counsellors.isEmpty) ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Submit Appointment Request',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _sessionBtn(String type, IconData icon, String label) {
    final selected = _sessionType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _sessionType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.teal : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.teal : const Color(0xFFDCE7E1),
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 20,
                  color: selected ? Colors.white : const Color(0xFF5F7570)),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF5F7570),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required List<String> labels,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE7E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCE7E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.teal),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      style: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
      items: items.asMap().entries.map((e) {
        return DropdownMenuItem<String>(
          value: e.value,
          child: Text(labels[e.key], style: const TextStyle(fontSize: 12)),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}
