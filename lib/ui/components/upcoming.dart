import '../ui.dart';

/// The next topic and the finish date of each target, on a timeline.
class UpcomingDeadlines extends StatelessWidget {
  const UpcomingDeadlines({super.key, this.limit = 6});

  final int limit;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final entries = [
      for (final t in store.activeTargets) ...[
        (target: t, id: t.id, title: t.title, due: t.due, isTarget: true),
        if (store
                .topicsOf(t)
                .where((x) => !x.isDone && x.day.isAfter(Clock.today()))
                .firstOrNull
            case final next?)
          (
            target: t,
            id: next.id,
            title: next.title,
            due: next.day,
            isTarget: false,
          ),
      ],
    ]..sort((a, b) => a.due.compareTo(b.due));
    final shown = entries.take(limit).toList();
    return TitledCard(
      title: 'Coming up',
      children: [
        if (shown.isEmpty)
          Text(
            'Your next topics and finish dates appear here.',
            style: context.text.bodySmall,
          ),
        for (final (i, e) in shown.indexed)
          TimelineEntry(
            isFirst: i == 0,
            isLast: i == shown.length - 1,
            node: IconBadge(
              e.isTarget ? Icons.flag_rounded : Icons.topic_rounded,
              color: labelColor(e.target.colorIndex),
              size: 32,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () =>
                  context.read<NavProvider>().open(AppSection.targets, e.id),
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
