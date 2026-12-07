// lib/screens/student/diary_screen.dart
// MindEase – Private Student Diary Module (RLS-protected via public.diary_entries)

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final _composerCtrl = TextEditingController();
  String? _editingEntryId;
  bool _saving = false;
  bool _refreshing = false;
  String? _errorMessage;
  String? _successMessage;

  AppState get _state => AppState();

  @override
  void dispose() {
    _composerCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _errorMessage = null;
    });
    await _state.refreshDiaryEntries();
    if (mounted) {
      setState(() => _refreshing = false);
    }
  }

  Future<void> _saveEntry() async {
    if (_saving) return;
    final text = _composerCtrl.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = 'Please write a few words before saving.';
        _successMessage = null;
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final editingId = _editingEntryId;
      if (editingId != null) {
        await _state.updateDiaryEntry(editingId, text);
      } else {
        await _state.addDiaryEntry(text);
      }
      if (!mounted) return;
      _composerCtrl.clear();
      setState(() {
        _editingEntryId = null;
        _successMessage = editingId != null
            ? 'Your diary entry has been updated privately.'
            : 'Your diary entry has been saved privately.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is ArgumentError
            ? (e.message?.toString() ?? 'Invalid diary entry.')
            : e is StateError
                ? e.message
                : 'Could not save your diary entry. Please check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _startEdit(DiaryEntry entry) {
    setState(() {
      _editingEntryId = entry.id;
      _composerCtrl.text = entry.body;
      _errorMessage = null;
      _successMessage = null;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingEntryId = null;
      _composerCtrl.clear();
      _errorMessage = null;
    });
  }

  Future<void> _confirmDelete(DiaryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Diary Entry?'),
        content: const Text(
          'This private entry will be permanently removed. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.redText),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
      _successMessage = null;
    });
    try {
      await _state.deleteDiaryEntry(entry.id);
      if (!mounted) return;
      if (_editingEntryId == entry.id) {
        _editingEntryId = null;
        _composerCtrl.clear();
      }
      setState(() {
        _successMessage = 'Diary entry deleted.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not delete this entry. Please check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatDate(DiaryEntry entry) {
    final dt = entry.createdAtLocal;
    if (dt == null) return entry.createdAt;
    return DateFormat('EEE dd MMM yyyy • hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        title: const Text('Private Diary'),
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh entries',
            onPressed: _refreshing ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          final entries = _state.diaryEntries;
          final loadError = _state.loadErrors['diary'];

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Supportive privacy banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bgGreen,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderGreen),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_outline, color: AppColors.teal, size: 18),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This is your private space. Express your thoughts and feelings freely—without pressure or judgment. Only you can read your journal.',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: Color(0xFF4F6862),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Create / Edit Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _editingEntryId != null
                                ? 'Edit Diary Entry'
                                : 'Write a New Entry',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teal,
                            ),
                          ),
                          if (_editingEntryId != null)
                            TextButton(
                              onPressed: _saving ? null : _cancelEdit,
                              child: const Text(
                                'Cancel Edit',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.textMid),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _composerCtrl,
                        maxLines: 4,
                        onChanged: (_) {
                          if (_errorMessage != null ||
                              _successMessage != null) {
                            setState(() {
                              _errorMessage = null;
                              _successMessage = null;
                            });
                          }
                        },
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textDark),
                        decoration: InputDecoration(
                          hintText:
                              'What is on your mind today? Take your time...',
                          hintStyle: const TextStyle(
                              fontSize: 12, color: AppColors.textGray),
                          filled: true,
                          fillColor: AppColors.bgCream.withAlpha(110),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: AppColors.borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: AppColors.borderLight),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.teal),
                          ),
                          contentPadding: const EdgeInsets.all(12),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.redBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.redText),
                          ),
                        ),
                      ],
                      if (_successMessage != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.bgGreen,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _successMessage!,
                            style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.teal),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saving ? null : _saveEntry,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.bookmark_add_outlined,
                                  size: 16),
                          label: Text(
                            _saving
                                ? 'Saving...'
                                : _editingEntryId != null
                                    ? 'Update Entry'
                                    : 'Save Entry',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PREVIOUS ENTRIES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textGray),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (_refreshing)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    ),
                  )
                else if (loadError != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.redBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          loadError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.redText),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _refresh,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else if (entries.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.auto_stories_outlined,
                            color: AppColors.teal, size: 32),
                        SizedBox(height: 8),
                        Text(
                          'No diary entries yet',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Whenever you feel ready, jot down a quick thought above. Your reflections stay completely private.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 11, color: AppColors.textMid),
                        ),
                      ],
                    ),
                  )
                else
                  ...entries.map((entry) => _buildEntryCard(entry)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEntryCard(DiaryEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 13, color: AppColors.blue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatDate(entry),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.blue,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit entry',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.edit_outlined,
                    size: 16, color: AppColors.teal),
                onPressed: _saving ? null : () => _startEdit(entry),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'Delete entry',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.delete_outline,
                    size: 16, color: AppColors.redText),
                onPressed: _saving ? null : () => _confirmDelete(entry),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.body,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
