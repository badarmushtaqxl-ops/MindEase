import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/state_views.dart';
import '../data/appointments_api.dart';
import '../state/appointments_providers.dart';
import 'appointment_widgets.dart';
import 'care_tab.dart' show CounselorCard;
import '../../../core/network/network_banner.dart';

/// M9 — book a session (Umayya's book_appointment_screen): counselor, type,
/// day (next 7), time (every 30 min, 9:00–16:30), an optional private note.
/// A paid session's payment (M12, Polar test mode) comes in a later step.
class BookScreen extends ConsumerStatefulWidget {
  const BookScreen({super.key, this.counselorId, this.now});

  final String? counselorId;

  /// For tests: "now" (default DateTime.now()).
  final DateTime Function()? now;

  static const firstHour = 9, lastSlot = 16 * 60 + 30, step = 30;

  /// The times of [day] a student may still pick (≥ 30 min from [now]).
  static List<DateTime> slots(DateTime day, DateTime now) => [
    for (var m = firstHour * 60; m <= lastSlot; m += step)
      DateTime(day.year, day.month, day.day, m ~/ 60, m % 60),
  ].where((t) => t.isAfter(now.add(const Duration(minutes: 30)))).toList();

  @override
  ConsumerState<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends ConsumerState<BookScreen> {
  final _note = TextEditingController();
  String? _counselorId;
  SessionType? _type;
  DateTime? _day;
  DateTime? _time;
  bool _busy = false;
  String? _error;
  Appointment? _booked;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _counselorId = widget.counselorId;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  List<DateTime> get _days {
    final n = _now;
    final today = DateTime(n.year, n.month, n.day);
    return [for (var i = 0; i < 8; i++) today.add(Duration(days: i))]
        .where((d) => BookScreen.slots(d, n).isNotEmpty)
        .take(7)
        .toList();
  }

  String _errorText(AppLocalizations l10n, ApiException e) => switch (e.code) {
    'slot_taken' => l10n.bookSlotTaken,
    'time_too_soon' => l10n.bookTooSoon,
    'counselor_not_found' => l10n.bookCounselorGone,
    _ when e.isNetwork => apiErrorText(l10n, e),
    _ => e.message,
  };

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final a = await ref
          .read(appointmentsApiProvider)
          .book(
            counselorId: _counselorId!,
            startsAt: _time!,
            type: _type!,
            note: _note.text,
          );
      ref.invalidate(myAppointmentsProvider);
      setState(() => _booked = a);
    } on ApiException catch (e) {
      setState(() => _error = _errorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final counselors = ref.watch(counselorsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookTitle)),
      body: _booked != null
          ? _Done(appt: _booked!)
          : counselors.when(
              loading: () => LoadingView(message: l10n.commonLoading),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(counselorsProvider),
              ),
              data: _form,
            ),
    );
  }

  Widget _form(List<Counselor> all) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final dateCode = locale.languageCode == 'ur' && locale.scriptCode != 'Latn'
        ? 'ur'
        : 'en';
    final chosen = all.where((c) => c.id == _counselorId).firstOrNull;
    if (all.isEmpty) return EmptyView(message: l10n.careNoCounselors);
    final days = _days;
    final day = _day ?? days.firstOrNull;
    final times = day == null ? <DateTime>[] : BookScreen.slots(day, _now);
    final ready = chosen != null && _type != null && _time != null;

    Widget choice(String key, String label, bool sel, VoidCallback onTap) =>
        ChoiceChip(
          key: ValueKey(key),
          label: Text(label),
          selected: sel,
          showCheckmark: false,
          selectedColor: AppColors.teal,
          labelStyle: TextStyle(color: sel ? Colors.white : AppColors.textDark),
          onSelected: (_) => onTap(),
        );

    return ListView(
      padding: AppTheme.pagePadding,
      children: [
        SectionLabel(l10n.bookCounselor),
        for (final c in all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CounselorCard(
              counselor: c,
              selected: c.id == _counselorId,
              onTap: () => setState(() {
                _counselorId = c.id;
                if (!c.sessionTypes.contains(_type)) _type = null;
              }),
            ),
          ),
        if (chosen != null) ...[
          const SizedBox(height: 8),
          SectionLabel(l10n.bookType),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final t in chosen.sessionTypes)
                choice(
                  'type-${t.api}',
                  sessionLabel(l10n, t),
                  _type == t,
                  () => setState(() => _type = t),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SectionLabel(l10n.bookDay),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (i, d) in days.indexed)
                choice(
                  'day-$i',
                  DateFormat.MMMEd(dateCode).format(d),
                  d == day,
                  () => setState(() {
                    _day = d;
                    _time = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SectionLabel(l10n.bookTime),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (i, t) in times.indexed)
                choice(
                  'time-$i',
                  DateFormat.jm(dateCode).format(t),
                  t == _time,
                  () => setState(() => _time = t),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('book-note'),
            controller: _note,
            maxLength: 500,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              labelText: l10n.bookNote,
              helperText: l10n.bookNoteHelp,
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            color: AppColors.bgGreen,
            padding: const EdgeInsets.all(14),
            child: Text(
              chosen.feePkr == 0
                  ? l10n.bookFeeFree
                  : l10n.bookFeePaid(chosen.feePkr),
              key: const ValueKey('book-fee'),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const ValueKey('book-error'),
              style: const TextStyle(color: AppColors.error),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            key: const ValueKey('book-submit'),
            label: l10n.bookSubmit,
            loading: _busy,
            onPressed: ready ? _submit : null,
          ),
        ],
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.appt});

  final Appointment appt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    // A check mark draws itself: the request was sent.
    return Center(
      key: const ValueKey('book-done'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SuccessCheck(size: 88),
            const SizedBox(height: 20),
            FadeSlideIn(
              delay: Motion.medium,
              child: Column(
                children: [
                  Text(
                    l10n.bookSentTitle,
                    textAlign: TextAlign.center,
                    style: text.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.bookSentBody,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    key: const ValueKey('book-to-care'),
                    label: l10n.bookSeeSessions,
                    showArrow: false,
                    onPressed: () => context.go(AppPaths.care),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
