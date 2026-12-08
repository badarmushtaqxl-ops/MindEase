import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/date_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/counselor_api.dart';
import '../state/counselor_providers.dart';
import 'counselor_widgets.dart';
import '../../../core/network/network_banner.dart';

/// Private session notes: only the counselor who wrote a note can read it
/// (rule 15, RLS). A note can be written for a student with a confirmed or
/// completed session with me (the database checks this again).
class CounselorNotesTab extends ConsumerStatefulWidget {
  const CounselorNotesTab({super.key});

  @override
  ConsumerState<CounselorNotesTab> createState() => _CounselorNotesTabState();
}

class _CounselorNotesTabState extends ConsumerState<CounselorNotesTab> {
  final _text = TextEditingController();
  String? _studentId;
  String? _editingId;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _reset() {
    _text.clear();
    setState(() => _editingId = null);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final body = _text.text.trim();
    final sid = _studentId;
    if (body.isEmpty || sid == null) {
      showAppSnack(context, l10n.cNoteEmpty, kind: SnackKind.error);
      return;
    }
    setState(() => _busy = true);
    final api = ref.read(counselorApiProvider);
    try {
      if (_editingId == null) {
        await api.addNote(studentId: sid, body: body);
      } else {
        await api.editNote(_editingId!, body);
      }
      if (!mounted) return;
      _reset();
      showAppSnack(context, l10n.cNoteSaved, kind: SnackKind.success);
    } on ApiException catch (e) {
      if (mounted) {
        showAppSnack(context, apiErrorText(l10n, e), kind: SnackKind.error);
      }
    } catch (_) {
      if (mounted) {
        showAppSnack(context, l10n.commonError, kind: SnackKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      ref.invalidate(notesProvider);
    }
  }

  Future<void> _delete(SessionNote n) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cNoteDeleteTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cGoBack),
          ),
          TextButton(
            key: const ValueKey('note-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.cDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(counselorApiProvider).deleteNote(n.id);
      if (_editingId == n.id) _reset();
      if (mounted) {
        showAppSnack(context, l10n.cNoteDeleted, kind: SnackKind.success);
      }
    } catch (_) {
      if (mounted) {
        showAppSnack(context, l10n.commonError, kind: SnackKind.error);
      }
    }
    ref.invalidate(notesProvider);
  }

  void _edit(SessionNote n) {
    _text.text = n.body;
    setState(() {
      _editingId = n.id;
      _studentId = n.studentId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(sessionsProvider);
    final notes = ref.watch(notesProvider);
    if (sessions.isLoading || notes.isLoading) {
      return LoadingView(message: l10n.commonLoading);
    }
    final err = sessions.error ?? notes.error;
    if (err != null) {
      return ErrorView(
        error: err,
        onRetry: () {
          ref.invalidate(sessionsProvider);
          ref.invalidate(notesProvider);
        },
      );
    }
    final students = SessionGroups.noteStudents(sessions.value!);
    String nameOf(String id) =>
        (students[id] ?? '').isEmpty ? l10n.cStudent : students[id]!;
    if (_studentId == null || !students.containsKey(_studentId)) {
      if (_editingId == null) _studentId = students.keys.firstOrNull;
    }
    final list = notes.value!;
    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(_editingId == null ? l10n.cNewNote : l10n.cEditNote),
              if (students.isEmpty && _editingId == null)
                EmptyBox(l10n.cNoNoteStudents)
              else ...[
                DropdownButtonFormField<String>(
                  key: const ValueKey('note-student'),
                  initialValue: _studentId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.cStudent),
                  items: [
                    for (final id in {...students.keys, ?_studentId})
                      DropdownMenuItem(
                        value: id,
                        child: Text(
                          nameOf(id),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  // A note keeps its student when it is edited.
                  onChanged: _editingId != null
                      ? null
                      : (v) => setState(() => _studentId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('note-text'),
                  controller: _text,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 5000,
                  decoration: InputDecoration(
                    hintText: l10n.cNoteHint,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('note-save'),
                        onPressed: _busy ? null : _save,
                        child: Text(
                          _editingId == null
                              ? l10n.cNoteSave
                              : l10n.cNoteUpdate,
                        ),
                      ),
                    ),
                    if (_editingId != null) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        key: const ValueKey('note-cancel'),
                        onPressed: _reset,
                        child: Text(l10n.cGoBack),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty) EmptyBox(l10n.cNoNotes),
        for (final n in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              key: ValueKey('note-${n.id}'),
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nameOf(n.studentId),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.teal,
                              ),
                            ),
                            Text(
                              dateTimeText(context, n.updatedAt),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMid,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: ValueKey('note-edit-${n.id}'),
                        tooltip: l10n.cEditNote,
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _edit(n),
                      ),
                      IconButton(
                        key: ValueKey('note-delete-${n.id}'),
                        tooltip: l10n.cDelete,
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: AppColors.redText,
                        ),
                        onPressed: () => _delete(n),
                      ),
                    ],
                  ),
                  Text(n.body),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
