import '../flows/practice_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

/// Practice of one target that repeats, with the last seven days as dots.
class PracticeCard extends StatelessWidget {
  const PracticeCard({super.key, required this.target});

  final Target target;

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<LearningStore>().dailyGoalsOf(target);
    return TitledCard(
      title: 'Daily practice',
      trailing: IconButton(
        tooltip: 'Add daily practice',
        onPressed: () => showPracticeForm(context, target),
        icon: const Icon(Icons.add_rounded, size: 22),
      ),
      children: [
        if (goals.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Something small you repeat, such as 2 problems a day.',
              style: context.text.bodySmall,
            ),
          ),
        for (final goal in goals)
          PracticeRow(
            key: ValueKey(goal.id),
            goal: goal,
            day: Clock.today(),
            detailed: true,
          ),
      ],
    );
  }
}

/// One practice step on [day].
class PracticeRow extends StatelessWidget {
  const PracticeRow({
    super.key,
    required this.goal,
    required this.day,
    this.detailed = false,
  });

  final DailyGoal goal;
  final DateTime day;

  /// Shows its days and the last week instead of the target.
  final bool detailed;

  Future<void> _toggle(BuildContext context) async {
    final store = context.read<LearningStore>();
    await store.toggleDailyGoal(goal, day);
    final ticks = store.ticksOn(day);
    if (context.mounted && goal.isDoneOn(day) && ticks.done == ticks.total) {
      celebrate(context);
    }
  }

  String get _when {
    if (goal.weekdays.length == 7) return 'Every day';
    final monday = Clock.today().startOfWeek;
    return [for (final d in goal.weekdays) Fmt.weekday(monday.plusDays(d - 1))]
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = store.targets[goal.targetId]!;
    return Row(
      children: [
        if (isPlannedOn(goal, target, day))
          TickCircle(
            done: goal.isDoneOn(day),
            label: goal.title,
            size: 20,
            onTap: () => _toggle(context),
          )
        else
          Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(
              Icons.repeat_rounded,
              size: 18,
              color: context.colors.inkSoft,
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DoneText(goal.title, done: goal.isDoneOn(day)),
                const SizedBox(height: 3),
                if (detailed)
                  Text(
                    '$_when  ·  ${goal.doneOn.length} of '
                    '${plannedCount(goal, target)} done',
                    style: context.text.bodySmall,
                  )
                else
                  Pill(target.title, color: labelColor(target.colorIndex)),
              ],
            ),
          ),
        ),
        if (detailed) _WeekDots(goal: goal, target: target),
        ActionMenu([
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showPracticeForm(context, target, goal: goal),
          ),
          menuAction(Icons.delete_outline_rounded, 'Delete', () {
            store.dailyGoals.delete(goal);
            context.showMessage(
              'Practice deleted.',
              action: 'Undo',
              onAction: () => store.dailyGoals.save(goal),
            );
          }, danger: true),
        ]),
      ],
    );
  }
}

/// The last seven days of a repeating goal. Filled means done.
class _WeekDots extends StatelessWidget {
  const _WeekDots({required this.goal, required this.target});

  final DailyGoal goal;
  final Target target;

  @override
  Widget build(BuildContext context) {
    final today = Clock.today();
    return Tooltip(
      message: 'Last 7 days',
      child: Row(
        children: [
          for (var i = 6; i >= 0; i--) _dot(context, today.plusDays(-i)),
        ],
      ),
    );
  }

  Widget _dot(BuildContext context, DateTime day) {
    final done = goal.isDoneOn(day);
    final planned = isPlannedOn(goal, target, day);
    return Container(
      width: 8,
      height: 8,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? context.colors.success : Colors.transparent,
        border: Border.all(
          color: done
              ? context.colors.success
              : planned
              ? context.colors.inkSoft
              : context.colors.line,
        ),
      ),
    );
  }
}
