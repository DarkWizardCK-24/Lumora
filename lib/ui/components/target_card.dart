import '../ui.dart';

/// A target at a glance: ring, finish date and forecast.
class TargetCard extends StatelessWidget {
  const TargetCard({super.key, required this.target, this.detailed = false});

  final Target target;

  /// Adds the next milestone, daily targets and study time.
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final forecast = store.forecastOf(target);
    final milestones = store.milestonesOf(target);
    final left = Clock.today().daysUntil(target.due);
    return AppCard(
      onTap: () =>
          context.read<NavProvider>().open(AppSection.targets, target.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProgressRing(
                value: forecast.progress,
                size: 52,
                color: labelColor(target.colorIndex),
                child: Text(
                  '${(forecast.progress * 100).round()}%',
                  style: context.text.labelSmall!.copyWith(
                    color: context.colors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (target.isDone)
                          'Finished ${Fmt.relativeDay(target.doneAt!)}'
                        else
                          switch (left) {
                            < 0 => '${-left} day${left == -1 ? '' : 's'} late',
                            0 => 'Due today',
                            1 => '1 day left',
                            _ => '$left days left',
                          },
                        if (milestones.isNotEmpty)
                          '${milestones.where((m) => m.isDone).length}'
                              '/${milestones.length} milestones',
                      ].join('  ·  '),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Pill(
                forecast.health.label,
                color: context.healthColor(forecast.health),
              ),
            ],
          ),
          if (detailed) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(),
            ),
            ..._details(context, store),
          ],
        ],
      ),
    );
  }

  List<Widget> _details(BuildContext context, LearningStore store) {
    final today = Clock.today();
    final next = store.milestonesOf(target).where((m) => !m.isDone).firstOrNull;
    final goals = store
        .dailyGoalsOn(today)
        .where((g) => g.targetId == target.id);
    final studied = Fmt.minutes(store.minutesFor(target));
    return [
      _line(
        context,
        Icons.route_rounded,
        next == null
            ? 'No open milestone'
            : 'Next: ${next.title}, ${Fmt.relativeDay(next.due)}',
      ),
      _line(
        context,
        Icons.today_rounded,
        goals.isEmpty
            ? 'No daily target today'
            : '${goals.where((g) => g.isDoneOn(today)).length} of '
                  '${goals.length} daily targets done today',
      ),
      _line(
        context,
        Icons.schedule_rounded,
        target.goalHours > 0
            ? '$studied of ${target.goalHours}h studied'
            : '$studied studied',
      ),
    ];
  }

  Widget _line(BuildContext context, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Icon(icon, size: 15, color: labelColor(target.colorIndex)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        ),
      ],
    ),
  );
}
