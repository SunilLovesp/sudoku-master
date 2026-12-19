/// Formats seconds as `mm:ss`, or `h:mm:ss` for an hour or more.
String formatDuration(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final hours = s ~/ 3600;
  final minutes = (s % 3600) ~/ 60;
  final seconds = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '${two(minutes)}:${two(seconds)}';
}

/// Formats an optional duration, returning [placeholder] for `null`.
String formatOptionalDuration(int? seconds, {String placeholder = '--:--'}) =>
    seconds == null ? placeholder : formatDuration(seconds);
