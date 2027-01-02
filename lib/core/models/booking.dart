import '../utils/dates.dart';
import '../utils/ids.dart';
import 'entity.dart';

enum BookingStatus { planned, done, skipped }

/// A block of learning booked on a day.
class Booking implements Entity {
  Booking({
    String? id,
    required this.title,
    required this.date,
    required this.startMinute,
    required this.duration,
    this.targetId,
    this.seriesId,
    this.status = BookingStatus.planned,
  }) : id = id ?? newId();

  factory Booking.fromJson(Json j) => Booking(
    id: j['id'],
    title: j['title'],
    date: parseDay(j['date']),
    startMinute: j['startMinute'],
    duration: j['duration'],
    targetId: j['targetId'],
    seriesId: j['seriesId'],
    status: enumByName(
      BookingStatus.values,
      j['status'],
      BookingStatus.planned,
    ),
  );

  @override
  final String id;
  String title;
  DateTime date;

  /// Minutes after midnight.
  int startMinute;

  /// Length in minutes.
  int duration;
  String? targetId;

  /// Shared by every booking created from the same repeat.
  String? seriesId;
  BookingStatus status;

  bool get isDone => status == BookingStatus.done;
  bool get isSkipped => status == BookingStatus.skipped;

  @override
  Json toJson() => {
    'id': id,
    'title': title,
    'date': date.dayKey,
    'startMinute': startMinute,
    'duration': duration,
    'targetId': targetId,
    'seriesId': seriesId,
    'status': status.name,
  };
}
