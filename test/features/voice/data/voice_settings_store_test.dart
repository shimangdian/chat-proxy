import 'dart:io';

import 'package:chat_proxy/features/voice/data/voice_settings_store.dart';
import 'package:chat_proxy/features/voice/domain/voice_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('writes and reads voice settings from local storage', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'voice_settings_store_test_',
    );
    addTearDown(() => tempDir.delete(recursive: true));
    final store = VoiceSettingsStore(
      getApplicationDocumentsDirectory: () async => tempDir,
    );
    const settings = VoiceSettings(
      speechLocaleId: 'en_US',
      ttsLanguage: 'en-US',
      ttsVoiceName: 'com.apple.voice.compact.en-US.Samantha',
      ttsVoiceLocale: 'en-US',
      speechRate: 0.7,
      pitch: 1.2,
      autoSpeakAssistant: true,
    );

    await store.write(settings);
    final restored = await store.read();

    expect(restored, isNotNull);
    expect(restored!.speechLocaleId, 'en_US');
    expect(restored.ttsVoiceName, 'com.apple.voice.compact.en-US.Samantha');
    expect(restored.autoSpeakAssistant, isTrue);
  });

  test('returns null when the stored file is invalid', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'voice_settings_store_test_',
    );
    addTearDown(() => tempDir.delete(recursive: true));
    await File(
      '${tempDir.path}/voice_settings.json',
    ).writeAsString('{bad-json');
    final store = VoiceSettingsStore(
      getApplicationDocumentsDirectory: () async => tempDir,
    );

    final restored = await store.read();

    expect(restored, isNull);
  });
}
