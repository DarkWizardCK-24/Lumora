import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/ui/ui.dart';

import '../support/memory_storage.dart';

void main() {
  final today = DateTime(2027, 1, 14); // a Thursday
  late LearningStore store;
  late Target target;

  setUp(() async {
    Clock.source = () => DateTime(2027, 1, 14, 10);
    store = LearningStore(MemoryRecordStore());
    target = Target(title: 'Python', start: today, due: today.plusDays(9));
    await store.targets.save(target);
  });

  DailyGoal goal({DateTime? date, List<int>? weekdays}) => DailyGoal(
    targetId: target.id,
    title: 'Step',
    from: today,
    date: date,
    weekdays: weekdays,
  );

  test('repeating goals follow their weekdays until the target is due', () {
    final g = goal(weekdays: [4, 5]);
    expect(isPlannedOn(g, target, today), isTrue);
    expect(isPlannedOn(g, target, today.plusDays(2)), isFalse);
    expect(isPlannedOn(g, target, today.plusDays(-7)), isFalse);
    expect(isPlannedOn(g, target, today.plusDays(14)), isFalse);
    expect(plannedCount(g, target), 4);
  });

  test('steps are spread in order and inside the days', () {
    List<int> days(int titles, int length) => [
      for (final s in spreadOverDays(
        List.generate(titles, (i) => '$i'),
        today,
        today.plusDays(length - 1),
      ))
        today.daysUntil(s.day),
    ];
    expect(days(3, 3), [0, 1, 2]);
    expect(days(2, 10), [0, 5]);
    expect(days(5, 2), [0, 0, 0, 1, 1]);
    expect(days(3, 1), [0, 0, 0]);
  });

  test('ticks count per day, move the target and colour the day', () async {
    final daily = goal(), once = goal(date: today);
    await store.dailyGoals.saveAll([daily, once]);
    expect(store.dailyProgressOf(target), 0);
    expect(store.statusOf(today), DayStatus.booked);
    await store.toggleDailyGoal(daily, today);
    await store.toggleDailyGoal(once, today);
    expect(daily.isDoneOn(today.plusDays(1)), isFalse);
    expect(store.dailyProgressOf(target), closeTo(2 / 11, 1e-9));
    expect(store.progressOf(target), closeTo(2 / 11, 1e-9));
    expect(store.ticksOn(today), (done: 2, total: 2));
    expect(store.statusOf(today), DayStatus.done);
    await store.toggleDailyGoal(daily, today);
    expect(daily.isDoneOn(today), isFalse);
  });

  test('a missed single step stays on today until it is ticked', () async {
    final missed = goal(date: today.plusDays(-2));
    await store.dailyGoals.save(missed);
    expect(store.dailyGoalsToDo(today), [missed]);
    expect(store.dailyGoalsOn(today), isEmpty);
    await store.toggleDailyGoal(missed, today);
    expect(store.dailyGoalsToDo(today), isEmpty);
  });

  test('daily targets go with their target and survive a reload', () async {
    final g = goal(date: today)..doneOn.add(today.dayKey);
    final again = DailyGoal.fromJson(g.toJson());
    expect(again.toJson().toString(), g.toJson().toString());
    await store.dailyGoals.save(g);
    await store.deleteTarget(target);
    expect(store.dailyGoals.all, isEmpty);
  });
}
