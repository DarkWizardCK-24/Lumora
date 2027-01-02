import '../flows/target_flow.dart';
import '../flows/topic_flow.dart';
import '../ui.dart';
import 'practice.dart';
import 'topic_tile.dart';

/// The topics to cover on [day] from all targets, and the practice for it.
class DayTopicsCard extends StatelessWidget {
  const DayTopicsCard({super.key, required this.day});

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
      await showTopicsForm(context, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final topics = store.topicsToDo(day);
    final practice = store.dailyGoalsOn(day);
    final done =
        topics.where((t) => t.isDone).length +
        practice.where((g) => g.isDoneOn(day)).length;
    final total = topics.length + practice.length;
    final isToday = day.isSameDay(Clock.today());
    final next = isToday && topics.every((t) => t.isDone)
        ? store.upcomingTopic
        : null;
    return TitledCard(
      title: isToday ? 'Today\'s topics' : 'Topics',
      count: total == 0 ? null : '$done/$total',
      trailing: IconButton(
        tooltip: 'Add topics',
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_rounded, size: 22),
      ),
      children: [
        if (total > 0) ...[
          ProgressLine(value: done / total),
          const SizedBox(height: 4),
        ] else if (next == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Nothing to cover. Split a target into topics and take one or '
              'two a day.',
              style: context.text.bodySmall,
            ),
          ),
        for (final topic in topics)
          TopicTile(
            key: ValueKey(topic.id),
            topic: topic,
            showTarget: true,
            showDay: false,
          ),
        if (practice.isNotEmpty) ...[
          if (topics.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 2),
              child: Text('Daily practice', style: context.text.labelMedium),
            ),
          for (final goal in practice)
            PracticeRow(key: ValueKey(goal.id), goal: goal, day: day),
        ],
        if (next != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 4),
            child: _GetAhead(next),
          ),
      ],
    );
  }
}

/// Offers the next topic once today's are covered.
class _GetAhead extends StatelessWidget {
  const _GetAhead(this.topic);

  final Topic topic;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
    decoration: BoxDecoration(
      color: context.colors.panel,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: context.colors.line),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Time for one more? ${topic.title}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium,
          ),
        ),
        TextButton(
          onPressed: () => context.read<LearningStore>().topics.save(
            topic..day = Clock.today(),
          ),
          child: const Text('Cover today'),
        ),
      ],
    ),
  );
}
