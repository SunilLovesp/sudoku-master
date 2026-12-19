/// All achievements in the game. Titles/descriptions are localized using
/// `achievement_<name>_title` / `achievement_<name>_desc` keys.
enum AchievementId {
  firstWin,
  tenWins,
  fiftyWins,
  flawless,
  noHints,
  speedEasy,
  speedMedium,
  hardWin,
  expertWin,
  allDifficulties,
  dailyFirst,
  streak3,
  streak7;

  String get titleKey => 'achievement_${name}_title';
  String get descriptionKey => 'achievement_${name}_desc';

  static AchievementId? tryParse(String name) {
    for (final a in AchievementId.values) {
      if (a.name == name) return a;
    }
    return null;
  }
}
