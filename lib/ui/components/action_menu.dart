import '../ui.dart';

typedef MenuAction = ({
  IconData icon,
  String label,
  VoidCallback onTap,
  bool danger,
});

MenuAction menuAction(
  IconData icon,
  String label,
  VoidCallback onTap, {
  bool danger = false,
}) => (icon: icon, label: label, onTap: onTap, danger: danger);

/// The three-dot menu used on every card and row.
class ActionMenu extends StatelessWidget {
  const ActionMenu(this.actions, {super.key});

  final List<MenuAction> actions;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: 'More actions',
    icon: Icon(
      Icons.more_vert_rounded,
      size: 18,
      color: context.colors.inkSoft,
    ),
    onSelected: (i) => actions[i].onTap(),
    itemBuilder: (context) => [
      for (final (i, a) in actions.indexed)
        PopupMenuItem(
          value: i,
          height: 42,
          child: Row(
            children: [
              Icon(
                a.icon,
                size: 18,
                color: a.danger ? context.colors.danger : null,
              ),
              const SizedBox(width: 12),
              Text(
                a.label,
                style: context.text.bodyMedium!.copyWith(
                  color: a.danger ? context.colors.danger : null,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
