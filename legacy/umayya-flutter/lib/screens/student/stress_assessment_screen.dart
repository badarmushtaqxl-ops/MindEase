// lib/screens/student/stress_assessment_screen.dart
// MindEase – Stress Assessment (saves with kind: 'questionnaire')

import 'package:material_ui/material_ui.dart';
import '../../models/app_models.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class StressAssessmentScreen extends StatefulWidget {
  final String studentId;
  final bool shareWithCounsellor;

  const StressAssessmentScreen({
    super.key,
    required this.studentId,
    required this.shareWithCounsellor,
  });

  @override
  State<StressAssessmentScreen> createState() => _StressAssessmentScreenState();
}

class _StressAssessmentScreenState extends State<StressAssessmentScreen> {
  final List<int?> _answers = [null, null, null, null];
  final List<String> _selectedFactors = [];
  late bool _shareConsent;
  bool _submitting = false;
  String? _errorMessage;
  Map<String, dynamic>? _result;

  final _questions = [
    {
      'q':
          '1. In the last week, how often have you felt overwhelmed by academic deadlines or project milestones?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often', 'Very Often'],
    },
    {
      'q':
          '2. How often have you felt unable to control important pressures in your academic or personal life?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often', 'Very Often'],
    },
    {
      'q':
          '3. How often have you experienced nervous tension or anxiety regarding upcoming examinations?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often', 'Very Often'],
    },
    {
      'q':
          '4. How often have you felt confident in coping with your current study responsibilities?',
      'options': ['Very Often', 'Often', 'Sometimes', 'Rarely', 'Never'],
    },
  ];

  final _factorsList = [
    'Semester exams',
    'Final Year Project milestones',
    'Sleep schedule disruptions',
    'Screen fatigue',
    'Financial worry',
    'Social & family expectations',
  ];

  @override
  void initState() {
    super.initState();
    _shareConsent = widget.shareWithCounsellor;
  }

  void _toggleFactor(String f) {
    setState(() {
      if (_selectedFactors.contains(f)) {
        _selectedFactors.remove(f);
      } else {
        _selectedFactors.add(f);
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_answers.any((a) => a == null)) {
      setState(() {
        _errorMessage = 'Please answer all 4 questions before submitting.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final raw = _answers.fold<int>(0, (a, b) => a + (b ?? 0));
      final score = ((raw / 16.0) * 100).round();
      final cat = stressCategoryFromScore(score);

      await AppState().addAssessment(
        studentId: widget.studentId,
        score: score,
        category: cat,
        kind: 'questionnaire',
        factors: List<String>.from(_selectedFactors),
      );

      if (_shareConsent != widget.shareWithCounsellor) {
        await AppState().toggleStudentPermission(widget.studentId);
      }

      if (!mounted) return;
      setState(() {
        _result = {'score': score, 'category': stressCategoryLabel(cat)};
      });
    } catch (e) {
      debugPrint('Stress assessment submit error: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not save your assessment. Please check your connection and try again.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        title: const Text('Stress Assessment'),
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _result != null ? _buildResult() : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Short Stress Check',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Standardized 4-item academic stress & well-being screening',
          style: TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
        const SizedBox(height: 20),
        ..._questions
            .asMap()
            .entries
            .map((entry) => _buildQuestion(entry.key, entry.value)),
        const SizedBox(height: 16),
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
              const Text(
                'Primary Contributing Factors:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _factorsList.map((f) {
                  final checked = _selectedFactors.contains(f);
                  return GestureDetector(
                    onTap: () => _toggleFactor(f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            checked ? AppColors.teal : const Color(0xFFF4F8F5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 12,
                          color: checked ? Colors.white : AppColors.textMid,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bgGreen,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGreen),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _shareConsent,
                onChanged: (v) => setState(() => _shareConsent = v!),
                activeColor: AppColors.teal,
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Share with Assigned Campus Counsellor: Authorize your counsellor to access your calculated stress category during consultations.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF4F6862)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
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
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text(
                    'Submit & Calculate Score',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestion(int i, Map<String, Object> item) {
    final questionText = item['q'] as String;
    final options = item['options'] as List<String>;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            questionText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: options.asMap().entries.map((e) {
              final selected = _answers[i] == e.key;
              return GestureDetector(
                onTap: () => setState(() {
                  _answers[i] = e.key;
                  _errorMessage = null;
                }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.teal : const Color(0xFFF4F8F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textMid,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final score = _result!['score'] as int;
    final category = _result!['category'] as String;
    final catColor = category == 'Low'
        ? AppColors.teal
        : category == 'Moderate'
            ? const Color(0xFFB87A28)
            : const Color(0xFFC95B50);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.bgGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle_outline,
              color: AppColors.teal, size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Assessment Completed',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderGreen),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: AppColors.teal,
                ),
              ),
              const Text(
                ' / 100  ',
                style: TextStyle(fontSize: 12, color: AppColors.textMid),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: catColor.withAlpha(30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$category Stress Level',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: catColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Your stress score, trend metrics, and lifestyle recommendations have been updated.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textMid),
        ),
        const SizedBox(height: 6),
        const Text(
          'Project-defined wellbeing estimate, not a clinical diagnosis.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: AppColors.textGray),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Return to Dashboard'),
          ),
        ),
      ],
    );
  }
}
