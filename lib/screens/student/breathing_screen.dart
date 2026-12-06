// lib/screens/student/breathing_screen.dart
// MindEase – Animated 4-7-8 Breathing Exercise Screen (Start, Pause, Resume, Finish + Optional Rating)

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../services/recommendation_service.dart';
import '../../theme/app_theme.dart';

class Breathing478Screen extends StatefulWidget {
  const Breathing478Screen({super.key});

  @override
  State<Breathing478Screen> createState() => _Breathing478ScreenState();
}

class _Breathing478ScreenState extends State<Breathing478Screen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _elapsedTimer;
  bool _running = false;
  bool _hasStarted = false;
  bool _finished = false;
  int _cycles = 0;
  int _elapsedSeconds = 0;
  int? _beforeRating;
  int? _afterRating;

  // Total 19 seconds per cycle: 4s Inhale + 7s Hold + 8s Exhale
  static const int _totalSec = 19;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _totalSec),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _running) {
          setState(() => _cycles++);
          _controller.forward(from: 0);
        }
      });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _running) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  void _start() {
    setState(() {
      _hasStarted = true;
      _finished = false;
      _running = true;
      _cycles = 0;
      _elapsedSeconds = 0;
    });
    _controller.forward(from: 0);
    _startTimer();
  }

  void _pause() {
    _elapsedTimer?.cancel();
    _controller.stop();
    setState(() => _running = false);
  }

  void _resume() {
    setState(() => _running = true);
    _controller.forward();
    _startTimer();
  }

  void _finish() {
    _elapsedTimer?.cancel();
    _controller.stop();
    setState(() {
      _running = false;
      _finished = true;
    });
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        title: const Text('4-7-8 Breathing'),
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final sec = _controller.value * _totalSec;
            String phase;
            String instruction;
            int countdown;
            double scale;

            if (_finished) {
              phase = 'Complete';
              instruction = 'Well done. Take a moment to notice your breath.';
              countdown = 0;
              scale = 0.8;
            } else if (!_hasStarted) {
              phase = 'Ready';
              instruction = 'Sit comfortably and press Start when ready.';
              countdown = 4;
              scale = 0.65;
            } else if (!_running) {
              phase = 'Paused';
              instruction = 'Tap Resume to continue or Finish to complete.';
              countdown = 0;
              scale = 0.75;
            } else if (sec < 4.0) {
              phase = 'Inhale';
              instruction = 'Breathe in gently through your nose.';
              countdown = (4.0 - sec).ceil();
              scale = 0.65 + (sec / 4.0) * 0.35;
            } else if (sec < 11.0) {
              phase = 'Hold';
              instruction = 'Hold your breath comfortably without straining.';
              countdown = (11.0 - sec).ceil();
              scale = 1.0;
            } else {
              phase = 'Exhale';
              instruction = 'Exhale slowly and smoothly through your mouth.';
              countdown = (19.0 - sec).ceil();
              scale = 1.0 - ((sec - 11.0) / 8.0) * 0.35;
            }

            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '4-7-8 Nervous System Reset',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Inhale 4s • Hold 7s • Exhale 8s',
                  style: TextStyle(fontSize: 12, color: AppColors.textMid),
                ),
                const SizedBox(height: 12),
                if (!_hasStarted) _optionalPreRatingCard(),
                const SizedBox(height: 16),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: Center(
                    child: Container(
                      width: 200 * scale,
                      height: 200 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.tealLight.withAlpha(90),
                        border: Border.all(color: AppColors.teal, width: 3),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              phase,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: AppColors.teal,
                              ),
                            ),
                            if (_running && countdown > 0)
                              Text(
                                '${countdown}s',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  instruction,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textMid),
                ),
                const SizedBox(height: 14),
                Text(
                  'Timer: ${_formatDuration(_elapsedSeconds)} • Completed cycles: $_cycles',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMid,
                  ),
                ),
                const SizedBox(height: 20),
                if (_finished) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.bgGreen,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderGreen),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Session complete! You practiced for ${_formatDuration(_elapsedSeconds)} across $_cycles cycle(s).',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _optionalPostRatingCard(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 220,
                    child: ElevatedButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.replay),
                      label: const Text('Start New Session'),
                    ),
                  ),
                ] else if (!_hasStarted) ...[
                  SizedBox(
                    width: 220,
                    child: ElevatedButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Start Session'),
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _running ? _pause : _resume,
                        icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                        label: Text(_running ? 'Pause' : 'Resume'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _finish,
                        icon: const Icon(Icons.check, color: AppColors.teal),
                        label: const Text(
                          'Finish',
                          style: TextStyle(color: AppColors.teal),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _optionalPreRatingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _beforeRating == null
                ? 'Optional: How stressed do you feel right now? (1–5)'
                : 'Before session: $_beforeRating (${stressRatingScaleLabel(_beforeRating!)})',
            style: const TextStyle(fontSize: 11, color: AppColors.textDark),
          ),
          const SizedBox(height: 6),
          Row(
            children: [1, 2, 3, 4, 5].map((n) {
              final selected = _beforeRating == n;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _beforeRating = n),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.teal : AppColors.bgCream,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$n',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: selected ? Colors.white : AppColors.textDark,
                      ),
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

  Widget _optionalPostRatingCard() {
    return Column(
      children: [
        Text(
          _afterRating == null
              ? 'Optional: Rate your stress after breathing (1–5)'
              : _beforeRating != null
                  ? 'Before: $_beforeRating (${stressRatingScaleLabel(_beforeRating!)}) → After: $_afterRating (${stressRatingScaleLabel(_afterRating!)})'
                  : 'After session: $_afterRating (${stressRatingScaleLabel(_afterRating!)})',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: AppColors.textDark),
        ),
        const SizedBox(height: 6),
        Row(
          children: [1, 2, 3, 4, 5].map((n) {
            final selected = _afterRating == n;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _afterRating = n),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.teal : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$n',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : AppColors.textDark,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
