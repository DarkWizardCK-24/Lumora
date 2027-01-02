import '../flows/topic_flow.dart';
import '../ui.dart';
import 'action_menu.dart';

/// One topic: tick it, or tap it to open its notes, code and checklist.
class TopicTile extends StatelessWidget {
  const TopicTile({
    super.key,
    required this.topic,
    this.showTarget = false,
    this.showDay = true,
  });

  final Topic topic;
  final bool showTarget, showDay;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = store.targets[topic.targetId];
    final today = Clock.today();
    final c = context.colors;
    final files = store.attachmentsOf(topic.id);
    final code = files.where((a) => a.kind == AttachmentKind.code).length;
    final others = files.length - code;
    final tags = [
      if (topic.isLate)
        Pill('From ${Fmt.inlineDay(topic.day)}', color: c.danger)
      else if (showDay)
        Pill(
          topic.isDone
              ? 'Covered ${Fmt.inlineDay(topic.doneAt!)}'
              : Fmt.relativeDay(topic.day),
          color: topic.isDone
              ? c.success
              : topic.day.isSameDay(today)
              ? c.highlight
              : null,
        ),
      if (showTarget && target != null)
        Pill(target.title, color: labelColor(target.colorIndex)),
      if (topic.checklist.isNotEmpty)
        Pill(
          '${topic.checklist.doneCount}/${topic.checklist.length}',
          icon: Icons.checklist_rounded,
        ),
      if (store.noteOfTopic(topic)?.body.trim().isNotEmpty ?? false)
        const Pill('Note', icon: Icons.sticky_note_2_outlined),
      if (code > 0) Pill('$code', icon: Icons.code_rounded),
      if (others > 0) Pill('$others', icon: Icons.attach_file_rounded),
    ];
    return Row(
      children: [
        TickCircle(
          done: topic.isDone,
          label: topic.title,
          size: 20,
          onTap: () => toggleTopic(context, topic),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () =>
                context.read<NavProvider>().open(AppSection.targets, topic.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DoneText(topic.title, done: topic.isDone),
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Wrap(spacing: 6, runSpacing: 4, children: tags),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 20, color: c.inkSoft),
                ],
              ),
            ),
          ),
        ),
        ActionMenu([
          if (!topic.isDone && !topic.day.isSameDay(today))
            menuAction(
              Icons.today_rounded,
              'Cover today',
              () => store.topics.save(topic..day = today),
            ),
          if (!topic.isDone && !topic.day.isAfter(today))
            menuAction(
              Icons.arrow_forward_rounded,
              'Move to tomorrow',
              () => store.topics.save(topic..day = today.plusDays(1)),
            ),
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showTopicForm(context, topic),
          ),
          menuAction(
            Icons.delete_outline_rounded,
            'Delete',
            () => deleteTopic(context, topic),
            danger: true,
          ),
        ]),
      ],
    );
  }
}
