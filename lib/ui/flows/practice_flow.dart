import '../ui.dart';

/// Adds practice that repeats inside [target], or edits [goal].
Future<void> showPracticeForm(
  BuildContext context,
  Target target, {
  DailyGoal? goal,
}) => showPanel(
  context,
  title: goal == null ? 'Add daily practice' : 'Edit daily practice',
  child: _PracticeForm(target, goal),
);

class _PracticeForm extends StatefulWidget {
  const _PracticeForm(this.target, this.goal);

  final Target target;
  final DailyGoal? goal;

  @override
  State<_PracticeForm> createState() => _PracticeFormState();
}

class _PracticeFormState extends State<_PracticeForm> {
  late final _title = TextEditingController(text: widget.goal?.title);
  late final Set<int> _weekdays = {
    ...widget.goal?.weekdays ?? [1, 2, 3, 4, 5, 6, 7],
  };
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty || _weekdays.isEmpty) {
      setState(
        () => _error = title.isEmpty
            ? 'Write what you practise'
            : 'Pick at least one weekday',
      );
      return;
    }
    final store = context.read<LearningStore>();
    final goal =
        widget.goal ??
        DailyGoal(
          targetId: widget.target.id,
          title: title,
          from: store.firstTopicDay(widget.target),
        );
    store.dailyGoals.save(
      goal
        ..title = title
        ..weekdays = (_weekdays.toList()..sort()),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'What do you repeat?',
        child: TextField(
          controller: _title,
          autofocus: widget.goal == null,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: 'Solve 2 problems',
            errorText: _error,
          ),
        ),
      ),
      Labelled(
        'On these days, until ${Fmt.day(widget.target.due)}',
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                label: Text(
                  Fmt.weekday(Clock.today().startOfWeek.plusDays(d - 1)),
                ),
                selected: _weekdays.contains(d),
                onSelected: (on) =>
                    setState(() => on ? _weekdays.add(d) : _weekdays.remove(d)),
              ),
          ],
        ),
      ),
      SubmitButton(
        label: widget.goal == null ? 'Add practice' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}
