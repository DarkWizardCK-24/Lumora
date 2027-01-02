import '../../components/action_menu.dart';
import '../../components/attachments_panel.dart';
import '../../components/daily_goals.dart';
import '../../flows/booking_flow.dart';
import '../../flows/target_flow.dart';
import '../../ui.dart';
import 'milestone_tile.dart';
import 'target_sessions.dart';

class TargetDetail extends StatelessWidget {
  const TargetDetail({super.key, required this.target});

  final Target target;

  Future<void> _toggle(BuildContext context) async {
    await context.read<LearningStore>().toggleTarget(target);
    if (context.mounted && target.isDone) celebrate(context);
  }

  Future<void> _delete(BuildContext context) async {
    final store = context.read<LearningStore>();
    final nav = context.read<NavProvider>();
    final sure = await confirm(
      context,
      title: 'Delete ${target.title}?',
      message:
          'Its milestones, checklists and attachments go too. '
          'Your bookings and study time stay.',
      action: 'Delete target',
    );
    if (!sure) return;
    nav.back();
    await store.deleteTarget(target);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final milestones = store.milestonesOf(target);
    return AppPage(
      title: target.title,
      subtitle: target.why.isEmpty ? null : target.why,
      actions: [
        PrimaryAction(
          label: 'Book learning',
          onPressed: () => showBookingForm(context, targetId: target.id),
        ),
        ActionMenu([
          menuAction(
            target.isDone ? Icons.undo_rounded : Icons.check_circle_outline,
            target.isDone ? 'Reopen' : 'Mark as finished',
            () => _toggle(context),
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
        _ForecastCard(target: target),
        const SizedBox(height: 12),
        TwoColumns(
          main: Stacked(
            children: [
              TargetDailyGoals(target: target),
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(
                      'Milestones',
                      count: milestones.isEmpty
                          ? null
                          : '${milestones.where((m) => m.isDone).length}'
                                '/${milestones.length}',
                      trailing: TextButton.icon(
                        onPressed: () => showMilestoneForm(context, target),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add'),
                      ),
                    ),
                    if (milestones.isEmpty)
                      EmptyState(
                        icon: Icons.route_rounded,
                        title: 'Break it into steps',
                        message:
                            'Milestones are checkpoints on the way, each '
                            'with its own date and checklist.',
                        action: 'Add a milestone',
                        onAction: () => showMilestoneForm(context, target),
                      ),
                    for (final (i, m) in milestones.indexed)
                      MilestoneTile(
                        key: ValueKey(m.id),
                        target: target,
                        milestone: m,
                        isFirst: i == 0,
                        isLast: i == milestones.length - 1,
                        afterDone: i > 0 && milestones[i - 1].isDone,
                      ),
                  ],
                ),
              ),
            ],
          ),
          side: Column(
            children: [
              TargetSessions(target: target),
              const SizedBox(height: 12),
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
                      items: target.checklist,
                      onChanged: () => store.targets.save(target),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle('Attachments'),
                    AttachmentsPanel(ownerId: target.id),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.target});

  final Target target;

  String _explain(TargetForecast f) => switch (f.health) {
    TargetHealth.done => 'Finished ${Fmt.relativeDay(target.doneAt!)}.',
    TargetHealth.notStarted => 'Tick a step or study for it to get a forecast.',
    TargetHealth.onTrack =>
      'At this pace you finish around ${Fmt.day(f.finish!)}.',
    TargetHealth.atRisk =>
      'At this pace you finish around ${Fmt.dayYear(f.finish!)}, '
          '${target.due.daysUntil(f.finish!)} days late.',
    TargetHealth.overdue => 'The finish date has passed. Move it or wrap up.',
  };

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final f = store.forecastOf(target);
    final studied = store.minutesFor(target);
    final ring = ProgressRing(
      value: f.progress,
      size: 76,
      stroke: 8,
      color: labelColor(target.colorIndex),
      child: CountUp(
        (f.progress * 100).round(),
        format: (v) => '$v%',
        style: context.text.titleMedium,
      ),
    );
    return AppCard(
      child: Row(
        children: [
          ring,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(f.health.label, color: context.healthColor(f.health)),
                const SizedBox(height: 6),
                Text(_explain(f), style: context.text.titleSmall),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 14,
                  runSpacing: 2,
                  children: [
                    Text(
                      '${Fmt.day(target.start)} to ${Fmt.dayYear(target.due)}',
                      style: context.text.bodySmall,
                    ),
                    Text(
                      target.goalHours > 0
                          ? '${Fmt.minutes(studied)} of ${target.goalHours}h '
                                'studied'
                          : '${Fmt.minutes(studied)} studied',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
