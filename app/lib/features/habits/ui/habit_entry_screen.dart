import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/day_key.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/habits_api.dart';
import '../state/habits_providers.dart';

/// M3 — today's sleep, screen time and steps (Umayya's habit_entry_screen,
/// saved through FastAPI). Every habit may be skipped (FR3.4): a skipped
/// habit is sent as null and the backend re-balances the weights. The
/// sub-scores and the level are worked out ONLY by the backend (rule 5).
class HabitEntryScreen extends ConsumerStatefulWidget {
  const HabitEntryScreen({super.key, this.next});

  /// In the daily check-in: where Save / Skip go (the result screen).
  final String? next;

  @override
  ConsumerState<HabitEntryScreen> createState() => _HabitEntryScreenState();
}

class _HabitEntryScreenState extends ConsumerState<HabitEntryScreen> {
  final _sleep = TextEditingController();
  final _screenH = TextEditingController();
  final _screenM = TextEditingController();
  final _steps = TextEditingController();
  bool _prefilled = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_sleep, _screenH, _screenM, _steps]) {
      c.dispose();
    }
    super.dispose();
  }

  void _prefill(HabitDay? d) {
    if (_prefilled || d == null) return;
    _prefilled = true;
    if (d.sleepHours != null) _sleep.text = _num(d.sleepHours!);
    if (d.screenHours != null) {
      final mins = (d.screenHours! * 60).round();
      _screenH.text = '${mins ~/ 60}';
      _screenM.text = '${mins % 60}';
    }
    if (d.steps != null) _steps.text = '${d.steps}';
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  double? get _sleepValue => double.tryParse(_sleep.text.trim());
  bool get _screenGiven =>
      _screenH.text.trim().isNotEmpty || _screenM.text.trim().isNotEmpty;
  int? get _stepsValue => int.tryParse(_steps.text.trim());

  /// Screen time in hours, or null when skipped. Throws on a bad value.
  double? _screenHours(AppLocalizations l10n) {
    if (!_screenGiven) return null;
    final h = int.tryParse(_screenH.text.trim().isEmpty ? '0' : _screenH.text);
    final m = int.tryParse(_screenM.text.trim().isEmpty ? '0' : _screenM.text);
    if (h == null || m == null || h < 0 || m < 0 || m > 59) {
      throw FormatException(l10n.habitsScreenInvalid);
    }
    final total = h + m / 60;
    if (total > HabitLimits.screenHoursMax) {
      throw FormatException(l10n.habitsScreenInvalid);
    }
    return double.parse(total.toStringAsFixed(2));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    double? sleep;
    double? screen;
    int? steps;
    try {
      if (_sleep.text.trim().isNotEmpty) {
        sleep = _sleepValue;
        if (sleep == null || sleep < 0 || sleep > HabitLimits.sleepHoursMax) {
          throw FormatException(l10n.habitsSleepInvalid);
        }
      }
      screen = _screenHours(l10n);
      if (_steps.text.trim().isNotEmpty) {
        steps = _stepsValue;
        if (steps == null || steps < 0 || steps > HabitLimits.stepsMax) {
          throw FormatException(l10n.habitsStepsInvalid);
        }
      }
    } on FormatException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    if (sleep == null && screen == null && steps == null) {
      _goNext(); // nothing entered = skip all habits
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(habitsApiProvider)
          .save(today(), sleepHours: sleep, screenHours: screen, steps: steps);
      ref.invalidate(recentHabitsProvider);
      if (mounted) _goNext();
    } on ApiException catch (e) {
      setState(() => _error = e.isNetwork ? l10n.habitsSaveFailed : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _goNext() {
    final next = widget.next;
    if (next != null) {
      context.go(next);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppPaths.habits);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    _prefill(ref.watch(todayHabitsProvider).value);
    final inFlow = widget.next != null;
    final sleep = _sleepValue;
    final screenTotal =
        (int.tryParse(_screenH.text) ?? 0) +
        (int.tryParse(_screenM.text) ?? 0) / 60;
    final steps = _stepsValue;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsTitle)),
      body: ListView(
        padding: AppTheme.pagePadding,
        children: [
          if (inFlow)
            Text(
              l10n.habitsStep,
              style: text.labelLarge?.copyWith(color: AppColors.green),
            ),
          Text(
            l10n.habitsIntro,
            style: text.bodyMedium?.copyWith(color: AppColors.textMid),
          ),
          const SizedBox(height: 16),
          _HabitCard(
            keyName: 'sleep',
            icon: Icons.bedtime_outlined,
            color: AppColors.purple,
            bg: AppColors.bgPurple,
            title: l10n.habitsSleep,
            hint: l10n.habitsSleepHint,
            given: _sleep.text.trim().isNotEmpty,
            onClear: () => setState(() => _sleep.clear()),
            skippedLabel: l10n.habitsSkipped,
            clearLabel: l10n.habitsClear,
            children: [
              _NumberField(
                fieldKey: 'habit-sleep',
                controller: _sleep,
                label: l10n.habitsSleepField,
                decimal: true,
                onChanged: () => setState(() => _error = null),
              ),
              Slider(
                min: 0,
                max: 12,
                divisions: 24,
                value: (sleep ?? 7).clamp(0, 12),
                activeColor: _sleep.text.isEmpty
                    ? AppColors.borderGreen
                    : AppColors.purple,
                label: sleep == null ? null : _num(sleep),
                onChanged: (v) => setState(() => _sleep.text = _num(v)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _HabitCard(
            keyName: 'screen',
            icon: Icons.phone_android_outlined,
            color: AppColors.blue,
            bg: AppColors.bgBlue,
            title: l10n.habitsScreen,
            hint: l10n.habitsScreenHint,
            given: _screenGiven,
            onClear: () => setState(() {
              _screenH.clear();
              _screenM.clear();
            }),
            skippedLabel: l10n.habitsSkipped,
            clearLabel: l10n.habitsClear,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _NumberField(
                      fieldKey: 'habit-screen-h',
                      controller: _screenH,
                      label: l10n.habitsHours,
                      onChanged: () => setState(() => _error = null),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _NumberField(
                      fieldKey: 'habit-screen-m',
                      controller: _screenM,
                      label: l10n.habitsMinutes,
                      onChanged: () => setState(() => _error = null),
                    ),
                  ),
                ],
              ),
              Slider(
                min: 0,
                max: 14,
                divisions: 28,
                value: (_screenGiven ? screenTotal : 4.0).clamp(0, 14),
                activeColor: _screenGiven
                    ? AppColors.blue
                    : AppColors.borderGreen,
                onChanged: (v) => setState(() {
                  final mins = (v * 60).round();
                  _screenH.text = '${mins ~/ 60}';
                  _screenM.text = '${mins % 60}';
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _HabitCard(
            keyName: 'steps',
            icon: Icons.directions_walk_outlined,
            color: AppColors.green,
            bg: AppColors.bgGreen,
            title: l10n.habitsSteps,
            hint: l10n.habitsStepsHint,
            given: _steps.text.trim().isNotEmpty,
            onClear: () => setState(() => _steps.clear()),
            skippedLabel: l10n.habitsSkipped,
            clearLabel: l10n.habitsClear,
            children: [
              _NumberField(
                fieldKey: 'habit-steps',
                controller: _steps,
                label: l10n.habitsStepsField,
                onChanged: () => setState(() => _error = null),
              ),
              Slider(
                min: 0,
                max: 15000,
                divisions: 60,
                value: (steps ?? 5000).toDouble().clamp(0, 15000),
                activeColor: _steps.text.isEmpty
                    ? AppColors.borderGreen
                    : AppColors.green,
                onChanged: (v) => setState(() => _steps.text = '${v.round()}'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.habitsPhoneNote,
            style: text.bodySmall?.copyWith(color: AppColors.textMid),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const ValueKey('habits-error'),
              style: const TextStyle(color: AppColors.error),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            key: const ValueKey('habits-save'),
            label: inFlow ? l10n.habitsSaveContinue : l10n.habitsSave,
            loading: _busy,
            onPressed: _save,
          ),
          if (inFlow) ...[
            const SizedBox(height: 8),
            TextButton(
              key: const ValueKey('habits-skip'),
              onPressed: _busy ? null : _goNext,
              child: Text(l10n.habitsSkipAll),
            ),
          ],
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.keyName,
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.hint,
    required this.given,
    required this.onClear,
    required this.skippedLabel,
    required this.clearLabel,
    required this.children,
  });

  final String keyName;
  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String hint;
  final bool given;
  final VoidCallback onClear;
  final String skippedLabel;
  final String clearLabel;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('habit-card-$keyName'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMid,
                      ),
                    ),
                  ],
                ),
              ),
              if (given)
                IconButton(
                  key: ValueKey('habit-$keyName-clear'),
                  tooltip: clearLabel,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: onClear,
                )
              else
                Text(
                  skippedLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.decimal = false,
  });

  final String fieldKey;
  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: ValueKey(fieldKey),
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(decimal ? r'[0-9.]' : r'[0-9]'),
        ),
      ],
      decoration: InputDecoration(labelText: label, isDense: true),
      onChanged: (_) => onChanged(),
    );
  }
}
