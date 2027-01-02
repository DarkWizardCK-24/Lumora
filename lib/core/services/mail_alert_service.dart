import '../models/models.dart';
import '../providers/learning_store.dart';
import '../utils/dates.dart';
import 'daily_goal_service.dart';
import 'day_service.dart';
import 'target_service.dart';
import 'task_service.dart';
import 'topic_service.dart';

/// One reason to write a mail. [key] makes sure it is sent only once.
typedef AlertSection = ({String key, String title, List<String> lines});

/// A mail, in plain text and as a simple HTML page.
class MailMessage {
  const MailMessage({required this.subject, required this.sections});

  /// Several alerts that are due together become one mail.
  factory MailMessage.from(List<AlertSection> sections) => MailMessage(
    subject: sections.length == 1
        ? 'Lumora: ${sections.single.title}'
        : 'Lumora: ${sections.first.title} (+${sections.length - 1} more)',
    sections: sections,
  );

  final String subject;
  final List<AlertSection> sections;

  String get text => [
    for (final s in sections)
      [s.title, for (final line in s.lines) '- $line'].join('\n'),
    'Sent by Lumora on your own device.',
  ].join('\n\n');

  String get html =>
      '<div style="background:#ffffff;padding:24px;'
      'font-family:Segoe UI,Roboto,Helvetica,Arial,sans-serif;color:#1e1b3a">'
      '<div style="max-width:520px;margin:0 auto">'
      '<div style="background:#4338ca;color:#ffffff;border-radius:16px;'
      'padding:18px 22px;font-size:20px;font-weight:600">Lumora</div>'
      '${sections.map(_sectionHtml).join()}'
      '<p style="color:#5d6078;font-size:12px;text-align:center">'
      'Sent by Lumora on your own device. Change your alerts in Settings.</p>'
      '</div></div>';

  static String _sectionHtml(AlertSection s) =>
      '<div style="background:#ffffff;border:1px solid #e6e8f2;'
      'border-radius:16px;padding:16px 22px;margin:12px 0">'
      '<div style="font-size:16px;font-weight:600;color:#4338ca">'
      '${_escape(s.title)}</div>'
      '${s.lines.map((l) => '<p style="margin:8px 0;font-size:14px">${_escape(l)}</p>').join()}'
      '</div>';

  static String _escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

extension MailAlertService on LearningStore {
  /// The alerts to send at [now], without those that were already sent.
  List<AlertSection> dueAlerts(DateTime now) {
    final mail = settings.mail;
    final today = DateTime(now.year, now.month, now.day);
    final minute = now.hour * 60 + now.minute;
    final times = [...settings.reminderTimes]..sort();
    final morning = minute >= times.first, evening = minute >= times.last;
    final day = today.dayKey, week = today.startOfWeek.dayKey;
    final ticks = ticksOn(today);
    // The last day of the week to sum up. If Lumora was closed on Sunday
    // evening, the summary follows until Wednesday.
    final sunday = today.weekday == DateTime.sunday
        ? (evening ? today : null)
        : today.weekday <= DateTime.wednesday
        ? today.startOfWeek.plusDays(-1)
        : null;

    final sections = <AlertSection>[
      if (_wants(MailAlert.targetDone))
        for (final t in targets.all)
          if (_isNews(t.doneAt, today))
            (
              key: 'targetDone-${t.id}',
              title: 'You finished ${t.title}',
              lines: [
                'You studied ${Fmt.minutes(minutesFor(t))} for it. Well done!',
              ],
            ),
      if (_wants(MailAlert.topicDone))
        for (final t in topics.all)
          if (_isNews(t.doneAt, today))
            (
              key: 'topicDone-${t.id}',
              title: 'Topic covered: ${t.title}',
              lines: [
                if (targets[t.targetId] case final target?)
                  '${target.title} is now at '
                      '${(progressOf(target) * 100).round()}%.',
              ],
            ),
      if (_wants(MailAlert.dayDone) &&
          ticks.total > 0 &&
          ticks.done == ticks.total)
        (
          key: 'dayDone-$day',
          title: 'Everything for today is done',
          lines: [
            '${ticks.total} of ${ticks.total} ticked, '
                '${Fmt.minutes(minutesOn(today))} studied.',
            'Streak: ${_days(currentStreak)}.',
          ],
        ),
      if (_wants(MailAlert.morningPlan) && morning && !evening)
        if (_openItems(today) case final open when open.isNotEmpty)
          (key: 'morning-$day', title: 'Your plan for today', lines: open),
      if (_wants(MailAlert.eveningCheck) && evening)
        if (_openItems(today) case final open when open.isNotEmpty)
          (key: 'evening-$day', title: 'Still open today', lines: open),
      if (_wants(MailAlert.dueSoon) && morning) ..._deadlines(today),
      if (_wants(MailAlert.runningLate) && morning)
        for (final t in activeTargets)
          if (forecastOf(t) case final f
              when f.health == TargetHealth.atRisk ||
                  f.health == TargetHealth.overdue)
            (
              key: 'late-${t.id}-$week',
              title: '${t.title}: ${f.health.label.toLowerCase()}',
              lines: [
                '${(f.progress * 100).round()}% done, '
                    'due ${Fmt.dayYear(t.due)}.',
                if (f.health == TargetHealth.atRisk && f.finish != null)
                  'At this pace you finish around ${Fmt.dayYear(f.finish!)}.',
              ],
            ),
      if (_wants(MailAlert.weekly) && sunday != null)
        (
          key: 'weekly-${sunday.startOfWeek.dayKey}',
          title: 'Your week in Lumora',
          lines: [
            '${Fmt.minutes(minutesInWeek(sunday))} studied.',
            'Streak: ${_days(currentStreak)}.',
            for (final t in activeTargets.take(5))
              '${t.title}: ${(progressOf(t) * 100).round()}%, '
                  '${forecastOf(t).health.label.toLowerCase()}',
          ],
        ),
    ];
    return [
      for (final s in sections)
        if (!mail.sent.containsKey(s.key)) s,
    ];
  }

