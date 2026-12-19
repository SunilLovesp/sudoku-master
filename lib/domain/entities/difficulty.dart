/// Difficulty levels supported by the game.
///
/// [targetClues] is the number of givens the generator aims to leave on the
/// board. Fewer clues generally means a harder puzzle. The generator never
/// sacrifices uniqueness to hit the target, so Expert puzzles may end up with
/// a clue or two more than requested.
enum Difficulty {
  easy(targetClues: 42),
  medium(targetClues: 34),
  hard(targetClues: 29),
  expert(targetClues: 24);

  const Difficulty({required this.targetClues});

  final int targetClues;

  /// Localization key for the display name.
  String get labelKey => 'difficulty_$name';

  static Difficulty fromName(String? name) {
    return Difficulty.values.firstWhere((d) => d.name == name, orElse: () => Difficulty.easy);
  }

  /// Difficulty used for the daily challenge on a given date.
  /// Rotates through the week so weekends are tougher.
  static Difficulty forDailyChallenge(DateTime date) {
    switch (date.weekday) {
      case DateTime.monday:
      case DateTime.tuesday:
        return Difficulty.easy;
      case DateTime.wednesday:
      case DateTime.thursday:
        return Difficulty.medium;
      case DateTime.friday:
      case DateTime.saturday:
        return Difficulty.hard;
      default:
        return Difficulty.expert;
    }
  }
}
