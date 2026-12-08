import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/voice/voice_recorder.dart';
import '../data/chat_api.dart';
import '../../../core/network/network_banner.dart';

/// Mic in the chat (M7): tap → record (stops by itself at 2:00) → tap again →
/// Whisper on our server → the text goes into the message box, where the
/// student can edit it before sending. Nothing is sent to the AI here; the
/// message gets the normal safety check when it is sent. The local audio file
/// is deleted after it is sent. No microphone → the student types.
class ChatMicButton extends ConsumerStatefulWidget {
  const ChatMicButton({
    super.key,
    required this.language,
    required this.onTranscript,
    this.enabled = true,
  });

  /// en / ur / ur_latn (the app's language; Roman Urdu is spoken Urdu).
  final String language;
  final ValueChanged<String> onTranscript;
  final bool enabled;

  static const maxSeconds = 120;

  @override
  ConsumerState<ChatMicButton> createState() => _ChatMicButtonState();
}

enum _Phase { idle, recording, converting }

class _ChatMicButtonState extends ConsumerState<ChatMicButton> {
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
        l10n.chatMicDenied,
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
      if (_seconds >= ChatMicButton.maxSeconds) _stop();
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
          .read(chatApiProvider)
          .transcribe(path, widget.language);
      if (!mounted) return;
      // The chat screen shows "check the text" under the box (a snack bar
      // would cover the Send button).
      widget.onTranscript(text);
    } catch (e) {
      if (!mounted) return;
      _message(
        e is ApiException
            ? apiErrorText(AppLocalizations.of(context), e)
            : AppLocalizations.of(context).chatVoiceDown,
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
    return switch (_phase) {
      _Phase.idle => IconButton(
        key: const ValueKey('chat-mic'),
        tooltip: l10n.chatRecord,
        onPressed: widget.enabled ? _start : null,
        icon: const Icon(Icons.mic_none_rounded),
      ),
      _Phase.recording => Tooltip(
        message: l10n.chatRecording(clock(_seconds)),
        child: TextButton.icon(
          key: const ValueKey('chat-mic-stop'),
          style: TextButton.styleFrom(foregroundColor: AppColors.levelHigh),
          onPressed: _stop,
          icon: const Icon(Icons.stop_circle_rounded),
          label: Text(
            clock(_seconds),
            key: const ValueKey('chat-mic-timer'),
            semanticsLabel: l10n.chatStopRecording,
          ),
        ),
      ),
      _Phase.converting => Padding(
        key: const ValueKey('chat-mic-converting'),
        padding: const EdgeInsets.all(12),
        child: Semantics(
          label: l10n.chatConverting,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      ),
    };
  }
}
