import '../../components/daily_goals.dart';
import '../../ui.dart';

/// Beside the list: today's score, the week ahead and open tasks per target.
class TaskOverview extends StatelessWidget {
  const TaskOverview({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final today = Clock.today();
    final due = store.tasksOn(today);
    final done = due.where((t) => t.isDone).length;
    final open = store.tasks.all.where((t) => !t.isDone).toList();
    final week = [for (var i = 0; i < 7; i++) today.plusDays(i)];
    final perTarget = [
      for (final t in store.activeTargets)
        (target: t, count: open.where((x) => x.targetId == t.id).length),
    ].where((r) => r.count > 0).toList();
    return Stacked(
      children: [
        AppCard(
          child: Row(
            children: [
              ProgressRing(
                value: due.isEmpty ? 0 : done / due.length,
                size: 64,
                stroke: 7,
                color: context.colors.success,
                child: Text(
                  '$done/${due.length}',
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tasks today', style: context.text.titleMedium),
                    Text(
                      due.isEmpty
                          ? 'Nothing is due today.'
                          : done == due.length
                          ? 'All done. Enjoy the rest of your day.'
                          : '${due.length - done} left to tick off.',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        TitledCard(
          title: 'Next 7 days',
          children: [
            MiniBars(
              values: [
                for (final d in week)
                  open.where((t) => t.due?.isSameDay(d) ?? false).length,
              ],
              labels: week.map(Fmt.weekday).toList(),
              format: (v) => '$v',
            ),
          ],
        ),
        DailyGoalsCard(day: today),
        if (perTarget.isNotEmpty)
          TitledCard(
            title: 'Open per target',
            children: [
              for (final row in perTarget)
                BarRow(
                  label: row.target.title,
                  value: '${row.count}',
                  fraction: row.count / open.length,
                  color: labelColor(row.target.colorIndex),
                ),
            ],
          ),
      ],
    );
  }
}
