import '../ui.dart';

/// Sets a new learning target, or edits [target].
Future<void> showTargetForm(BuildContext context, {Target? target}) =>
    showPanel(
      context,
      title: target == null ? 'Set a target' : 'Edit target',
      child: _TargetForm(target: target),
    );

class _TargetForm extends StatefulWidget {
  const _TargetForm({this.target});

  final Target? target;

  @override
  State<_TargetForm> createState() => _TargetFormState();
}

class _TargetFormState extends State<_TargetForm> {
  late final _title = TextEditingController(text: widget.target?.title);
  late final _why = TextEditingController(text: widget.target?.why);
  late DateTime _start = widget.target?.start ?? Clock.today();
  late DateTime _due = widget.target?.due ?? Clock.today().plusDays(30);
  late int _hours = widget.target?.goalHours ?? 0;
  late int _color =
      widget.target?.colorIndex ??
      context.read<LearningStore>().targets.length % labelColors.length;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _why.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Name what you want to learn');
      return;
    }
    final store = context.read<LearningStore>();
    final nav = context.read<NavProvider>();
    final existing = widget.target;
    final target = existing ?? Target(title: title, start: _start, due: _due);
    Navigator.pop(context);
    await store.targets.save(
      target
        ..title = title
        ..why = _why.text.trim()
        ..start = _start
        ..due = _due
        ..goalHours = _hours
        ..colorIndex = _color,
    );
    if (existing == null) nav.open(AppSection.targets, target.id);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'What do you want to learn?',
        child: TextField(
          controller: _title,
          autofocus: widget.target == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Finish Python basics',
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: Labelled(
              'Start',
              child: DateField(
                value: _start,
                onChanged: (d) => setState(() {
                  _start = d;
                  if (_due.isBefore(d)) _due = d.plusDays(30);
                }),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Labelled(
              'Finish by',
              child: DateField(
                value: _due,
                first: _start,
                onChanged: (d) => setState(() => _due = d),
              ),
            ),
          ),
        ],
      ),
      Labelled(
        _hours == 0 ? 'Study hours: not counted' : 'Study hours: $_hours',
        child: Slider(
          value: _hours.toDouble().clamp(0, 200),
          max: 200,
          divisions: 40,
          label: '$_hours',
          onChanged: (v) => setState(() => _hours = v.round()),
        ),
      ),
      Labelled(
        'Why does it matter?',
        child: TextField(
          controller: _why,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
      ),
      Labelled(
        'Colour',
        child: ColorField(
          index: _color,
          onChanged: (i) => setState(() => _color = i),
        ),
      ),
      SubmitButton(
        label: widget.target == null ? 'Set target' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}

/// Adds a milestone to [target], or edits [milestone].
Future<void> showMilestoneForm(
  BuildContext context,
  Target target, {
  Milestone? milestone,
}) => showPanel(
  context,
  title: milestone == null ? 'Add a milestone' : 'Edit milestone',
  child: _MilestoneForm(target, milestone),
);

class _MilestoneForm extends StatefulWidget {
  const _MilestoneForm(this.target, this.milestone);

  final Target target;
  final Milestone? milestone;

  @override
  State<_MilestoneForm> createState() => _MilestoneFormState();
}

class _MilestoneFormState extends State<_MilestoneForm> {
  late final _title = TextEditingController(text: widget.milestone?.title);
  late DateTime _due = widget.milestone?.due ?? widget.target.due;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Name the milestone');
      return;
    }
    final milestone =
        widget.milestone ??
        Milestone(targetId: widget.target.id, title: title, due: _due);
    context.read<LearningStore>().milestones.save(
      milestone
        ..title = title
        ..due = _due,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Milestone',
        child: TextField(
          controller: _title,
          autofocus: widget.milestone == null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Functions and modules',
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      Labelled(
        'Reach it by',
        child: DateField(
          value: _due,
          onChanged: (d) => setState(() => _due = d),
        ),
      ),
      SubmitButton(
        label: widget.milestone == null ? 'Add milestone' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );
}
