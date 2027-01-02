import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/collection.dart';
import '../data/record_store.dart';
import '../data/topic_migration.dart';
import '../models/models.dart';
import '../utils/dates.dart';

/// Everything the signed-in learner owns. Widgets watch this one object.
class LearningStore extends ChangeNotifier {
  LearningStore(this._records) {
    final raw = {..._records.readAll()};
    final moved = moveToTopics(raw);
    raw
      ..addAll(moved.put)
      ..removeWhere((key, _) => moved.delete.contains(key));
    if (moved.delete.isNotEmpty) unawaited(_store(moved));
    bookings.load(raw);
    tasks.load(raw);
    targets.load(raw);
    topics.load(raw);
    dailyGoals.load(raw);
    dayChecklists.load(raw);
    studyLogs.load(raw);
    notes.load(raw);
    attachments.load(raw);
    problems.load(raw);
    decks.load(raw);
    cards.load(raw);
    reviews.load(raw);
    _settings.load(raw);
  }

  final RecordStore _records;

  late final bookings = _collection('booking', Booking.fromJson);
  late final tasks = _collection('task', Task.fromJson);
  late final targets = _collection('target', Target.fromJson);
  late final topics = _collection('topic', Topic.fromJson);
  late final dailyGoals = _collection('daily', DailyGoal.fromJson);
  late final dayChecklists = _collection('day', DayChecklist.fromJson);
  late final studyLogs = _collection('log', StudyLog.fromJson);
  late final notes = _collection('note', Note.fromJson);
  late final attachments = _collection('attachment', Attachment.fromJson);
  late final problems = _collection('problem', CodingProblem.fromJson);
  late final decks = _collection('deck', Deck.fromJson);
  late final cards = _collection('card', Flashcard.fromJson);
  late final reviews = _collection('review', WeeklyReview.fromJson);
  late final _settings = _collection('settings', AppSettings.fromJson);

  Map<String, List<Booking>>? _bookingsByDay;
  Map<String, int>? _minutesByDay;
  AppSettings? _defaultSettings;

  Collection<T> _collection<T extends Entity>(
    String name,
    T Function(Json) fromJson,
  ) => Collection<T>(name, fromJson, _records, _changed);

  /// Writes the new records before the old ones go, so nothing gets lost.
  Future<void> _store(RecordChanges changes) async {
    await _records.putAll(changes.put);
    await _records.deleteAll(changes.delete);
  }

  void _changed() {
    _bookingsByDay = null;
    _minutesByDay = null;
    notifyListeners();
  }

  // Settings -----------------------------------------------------------------

  AppSettings get settings =>
      _settings[AppSettings.recordId] ?? (_defaultSettings ??= AppSettings());

  Future<void> updateSettings(void Function(AppSettings) change) {
    final current = settings;
    change(current);
    return _settings.save(current);
  }

  // Day lookups, cached until the next change --------------------------------

  /// Bookings of [day], earliest first.
  List<Booking> bookingsOn(DateTime day) {
    final index = _bookingsByDay ??= _indexBookings();
    return index[day.dayKey] ?? const [];
  }

  Map<String, List<Booking>> _indexBookings() {
    final index = <String, List<Booking>>{};
    for (final b in bookings.all) {
      index.putIfAbsent(b.date.dayKey, () => []).add(b);
    }
    for (final list in index.values) {
      list.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    }
    return index;
  }

  /// Minutes actually studied on [day]: ticked bookings plus logged time.
  int minutesOn(DateTime day) =>
      (_minutesByDay ??= _indexMinutes())[day.dayKey] ?? 0;

  /// All study time so far.
  int get totalMinutes =>
      (_minutesByDay ??= _indexMinutes()).values.fold(0, (a, b) => a + b);

  Map<String, int> _indexMinutes() {
    final index = <String, int>{};
    void add(DateTime day, int minutes) =>
        index.update(day.dayKey, (v) => v + minutes, ifAbsent: () => minutes);
    for (final b in bookings.all) {
      if (b.isDone) add(b.date, b.duration);
    }
    for (final log in studyLogs.all) {
      add(log.date, log.minutes);
    }
    return index;
  }

  // Files --------------------------------------------------------------------

  Future<void> saveFile(Attachment attachment, Uint8List bytes) async {
    await _records.putBytes(attachment.id, bytes);
    await attachments.save(attachment);
  }

  Future<Uint8List?> readFile(Attachment attachment) =>
      _records.readBytes(attachment.id);

  Future<void> deleteAttachments(Iterable<Attachment> items) async {
    final list = items.toList();
    await attachments.deleteAll(list);
    await _records.deleteBytes([
      for (final a in list)
        if (a.kind == AttachmentKind.file) a.id,
    ]);
  }

  Future<void> close() => _records.close();
}
