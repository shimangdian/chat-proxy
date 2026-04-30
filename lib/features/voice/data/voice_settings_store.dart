import 'dart:convert';
import 'dart:io';

import 'package:chat_proxy/features/voice/domain/voice_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart' as path_provider;

final voiceSettingsStoreProvider = Provider<VoiceSettingsStore>((ref) {
  return VoiceSettingsStore();
});

class VoiceSettingsStore {
  VoiceSettingsStore({
    Future<Directory> Function()? getApplicationDocumentsDirectory,
  }) : _getApplicationDocumentsDirectory =
           getApplicationDocumentsDirectory ??
           path_provider.getApplicationDocumentsDirectory;

  final Future<Directory> Function() _getApplicationDocumentsDirectory;

  Future<VoiceSettings?> read() async {
    try {
      final file = await _settingsFile();
      if (!await file.exists()) {
        return null;
      }

      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return VoiceSettings.fromJson(decoded);
    } on Object {
      return null;
    }
  }

  Future<void> write(VoiceSettings settings) async {
    try {
      final file = await _settingsFile();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(settings.toJson()));
    } on Object {
      return;
    }
  }

  Future<File> _settingsFile() async {
    final directory = await _getApplicationDocumentsDirectory();
    return File(p.join(directory.path, 'voice_settings.json'));
  }
}
