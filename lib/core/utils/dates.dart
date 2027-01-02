import 'package:intl/intl.dart';

import 'clock.dart';

/// Calendar-day helpers. Days are added through the [DateTime] constructor,
/// not with a [Duration], so daylight-saving changes cannot shift a date.
extension DayMath on DateTime {
  String get dayKey =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  DateTime plusDays(int days) => DateTime(year, month, day + days);

  DateTime get startOfWeek => plusDays(1 - weekday);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Whole calendar days from this date to [other].
  int daysUntil(DateTime other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;
}

DateTime parseDay(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

abstract final class Fmt {
  static String day(DateTime d) => DateFormat('d MMM').format(d);
  static String dayYear(DateTime d) => DateFormat('d MMM yyyy').format(d);
  static String longDay(DateTime d) => DateFormat('EEEE, d MMMM').format(d);
  static String month(DateTime d) => DateFormat('MMMM yyyy').format(d);
  static String weekday(DateTime d) => DateFormat('EEE').format(d);

  /// "Today", "Tomorrow", "Yesterday", or a short date.
  static String relativeDay(DateTime d) => switch (Clock.today().daysUntil(d)) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => d.year == Clock.today().year ? day(d) : dayYear(d),
  };

  /// [relativeDay] inside a sentence: "tomorrow", but "18 Jan".
  static String inlineDay(DateTime d) => Clock.today().daysUntil(d).abs() <= 1
      ? relativeDay(d).toLowerCase()
      : relativeDay(d);

  /// Minutes as "45m", "2h" or "1h 30m".
  static String minutes(int total) {
    final h = total ~/ 60, m = total % 60;
    if (h == 0) return '${m}m';
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  /// Minutes since midnight as "9:30 AM".
  static String timeOfDay(int minutes) =>
      DateFormat('h:mm a').format(DateTime(2000, 1, 1, 0, minutes));

  static String bytes(int size) => size < 1024
      ? '$size B'
      : size < 1024 * 1024
      ? '${(size / 1024).toStringAsFixed(0)} KB'
      : '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
}
