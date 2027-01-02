import '../ui.dart';
import 'topic_flow.dart';

/// Sets a new learning target with its topics, or edits [target].
Future<void> showTargetForm(BuildContext context, {Target? target}) =>
    showPanel(
      context,
      title: target == null ? 'Set a target' : 'Edit target',
      width: 540,
      child: _TargetForm(target: target),
    );

class _TargetForm extends StatefulWidget {
  const _TargetForm({this.target});

  final Target? target;

  @override
  State<_TargetForm> createState() => _TargetFormState();
}

class _TargetFormState extends State<_TargetForm> {
  static const _spans = {
    '1 week': 7,
    '2 weeks': 14,
    '1 month': 30,
    '3 months': 90,
  };

  late final _title = TextEditingController(text: widget.target?.title);
  late final _why = TextEditingController(text: widget.target?.why);
  final _topics = TextEditingController();
  late DateTime _start = widget.target?.start ?? Clock.today();
  late DateTime _due = widget.target?.due ?? Clock.today().plusDays(30);
  late int _perDay = widget.target?.topicsPerDay ?? 1;
  late int _hours = widget.target?.goalHours ?? 0;
  late int _color =
      widget.target?.colorIndex ??
      context.read<LearningStore>().targets.length % labelColors.length;
  late bool _more = widget.target != null;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _why, _topics]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime get _firstDay =>
      _start.isAfter(Clock.today()) ? _start : Clock.today();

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
        ..topicsPerDay = _perDay
        ..colorIndex = _color,
    );
    if (existing == null) {
      await store.addTopics(target, topicLines(_topics.text));
      nav.open(AppSection.targets, target.id);
    } else if (store
        .topicsOf(target)
        .any((t) => !t.isDone && t.day.isAfter(_due))) {
      // An earlier finish date pulls the open topics in.
      await store.replanTopics(target);
    }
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
      Labelled(
        'Finish by',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DateField(
              value: _due,
              first: _start,
              onChanged: (d) => setState(() => _due = d),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(key: label, value: days) in _spans.entries)
                  ChoiceChip(
                    label: Text(label),
                    selected: _due.isSameDay(_firstDay.plusDays(days)),
                    onSelected: (_) =>
                        setState(() => _due = _firstDay.plusDays(days)),
                  ),
              ],
            ),
          ],
        ),
      ),
      if (widget.target == null)
        TopicPlanFields(
          controller: _topics,
          perDay: _perDay,
          first: _firstDay,
          due: _due,
          onChanged: () => setState(() {}),
          onPerDay: (n) => setState(() => _perDay = n),
        ),
      if (!_more)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _more = true),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('More options'),
          ),
        )
      else
        ..._options(context),
      SubmitButton(
        label: widget.target == null ? 'Set target' : 'Save changes',
        onPressed: _submit,
      ),
    ],
  );

  List<Widget> _options(BuildContext context) => [
    Labelled(
      'Start',
      child: DateField(
        value: _start,
        onChanged: (d) => setState(() {
          _start = d;
          if (_due.isBefore(d)) _due = d.plusDays(30);
        }),
      ),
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
  ];
}