  /// Remembers [sections] as sent and forgets entries older than two months.
  Future<void> markSent(List<AlertSection> sections, DateTime now) =>
      updateSettings((s) {
        final oldest = now.plusDays(-60).dayKey;
        s.mail.sent
          ..removeWhere((_, day) => day.compareTo(oldest) < 0)
          ..addAll({for (final a in sections) a.key: now.dayKey});
      });

  bool _wants(MailAlert alert) => settings.mail.alerts.contains(alert);

  /// Finished in the last days. Allows for the app being closed right after.
  static bool _isNews(DateTime? doneAt, DateTime today) =>
      doneAt != null && !doneAt.isBefore(today.plusDays(-2));

  static String _days(int n) => '$n day${n == 1 ? '' : 's'}';

  List<String> _openItems(DateTime day) => [
    for (final b in bookingsOn(day))
      if (b.status == BookingStatus.planned)
        '${Fmt.timeOfDay(b.startMinute)}  ${b.title} '
            '(${Fmt.minutes(b.duration)})',
    for (final t in topicsToDo(day))
      if (!t.isDone)
        'Topic: ${t.title} (${targets[t.targetId]!.title})'
            '${t.isLate ? ', planned for ${Fmt.day(t.day)}' : ''}',
    for (final g in dailyGoalsOn(day))
      if (!g.isDoneOn(day))
        'Practice: ${g.title} (${targets[g.targetId]!.title})',
    for (final t in tasksOn(day))
      if (!t.isDone)
        'Task: ${t.title}'
            '${t.due!.isBefore(day) ? ', due ${Fmt.day(t.due!)}' : ''}',
  ];

  Iterable<AlertSection> _deadlines(DateTime today) sync* {
    const notice = {3: 'in 3 days', 1: 'tomorrow', 0: 'today'};
    for (final t in activeTargets) {
      final when = notice[today.daysUntil(t.due)];
      if (when == null) continue;
      final open = paceOf(t).open;
      yield (
        key: 'due-${t.id}-${t.due.dayKey}-${today.dayKey}',
        title: '${t.title} is due $when',
        lines: [
          '${(progressOf(t) * 100).round()}% done so far.',
          if (open > 0) '$open topic${open == 1 ? '' : 's'} left to cover.',
        ],
      );
    }
  }
}
