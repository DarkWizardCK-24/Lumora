import '../../components/topic_tile.dart';
import '../../flows/topic_flow.dart';
import '../../ui.dart';

/// The topics of a target: behind, today, next and covered.
class TopicPlan extends StatefulWidget {
  const TopicPlan({super.key, required this.target});

  final Target target;

  @override
  State<TopicPlan> createState() => _TopicPlanState();
}

class _TopicPlanState extends State<TopicPlan> {
  static const _shownAtFirst = 8;

  final _input = TextEditingController();
  final _focus = FocusNode();
  bool _allNext = false, _showCovered = false;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final titles = topicLines(_input.text);
    _input.clear();
    _focus.requestFocus();
    if (titles.isNotEmpty) {
      context.read<LearningStore>().addTopics(widget.target, titles);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final target = widget.target;
    final today = Clock.today();
    final topics = store.topicsOf(target);
    final covered = topics.where((t) => t.isDone).toList()
      ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));
    final late = topics.where((t) => t.isLate).toList();
    final now = topics
        .where((t) => !t.isDone && t.day.isSameDay(today))
        .toList();
    final next = topics
        .where((t) => !t.isDone && t.day.isAfter(today))
        .toList();
    final canReplan = late.isNotEmpty && !target.due.isBefore(today);
    return TitledCard(
      title: 'Topics',
      count: topics.isEmpty ? null : '${covered.length}/${topics.length}',
      trailing: TextButton.icon(
        onPressed: () => showTopicsForm(context, target),
        icon: const Icon(Icons.playlist_add_rounded, size: 20),
        label: const Text('Add a list'),
      ),
      children: [
        TextField(
          controller: _input,
          focusNode: _focus,
          onSubmitted: (_) => _add(),
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Add a topic and press Enter',
            prefixIcon: const Icon(Icons.add_rounded, size: 20),
            suffixIcon: IconButton(
              tooltip: 'Add topic',
              onPressed: _add,
              icon: const Icon(Icons.keyboard_return_rounded, size: 18),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (topics.isEmpty)
          EmptyState(
            icon: Icons.topic_rounded,
            title: 'Split it into topics',
            message:
                'Cover one or two a day until ${Fmt.day(target.due)}. Each '
                'topic keeps its own notes, code, files and checklist.',
            action: 'Add a list of topics',
            onAction: () => showTopicsForm(context, target),
          ),
        if (canReplan) _Behind(count: late.length, target: target),
        ..._group('Left behind', late),
        ..._group('Today', now),
        ..._group('Next', _allNext ? next : next.take(_shownAtFirst).toList()),
        if (next.length > _shownAtFirst)
          TextButton(
            onPressed: () => setState(() => _allNext = !_allNext),
            child: Text(_allNext ? 'Show fewer' : 'Show all ${next.length}'),
          ),
        if (covered.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(() => _showCovered = !_showCovered),
            icon: Icon(
              _showCovered
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              size: 20,
            ),
            label: Text('Covered (${covered.length})'),
          ),
        if (_showCovered) ..._tiles(covered),
      ],
    );
  }

  List<Widget> _group(String title, List<Topic> topics) => [
    if (topics.isNotEmpty) ...[
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Text(title, style: context.text.labelMedium),
      ),
      ..._tiles(topics),
    ],
  ];

  List<Widget> _tiles(List<Topic> topics) => [
    for (final t in topics) TopicTile(key: ValueKey(t.id), topic: t),
  ];
}

/// Offers to plan the open topics again when some were left behind.
class _Behind extends StatelessWidget {
  const _Behind({required this.count, required this.target});

  final int count;
  final Target target;

  @override
  Widget build(BuildContext context) {
    final tone = context.colors.highlight;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count topic${count == 1 ? '' : 's'} left behind.',
              style: context.text.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () async {
              await context.read<LearningStore>().replanTopics(target);
              if (context.mounted) {
                context.showMessage('Open topics are planned from today.');
              }
            },
            child: const Text('Plan again'),
          ),
        ],
      ),
    );
  }
}
