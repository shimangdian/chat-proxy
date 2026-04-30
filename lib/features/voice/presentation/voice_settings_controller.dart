import 'dart:async';

import 'package:chat_proxy/features/voice/data/voice_settings_store.dart';
import 'package:chat_proxy/features/voice/domain/voice_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final voiceSettingsControllerProvider =
    NotifierProvider<VoiceSettingsController, VoiceSettings>(
      VoiceSettingsController.new,
    );

class VoiceSettingsController extends Notifier<VoiceSettings> {
  bool _didStartHydration = false;
  bool _hasLocalChanges = false;

  @override
  VoiceSettings build() {
    if (!_didStartHydration) {
      _didStartHydration = true;
      unawaited(_hydrate());
    }
    return const VoiceSettings();
  }

  void update(VoiceSettings settings) {
    _hasLocalChanges = true;
    state = settings;
    unawaited(ref.read(voiceSettingsStoreProvider).write(settings));
  }

  Future<void> _hydrate() async {
    final persisted = await ref.read(voiceSettingsStoreProvider).read();
    if (persisted == null || _hasLocalChanges) {
      return;
    }
    state = persisted;
  }
}
