import 'difficulty.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.playerName,
    required this.difficulty,
    required this.timeSeconds,
    required this.mistakes,
    required this.hintsUsed,
    required this.date,
  });

  final String playerName;
  final Difficulty difficulty;
  final int timeSeconds;
  final int mistakes;
  final int hintsUsed;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'player': playerName,
    'difficulty': difficulty.name,
    'time': timeSeconds,
    'mistakes': mistakes,
    'hints': hintsUsed,
    'date': date.toIso8601String(),
  };

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) => LeaderboardEntry(
    playerName: json['player'] as String? ?? 'You',
    difficulty: Difficulty.fromName(json['difficulty'] as String?),
    timeSeconds: (json['time'] as num?)?.toInt() ?? 0,
    mistakes: (json['mistakes'] as num?)?.toInt() ?? 0,
    hintsUsed: (json['hints'] as num?)?.toInt() ?? 0,
    date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
  );
}
