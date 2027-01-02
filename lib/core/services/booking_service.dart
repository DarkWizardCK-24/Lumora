import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/dates.dart';
import '../utils/ids.dart';

enum Repeat {
  none('Once', 0),
  daily('Every day', 6),
  weekdays('Weekdays', 27),
  weekly('Weekly', 49);

  const Repeat(this.label, this.defaultSpan);
  final String label;

  /// Days from the first booking to the suggested last day.
  final int defaultSpan;

  bool includes(DateTime first, DateTime day) => switch (this) {
    Repeat.none => day.isSameDay(first),
    Repeat.daily => true,
    Repeat.weekdays => day.weekday <= DateTime.friday,
    Repeat.weekly => day.weekday == first.weekday,
  };
}

/// Every day [repeat] falls on, from [first] to [last] inclusive.
List<DateTime> repeatDates(Repeat repeat, DateTime first, DateTime last) {
  if (repeat == Repeat.none) return [first];
  return [
    for (var d = first; !d.isAfter(last); d = d.plusDays(1))
      if (repeat.includes(first, d)) d,
  ];
}

extension BookingService on LearningStore {
  Future<void> book(Booking template, Repeat repeat, DateTime until) {
    final days = repeatDates(repeat, template.date, until);
    final series = days.length > 1 ? newId() : null;
    return bookings.saveAll([
      for (final day in days)
        Booking(
          title: template.title,
          date: day,
          startMinute: template.startMinute,
          duration: template.duration,
          targetId: template.targetId,
          seriesId: series,
        ),
    ]);
  }

  Future<void> setBookingStatus(Booking booking, BookingStatus status) =>
      bookings.save(booking..status = status);

  Future<void> toggleBooking(Booking booking) => setBookingStatus(
    booking,
    booking.isDone ? BookingStatus.planned : BookingStatus.done,
  );

  Future<void> moveToTomorrow(Booking booking, DateTime today) => bookings.save(
    booking
      ..date = today.plusDays(1)
      ..status = BookingStatus.planned,
  );

  /// This booking and the later, unfinished ones of its repeat.
  List<Booking> restOfSeries(Booking booking) => [
    booking,
    if (booking.seriesId != null)
      ...bookings.all.where(
        (b) =>
            b.id != booking.id &&
            b.seriesId == booking.seriesId &&
            b.date.isAfter(booking.date) &&
            !b.isDone,
      ),
  ];
}
