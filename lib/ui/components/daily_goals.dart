import '../flows/daily_goal_flow.dart';
import '../flows/target_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

Future<void> _toggle(BuildContext context, DailyGoal goal, DateTime day) async {
  final store = context.read<LearningStore>();
  await store.toggleDailyGoal(goal, day);
  final ticks = store.ticksOn(day);
  if (context.mounted && goal.isDoneOn(day) && ticks.done == ticks.total) {
    celebrate(context);
  }
}

MenuAction _deleteAction(BuildContext context, DailyGoal goal) =>
    menuAction(Icons.delete_outline_rounded, 'Delete', () {
      final store = context.read<LearningStore>();
      store.dailyGoals.delete(goal);
      context.showMessage(
        'Daily target deleted.',
        action: 'Undo',
        onAction: () => store.dailyGoals.save(goal),
      );
    }, danger: true);

/// The small targets planned for [day], across all learning targets.
class DailyGoalsCard extends StatelessWidget {
  const DailyGoalsCard({super.key, required this.day});

  final DateTime day;

  Future<void> _add(BuildContext context) async {
    final targets = context.read<LearningStore>().activeTargets;
    if (targets.isEmpty) return showTargetForm(context);
    final target = targets.length == 1
        ? targets.single
        : await showPanel<Target>(
            context,
            title: 'For which target?',
            child: Builder(
              builder: (context) => Column(
                children: [
                  for (final t in targets)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: IconBadge(
                        Icons.flag_rounded,
                        color: labelColor(t.colorIndex),
                      ),
                      title: Text(t.title),
                      onTap: () => Navigator.pop(context, t),
                    ),
                ],
              ),
            ),
          );
    if (target != null && context.mounted) {
      await showDailyGoalForm(context, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final goals = store.dailyGoalsToDo(day);
    final done = goals.where((g) => g.isDoneOn(day)).length;
    return TitledCard(
      title: 'Daily targets',
      count: goals.isEmpty ? null : '$done/${goals.length}',
      trailing: IconButton(
        tooltip: 'Add daily target',
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_rounded, size: 22),
      ),
      children: [
        if (goals.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Split a big target into one small step a day.',
              style: context.text.bodySmall,
            ),
          )
        else ...[
          ProgressLine(
            value: done / goals.length,
            color: context.colors.success,
          ),
          const SizedBox(height: 4),
          for (final goal in goals) _row(context, store, goal),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, LearningStore store, DailyGoal goal) {
    final target = store.targets[goal.targetId]!;
    final date = goal.date;
    final missed = date != null && date.isBefore(day) && !goal.isDoneOn(day);
    return Row(
      children: [
        TickCircle(
          done: goal.isDoneOn(day),
          label: goal.title,
          size: 20,
          onTap: () => _toggle(context, goal, day),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DoneText(goal.title, done: goal.isDoneOn(day)),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Pill(target.title, color: labelColor(target.colorIndex)),
                    if (missed)
                      Pill(
                        'From ${Fmt.relativeDay(date).toLowerCase()}',
                        color: context.colors.danger,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ActionMenu([
          if (!goal.repeats && !goal.isDoneOn(day))
            menuAction(
              Icons.arrow_forward_rounded,
              'Move to tomorrow',
              () =>
                  store.dailyGoals.save(goal..date = Clock.today().plusDays(1)),
            ),
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showDailyGoalForm(context, target, goal: goal),
          ),
          _deleteAction(context, goal),
        ]),
      ],
    );
  }
}

/// All daily targets of one learning target.
class TargetDailyGoals extends StatefulWidget {
  const TargetDailyGoals({super.key, required this.target});

  final Target target;

  @override
  State<TargetDailyGoals> createState() => _TargetDailyGoalsState();
}

class _TargetDailyGoalsState extends State<TargetDailyGoals> {
  static const _shownAtFirst = 6;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = widget.target;
    final all = store.dailyGoalsOf(target);
    // Repeating and unfinished steps first, finished ones at the end.
    final goals = [
      ...all.where((g) => g.repeats || g.doneOn.isEmpty),
      ...all.where((g) => !g.repeats && g.doneOn.isNotEmpty),
    ];
    final progress = store.dailyProgressOf(target);
    final shown = _all ? goals : goals.take(_shownAtFirst);
    return TitledCard(
      title: 'Daily targets',
      count: progress == null ? null : '${(progress * 100).round()}%',
      trailing: TextButton.icon(
        onPressed: () => showDailyGoalForm(context, target),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add'),
      ),
      children: [
        if (goals.isEmpty)
          EmptyState(
            icon: Icons.today_rounded,
            title: 'One small step a day',
            message:
                'Add a step that repeats, or write a list and let Lumora '
                'spread it until ${Fmt.day(target.due)}.',
            action: 'Add daily targets',
            onAction: () => showDailyGoalForm(context, target),
          ),
        for (final goal in shown) _row(context, store, goal),
        if (goals.length > _shownAtFirst)
          TextButton(
            onPressed: () => setState(() => _all = !_all),
            child: Text(_all ? 'Show fewer' : 'Show all ${goals.length}'),
          ),
      ],
    );
  }

  String _when(DailyGoal goal) {
    final date = goal.date;
    if (date != null) return Fmt.relativeDay(date);
    if (goal.weekdays.length == 7) return 'Every day';
    final monday = Clock.today().startOfWeek;
    return [for (final d in goal.weekdays) Fmt.weekday(monday.plusDays(d - 1))]
        .join(', ');
  }

  Widget _row(BuildContext context, LearningStore store, DailyGoal goal) {
    final today = Clock.today();
    final date = goal.date;
    // Single-day steps can be ticked any time, repeating ones only when due.
    final canTick = date != null || isPlannedOn(goal, widget.target, today);
    final done = goal.isDoneOn(date ?? today);
    final late = date != null && !done && date.isBefore(today);
    return Row(
      children: [
        if (canTick)
          TickCircle(
            done: done,
            label: goal.title,
            size: 20,
            onTap: () => _toggle(context, goal, date ?? today),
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
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DoneText(goal.title, done: done && !goal.repeats),
                Text(
                  goal.repeats
                      ? '${_when(goal)}  ·  ${goal.doneOn.length} of '
                            '${plannedCount(goal, widget.target)} done'
                      : _when(goal),
                  style: context.text.bodySmall!.copyWith(
                    color: late ? context.colors.danger : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (goal.repeats) _WeekDots(goal: goal, target: widget.target),
        ActionMenu([
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showDailyGoalForm(context, widget.target, goal: goal),
          ),
          _deleteAction(context, goal),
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
