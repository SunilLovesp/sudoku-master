/// Helpers for calendar-day keys in `yyyy-MM-dd` form (local time).
class DateKey {
  DateKey._();

  static String of(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-${two(date.month)}-${two(date.day)}';
  }

  /// Parses a key into a UTC midnight date (UTC avoids DST off-by-one issues).
  static DateTime parse(String key) {
    final parts = key.split('-');
    if (parts.length != 3) throw FormatException('Invalid date key: $key');
    return DateTime.utc(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  /// Whole days from [from] to [to] (negative if [to] is earlier).
  static int daysBetween(String from, String to) {
    try {
      return parse(to).difference(parse(from)).inDays;
    } on FormatException {
      return 1 << 20; // treat unreadable data as "long ago"
    }
  }

  /// Deterministic seed for the daily challenge.
  static int seedFor(DateTime date) => date.year * 10000 + date.month * 100 + date.day;
}
