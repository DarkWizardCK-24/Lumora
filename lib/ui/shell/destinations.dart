import '../ui.dart';

typedef Destination = ({AppSection section, String label, IconData icon});

/// Every section of the app, in menu order.
const List<Destination> destinations = [
  (section: AppSection.today, label: 'Today', icon: Icons.wb_sunny_rounded),
  (
    section: AppSection.calendar,
    label: 'Calendar',
    icon: Icons.calendar_month_rounded,
  ),
  (section: AppSection.tasks, label: 'Tasks', icon: Icons.task_alt_rounded),
  (section: AppSection.targets, label: 'Targets', icon: Icons.flag_rounded),
  (
    section: AppSection.notes,
    label: 'Notes',
    icon: Icons.sticky_note_2_rounded,
  ),
  (
    section: AppSection.flashcards,
    label: 'Flashcards',
    icon: Icons.style_rounded,
  ),
  (section: AppSection.coding, label: 'Coding', icon: Icons.code_rounded),
  (
    section: AppSection.progress,
    label: 'Progress',
    icon: Icons.insights_rounded,
  ),
  (
    section: AppSection.settings,
    label: 'Settings',
    icon: Icons.settings_rounded,
  ),
  (section: AppSection.more, label: 'More', icon: Icons.grid_view_rounded),
];

Destination destinationOf(AppSection section) =>
    destinations.firstWhere((d) => d.section == section);
