import '../../components/action_menu.dart';
import '../../components/attachments_panel.dart';
import '../../flows/target_flow.dart';
import '../../ui.dart';

/// A milestone on the target's timeline. Tap to open its checklist.
class MilestoneTile extends StatefulWidget {
  const MilestoneTile({
    super.key,
    required this.target,
    required this.milestone,
    required this.isFirst,
    required this.isLast,
    this.afterDone = false,
  });

  final Target target;
  final Milestone milestone;
  final bool isFirst;
  final bool isLast;

  /// Whether the milestone before this one is done.
  final bool afterDone;

  @override
  State<MilestoneTile> createState() => _MilestoneTileState();
}

class _MilestoneTileState extends State<MilestoneTile> {
  /// An empty milestone starts open, ready to be filled in.
  late bool _open =
      !widget.milestone.isDone && widget.milestone.checklist.isEmpty;

  Future<void> _delete() async {
    final store = context.read<LearningStore>();
    final sure = await confirm(
      context,
      title: 'Delete ${widget.milestone.title}?',
      message: 'Its checklist and attachments go too.',
      action: 'Delete milestone',
    );
    if (sure) await store.deleteMilestone(widget.milestone);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final m = widget.milestone;
    final late = !m.isDone && m.due.isBefore(Clock.today());
    final tone = labelColor(widget.target.colorIndex);
    return TimelineEntry(
      isFirst: widget.isFirst,
      isLast: widget.isLast,
      passed: m.isDone,
      previousPassed: widget.afterDone,
      node: TickCircle(
        done: m.isDone,
        label: m.title,
        onTap: () => store.toggleMilestone(m),
      ),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 2, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DoneText(m.title, done: m.isDone),
                          const SizedBox(height: 4),
                          ProgressLine(value: m.progress, color: tone),
                          const SizedBox(height: 4),
                          Text(
                            [
                              'By ${Fmt.relativeDay(m.due)}',
                              if (late) 'late',
                              if (m.checklist.isNotEmpty)
                                '${m.checklist.doneCount} of '
                                    '${m.checklist.length} steps',
                            ].join('  ·  '),
                            style: context.text.bodySmall!.copyWith(
                              color: late ? context.colors.danger : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: Motion.quick(context),
                      child: const Icon(Icons.expand_more_rounded, size: 20),
                    ),
                    ActionMenu([
                      menuAction(
                        Icons.edit_outlined,
                        'Edit',
                        () => showMilestoneForm(
                          context,
                          widget.target,
                          milestone: m,
                        ),
                      ),
                      menuAction(
                        Icons.delete_outline_rounded,
                        'Delete',
                        _delete,
                        danger: true,
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: Motion.normal(context),
              curve: Motion.curve,
              alignment: Alignment.topCenter,
              child: _open
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Divider(),
                          ChecklistEditor(
                            items: m.checklist,
                            showProgress: false,
                            onChanged: () => store.milestones.save(m),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: AttachmentsPanel(ownerId: m.id),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
