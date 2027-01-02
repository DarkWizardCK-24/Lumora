import '../ui.dart';

/// Adds a task, or edits [task] with its sub-steps.
Future<void> showTaskForm(BuildContext context, {Task? task, DateTime? due}) =>
    showPanel(
      context,
      title: task == null ? 'New task' : 'Edit task',
      child: _TaskForm(task: task, due: due),
    );

class _TaskForm extends StatefulWidget {
  const _TaskForm({this.task, this.due});

  final Task? task;
  final DateTime? due;

  @override
  State<_TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<_TaskForm> {
  late final _title = TextEditingController(text: widget.task?.title);
  late final _details = TextEditingController(text: widget.task?.details);
  late DateTime? _due = widget.task?.due ?? widget.due;
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.medium;
  late String? _targetId = widget.task?.targetId;

  /// A copy, so closing the form without saving changes nothing.
  late final _steps = [
    for (final s in widget.task?.checklist ?? const <CheckItem>[])
      CheckItem(id: s.id, text: s.text, done: s.done),
  ];
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Give the task a name');
      return;
    }
    context.read<LearningStore>().tasks.save(
      Task(
        id: widget.task?.id,
        title: title,
        details: _details.text.trim(),
        due: _due,
        priority: _priority,
        targetId: _targetId,
        doneAt: widget.task?.doneAt,
        checklist: _steps,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Task',
        child: TextField(
          controller: _title,
          autofocus: widget.task == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Finish exercise 3',
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      Labelled(
        'Due',
        child: DateField(
          value: _due,
          onChanged: (d) => setState(() => _due = d),
          onClear: () => setState(() => _due = null),
        ),
      ),
      Labelled(
        'Priority',
        child: ChoiceChips(
          values: TaskPriority.values,
          selected: _priority,
          label: (p) => p.label,
          onSelected: (p) => setState(() => _priority = p),
        ),
      ),
      Labelled(
        'For which target?',
        child: TargetField(value: _targetId, onChanged: (id) => _targetId = id),
      ),
      Labelled(
        'Details',
        child: TextField(
          controller: _details,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
      ),
      Labelled(
        'Steps',
        child: ChecklistEditor(items: _steps, onChanged: () {}),
      ),
      SubmitButton(
        label: widget.task == null ? 'Add task' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}
