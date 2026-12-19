import 'package:flutter/material.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._repository);

  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  ThemeMode get themeMode => switch (_settings.themeMode) {
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
    AppThemeMode.system => ThemeMode.system,
  };

  Locale get locale => Locale(_settings.languageCode);

  Future<void> load() async {
    try {
      _settings = await _repository.load();
    } catch (e) {
      debugPrint('SettingsProvider: using defaults ($e)');
      _settings = const AppSettings();
    }
    notifyListeners();
  }

  void update(AppSettings Function(AppSettings current) change) {
    _settings = change(_settings);
    notifyListeners();
    _repository.save(_settings);
  }
}
