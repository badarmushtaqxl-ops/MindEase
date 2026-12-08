import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/content_api.dart';
import 'content_detail_screen.dart' show RatingPanel;

enum BreathPhase { ready, inhale, hold, exhale, paused, done }

/// M6 — 4-7-8 breathing (Umayya's breathing_screen): breathe in 4 s, hold 7 s,
/// breathe out 8 s. Four rounds, then it stops by itself (gentle for
/// beginners). The before / after rating is optional.
class BreathingScreen extends ConsumerStatefulWidget {
  const BreathingScreen({super.key});

  static const inhale = 4, hold = 7, exhale = 8, rounds = 4;
  static const cycle = inhale + hold + exhale;

  /// The phase and seconds left at [second] (0-based) into a round.
  static (BreathPhase, int) phaseAt(int second) {
    final s = second % cycle;
    if (s < inhale) return (BreathPhase.inhale, inhale - s);
    if (s < inhale + hold) return (BreathPhase.hold, inhale + hold - s);
    return (BreathPhase.exhale, cycle - s);
  }

  @override
  ConsumerState<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends ConsumerState<BreathingScreen> {
  Timer? _timer;
  int _seconds = 0;
  bool _running = false;
  bool _done = false;
  int? _before;
  int? _after;
  bool _saving = false;
  RatingResult? _saved;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      if (_done) _seconds = 0;
      _done = false;
      _running = true;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _seconds++;
        if (_seconds >= BreathingScreen.cycle * BreathingScreen.rounds) {
          _finish();
        }
      });
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _finish() {
    _timer?.cancel();
    _running = false;
    _done = true;
  }

  Future<void> _saveRating() async {
    setState(() => _saving = true);
    try {
      final r = await ref
          .read(contentApiProvider)
          .rateBreathing(_before!, _after!);
      setState(() => _saved = r);
    } on ApiException {
      if (mounted) {
        showAppSnack(
          context,
          AppLocalizations.of(context).ratingFailed,
          kind: SnackKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final started = _seconds > 0 || _running;
    final (phase, left) = _done
        ? (BreathPhase.done, 0)
        : (!started
              ? (BreathPhase.ready, 0)
              : (!_running
                    ? (BreathPhase.paused, 0)
                    : BreathingScreen.phaseAt(_seconds)));
    final (title, help) = switch (phase) {
      BreathPhase.ready => (l10n.breathReady, l10n.breathReadyHelp),
      BreathPhase.inhale => (l10n.breathIn, l10n.breathInHelp),
      BreathPhase.hold => (l10n.breathHold, l10n.breathHoldHelp),
      BreathPhase.exhale => (l10n.breathOut, l10n.breathOutHelp),
      BreathPhase.paused => (l10n.breathPaused, l10n.breathPausedHelp),
      BreathPhase.done => (l10n.breathDone, l10n.breathDoneHelp),
    };
    final scale = switch (phase) {
      BreathPhase.inhale || BreathPhase.hold => 1.0,
      _ => 0.65,
    };
    final round = (_seconds ~/ BreathingScreen.cycle + 1).clamp(
      1,
      BreathingScreen.rounds,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.breathTitle)),
      body: ListView(
        padding: AppTheme.pagePadding,
        children: [
          Text(
            l10n.breathPattern,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMid),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: Center(
              // In time with the words: the circle grows for exactly the
              // seconds left of "Breathe in" and shrinks for those of
              // "Breathe out" (also after a pause). Reduce motion: it simply
              // changes size.
              child: AnimatedScale(
                scale: scale,
                duration: Motion.of(
                  context,
                  phase == BreathPhase.inhale || phase == BreathPhase.exhale
                      ? Duration(seconds: left)
                      : Motion.slow,
                ),
                curve: Curves.easeInOut,
                child: Container(
                  key: const ValueKey('breath-circle'),
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.bgGreen,
                    border: Border.all(color: AppColors.tealLight, width: 6),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: Motion.of(context, Motion.medium),
                        child: Text(
                          title,
                          key: ValueKey('breath-phase-$phase'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                      if (left > 0)
                        Text(
                          '$left',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.tealDark,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(help, textAlign: TextAlign.center),
          if (started && !_done) ...[
            const SizedBox(height: 6),
            Text(
              l10n.breathRound(round, BreathingScreen.rounds),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMid),
            ),
          ],
          const SizedBox(height: 20),
          if (_running) ...[
            OutlinedButton.icon(
              key: const ValueKey('breath-pause'),
              onPressed: _pause,
              icon: const Icon(Icons.pause_rounded),
              label: Text(l10n.breathPause),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const ValueKey('breath-finish'),
              onPressed: () => setState(_finish),
              child: Text(l10n.breathFinish),
            ),
          ] else
            PrimaryButton(
              key: const ValueKey('breath-start'),
              label: _done
                  ? l10n.breathAgain
                  : (started ? l10n.breathResume : l10n.breathStart),
              showArrow: false,
              onPressed: _start,
            ),
          const SizedBox(height: 20),
          RatingPanel(
            before: _before,
            after: _after,
            busy: _saving,
            saved: _saved,
            onBefore: (v) => setState(() => _before = v),
            onAfter: (v) => setState(() => _after = v),
            onSave: _saveRating,
          ),
        ],
      ),
    );
  }
}
