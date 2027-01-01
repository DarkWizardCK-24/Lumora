import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/colors/app_colors.dart';
import '../../core/utils/responsive.dart';
import 'lumora_logo.dart';
import 'new_action_scope.dart';

class NavItem {
  const NavItem(this.path, this.label, this.icon, this.selectedIcon);
  final String path, label;
  final IconData icon, selectedIcon;
}

/// Main menu — five items, nothing else. Everything is planned from the calendar.
/// Other tools (timer, flashcards, coding, progress) live under "More tools".
const navItems = <NavItem>[
  NavItem('/', 'Today', Icons.today_outlined, Icons.today_rounded),
  NavItem('/calendar', 'Calendar', Icons.calendar_month_outlined, Icons.calendar_month_rounded),
  NavItem('/goals', 'Targets', Icons.flag_outlined, Icons.flag_rounded),
  NavItem('/notes', 'Notes', Icons.sticky_note_2_outlined, Icons.sticky_note_2_rounded),
  NavItem('/settings', 'Settings', Icons.settings_outlined, Icons.settings_rounded),
];

/// Pages that are not in the main menu; reached from "More tools" on Today.
const extraItems = <NavItem>[
  NavItem('/sessions', 'Study timer', Icons.timer_outlined, Icons.timer_rounded),
  NavItem('/flashcards', 'Flashcards', Icons.style_outlined, Icons.style_rounded),
  NavItem('/coding', 'Coding Practice', Icons.code_outlined, Icons.code_rounded),
  NavItem('/analytics', 'Progress', Icons.insights_outlined, Icons.insights_rounded),
];

/// Titles for pages that are not in the main menu.
const _subPageTitles = <String, String>{
  '/milestones': 'Milestones',
  '/analysis': 'Goal Forecasts',
  '/insights': 'Study Insights',
  '/review': 'Weekly Review',
  '/more': 'More tools',
};

const _mobileTabs = navItems;

/// Where the mobile back arrow goes for pages opened with `go` (no history).
String _parentOf(String loc) {
  if (loc.startsWith('/goals/') || loc == '/milestones') return '/goals';
  if (loc.startsWith('/flashcards/')) return '/flashcards';
  if (const ['/analysis', '/insights', '/review'].contains(loc)) return '/analytics';
  return '/more';
}

String _titleFor(String loc) {
  for (final e in _subPageTitles.entries) {
    if (loc.startsWith(e.key)) return e.value;
  }
  for (final n in navItems) {
    if (n.path == '/' ? loc == '/' : loc.startsWith(n.path)) return n.label;
  }
  return 'Lumora';
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    final layout = Responsive.ctx(context);
    return Shortcuts(
      shortcuts: const {SingleActivator(LogicalKeyboardKey.keyN, control: true): _NewIntent()},
      child: Actions(
        actions: {
          _NewIntent: CallbackAction<_NewIntent>(onInvoke: (_) {
            pageNewAction.value?.call();
            return null;
          }),
        },
        child: Focus(
          autofocus: true,
          child: layout == Layout.compact ? _mobile(context, loc) : _desktop(context, loc, layout),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- mobile ---
  Widget _mobile(BuildContext context, String loc) {
    final idx = () {
      for (var i = 0; i < _mobileTabs.length; i++) {
        final p = _mobileTabs[i].path;
        if (p == '/' ? loc == '/' : loc.startsWith(p)) return i;
      }
      return 0;
    }();
    final onRoot = _mobileTabs.any((t) => t.path == loc);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
        titleSpacing: onRoot ? 16 : 0,
        automaticallyImplyLeading: false,
        leading: !onRoot
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.canPop() ? context.pop() : context.go(_parentOf(loc)),
              )
            : null,
        title: Row(children: [
          if (onRoot) ...[const LumoraLogo(size: 30), const SizedBox(width: 10)],
          Flexible(
            child: Text(onRoot && loc == '/' ? 'Lumora' : _titleFor(loc),
                overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(_mobileTabs[i].path),
        destinations: [
          for (final t in _mobileTabs)
            NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ desktop ---
  Widget _desktop(BuildContext context, String loc, Layout layout) {
    final collapsed = layout == Layout.medium;
    final t = Theme.of(context);
    return Scaffold(
      body: Row(children: [
        Container(
          width: collapsed ? 76 : 232,
          decoration: BoxDecoration(
            color: t.colorScheme.surface,
            border: Border(right: BorderSide(color: t.dividerTheme.color ?? Palette.border)),
          ),
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: EdgeInsets.fromLTRB(collapsed ? 20 : 18, 18, 12, 14),
                child: Row(children: [
                  const LumoraLogo(size: 36),
                  if (!collapsed) ...[
                    const SizedBox(width: 10),
                    Text('Lumora', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final n in navItems) _sideTile(context, n, loc, collapsed),
                    Padding(
                      padding: EdgeInsets.fromLTRB(collapsed ? 0 : 14, 18, 0, 6),
                      child: collapsed
                          ? const Divider()
                          : const Text('TOOLS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: Palette.muted)),
                    ),
                    for (final n in extraItems) _sideTile(context, n, loc, collapsed),
                  ],
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: Column(children: [
            Container(
              height: 64,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: t.colorScheme.surface,
                border: Border(bottom: BorderSide(color: t.dividerTheme.color ?? Palette.border)),
              ),
              child: Row(children: [
                Expanded(child: Text(_titleFor(loc), style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: t.colorScheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.calendar_today_rounded, size: 14, color: t.colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(DateFormat('EEE, d MMM').format(DateTime.now()), style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ]),
                ),
              ]),
            ),
            Expanded(child: child),
          ]),
        ),
      ]),
    );
  }

  Widget _sideTile(BuildContext context, NavItem n, String loc, bool collapsed) {
    final selected = n.path == '/' ? loc == '/' : loc.startsWith(n.path);
    final t = Theme.of(context);
    final color = selected ? Colors.white : Palette.muted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: n.label,
        waitDuration: const Duration(milliseconds: 400),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.sm),
          child: Ink(
            decoration: BoxDecoration(
              gradient: selected ? LinearGradient(colors: [t.colorScheme.primary, Color.lerp(t.colorScheme.primary, Palette.brandBlue, 0.6)!]) : null,
              borderRadius: BorderRadius.circular(Radii.sm),
              boxShadow: selected ? [BoxShadow(color: t.colorScheme.primary.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))] : null,
            ),
            child: InkWell(
            borderRadius: BorderRadius.circular(Radii.sm),
            onTap: () => context.go(n.path),
            child: Container(
              height: 44,
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 14),
              child: Row(
                mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Icon(selected ? n.selectedIcon : n.icon, size: 22, color: color),
                  if (!collapsed) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(n.label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: selected ? Colors.white : t.colorScheme.onSurface,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _NewIntent extends Intent {
  const _NewIntent();
}
