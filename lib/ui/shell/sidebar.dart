import '../../core/providers/session_provider.dart';
import '../ui.dart';
import 'destinations.dart';

/// The menu on tablets (icons only) and desktops (icons and labels).
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.wide});

  final bool wide;

  static const _main = [
    AppSection.today,
    AppSection.calendar,
    AppSection.tasks,
    AppSection.targets,
    AppSection.notes,
  ];
  static const _practice = [
    AppSection.flashcards,
    AppSection.coding,
    AppSection.progress,
  ];

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Motion.normal(context),
    curve: Motion.curve,
    width: wide ? 208 : 68,
    margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [context.colors.surface, context.colors.panel],
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: context.colors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 20),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: wide
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 18),
                    child: Align(
                      alignment: wide ? Alignment.centerLeft : Alignment.center,
                      child: FittedBox(child: LumoraLogo(markOnly: !wide)),
                    ),
                  ),
                  for (final s in _main) _MenuItem(s, wide: wide),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 8,
                    ),
                    child: const Divider(),
                  ),
                  for (final s in _practice) _MenuItem(s, wide: wide),
                  const Spacer(),
                  const SizedBox(height: 12),
                  _MenuItem(AppSection.settings, wide: wide),
                  _MenuRow(
                    icon: Icons.logout_rounded,
                    label: 'Sign out',
                    wide: wide,
                    selected: false,
                    onTap: context.read<SessionProvider>().signOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(this.section, {required this.wide});

  final AppSection section;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    final destination = destinationOf(section);
    return _MenuRow(
      icon: destination.icon,
      label: destination.label,
      wide: wide,
      selected: nav.section == section,
      onTap: () => nav.goTo(section),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.wide,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool wide;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = selected ? context.colors.onFill : context.colors.inkSoft;
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: wide ? null : label,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: context.colors.fill.withValues(alpha: 0.12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.normal(context),
            height: 40,
            width: wide ? null : 46,
            padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 0),
            decoration: BoxDecoration(
              color: context.colors.fill.withValues(alpha: selected ? 1 : 0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: wide
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: tone),
                if (wide) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: context.text.labelLarge!.copyWith(color: tone),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return wide ? row : Tooltip(message: label, child: row);
  }
}
