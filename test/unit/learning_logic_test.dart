import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/core/utils/code_highlighter.dart';
import 'package:lumora/ui/ui.dart';

import '../support/demo_data.dart';
import '../support/memory_storage.dart';

void main() {
  final today = dateOnly(demoNow);
  late MemoryRecordStore records;
  late LearningStore store;

  setUp(() {
    Clock.source = () => demoNow;
    records = MemoryRecordStore();
    store = LearningStore(records);
  });

  Booking booking(
    DateTime day, {
    BookingStatus status = BookingStatus.planned,
  }) => Booking(
    title: 'x',
    date: day,
    startMinute: 480,
    duration: 30,
    status: status,
  );

  group('repeats', () {
    test('weekdays skip the weekend', () {
      final days = repeatDates(Repeat.weekdays, today, today.plusDays(6));
      expect(days.map((d) => d.weekday), [4, 5, 1, 2, 3]);
    });

    test('weekly keeps the weekday', () {
      final days = repeatDates(Repeat.weekly, today, today.plusDays(21));
      expect(days, hasLength(4));
      expect(days.every((d) => d.weekday == today.weekday), isTrue);
    });

    test('deleting the rest of a series keeps finished bookings', () async {
      await store.book(booking(today), Repeat.daily, today.plusDays(4));
      final all = store.bookings.all.toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      await store.toggleBooking(all[3]);
      expect(store.restOfSeries(all[1]), hasLength(3));
    });
  });

  group('day status', () {
    Future<DayStatus> statusFor(DateTime day, List<BookingStatus> list) async {
      await store.bookings.saveAll([
        for (final s in list) booking(day, status: s),
      ]);
      return store.statusOf(day);
    }

    const planned = BookingStatus.planned, done = BookingStatus.done;
    const skipped = BookingStatus.skipped;

    test('covers every case', () async {
      expect(await statusFor(today.plusDays(-1), [planned]), DayStatus.missed);
      expect(
        await statusFor(today.plusDays(-2), [planned, done]),
        DayStatus.partial,
      );
      expect(
        await statusFor(today.plusDays(-3), [done, skipped]),
        DayStatus.done,
      );
      expect(await statusFor(today.plusDays(-4), [skipped]), DayStatus.none);
      expect(await statusFor(today, [planned]), DayStatus.booked);
      await store.studyLogs.save(
        StudyLog(title: 'x', date: today.plusDays(-5), minutes: 5),
      );
      expect(store.statusOf(today.plusDays(-5)), DayStatus.studied);
    });
  });

  test('a streak survives until the end of today', () async {
    for (final d in [-1, -2, -3, -6, -7, -8, -9]) {
      await store.studyLogs.save(
        StudyLog(title: 'x', date: today.plusDays(d), minutes: 10),
      );
    }
    expect(store.currentStreak, 3);
    expect(store.longestStreak, 4);
  });

  group('forecast', () {
    Target target(int start, int due) => Target(
      title: 'x',
      start: today.plusDays(start),
      due: today.plusDays(due),
    );

    test('projects the pace so far', () {
      // Half done after 10 days: finished after 20.
      final f = forecast(target(-9, 10), 0.5, today);
      expect(f.finish, today.plusDays(10));
      expect(f.health, TargetHealth.onTrack);
      expect(forecast(target(-9, 9), 0.5, today).health, TargetHealth.atRisk);
    });

    test('handles the edges', () {
      expect(forecast(target(0, 5), 0, today).health, TargetHealth.notStarted);
      expect(forecast(target(-9, -1), 0, today).health, TargetHealth.overdue);
      expect(forecast(target(3, 9), 0.1, today).finish, isNotNull);
      expect(forecast(target(-300, 9), 0.0001, today).finish!.year, 2036);
    });
  });

  test('without topics, progress averages checklist and hours', () async {
    final target = Target(
      title: 'x',
      start: today,
      due: today.plusDays(9),
      goalHours: 1,
      checklist: [
        CheckItem(text: 'a', done: true),
        CheckItem(text: 'b'),
      ],
    );
    await store.targets.save(target);
    await store.bookings.save(
      booking(today, status: BookingStatus.done)
        ..targetId = target.id
        ..duration = 15,
    );
    expect(store.progressOf(target), closeTo((0.5 + 0.25) / 2, 1e-9));
  });

  test('deleting a target keeps the study history', () async {
    await addDemoData(store);
    final minutes = store.totalMinutes;
    await store.deleteTarget(store.targets['python']!);
    expect(store.totalMinutes, minutes);
    expect(store.topics.all.where((t) => t.targetId == 'python'), isEmpty);
    expect(store.attachments.all, isEmpty);
    expect(store.bookings.all.where((b) => b.targetId == 'python'), isEmpty);
  });

  test('sm2 follows the published schedule', () {
    final card = Flashcard(deckId: 'd', front: 'f', back: 'b', due: today);
    final intervals = <int>[];
    for (var i = 0; i < 4; i++) {
      final next = sm2(card, Recall.good);
      intervals.add(next.interval);
      card
        ..ease = next.ease
        ..interval = next.interval
        ..repetitions = next.repetitions;
    }
    expect(intervals, [1, 6, 15, 38]);
    final failed = sm2(card, Recall.again);
    expect((failed.interval, failed.repetitions), (1, 0));
    expect(failed.ease, lessThan(card.ease));
  });

  test('a solved problem leaves the queue after the last interval', () async {
    final problem = CodingProblem(title: 'x', date: today, nextReview: today);
    await store.problems.save(problem);
    expect(store.dueProblems, [problem]);
    for (var i = 0; i < problemIntervals.length; i++) {
      await store.reviseProblem(problem, solved: true);
    }
    expect(problem.nextReview, isNull);
  });

  test('each reminder shows once a day, latest slot only', () {
    final s = AppSettings();
    DateTime at(int hour) => DateTime(2027, 1, 14, hour);
    expect(dueSlot(s, at(7)), isNull);
    expect(dueSlot(s, at(9)), 0);
    s.remindersShown['0'] = today.dayKey;
    expect(dueSlot(s, at(12)), isNull);
    expect(dueSlot(s, at(21)), 1);
    s.remindersShown['1'] = today.dayKey;
    expect(dueSlot(s, at(23)), isNull);
    expect(dueSlot(s, at(33)), 0);
    expect(dueSlot(s..remindersOn = false, at(33)), isNull);
  });

  test('older settings get the new look once, later choices stay', () {
    AppSettings load(int? design, String accent, String appearance) =>
        AppSettings.fromJson({
          ...AppSettings().toJson()..remove('design'),
          'design': ?design,
          'accent': accent,
          'appearance': appearance,
        });
    final light = load(null, 'indigo', 'system');
    expect(light.accent, AccentTheme.indigo);
    expect(light.appearance, AppearanceMode.light);
    expect(load(null, 'indigo', 'dark').appearance, AppearanceMode.dark);
    expect(load(2, 'amber', 'system').accent, AccentTheme.indigo);
    expect(load(2, 'amber', 'system').appearance, AppearanceMode.system);
    expect(load(2, 'purple', 'dark').accent, AccentTheme.purple);
    expect(load(3, 'amber', 'light').accent, AccentTheme.amber);
    light
      ..accent = AccentTheme.green
      ..appearance = AppearanceMode.system;
    final again = AppSettings.fromJson(light.toJson());
    expect(again.accent, AccentTheme.green);
    expect(again.appearance, AppearanceMode.system);
  });

  test('records survive a reload', () async {
    await addDemoData(store);
    final again = LearningStore(records);
    expect(again.bookings.length, store.bookings.length);
    expect(again.totalMinutes, store.totalMinutes);
    expect(again.settings.dailyGoalMinutes, 120);
    expect(
      [for (final t in again.targets.all) t.toJson().toString()],
      [for (final t in store.targets.all) t.toJson().toString()],
    );
  });

  test('highlighting never changes the code', () {
    const samples = {
      'Python': 'def f(x):  # hi\n    """doc"""\n    return "a\\"b" + \'c\n',
      'Dart': "/* open\nfinal x = 1.5; // c",
      'SQL': "SELECT * FROM t -- note\nWHERE a = 'b'",
      'Text': 'for # anything',
    };
    samples.forEach((language, code) {
      final tokens = highlight(code, language);
      expect(tokens.map((t) => t.text).join(), code, reason: language);
    });
    expect(highlight('return 1', 'Python').first.kind, TokenKind.keyword);
  });

  test('day maths ignores daylight saving', () {
    expect(DateTime(2027, 3, 1).daysUntil(DateTime(2027, 4, 1)), 31);
    expect(DateTime(2027, 12, 31).plusDays(1), DateTime(2028));
    expect(parseDay('2027-01-14').dayKey, '2027-01-14');
  });
}
