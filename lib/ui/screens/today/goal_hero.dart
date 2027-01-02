import '../../ui.dart';

/// Today's goal ring with the week, the streak and the active targets.
class GoalHero extends StatelessWidget {
  const GoalHero({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final nav = context.read<NavProvider>();
    final today = Clock.today();
    final minutes = store.minutesOn(today);
    final goal = store.settings.dailyGoalMinutes;
    final left = goal - minutes;
    final ticks = store.ticksOn(today);
    return HeroPanel(
      progress: minutes / goal,
      ringValue: CountUp(minutes, format: Fmt.minutes),
      ringCaption: 'of ${Fmt.minutes(goal)}',
      title: left <= 0 ? 'Daily goal reached' : '${Fmt.minutes(left)} to go',
      message: _nextStep(store, today),
      stats: [
        (
          icon: Icons.task_alt_rounded,
          label: 'Done',
          value: ticks.done,
          format: (v) => '$v/${ticks.total}',
          onTap: null,
        ),
        (
          icon: Icons.bar_chart_rounded,
          label: 'This week',
          value: store.minutesInWeek(today),
          format: Fmt.minutes,
          onTap: () => nav.open(AppSection.progress),
        ),
        (
          icon: Icons.local_fire_department_rounded,
          label: 'Streak',
          value: store.currentStreak,
          format: (v) => '$v',
          onTap: () => nav.open(AppSection.progress),
        ),
        (
          icon: Icons.flag_rounded,
          label: 'Targets',
          value: store.activeTargets.length,
          format: (v) => '$v',
          onTap: () => nav.goTo(AppSection.targets),
        ),
      ],
    );
  }

  String _nextStep(LearningStore store, DateTime today) {
    final next = store
        .bookingsOn(today)
        .where((b) => b.status == BookingStatus.planned)
        .firstOrNull;
    if (next != null) {
      return 'Next: ${next.title}, ${Fmt.timeOfDay(next.startMinute)}';
    }
    final topic = store.topicsToDo(today).where((t) => !t.isDone).firstOrNull;
    if (topic != null) return 'Next: ${topic.title}';
    final practice = store
        .dailyGoalsOn(today)
        .where((g) => !g.isDoneOn(today))
        .firstOrNull;
    if (practice != null) return 'Next: ${practice.title}';
    final task = store.tasksOn(today).where((t) => !t.isDone).firstOrNull;
    if (task != null) return 'Next: ${task.title}';
    return store.ticksOn(today).total == 0
        ? 'Pick one small topic to get going.'
        : 'Everything planned for today is done.';
  }
}
