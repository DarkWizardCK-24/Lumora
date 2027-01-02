import '../../components/action_menu.dart';
import '../../components/attachments_panel.dart';
import '../../components/practice.dart';
import '../../flows/booking_flow.dart';
import '../../flows/target_flow.dart';
import '../../flows/topic_flow.dart';
import '../../ui.dart';
import 'target_sessions.dart';
import 'topic_plan.dart';

/// A target: how far it is, its topics, and what belongs to all of it.
class TargetDetail extends StatelessWidget {
  const TargetDetail({super.key, required this.target});

  final Target target;

  Future<void> _delete(BuildContext context) async {
    final store = context.read<LearningStore>();
    final nav = context.read<NavProvider>();
    final sure = await confirm(
      context,
      title: 'Delete ${target.title}?',
      message:
          'Its topics, checklists, code and files go too. '
          'Your notes, bookings and study time stay.',
      action: 'Delete target',
    );
    if (!sure) return;
    nav.back();
    await store.deleteTarget(target);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    return AppPage(
      title: target.title,
      subtitle: target.why.isEmpty ? null : target.why,
      actions: [
        PrimaryAction(
          label: 'Add topics',
          onPressed: () => showTopicsForm(context, target),
        ),
        ActionMenu([
          menuAction(
            target.isDone ? Icons.undo_rounded : Icons.check_circle_outline,
            target.isDone ? 'Reopen' : 'Mark as finished',
            () => finishTarget(context, target),
          ),
          menuAction(
            Icons.event_available_rounded,
            'Book learning',
            () => showBookingForm(context, targetId: target.id),
          ),
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showTargetForm(context, target: target),
          ),
          menuAction(
            Icons.delete_outline_rounded,
            'Delete',
            () => _delete(context),
            danger: true,
          ),
        ]),
      ],
      children: [
        TargetHero(target: target),
        const SizedBox(height: 12),
        TwoColumns(
          main: TopicPlan(key: ValueKey(target.id), target: target),
          side: Stacked(
            children: [
              PracticeCard(target: target),
              AppCard(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: SectionTitle('Checklist'),
                    ),
                    ChecklistEditor(
                      key: ValueKey('check-${target.id}'),
                      items: target.checklist,
                      onChanged: () => store.targets.save(target),
                    ),
                  ],
                ),
              ),
              TitledCard(
                title: 'For the whole target',
                caption:
                    'Books, course files and code that fit no single topic.',
                children: [AttachmentsPanel(ownerId: target.id)],
              ),
              TargetSessions(target: target),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ticks a whole target, or opens it again.
Future<void> finishTarget(BuildContext context, Target target) async {
  await context.read<LearningStore>().toggleTarget(target);
  if (context.mounted && target.isDone) celebrate(context);
}

/// Progress, finish date and the one thing to do next.
class TargetHero extends StatelessWidget {
  const TargetHero({super.key, required this.target});

  final Target target;

  String _advice(LearningStore store, int total) {
    final pace = store.paceOf(target);
    if (target.isDone) return 'Finished ${Fmt.relativeDay(target.doneAt!)}.';
    if (total == 0) return 'Add the topics you have to cover.';
    if (pace.open == 0) return 'Every topic is covered. Finish the target?';
    final left = '${pace.open} topic${pace.open == 1 ? '' : 's'} left';
    if (pace.days == 0) return '$left, but the finish date has passed.';
    final days = '${pace.days} day${pace.days == 1 ? '' : 's'}';
    return pace.needed == 1
        ? '$left in $days. One a day is enough.'
        : '$left in $days. Cover ${pace.needed} a day to make it.';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final f = store.forecastOf(target);
    final topics = store.topicsOf(target);
    final covered = topics.where((t) => t.isDone).length;
    final next = store.nextTopicOf(target);
    final overdue = !target.isDone && target.due.isBefore(Clock.today());
    final ring = ProgressRing(
      value: f.progress,
      size: 92,
      stroke: 9,
      child: CountUp(
        (f.progress * 100).round(),
        format: (v) => '$v%',
        style: context.text.titleLarge,
      ),
    );
    final (String, IconData, VoidCallback)? action = target.isDone
        ? null
        : overdue
        ? (
            'Move the date',
            Icons.event_rounded,
            () => showTargetForm(context, target: target),
          )
        : topics.isEmpty
        ? (
            'Add topics',
            Icons.add_rounded,
            () => showTopicsForm(context, target),
          )
        : next == null
        ? (
            'Finish target',
            Icons.check_rounded,
            () => finishTarget(context, target),
          )
        : (
            'Open ${next.title}',
            Icons.play_arrow_rounded,
            () => context.read<NavProvider>().open(AppSection.targets, next.id),
          );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.colors.panel, context.colors.panelStrong],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.colors.line),
      ),
      child: Row(
        children: [
          ring,
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Pill(f.health.label, color: context.healthColor(f.health)),
                    Pill(
                      'Finish by ${Fmt.dayYear(target.due)}',
                      icon: Icons.flag_rounded,
                      color: context.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (topics.isNotEmpty)
                  Text(
                    '$covered of ${topics.length} topics covered',
                    style: context.text.titleMedium,
                  ),
                Text(
                  _advice(store, topics.length),
                  style: context.text.bodyMedium!.copyWith(
                    color: context.colors.inkSoft,
                  ),
                ),
                if (action case (final label, final icon, final onPressed)) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: onPressed,
                    icon: Icon(icon, size: 18),
                    label: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
