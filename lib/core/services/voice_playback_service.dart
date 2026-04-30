import 'package:chat_proxy/features/voice/domain/voice_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

final voicePlaybackServiceProvider = Provider<VoicePlaybackService>((ref) {
  return VoicePlaybackService();
});

class VoicePlaybackService {
  VoicePlaybackService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  Future<void> speak(String text, VoiceSettings settings) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    await _tts.setLanguage(settings.ttsLanguage);
    await _tts.setSpeechRate(settings.speechRate);
    await _tts.setPitch(settings.pitch);
    if (settings.ttsVoiceName.trim().isNotEmpty) {
      await _tts.setVoice({
        'name': settings.ttsVoiceName.trim(),
        'locale': settings.ttsVoiceLocale.trim().isEmpty
            ? settings.ttsLanguage
            : settings.ttsVoiceLocale.trim(),
      });
    }
    await _tts.speak(trimmed);
  }

  Future<void> stop() {
    return _tts.stop();
  }
}
