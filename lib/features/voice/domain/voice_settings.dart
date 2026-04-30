class VoiceSettings {
  const VoiceSettings({
    this.speechLocaleId = 'zh_CN',
    this.ttsLanguage = 'zh-CN',
    this.ttsVoiceName = '',
    this.ttsVoiceLocale = 'zh-CN',
    this.speechRate = 0.5,
    this.pitch = 1.0,
    this.autoSpeakAssistant = false,
  });

  final String speechLocaleId;
  final String ttsLanguage;
  final String ttsVoiceName;
  final String ttsVoiceLocale;
  final double speechRate;
  final double pitch;
  final bool autoSpeakAssistant;

  Map<String, dynamic> toJson() {
    return {
      'speechLocaleId': speechLocaleId,
      'ttsLanguage': ttsLanguage,
      'ttsVoiceName': ttsVoiceName,
      'ttsVoiceLocale': ttsVoiceLocale,
      'speechRate': speechRate,
      'pitch': pitch,
      'autoSpeakAssistant': autoSpeakAssistant,
    };
  }

  factory VoiceSettings.fromJson(Map<String, dynamic> json) {
    return VoiceSettings(
      speechLocaleId: _stringValue(json['speechLocaleId'], 'zh_CN'),
      ttsLanguage: _stringValue(json['ttsLanguage'], 'zh-CN'),
      ttsVoiceName: _stringValue(json['ttsVoiceName'], ''),
      ttsVoiceLocale: _stringValue(json['ttsVoiceLocale'], 'zh-CN'),
      speechRate: _doubleValue(json['speechRate'], 0.5).clamp(0.1, 1.0),
      pitch: _doubleValue(json['pitch'], 1.0).clamp(0.5, 2.0),
      autoSpeakAssistant: json['autoSpeakAssistant'] is bool
          ? json['autoSpeakAssistant'] as bool
          : false,
    );
  }

  VoiceSettings copyWith({
    String? speechLocaleId,
    String? ttsLanguage,
    String? ttsVoiceName,
    String? ttsVoiceLocale,
    double? speechRate,
    double? pitch,
    bool? autoSpeakAssistant,
  }) {
    return VoiceSettings(
      speechLocaleId: speechLocaleId ?? this.speechLocaleId,
      ttsLanguage: ttsLanguage ?? this.ttsLanguage,
      ttsVoiceName: ttsVoiceName ?? this.ttsVoiceName,
      ttsVoiceLocale: ttsVoiceLocale ?? this.ttsVoiceLocale,
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      autoSpeakAssistant: autoSpeakAssistant ?? this.autoSpeakAssistant,
    );
  }

  static String _stringValue(Object? value, String fallback) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return fallback;
  }

  static double _doubleValue(Object? value, double fallback) {
    if (value is num) {
      return value.toDouble();
    }
    return fallback;
  }
}
