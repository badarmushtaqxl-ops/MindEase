import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

enum MicPermission { granted, denied, permanentlyDenied }

/// Records one voice note (MASTER-PLAN §9.2): 16 kHz, mono, AAC, max 2 min.
/// An interface so the screen can be tested without a microphone.
abstract class VoiceRecorder {
  /// Asks for the microphone if needed. Refusing never blocks the diary:
  /// the student can always type.
  Future<MicPermission> ensurePermission();
  Future<void> start();

  /// Path of the finished recording, or null if nothing was recorded.
  Future<String?> stop();
  Future<void> cancel();

  /// Delete the local file once it has been sent (audio is never kept).
  Future<void> discard(String path);
  Future<void> openSettings();
}

class DeviceVoiceRecorder implements VoiceRecorder {
  final _recorder = AudioRecorder();

  @override
  Future<MicPermission> ensurePermission() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) status = await Permission.microphone.request();
    if (status.isGranted) return MicPermission.granted;
    return status.isPermanentlyDenied
        ? MicPermission.permanentlyDenied
        : MicPermission.denied;
  }

  @override
  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/mindease-voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 64000,
      ),
      path: path,
    );
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> discard(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  @override
  Future<void> openSettings() => openAppSettings();
}

final voiceRecorderProvider = Provider<VoiceRecorder>(
  (ref) => DeviceVoiceRecorder(),
);
