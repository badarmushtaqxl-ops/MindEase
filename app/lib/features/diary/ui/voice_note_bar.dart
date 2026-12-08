import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../data/diary_api.dart';
import '../data/diary_models.dart';
import '../../../core/voice/voice_recorder.dart';
import '../../../core/network/network_banner.dart';

/// Microphone for the diary (M2, MASTER-PLAN §9.2): tap to record (timer,
/// stops by itself at 2:00), tap Stop → "Converting…" → the text goes into the
/// diary box, where the student corrects it before saving. The local audio
/// file is deleted after it is sent. No microphone permission → type instead.
class VoiceNoteBar extends ConsumerStatefulWidget {
  const VoiceNoteBar({
    super.key,
    required this.language,
    required this.onTranscript,
  });

  final DiaryLanguage language;
  final ValueChanged<String> onTranscript;

  static const maxSeconds = 120;

  @override
  ConsumerState<VoiceNoteBar> createState() => _VoiceNoteBarState();
}

enum _Phase { idle, recording, converting }

class _VoiceNoteBarState extends ConsumerState<VoiceNoteBar> {
  _Phase _phase = _Phase.idle;
  int _seconds = 0;
  Timer? _timer;

  VoiceRecorder get _recorder => ref.read(voiceRecorderProvider);

  @override
  void dispose() {
    _timer?.cancel();
    if (_phase == _Phase.recording) unawaited(_recorder.cancel());
    super.dispose();
  }

  void _message(String text, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text), action: action));

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    final permission = await _recorder.ensurePermission();
    if (!mounted) return;
    if (permission != MicPermission.granted) {
      _message(
        l10n.diaryMicDenied,
        action: permission == MicPermission.permanentlyDenied
            ? SnackBarAction(
                label: l10n.diaryOpenSettings,
                onPressed: _recorder.openSettings,
              )
            : null,
      );
      return;
    }
    await _recorder.start();
    if (!mounted) return;
    setState(() {
      _phase = _Phase.recording;
      _seconds = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds++);
      if (_seconds >= VoiceNoteBar.maxSeconds) _stop();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    setState(() => _phase = _Phase.converting);
    final path = await _recorder.stop();
    if (path == null) {
      if (mounted) setState(() => _phase = _Phase.idle);
      return;
    }
    try {
      final text = await ref
          .read(diaryApiProvider)
          .transcribe(path, widget.language);
      if (!mounted) return;
      widget.onTranscript(text);
      _message(AppLocalizations.of(context).diaryVoiceCheck);
    } catch (e) {
      if (!mounted) return;
      _message(
        e is ApiException
            ? apiErrorText(AppLocalizations.of(context), e)
            : AppLocalizations.of(context).diaryVoiceDown,
      );
    } finally {
      await _recorder.discard(path); // the audio is never kept
      if (mounted) setState(() => _phase = _Phase.idle);
    }
  }

  static String clock(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.idle:
        return OutlinedButton.icon(
          key: const ValueKey('diary-mic'),
          onPressed: _start,
          icon: const Icon(Icons.mic_none_rounded),
          label: Text(l10n.diaryRecord),
        );
      case _Phase.recording:
        return Row(
          children: [
            const Icon(Icons.fiber_manual_record, color: AppColors.levelHigh),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.diaryRecording(clock(_seconds)),
                key: const ValueKey('diary-timer'),
                style: text.titleSmall,
              ),
            ),
            FilledButton.icon(
              key: const ValueKey('diary-stop'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.levelHigh,
                minimumSize: const Size(0, 48),
              ),
              onPressed: _stop,
              icon: const Icon(Icons.stop_rounded),
              label: Text(l10n.diaryStop),
            ),
          ],
        );
      case _Phase.converting:
        return Row(
          key: const ValueKey('diary-converting'),
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 12),
            Text(l10n.diaryConverting, style: text.titleSmall),
          ],
        );
    }
  }
}
