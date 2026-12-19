enum AppThemeMode { system, light, dark }

/// User preferences.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.highlightMistakes = true,
    this.highlightSameNumbers = true,
    this.autoRemoveNotes = true,
    this.showTimer = true,
    this.languageCode = 'en',
  });

  static const supportedLanguages = ['en', 'es', 'fr', 'de'];

  final AppThemeMode themeMode;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool highlightMistakes;
  final bool highlightSameNumbers;
  final bool autoRemoveNotes;
  final bool showTimer;
  final String languageCode;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? highlightMistakes,
    bool? highlightSameNumbers,
    bool? autoRemoveNotes,
    bool? showTimer,
    String? languageCode,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      highlightMistakes: highlightMistakes ?? this.highlightMistakes,
      highlightSameNumbers: highlightSameNumbers ?? this.highlightSameNumbers,
      autoRemoveNotes: autoRemoveNotes ?? this.autoRemoveNotes,
      showTimer: showTimer ?? this.showTimer,
      languageCode: languageCode ?? this.languageCode,
    );
  }

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'sound': soundEnabled,
    'vibration': vibrationEnabled,
    'highlightMistakes': highlightMistakes,
    'highlightSameNumbers': highlightSameNumbers,
    'autoRemoveNotes': autoRemoveNotes,
    'showTimer': showTimer,
    'language': languageCode,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const d = AppSettings();
    final lang = json['language'] as String?;
    return AppSettings(
      themeMode: AppThemeMode.values.firstWhere((m) => m.name == json['themeMode'], orElse: () => d.themeMode),
      soundEnabled: json['sound'] as bool? ?? d.soundEnabled,
      vibrationEnabled: json['vibration'] as bool? ?? d.vibrationEnabled,
      highlightMistakes: json['highlightMistakes'] as bool? ?? d.highlightMistakes,
      highlightSameNumbers: json['highlightSameNumbers'] as bool? ?? d.highlightSameNumbers,
      autoRemoveNotes: json['autoRemoveNotes'] as bool? ?? d.autoRemoveNotes,
      showTimer: json['showTimer'] as bool? ?? d.showTimer,
      languageCode: supportedLanguages.contains(lang) ? lang! : d.languageCode,
    );
  }
}
