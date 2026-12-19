import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../domain/entities/app_settings.dart';
import 'translations.dart';

/// Lightweight localization: looks up strings from in-code tables, with
/// `{placeholder}` substitution and English fallback.
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  static const LocalizationsDelegate<AppStrings> delegate = _AppStringsDelegate();

  static List<Locale> get supportedLocales => AppSettings.supportedLanguages.map(Locale.new).toList(growable: false);

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ?? const AppStrings('en');

  String t(String key, [Map<String, Object>? args]) {
    var value = translations[languageCode]?[key] ?? translations['en']![key];
    if (value == null) {
      assert(() {
        debugPrint('Missing translation key: $key');
        return true;
      }());
      return key;
    }
    if (args != null) {
      args.forEach((k, v) => value = value!.replaceAll('{$k}', '$v'));
    }
    return value!;
  }
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppSettings.supportedLanguages.contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) => SynchronousFuture(AppStrings(locale.languageCode));

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}

extension AppStringsX on BuildContext {
  String tr(String key, [Map<String, Object>? args]) => AppStrings.of(this).t(key, args);
}
