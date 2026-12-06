// lib/screens/student/habit_entry_screen.dart
// MindEase – Daily Habit Logging (Module 3)
// Uses the latest kind == 'questionnaire' score and saves fused results as kind: 'combined'.

import 'package:material_ui/material_ui.dart';
import '../../config/scoring_config.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class HabitEntryScreen extends StatefulWidget {
  final String studentId;
  final String studentName;
  final int? latestQuestionnaireScore;
  final DailyHabit? initialHabit;
  final void Function(CompoundStressResult result) onFinish;

  const HabitEntryScreen({
    super.key,
    required this.studentId,
    required this.studentName,
    this.latestQuestionnaireScore,
    this.initialHabit,
    required this.onFinish,
  });

  @override
  State<HabitEntryScreen> createState() => _HabitEntryScreenState();
}

class _HabitEntryScreenState extends State<HabitEntryScreen> {
  final _sleepCtrl = TextEditingController();
  final _screenHoursCtrl = TextEditingController();
  final _screenMinutesCtrl = TextEditingController();
  final _stepsCtrl = TextEditingController();
  final _diaryCtrl = TextEditingController();

  double _sleep = 7.0;

  int _screenHours = 4;
  int _screenMinutes = 0;

  int _steps = 6200;

  bool _skipDiary = false;
  bool _saving = false;
  bool _savedSuccess = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final h = widget.initialHabit;
    if (h != null) {
      if (h.sleepHours != null) {
        _sleep = h.sleepHours!;
      }
      if (h.screenTimeHours != null) {
        final totalMins = (h.screenTimeHours! * 60).round();
        _screenHours = totalMins ~/ 60;
        _screenMinutes = totalMins % 60;
      }
      if (h.stepCount != null) {
        _steps = h.stepCount!;
      }
    }
    _sleepCtrl.text = _sleep.toStringAsFixed(1);
    _screenHoursCtrl.text = _screenHours.toString();
    _screenMinutesCtrl.text = _screenMinutes.toString();
    _stepsCtrl.text = _steps.toString();
  }

  @override
  void dispose() {
    _sleepCtrl.dispose();
    _screenHoursCtrl.dispose();
    _screenMinutesCtrl.dispose();
    _stepsCtrl.dispose();
    _diaryCtrl.dispose();
    super.dispose();
  }

  double? get _parsedSleep => double.tryParse(_sleepCtrl.text.trim());

  int? get _parsedScreenHours => int.tryParse(_screenHoursCtrl.text.trim());

  int? get _parsedScreenMinutes =>
      int.tryParse(_screenMinutesCtrl.text.trim());

  double? get _screenDecimalHours {
    final h = _parsedScreenHours;
    final m = _parsedScreenMinutes;
    if (h == null || m == null) return null;
    if (validateScreenTimeHoursAndMinutes(h, m) != null) return null;
    return double.parse((h + m / 60.0).toStringAsFixed(2));
  }

  int? get _parsedSteps => int.tryParse(_stepsCtrl.text.trim());

  String? _validateActiveInputs() {
    final sleepError = validateSleepHours(_parsedSleep);
    if (sleepError != null) return sleepError;

    final screenError = validateScreenTimeHoursAndMinutes(
        _parsedScreenHours, _parsedScreenMinutes);
    if (screenError != null) return screenError;

    final stepsError = validateStepCount(_parsedSteps);
    if (stepsError != null) return stepsError;

    return null;
  }

  CompoundStressResult? get _liveResult {
    final sleepVal =
        validateSleepHours(_parsedSleep) == null ? _parsedSleep : null;
    final screenVal = _screenDecimalHours;
    final stepsVal =
        validateStepCount(_parsedSteps) == null ? _parsedSteps : null;
    final diaryText = _diaryCtrl.text.trim();
    final diaryVal =
        (_skipDiary || diaryText.isEmpty) ? null : diaryStressScore(diaryText);

    return calculateCompoundStress(
      sleepHours: sleepVal,
      screenTimeHours: screenVal,
      stepCount: stepsVal,
      diarySentimentScore: diaryVal,
      questionnaireScore: widget.latestQuestionnaireScore,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;

    final inputError = _validateActiveInputs();
    if (inputError != null) {
      setState(() => _validationError = inputError);
      return;
    }

    final result = _liveResult;
    if (result == null) {
      setState(() {
        _validationError =
            'No assessment inputs are active. Please log at least one habit, reflection, or complete a stress questionnaire.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _validationError = null;
      _savedSuccess = false;
    });

    try {
      await AppState().updateHabits(
        studentId: widget.studentId,
        sleepHours: _parsedSleep,
        screenTimeHours: _screenDecimalHours,
        stepCount: _parsedSteps,
      );

      await AppState().addAssessment(
        studentId: widget.studentId,
        score: result.finalScore,
        category: stressCategoryFromScore(result.finalScore),
        kind: 'combined',
        factors: result.xaiExplanations,
        subScores: result.subScoresJson(),
      );

      if (!mounted) return;
      setState(() {
        _saving = false;
        _savedSuccess = true;
      });
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      widget.onFinish(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _validationError =
            'Your check-in could not be saved. Please check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = _liveResult;
    final sleepSub = (validateSleepHours(_parsedSleep) == null)
        ? calculateSleepSubScore(_parsedSleep!)
        : null;
    final screenSub = _screenDecimalHours != null
        ? calculateScreenTimeSubScore(_screenDecimalHours!)
        : null;
    final stepsSub = (validateStepCount(_parsedSteps) == null)
        ? calculateStepsSubScore(_parsedSteps!)
        : null;
    final diaryText = _diaryCtrl.text.trim();
    final diarySub = diaryStressScore(diaryText);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MODULE 3: DAILY HABIT TRACKING',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.green,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const Text(
            'Log Daily Metrics',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Enter today’s sleep, screen time, and steps. You can optionally add a reflection below.',
            style: TextStyle(fontSize: 11, color: AppColors.textMid),
          ),
          const SizedBox(height: 20),
          _buildHabitCard(
            icon: Icons.bedtime_outlined,
            iconColor: AppColors.purple,
            iconBg: AppColors.bgPurple,
            title: 'Sleep Duration',
            subtitle: 'Optimal: 7–8 hrs • Supports decimals (e.g. 6.5)',
            value: '${(_parsedSleep ?? _sleep).toStringAsFixed(1)} hrs',
            subScore: sleepSub,
            inputArea: Column(
                    children: [
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _numberField(
                              controller: _sleepCtrl,
                              label: 'Sleep hours (0–24)',
                              hint: 'e.g. 6.5',
                              decimal: true,
                              onChanged: (val) {
                                final parsed = double.tryParse(val.trim());
                                setState(() {
                                  if (parsed != null &&
                                      parsed >= 0 &&
                                      parsed <= 24) {
                                    _sleep = parsed;
                                  }
                                  _validationError = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        min: 2.0,
                        max: 12.0,
                        divisions: 20,
                        value: _sleep.clamp(2.0, 12.0),
                        activeColor: AppColors.teal,
                        onChanged: (v) => setState(() {
                          _sleep = v;
                          _sleepCtrl.text = v.toStringAsFixed(1);
                          _validationError = null;
                        }),
                      ),
                    ],
                  ),
            sliderMin: '<5h (High Stress)',
            sliderMax: '8h+ (Relaxed)',
          ),
          const SizedBox(height: 12),
          _buildHabitCard(
            icon: Icons.phone_android_outlined,
            iconColor: AppColors.blue,
            iconBg: AppColors.bgBlue,
            title: 'Daily Screen Time',
            subtitle: 'Enter hours and minutes • Target: <4 hrs',
            value: '${_parsedScreenHours ?? _screenHours}h ${(_parsedScreenMinutes ?? _screenMinutes).toString().padLeft(2, '0')}m',
            subScore: screenSub,
            inputArea: Column(
                    children: [
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _numberField(
                              controller: _screenHoursCtrl,
                              label: 'Hours (0–24)',
                              hint: 'e.g. 4',
                              decimal: false,
                              onChanged: (val) {
                                final parsed = int.tryParse(val.trim());
                                setState(() {
                                  if (parsed != null &&
                                      parsed >= 0 &&
                                      parsed <= 24) {
                                    _screenHours = parsed;
                                  }
                                  _validationError = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _numberField(
                              controller: _screenMinutesCtrl,
                              label: 'Minutes (0–59)',
                              hint: 'e.g. 30',
                              decimal: false,
                              onChanged: (val) {
                                final parsed = int.tryParse(val.trim());
                                setState(() {
                                  if (parsed != null &&
                                      parsed >= 0 &&
                                      parsed <= 59) {
                                    _screenMinutes = parsed;
                                  }
                                  _validationError = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        min: 0.0,
                        max: 14.0,
                        divisions: 28,
                        value: (_screenHours + _screenMinutes / 60.0)
                            .clamp(0.0, 14.0),
                        activeColor: AppColors.blue,
                        onChanged: (v) => setState(() {
                          final totalMins = (v * 60).round();
                          _screenHours = totalMins ~/ 60;
                          _screenMinutes = totalMins % 60;
                          _screenHoursCtrl.text = _screenHours.toString();
                          _screenMinutesCtrl.text = _screenMinutes.toString();
                          _validationError = null;
                        }),
                      ),
                    ],
                  ),
            sliderMin: '<2.5h (Low Stress)',
            sliderMax: '8h+ (High Stress)',
          ),
          const SizedBox(height: 12),
          _buildHabitCard(
            icon: Icons.directions_walk_outlined,
            iconColor: AppColors.green,
            iconBg: AppColors.bgGreen,
            title: 'Physical Steps',
            subtitle: 'Non-negative whole number • Target: 10,000 steps',
            value: '${_parsedSteps ?? _steps}',
            subScore: stepsSub,
            inputArea: Column(
                    children: [
                      const SizedBox(height: 10),
                      _numberField(
                        controller: _stepsCtrl,
                        label: 'Daily steps',
                        hint: 'e.g. 6500',
                        decimal: false,
                        onChanged: (val) {
                          final parsed = int.tryParse(val.trim());
                          setState(() {
                            if (parsed != null && parsed >= 0) {
                              _steps = parsed;
                            }
                            _validationError = null;
                          });
                        },
                      ),
                      Slider(
                        min: 0,
                        max: 15000,
                        divisions: 60,
                        value: _steps.toDouble().clamp(0, 15000),
                        activeColor: AppColors.green,
                        onChanged: (v) => setState(() {
                          _steps = v.round();
                          _stepsCtrl.text = _steps.toString();
                          _validationError = null;
                        }),
                      ),
                    ],
                  ),
            sliderMin: '<2,000 (Sedentary)',
            sliderMax: '10,000+ (Active)',
          ),
          const SizedBox(height: 12),
          _buildDiaryCard(diarySub),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bgGreen,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderGreen),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield_outlined,
                            color: AppColors.green, size: 15),
                        SizedBox(width: 6),
                        Text(
                          'Weight Redistribution Rule',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      live == null
                          ? 'Complete the required metrics'
                          : 'Estimate: ${live.finalScore}/100 (${live.category})',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  live == null
                      ? 'Enter valid values for sleep, screen time, and steps to calculate your estimate.'
                      : 'All 3 lifestyle habits active, combined with any recent questionnaire.',
                  style:
                      const TextStyle(fontSize: 11, color: Color(0xFF55756C)),
                ),
              ],
            ),
          ),
          if (_savedSuccess) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgGreen,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderGreen),
              ),
              child: const Text(
                'Daily check-in saved! Opening your stress breakdown...',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.teal,
                ),
              ),
            ),
          ],
          if (_validationError != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _validationError!,
                style: const TextStyle(fontSize: 12, color: AppColors.redText),
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.arrow_forward),
              label: Text(
                _saving
                    ? 'Saving Daily Check-In...'
                    : 'Calculate Stress & View Result',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool decimal,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      onChanged: onChanged,
      style: const TextStyle(fontSize: 12, color: AppColors.textDark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11, color: AppColors.textMid),
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 11, color: AppColors.textGray),
        filled: true,
        fillColor: AppColors.bgCream.withAlpha(110),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.teal),
        ),
      ),
    );
  }

  Widget _buildHabitCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String value,
    int? subScore,
    Widget? inputArea,
    String? sliderMin,
    String? sliderMax,
  }) {
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          )),
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textMid)),
                    ],
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            if (inputArea != null) ...[
              inputArea,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(sliderMin ?? '',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textGray)),
                  Text('Sub-score: ${subScore ?? '--'}/100',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.teal,
                      )),
                  Text(sliderMax ?? '',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textGray)),
                ],
              ),
            ],
          ],
        ),
    );
  }

  Widget _buildDiaryCard(int diarySub) {
    final diaryText = _diaryCtrl.text.trim();
    return AnimatedOpacity(
      opacity: _skipDiary ? 0.65 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _skipDiary ? const Color(0xFFF4F4F0) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _skipDiary ? const Color(0xFFE0E0DC) : AppColors.borderLight,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6E8DC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.edit_note_outlined,
                      color: Color(0xFFE88E83), size: 16),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Write About Your Day',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          )),
                      Text('Private on device • English, Roman Urdu & Urdu NLP',
                          style: TextStyle(
                              fontSize: 10, color: AppColors.textMid)),
                    ],
                  ),
                ),
                Text(
                  _skipDiary || diaryText.isEmpty
                      ? 'Skipped'
                      : '$diarySub/100 stress',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Checkbox(
                      value: _skipDiary,
                      onChanged: (v) => setState(() {
                        _skipDiary = v!;
                        _validationError = null;
                      }),
                      activeColor: AppColors.teal,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    const Text('Skip',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.textGray)),
                  ],
                ),
              ],
            ),
            if (!_skipDiary) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _diaryCtrl,
                maxLines: 3,
                onChanged: (_) => setState(() => _validationError = null),
                decoration: InputDecoration(
                  hintText:
                      'How are you feeling today? (English, Roman Urdu, or Urdu)',
                  hintStyle:
                      const TextStyle(fontSize: 11, color: AppColors.textGray),
                  filled: true,
                  fillColor: AppColors.bgCream.withAlpha(100),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.borderGreen),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.borderGreen),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.teal),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
