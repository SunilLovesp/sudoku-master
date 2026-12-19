import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/core/l10n/app_strings.dart';
import 'package:sudoku/core/l10n/translations.dart';
import 'package:sudoku/domain/entities/achievement.dart';
import 'package:sudoku/domain/entities/app_settings.dart';
import 'package:sudoku/domain/entities/difficulty.dart';

void main() {
  test('every supported language has every English key', () {
    final en = translations['en']!.keys.toSet();
    for (final lang in AppSettings.supportedLanguages) {
      final keys = translations[lang]!.keys.toSet();
      expect(en.difference(keys), isEmpty, reason: 'missing in $lang');
      expect(keys.difference(en), isEmpty, reason: 'extra keys in $lang');
    }
  });

  test('every key referenced in source code exists', () {
    final en = translations['en']!;
    final pattern = RegExp(r"""tr\(\s*'([a-z0-9_]+)'""");
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      used.addAll(pattern.allMatches(f.readAsStringSync()).map((m) => m.group(1)!));
    }
    // Keys built dynamically.
    used.addAll(Difficulty.values.map((d) => d.labelKey));
    used.addAll(AchievementId.values.expand((a) => [a.titleKey, a.descriptionKey]));
    used.addAll([
      'on',
      'off',
      'daily',
      'difficulty',
      'continue_short',
      'pause',
      'victory_title',
      'victory_daily_title',
    ]);
    expect(used.where((k) => !en.containsKey(k)), isEmpty);
  });

  test('placeholder substitution and fallback', () {
    const s = AppStrings('es');
    expect(s.t('streak_days', {'n': 4}), 'Racha de 4 días');
    expect(const AppStrings('en').t('unknown_key'), 'unknown_key');
  });
}
