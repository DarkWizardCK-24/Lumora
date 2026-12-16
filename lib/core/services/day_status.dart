import 'package:flutter/material.dart';
import '../models/enums.dart';
import '../models/goal.dart';
import '../utils/date_format.dart';
import 'snapshot.dart';

/// How a calendar day went.
enum DayStatus { none, upcoming, partial, done, missed, logged }

/// Colours shared by the calendar cells, the legend and the day panel.
class DayColors {
  static const done = Color(0xFF059669);
  static const partial = Color(0xFFF59E0B);
  static const missed = Color(0xFFDC2626);
  static const upcoming = Color(0xFF4F46E5);
  static const logged = Color(0xFF4169E1);
}

Color dayStatusColor(DayStatus s) => switch (s) {
      DayStatus.done => DayColors.done,
      DayStatus.partial => DayColors.partial,
      DayStatus.missed => DayColors.missed,
      DayStatus.upcoming => DayColors.upcoming,
      DayStatus.logged => DayColors.logged,
      DayStatus.none => Colors.transparent,
    };

String dayStatusLabel(DayStatus s) => switch (s) {
      DayStatus.done => 'All done',
      DayStatus.partial => 'Partly done',
      DayStatus.missed => 'Missed',
      DayStatus.upcoming => 'Booked',
      DayStatus.logged => 'Studied',
      DayStatus.none => '',
    };

/// Booked learnings decide the colour. A day with nothing booked counts as "studied" if time was logged.
DayStatus dayStatus(Snapshot s, DateTime day) {
  final d = dayOnly(day);
  final next = d.add(const Duration(days: 1));
  // Activities and milestones put on the day both count; ticking them all makes the day done.
  final booked = <bool>[
    for (final a in s.activities)
      if (!a.start.isBefore(d) && a.start.isBefore(next) && a.status != 'skipped') a.done,
    for (final m in s.milestones)
      if (m.dueDate != null && dayOnly(m.dueDate!) == d && s.goals.any((g) => g.id == m.goalId && !g.archived)) m.done,
  ];
  if (booked.isEmpty) {
    return s.minutesOn(d) >= s.minQualifyingMinutes ? DayStatus.logged : DayStatus.none;
  }
  final done = booked.where((x) => x).length;
  if (done == booked.length) return DayStatus.done;
  if (done > 0) return DayStatus.partial;
  return d.isBefore(s.today) ? DayStatus.missed : DayStatus.upcoming;
}

const _goalPalette = [
  Color(0xFF4F46E5), Color(0xFF0EA5E9), Color(0xFF0D9488), Color(0xFFF97316), Color(0xFFDB2777), Color(0xFF7C3AED),
];

/// A stable colour for each target.
Color goalColor(Snapshot s, Goal g) {
  final i = s.goals.indexWhere((x) => x.id == g.id);
  return _goalPalette[(i < 0 ? 0 : i) % _goalPalette.length];
}

/// Targets that are running on [day]: from the day they were added to the day they are due.
List<Goal> goalsRunningOn(Snapshot s, DateTime day) {
  final d = dayOnly(day);
  return [
    for (final g in s.goals)
      if (!g.archived && g.status != GoalStatus.completed && g.status != GoalStatus.archived && g.deadline != null)
        if (!d.isBefore(dayOnly(g.startDate)) && !d.isAfter(dayOnly(g.deadline!))) g
  ];
}

bool isDeadlineDay(Snapshot s, DateTime day) =>
    s.goals.any((g) => !g.archived && g.status != GoalStatus.completed && g.deadline != null && dayOnly(g.deadline!) == dayOnly(day));
