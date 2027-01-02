/// Single source of "now", so tests and screenshots can use a fixed time.
abstract final class Clock {
  static DateTime Function() source = DateTime.now;

  static DateTime now() => source();

  static DateTime today() => dateOnly(now());
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
