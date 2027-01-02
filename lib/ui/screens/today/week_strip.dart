import '../../ui.dart';

/// Seven days with a small goal ring each. Tapping one plans that day.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final monday = selected.startOfWeek;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Row(
        children: [
          _arrow(Icons.chevron_left_rounded, 'Previous week', -7),
          for (var i = 0; i < 7; i++)
            Expanded(child: _Day(monday.plusDays(i), selected, onSelected)),
          _arrow(Icons.chevron_right_rounded, 'Next week', 7),
        ],
      ),
    );
  }

  Widget _arrow(IconData icon, String tip, int days) => SizedBox(
    width: 30,
    child: IconButton(
      tooltip: tip,
      padding: EdgeInsets.zero,
      onPressed: () => onSelected(selected.plusDays(days)),
      icon: Icon(icon, size: 20),
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day(this.day, this.selected, this.onSelected);

  final DateTime day;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final status = store.statusOf(day);
    final isSelected = day.isSameDay(selected);
    final isToday = day.isSameDay(Clock.today());
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${Fmt.longDay(day)} ${status.label}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onSelected(day),
        child: AnimatedContainer(
          duration: Motion.normal(context),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: context.colors.fill.withValues(alpha: isSelected ? 0.24 : 0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                Fmt.weekday(day),
                style: context.text.labelSmall!.copyWith(
                  color: isSelected ? context.accent : null,
                ),
              ),
              const SizedBox(height: 4),
              ProgressRing(
                value: store.goalFraction(day),
                size: 34,
                stroke: 3,
                color: context.colors.success,
                child: Text(
                  '${day.day}',
                  style: context.text.labelLarge!.copyWith(
                    fontSize: 13,
                    color: isToday ? context.accent : null,
                    fontWeight: isToday ? FontWeight.w700 : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: Motion.normal(context),
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: status == DayStatus.none
                      ? Colors.transparent
                      : context.dayColor(status),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
