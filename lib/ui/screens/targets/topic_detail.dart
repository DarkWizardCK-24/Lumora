import '../../components/action_menu.dart';
import '../../components/attachments_panel.dart';
import '../../flows/booking_flow.dart';
import '../../flows/topic_flow.dart';
import '../../ui.dart';

/// Everything about one topic in one place: the note, the code, the files and
/// the checklist.
class TopicDetail extends StatelessWidget {
  const TopicDetail({super.key, required this.topic, required this.target});

  final Topic topic;
  final Target target;

  Future<void> _delete(BuildContext context) async {
    final nav = context.read<NavProvider>();
    if (await deleteTopic(context, topic) && nav.detailId == topic.id) {
      nav.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final topics = store.topicsOf(target);
    final at = topics.indexOf(topic);
    return AppPage(
      title: topic.title,
      subtitle: 'Topic ${at + 1} of ${topics.length}  ·  ${target.title}',
      actions: [
        PrimaryAction(
          label: topic.isDone ? 'Open again' : 'Mark as covered',
          icon: topic.isDone ? Icons.undo_rounded : Icons.check_rounded,
          onPressed: () => toggleTopic(context, topic),
        ),
        ActionMenu([
          menuAction(
            Icons.event_available_rounded,
            'Book a time',
            () => showBookingForm(
              context,
              targetId: target.id,
              title: topic.title,
              day: topic.isLate ? Clock.today() : topic.day,
            ),
          ),
          menuAction(
            Icons.edit_outlined,
            'Edit',
            () => showTopicForm(context, topic),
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
        TwoColumns(
          main: Stacked(
            children: [
              _TopicNote(topic: topic),
              CodeCard(ownerId: topic.id),
            ],
          ),
          side: Stacked(
            children: [
              _Status(topic: topic),
              _Checklist(topic: topic),
              FilesCard(ownerId: topic.id),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EvenRow(
          children: [
            if (at > 0) _Neighbour(topics[at - 1], isNext: false),
            if (at < topics.length - 1)
              _Neighbour(topics[at + 1], isNext: true),
          ],
        ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (icon, tone, title, text) = topic.isDone
        ? (
            Icons.check_circle_rounded,
            c.success,
            'Covered',
            Fmt.longDay(topic.doneAt!),
          )
        : topic.isLate
        ? (
            Icons.history_rounded,
            c.danger,
            'Left behind',
            'Planned for ${Fmt.longDay(topic.day)}',
          )
        : (
            Icons.today_rounded,
            topic.day.isSameDay(Clock.today()) ? c.warning : context.accent,
            'Planned for ${Fmt.inlineDay(topic.day)}',
            Fmt.longDay(topic.day),
          );
    return AppCard(
      onTap: () => showTopicForm(context, topic),
      child: Row(
        children: [
          IconBadge(icon, color: tone, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall),
                Text(text, style: context.text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, size: 18, color: c.inkSoft),
        ],
      ),
    );
  }
}

class _TopicNote extends StatelessWidget {
  const _TopicNote({required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    return TitledCard(
      title: 'My notes',
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: AutosaveField(
            key: ValueKey('note-${topic.id}'),
            initial: store.noteOfTopic(topic)?.body ?? '',
            hint: 'Write what you learned. It saves as you type.',
            minLines: 7,
            maxLines: 24,
            style: context.text.bodyLarge,
            onSave: (text) => store.saveTopicNote(topic, text),
          ),
        ),
      ],
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 8),
          child: SectionTitle('Checklist'),
        ),
        ChecklistEditor(
          key: ValueKey('check-${topic.id}'),
          items: topic.checklist,
          onChanged: () => context.read<LearningStore>().topics.save(topic),
          onAllDone: () {
            if (topic.isDone) return;
            context.showMessage(
              'Every step is done.',
              action: 'Mark as covered',
              onAction: () => toggleTopic(context, topic),
            );
          },
        ),
      ],
    ),
  );
}

/// Steps to the topic before or after.
class _Neighbour extends StatelessWidget {
  const _Neighbour(this.topic, {required this.isNext});

  final Topic topic;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final arrow = Icon(
      isNext ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
      size: 18,
      color: context.accent,
    );
    return AppCard(
      onTap: () => context.read<NavProvider>().swap(topic.id),
      child: Row(
        children: [
          if (!isNext) ...[arrow, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: isNext
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  isNext ? 'Next topic' : 'Previous topic',
                  style: context.text.labelSmall,
                ),
                Text(
                  topic.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
              ],
            ),
          ),
          if (isNext) ...[const SizedBox(width: 10), arrow],
        ],
      ),
    );
  }
}
