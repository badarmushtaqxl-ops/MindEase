import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// What happened when the app tried to read a text aloud.
enum SpeakResult { spoken, noVoice }

/// Reads text aloud with the PHONE's text-to-speech (nothing goes to a
/// server). An interface so screens can be tested without a speaker.
abstract class Speaker {
  Future<SpeakResult> speak(String text);
  Future<void> stop();
}

final _urduLetter = RegExp(r'[؀-ۿ]');

/// Urdu script → an Urdu voice ("ur-PK", "ur-IN", "ur"). Latin script
/// (English and Roman Urdu) → an English voice; en-IN first, because it reads
/// Roman Urdu more naturally than en-US. Returns the first language the phone has.
List<String> voiceLanguagesFor(String text) => _urduLetter.hasMatch(text)
    ? const ['ur-PK', 'ur-IN', 'ur']
    : const ['en-IN', 'en-US', 'en-GB', 'en'];

class DeviceSpeaker implements Speaker {
  final _tts = FlutterTts();

  @override
  Future<SpeakResult> speak(String text) async {
    await _tts.stop();
    for (final lang in voiceLanguagesFor(text)) {
      final available = await _tts.isLanguageAvailable(lang);
      if (available == true || available == 1) {
        await _tts.setLanguage(lang);
        await _tts.setSpeechRate(0.45);
        await _tts.speak(text);
        return SpeakResult.spoken;
      }
    }
    return SpeakResult.noVoice;
  }

  @override
  Future<void> stop() => _tts.stop();
}

final speakerProvider = Provider<Speaker>((ref) => DeviceSpeaker());
