import '../ui.dart';

enum _Mode {
  repeat('Repeats'),
  oneDay('One day'),
  plan('Plan day by day');

  const _Mode(this.label);
  final String label;
}

/// Adds small daily targets inside [target], or edits [goal].
Future<void> showDailyGoalForm(
  BuildContext context,
  Target target, {
  DailyGoal? goal,
}) => showPanel(
  context,
  title: goal == null ? 'Add daily targets' : 'Edit daily target',
  child: _DailyGoalForm(target, goal),
);

class _DailyGoalForm extends StatefulWidget {
  const _DailyGoalForm(this.target, this.goal);

  final Target target;
  final DailyGoal? goal;

  @override
  State<_DailyGoalForm> createState() => _DailyGoalFormState();
}

class _DailyGoalFormState extends State<_DailyGoalForm> {
  late final _title = TextEditingController(text: widget.goal?.title);
  late _Mode _mode = widget.goal?.date == null ? _Mode.repeat : _Mode.oneDay;
  late final Set<int> _weekdays = {
    ...widget.goal?.weekdays ?? [1, 2, 3, 4, 5, 6, 7],
  };
  late DateTime _date = widget.goal?.date ?? _firstDay;
  String? _error;

  /// Today, or the start of a target that has not begun yet.
  DateTime get _firstDay => widget.target.start.isAfter(Clock.today())
      ? widget.target.start
      : Clock.today();

  DateTime get _lastDay =>
      widget.target.due.isBefore(_firstDay) ? _firstDay : widget.target.due;

  List<String> get _lines => [
    for (final line in _title.text.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final lines = _lines;
    if (lines.isEmpty) {
      setState(() => _error = 'Write a small step you can finish in a day');
      return;
    }
    if (_mode == _Mode.repeat && _weekdays.isEmpty) {
      setState(() => _error = 'Pick at least one weekday');
      return;
    }
    final store = context.read<LearningStore>();
    final goal = widget.goal;
    DailyGoal create(String title, [DateTime? date]) => DailyGoal(
      id: goal?.id,
      targetId: widget.target.id,
      title: title,
      from: goal?.from ?? _firstDay,
      date: date,
      weekdays: _weekdays.toList()..sort(),
      // A tick of one kind says nothing about the other.
      doneOn: goal?.repeats == (date == null) ? goal?.doneOn : null,
    );
    store.dailyGoals.saveAll(switch (_mode) {
      _Mode.repeat => [create(lines.join(' '))],
      _Mode.oneDay => [create(lines.join(' '), _date)],
      _Mode.plan => [
        for (final step in spreadOverDays(lines, _firstDay, _lastDay))
          create(step.title, step.day),
      ],
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isPlan = _mode == _Mode.plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Labelled(
          'When?',
          child: ChoiceChips(
            values: [
              for (final m in _Mode.values)
                if (widget.goal == null || m != _Mode.plan) m,
            ],
            selected: _mode,
            label: (m) => m.label,
            onSelected: (m) => setState(() => _mode = m),
          ),
        ),
        Labelled(
          isPlan ? 'Your steps, one per line' : 'Small target',
          child: TextField(
            key: ValueKey(isPlan),
            controller: _title,
            autofocus: widget.goal == null,
            minLines: isPlan ? 5 : 1,
            maxLines: isPlan ? 12 : 1,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: isPlan ? null : (_) => _submit(),
            decoration: InputDecoration(
              hintText: isPlan
                  ? 'Learn variables\nPractise loops\nWrite a function'
                  : 'Solve 2 problems',
              errorText: _error,
            ),
          ),
        ),
        if (_mode == _Mode.repeat)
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
                    onSelected: (on) => setState(
                      () => on ? _weekdays.add(d) : _weekdays.remove(d),
                    ),
                  ),
              ],
            ),
          ),
        if (_mode == _Mode.oneDay)
          Labelled(
            'Day',
            child: DateField(
              value: _date,
              onChanged: (d) => setState(() => _date = d),
            ),
          ),
        if (isPlan)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'Lumora spreads them in this order from '
              '${Fmt.relativeDay(_firstDay).toLowerCase()} to '
              '${Fmt.day(_lastDay)}. You can move each one later.',
              style: context.text.bodySmall,
            ),
          ),
        SubmitButton(
          label: widget.goal != null
              ? 'Save changes'
              : isPlan && _lines.length > 1
              ? 'Plan ${_lines.length} steps'
              : 'Add daily target',
          onPressed: _submit,
        ),
      ],
    );
  }
}
