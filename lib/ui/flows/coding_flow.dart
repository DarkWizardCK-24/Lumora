import '../ui.dart';
import 'attachment_flow.dart';

/// Logs a coding problem, or edits [problem].
Future<void> showProblemForm(BuildContext context, {CodingProblem? problem}) =>
    showPanel(
      context,
      title: problem == null ? 'Log a problem' : 'Edit problem',
      width: 620,
      child: _ProblemForm(problem),
    );

class _ProblemForm extends StatefulWidget {
  const _ProblemForm(this.problem);

  final CodingProblem? problem;

  @override
  State<_ProblemForm> createState() => _ProblemFormState();
}

class _ProblemFormState extends State<_ProblemForm> {
  late final _title = TextEditingController(text: widget.problem?.title);
  late final _platform = TextEditingController(text: widget.problem?.platform);
  late final _approach = TextEditingController(text: widget.problem?.approach);
  late final _code = TextEditingController(text: widget.problem?.code);
  late Difficulty _difficulty = widget.problem?.difficulty ?? Difficulty.easy;
  late SolveResult _result = widget.problem?.result ?? SolveResult.solved;
  late int _minutes = widget.problem?.minutes ?? 25;
  late String _language = widget.problem?.language ?? 'Python';
  late bool _revise = widget.problem == null
      ? true
      : widget.problem!.nextReview != null;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _platform, _approach, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Name the problem');
      return;
    }
    final problem =
        widget.problem ?? CodingProblem(title: title, date: Clock.today());
    context.read<LearningStore>().problems.save(
      problem
        ..title = title
        ..platform = _platform.text.trim()
        ..difficulty = _difficulty
        ..result = _result
        ..minutes = _minutes
        ..approach = _approach.text.trim()
        ..code = _code.text
        ..language = _language
        ..nextReview = _revise
            ? problem.nextReview ?? Clock.today().plusDays(problemIntervals[0])
            : null,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Labelled(
              'Problem',
              child: TextField(
                controller: _title,
                autofocus: widget.problem == null,
                decoration: InputDecoration(
                  hintText: 'Two Sum',
                  errorText: _error,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Labelled(
              'Platform',
              child: TextField(
                controller: _platform,
                decoration: const InputDecoration(hintText: 'Optional'),
              ),
            ),
          ),
        ],
      ),
      Labelled(
        'Difficulty',
        child: ChoiceChips(
          values: Difficulty.values,
          selected: _difficulty,
          label: (d) => d.label,
          onSelected: (d) => setState(() => _difficulty = d),
        ),
      ),
      Labelled(
        'Result',
        child: ChoiceChips(
          values: SolveResult.values,
          selected: _result,
          label: (r) => r.label,
          onSelected: (r) => setState(() => _result = r),
        ),
      ),
      Labelled(
        'Time taken',
        child: DurationField(
          minutes: _minutes,
          onChanged: (m) => setState(() => _minutes = m),
        ),
      ),
      Labelled(
        'Approach',
        child: TextField(
          controller: _approach,
          minLines: 2,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'How did you solve it?'),
        ),
      ),
      Labelled(
        'Language',
        child: LanguageField(value: _language, onChanged: (v) => _language = v),
      ),
      Labelled('Code', child: CodeInput(controller: _code)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _revise,
        onChanged: (v) => setState(() => _revise = v),
        title: const Text('Add to the revision queue'),
      ),
      SubmitButton(label: 'Save problem', onPressed: _submit),
    ],
  );
}
