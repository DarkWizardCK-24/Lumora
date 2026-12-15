import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/activity.dart';
import '../../core/models/enums.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/pickers.dart';
import '../widgets/form_dialog.dart';

/// Repeat choices when booking: every option lists the days it covers.
const _repeatOptions = {
  'once': 'Just once',
  'daily': 'Every day for 1 week',
  'weekdays': 'Weekdays for 4 weeks',
  'weekly': 'Same day every week for 8 weeks',
};

List<DateTime> _repeatDates(DateTime start, String repeat) {
  final dates = <DateTime>[];
  switch (repeat) {
    case 'daily':
      for (var i = 0; i < 7; i++) {
        dates.add(DateTime(start.year, start.month, start.day + i, start.hour, start.minute));
      }
    case 'weekdays':
      for (var i = 0; i < 28; i++) {
        final d = DateTime(start.year, start.month, start.day + i, start.hour, start.minute);
        if (d.weekday <= 5) dates.add(d);
      }
    case 'weekly':
      for (var i = 0; i < 8; i++) {
        dates.add(DateTime(start.year, start.month, start.day + 7 * i, start.hour, start.minute));
      }
    default:
      dates.add(start);
  }
  return dates;
}

/// Book (or edit) a learning slot: what, when, how long, and which target it serves.
Future<void> editActivity(BuildContext context, WidgetRef ref, Snapshot s, {Activity? activity, DateTime? day}) async {
  final base = day ?? DateTime.now();
  final v = await showForm(context,
      title: activity == null ? 'Book a learning' : 'Edit learning',
      submitLabel: activity == null ? 'Book' : 'Save',
      fields: [
        const FText('title', 'What will you learn?', required: true, hint: 'e.g. Python loops'),
        const FDateTime('start', 'When'),
        const FNumber('minutes', 'How long', required: true, suffix: 'minutes'),
        FChoice('goalId', 'For which target? (optional)', goalOptions(s), allowNone: true),
        if (activity == null) const FChoice('repeat', 'Repeat', _repeatOptions),
        const FText('notes', 'Notes (optional)', multiline: true),
      ],
      initial: {
        'title': activity?.title,
        'start': activity?.start ?? DateTime(base.year, base.month, base.day, s.studyHour),
        'minutes': activity?.plannedMinutes ?? 45,
        'goalId': activity?.goalId,
        'repeat': 'once',
        'notes': activity?.notes,
      });
  if (v == null) return;
  final start = (v['start'] as DateTime?) ?? DateTime(base.year, base.month, base.day, s.studyHour);
  final mins = ((v['minutes'] as int?) ?? 30).clamp(5, 600);
  final repo = ref.read(repoProvider);
  final dates = activity == null ? _repeatDates(start, (v['repeat'] as String?) ?? 'once') : [start];
  for (final d in dates) {
    final a = (activity != null && d == start)
        ? activity
        : Activity(title: v['title'] as String, plannedStart: d.millisecondsSinceEpoch, plannedEnd: d.millisecondsSinceEpoch);
    a
      ..title = v['title'] as String
      ..kind = activity?.kind ?? ActivityKind.study
      ..goalId = v['goalId'] as String?
      ..plannedStart = d.millisecondsSinceEpoch
      ..plannedMinutes = mins
      ..plannedEnd = d.add(Duration(minutes: mins)).millisecondsSinceEpoch
      ..notes = (v['notes'] as String?) ?? '';
    await repo.saveActivity(a);
  }
}
