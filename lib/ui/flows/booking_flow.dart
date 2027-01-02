import '../ui.dart';

/// Books a new learning block, or edits [booking].
Future<void> showBookingForm(
  BuildContext context, {
  Booking? booking,
  DateTime? day,
  String? targetId,
  String? title,
}) => showPanel(
  context,
  title: booking == null ? 'Book learning' : 'Edit booking',
  child: _BookingForm(
    booking: booking,
    day: day,
    targetId: targetId,
    title: title,
  ),
);

class _BookingForm extends StatefulWidget {
  const _BookingForm({this.booking, this.day, this.targetId, this.title});

  final Booking? booking;
  final DateTime? day;
  final String? targetId;
  final String? title;

  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  late final _title = TextEditingController(
    text: widget.booking?.title ?? widget.title,
  );
  late DateTime _date = widget.booking?.date ?? widget.day ?? Clock.today();
  late int _start = widget.booking?.startMinute ?? _suggestedStart();
  late int _duration = widget.booking?.duration ?? 45;
  late String? _targetId = widget.booking?.targetId ?? widget.targetId;
  Repeat _repeat = Repeat.none;
  late DateTime _until = _date;
  String? _error;

  /// The end of the last booking that day, or the next half hour.
  int _suggestedStart() {
    final booked = context.read<LearningStore>().bookingsOn(_date);
    if (booked.isNotEmpty) {
      final last = booked.last;
      final end = last.startMinute + last.duration;
      if (end < 23 * 60) return end;
    }
    if (!_date.isSameDay(Clock.today())) return 18 * 60;
    final now = Clock.now();
    return (((now.hour * 60 + now.minute) ~/ 30 + 1) * 30).clamp(0, 23 * 60);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _setRepeat(Repeat repeat) => setState(() {
    _repeat = repeat;
    _until = _date.plusDays(repeat.defaultSpan);
  });

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Say what you will learn');
      return;
    }
    final store = context.read<LearningStore>();
    final existing = widget.booking;
    Navigator.pop(context);
    if (existing != null) {
      await store.bookings.save(
        existing
          ..title = title
          ..date = _date
          ..startMinute = _start
          ..duration = _duration
          ..targetId = _targetId,
      );
      return;
    }
    await store.book(
      Booking(
        title: title,
        date: _date,
        startMinute: _start,
        duration: _duration,
        targetId: _targetId,
      ),
      _repeat,
      _until,
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = repeatDates(_repeat, _date, _until).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Labelled(
          'What will you learn?',
          child: TextField(
            controller: _title,
            autofocus: widget.booking == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Python functions, chapter 4...',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Labelled(
                'Day',
                child: DateField(
                  value: _date,
                  onChanged: (d) => setState(() {
                    _date = d;
                    _until = d.plusDays(_repeat.defaultSpan);
                  }),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Labelled(
                'Start',
                child: TimeField(
                  minutes: _start,
                  onChanged: (m) => setState(() => _start = m),
                ),
              ),
            ),
          ],
        ),
        Labelled(
          'How long?',
          child: DurationField(
            minutes: _duration,
            onChanged: (m) => setState(() => _duration = m),
          ),
        ),
        Labelled(
          'For which target?',
          child: TargetField(
            value: _targetId,
            onChanged: (id) => setState(() => _targetId = id),
          ),
        ),
        if (widget.booking == null)
          Labelled(
            'Repeat',
            child: ChoiceChips(
              values: Repeat.values,
              selected: _repeat,
              label: (r) => r.label,
              onSelected: _setRepeat,
            ),
          ),
        if (_repeat != Repeat.none)
          Labelled(
            'Until ($count booking${count == 1 ? '' : 's'})',
            child: DateField(
              value: _until,
              first: _date,
              onChanged: (d) => setState(() => _until = d),
            ),
          ),
        SubmitButton(
          label: widget.booking != null
              ? 'Save changes'
              : count > 1
              ? 'Book $count sessions'
              : 'Book learning',
          onPressed: count == 0 ? null : _submit,
        ),
      ],
    );
  }
}

/// Adds study time that was not booked.
Future<void> showStudyLogForm(BuildContext context, {DateTime? day}) =>
    showPanel(
      context,
      title: 'Log study time',
      child: _StudyLogForm(day ?? Clock.today()),
    );

class _StudyLogForm extends StatefulWidget {
  const _StudyLogForm(this.day);

  final DateTime day;

  @override
  State<_StudyLogForm> createState() => _StudyLogFormState();
}

class _StudyLogFormState extends State<_StudyLogForm> {
  final _title = TextEditingController();
  int _minutes = 25;
  String? _targetId;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    context.read<LearningStore>().studyLogs.save(
      StudyLog(
        title: title.isEmpty ? 'Extra study' : title,
        date: widget.day,
        minutes: _minutes,
        targetId: _targetId,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'What did you study on ${Fmt.day(widget.day)}?',
        child: TextField(
          controller: _title,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Optional'),
        ),
      ),
      Labelled(
        'How long?',
        child: DurationField(
          minutes: _minutes,
          onChanged: (m) => setState(() => _minutes = m),
        ),
      ),
      Labelled(
        'For which target?',
        child: TargetField(value: _targetId, onChanged: (id) => _targetId = id),
      ),
      SubmitButton(label: 'Log time', onPressed: _submit),
    ],
  );
}
