import '../ui.dart';

/// The topics typed into a field, one per line.
List<String> topicLines(String text) => [
  for (final line in text.split('\n'))
    if (line.replaceFirst(_bullet, '').trim() case final t when t.isNotEmpty) t,
];

final _bullet = RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+');

/// Ticks [topic] and says what comes next.
Future<void> toggleTopic(BuildContext context, Topic topic) async {
  final store = context.read<LearningStore>();
  final nav = context.read<NavProvider>();
  await store.toggleTopic(topic);
  if (!context.mounted || !topic.isDone) return;
  final target = store.targets[topic.targetId];
  if (target == null || target.isDone) return;
  final next = store.nextTopicOf(target);
  if (next == null) {
    celebrate(context);
    context.showMessage(
      'Every topic of ${target.title} is covered.',
      action: 'Finish target',
      onAction: () => store.toggleTarget(target),
    );
    return;
  }
  final ticks = store.ticksOn(Clock.today());
  if (ticks.done == ticks.total) celebrate(context);
  context.showMessage(
    'Covered. Next: ${next.title}',
    action: 'Open',
    onAction: () => nav.open(AppSection.targets, next.id),
  );
}

/// Deletes [topic], after asking when it has content.
Future<bool> deleteTopic(BuildContext context, Topic topic) async {
  final store = context.read<LearningStore>();
  if (store.hasContent(topic)) {
    final sure = await confirm(
      context,
      title: 'Delete ${topic.title}?',
      message:
          'Its checklist, code and files go too. '
          'The note you wrote stays in Notes.',
      action: 'Delete topic',
    );
    if (sure) await store.deleteTopic(topic);
    return sure;
  }
  await store.deleteTopic(topic);
  if (context.mounted) {
    context.showMessage(
      'Topic deleted.',
      action: 'Undo',
      onAction: () => store.topics.save(topic),
    );
  }
  return true;
}

/// Adds topics to [target].
Future<void> showTopicsForm(BuildContext context, Target target) =>
    showPanel(context, title: 'Add topics', child: _TopicsForm(target));

class _TopicsForm extends StatefulWidget {
  const _TopicsForm(this.target);

  final Target target;

  @override
  State<_TopicsForm> createState() => _TopicsFormState();
}

class _TopicsFormState extends State<_TopicsForm> {
  final _text = TextEditingController();
  late int _perDay = widget.target.topicsPerDay;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final titles = topicLines(_text.text);
    if (titles.isEmpty) {
      setState(() => _error = 'Write at least one topic');
      return;
    }
    final store = context.read<LearningStore>();
    Navigator.pop(context);
    final target = widget.target..topicsPerDay = _perDay;
    await store.targets.save(target);
    await store.addTopics(target, titles);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final count = topicLines(_text.text).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopicPlanFields(
          controller: _text,
          perDay: _perDay,
          first: store.firstTopicDay(widget.target),
          due: widget.target.due,
          taken: store.topicsPerDayOf(widget.target),
          error: _error,
          autofocus: true,
          onChanged: () => setState(() => _error = null),
          onPerDay: (n) => setState(() => _perDay = n),
        ),
        SubmitButton(
          label: count > 1 ? 'Add $count topics' : 'Add topic',
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// A list of topics, how many a day, and what that means for the finish date.
class TopicPlanFields extends StatelessWidget {
  const TopicPlanFields({
    super.key,
    required this.controller,
    required this.perDay,
    required this.first,
    required this.due,
    required this.onChanged,
    required this.onPerDay,
    this.taken = const {},
    this.error,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final int perDay;
  final DateTime first, due;
  final Map<String, int> taken;
  final String? error;
  final bool autofocus;
  final VoidCallback onChanged;
  final ValueChanged<int> onPerDay;

  static String paceLabel(int perDay) => switch (perDay) {
    0 => 'Spread evenly',
    1 => '1 a day',
    _ => '$perDay a day',
  };

  String _explain(int count) {
    if (count == 0) return 'One topic per line. You can also paste a list.';
    final days = planDays(count, first, due, perDay: perDay, taken: taken);
    final topics = '$count topic${count == 1 ? '' : 's'}';
    final perDayCounts = {...taken};
    for (final d in days) {
      perDayCounts.update(d.dayKey, (n) => n + 1, ifAbsent: () => 1);
    }
    final busiest = days
        .map((d) => perDayCounts[d.dayKey]!)
        .reduce((a, b) => a > b ? a : b);
    if (perDay > 0 && busiest > perDay) {
      return '$topics need up to $busiest a day to finish by '
          '${Fmt.day(due)}. Pick a later date for a lighter plan.';
    }
    final spare = days.last.daysUntil(due);
    return '$topics, covered by ${Fmt.inlineDay(days.last)}'
        '${spare > 0 ? ', $spare day${spare == 1 ? '' : 's'} to spare' : ''}.';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Topics to cover',
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          minLines: 4,
          maxLines: 10,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: 'Variables\nLoops\nFunctions',
            errorText: error,
          ),
        ),
      ),
      Labelled(
        'How many a day?',
        child: ChoiceChips(
          values: const [1, 2, 0],
          selected: perDay,
          label: paceLabel,
          onSelected: onPerDay,
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Icon(
              Icons.event_available_rounded,
              size: 18,
              color: context.colors.success,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _explain(topicLines(controller.text).length),
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Renames [topic] or moves it to another day.
Future<void> showTopicForm(BuildContext context, Topic topic) =>
    showPanel(context, title: 'Edit topic', child: _TopicForm(topic));

class _TopicForm extends StatefulWidget {
  const _TopicForm(this.topic);

  final Topic topic;

  @override
  State<_TopicForm> createState() => _TopicFormState();
}

class _TopicFormState extends State<_TopicForm> {
  late final _title = TextEditingController(text: widget.topic.title);
  late DateTime _day = widget.topic.day;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Name the topic');
      return;
    }
    context.read<LearningStore>().topics.save(
      widget.topic
        ..title = title
        ..day = _day,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Topic',
        child: TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
      ),
      Labelled(
        'Cover it on',
        child: DateField(
          value: _day,
          onChanged: (d) => setState(() => _day = d),
        ),
      ),
      SubmitButton(label: 'Save changes', onPressed: _submit),
    ],
  );
}
