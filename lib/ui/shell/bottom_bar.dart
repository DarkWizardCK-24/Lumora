import '../ui.dart';
import 'destinations.dart';

/// The phone menu. Sections without a tab light up "More".
class BottomBar extends StatelessWidget {
  const BottomBar({super.key});

  static const _tabs = [
    AppSection.today,
    AppSection.calendar,
    AppSection.tasks,
    AppSection.targets,
    AppSection.more,
  ];

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    final active = _tabs.contains(nav.section) ? nav.section : AppSection.more;
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                for (final tab in _tabs)
                  Expanded(
                    child: _Tab(
                      destination: destinationOf(tab),
                      selected: tab == active,
                      onTap: () => nav.goTo(tab),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Motion.normal(context),
              curve: Motion.curve,
              width: selected ? 50 : 30,
              height: 28,
              decoration: BoxDecoration(
                color: c.fill.withValues(alpha: selected ? 1 : 0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                destination.icon,
                size: 20,
                color: selected ? c.onFill : c.inkSoft,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              destination.label,
              maxLines: 1,
              style: context.text.labelSmall!.copyWith(
                color: selected ? c.ink : c.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
