import '../screens/calendar/calendar_screen.dart';
import '../screens/coding/coding_screen.dart';
import '../screens/flashcards/flashcards_screen.dart';
import '../screens/more/more_screen.dart';
import '../screens/notes/notes_screen.dart';
import '../screens/progress/progress_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/targets/targets_screen.dart';
import '../screens/tasks/tasks_screen.dart';
import '../screens/today/today_screen.dart';
import '../ui.dart';
import 'bottom_bar.dart';
import 'reminder_banner.dart';
import 'sidebar.dart';

/// The frame around every section: bottom bar on phones, sidebar elsewhere.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static Widget _screen(AppSection section) => switch (section) {
    AppSection.today => const TodayScreen(),
    AppSection.calendar => const CalendarScreen(),
    AppSection.tasks => const TasksScreen(),
    AppSection.targets => const TargetsScreen(),
    AppSection.notes => const NotesScreen(),
    AppSection.flashcards => const FlashcardsScreen(),
    AppSection.coding => const CodingScreen(),
    AppSection.progress => const ProgressScreen(),
    AppSection.settings => const SettingsScreen(),
    AppSection.more => const MoreScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    final compact = context.isCompact;
    final page = Column(
      children: [
        const ReminderBanner(),
        Expanded(
          child: AnimatedSwitcher(
            duration: Motion.normal(context),
            switchInCurve: Motion.curve,
            child: KeyedSubtree(
              key: ValueKey((nav.section, nav.detailId)),
              child: _screen(nav.section),
            ),
          ),
        ),
      ],
    );
    return PopScope(
      canPop: !nav.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) nav.back();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: !compact,
          child: compact
              ? page
              : Row(
                  children: [
                    Sidebar(wide: context.windowSize == WindowSize.expanded),
                    Expanded(child: page),
                  ],
                ),
        ),
        bottomNavigationBar: compact ? const BottomBar() : null,
      ),
    );
  }
}
