import '../ui.dart';

/// The next deadlines of targets and milestones, on a timeline.
class UpcomingDeadlines extends StatelessWidget {
  const UpcomingDeadlines({super.key, this.limit = 6});

  final int limit;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final entries = [
      for (final t in store.activeTargets) ...[
        (target: t, title: t.title, due: t.due, isTarget: true),
        for (final m in store.milestonesOf(t))
          if (!m.isDone)
            (target: t, title: m.title, due: m.due, isTarget: false),
      ],
    ]..sort((a, b) => a.due.compareTo(b.due));
    final shown = entries.take(limit).toList();
    return TitledCard(
      title: 'Coming up',
      children: [
        if (shown.isEmpty)
          Text(
            'Deadlines of targets and milestones appear here.',
            style: context.text.bodySmall,
          ),
        for (final (i, e) in shown.indexed)
          TimelineEntry(
            isFirst: i == 0,
            isLast: i == shown.length - 1,
            node: IconBadge(
              e.isTarget ? Icons.flag_rounded : Icons.route_rounded,
              color: labelColor(e.target.colorIndex),
              size: 32,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => context.read<NavProvider>().open(
                AppSection.targets,
                e.target.id,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    Text(
                      [
                        Fmt.relativeDay(e.due),
                        if (!e.isTarget) e.target.title,
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall!.copyWith(
                        color: e.due.isBefore(Clock.today())
                            ? context.colors.danger
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
