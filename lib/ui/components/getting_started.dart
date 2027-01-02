import '../flows/booking_flow.dart';
import '../flows/daily_goal_flow.dart';
import '../flows/target_flow.dart';
import '../ui.dart';

/// Three first steps for a new learner. Disappears once all are done.
class GettingStarted extends StatelessWidget {
  const GettingStarted({super.key});

  static bool isNeeded(LearningStore store) =>
      store.targets.length == 0 ||
      store.dailyGoals.length == 0 ||
      store.bookings.length == 0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = store.activeTargets.firstOrNull;
    final steps = [
      (
        icon: Icons.flag_rounded,
        title: 'Set a learning target',
        text: 'What to learn, and by when.',
        done: store.targets.length > 0,
        onTap: () => showTargetForm(context),
      ),
      (
        icon: Icons.today_rounded,
        title: 'Add small daily targets',
        text: 'One step a day keeps it easy.',
        done: store.dailyGoals.length > 0,
        onTap: () => target == null
            ? showTargetForm(context)
            : showDailyGoalForm(context, target),
      ),
      (
        icon: Icons.event_available_rounded,
        title: 'Book your first session',
        text: 'Pick a time that suits you.',
        done: store.bookings.length > 0,
        onTap: () => showBookingForm(context, targetId: target?.id),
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
