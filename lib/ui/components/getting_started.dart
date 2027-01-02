import '../flows/target_flow.dart';
import '../flows/topic_flow.dart';
import '../ui.dart';

/// Three first steps for a new learner. Disappears once all are done.
class GettingStarted extends StatelessWidget {
  const GettingStarted({super.key});

  static bool isNeeded(LearningStore store) =>
      store.targets.length == 0 ||
      store.topics.length == 0 ||
      !store.topics.all.any((t) => t.isDone);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = store.activeTargets.firstOrNull;
    final next = store.activeTargets
        .map(store.nextTopicOf)
        .nonNulls
        .firstOrNull;
    final steps = [
      (
        icon: Icons.flag_rounded,
        title: 'Set a learning target',
        text: 'What to learn, and the finish date.',
        done: store.targets.length > 0,
        onTap: () => showTargetForm(context),
      ),
      (
        icon: Icons.topic_rounded,
        title: 'List its topics',
        text: 'Lumora plans one or two a day.',
        done: store.topics.length > 0,
        onTap: () => target == null
            ? showTargetForm(context)
            : showTopicsForm(context, target),
      ),
      (
        icon: Icons.edit_note_rounded,
        title: 'Cover your first topic',
        text: 'Add notes and code, then tick it.',
        done: store.topics.all.any((t) => t.isDone),
        onTap: () => next == null
            ? target == null
                  ? showTargetForm(context)
                  : showTopicsForm(context, target)
            : context.read<NavProvider>().open(AppSection.targets, next.id),
      ),
    ];
    return TitledCard(
      title: 'Get started',
      count: '${steps.where((s) => s.done).length}/3',
      children: [
        EvenRow(
          gap: 10,
          children: [
            for (final s in steps)
              AppCard(
                color: context.colors.canvas,
                padding: const EdgeInsets.all(12),
                onTap: s.done ? null : s.onTap,
                child: Row(
                  children: [
                    IconBadge(
                      s.done ? Icons.check_rounded : s.icon,
                      color: s.done ? context.colors.success : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DoneText(s.title, done: s.done),
                          Text(s.text, style: context.text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
