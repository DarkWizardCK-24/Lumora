import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/learning_store.dart';
import '../../core/services/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';

/// A caption above a form control.
class Labelled extends StatelessWidget {
  const Labelled(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: context.text.labelMedium),
        const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

/// A button that looks like a field and opens a picker.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: InputDecorator(
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 18),
        suffixIcon: onClear == null
            ? null
            : IconButton(
                tooltip: 'Clear',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 16),
              ),
      ),
      child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.first,
    this.onClear,
    this.placeholder = 'No date',
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? first;
  final VoidCallback? onClear;
  final String placeholder;

  @override
  Widget build(BuildContext context) => PickerField(
    icon: Icons.event_rounded,
    text: value == null ? placeholder : Fmt.dayYear(value!),
    onClear: value == null ? null : onClear,
    onTap: () async {
      final earliest = first ?? DateTime(2000);
      final start = value ?? DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: start.isBefore(earliest) ? earliest : start,
        firstDate: earliest,
        lastDate: DateTime(2100),
      );
      if (picked != null) onChanged(picked);
    },
  );
}

/// A time of day in minutes after midnight.
class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.minutes, required this.onChanged});

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => PickerField(
    icon: Icons.schedule_rounded,
    text: Fmt.timeOfDay(minutes),
    onTap: () async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      );
      if (picked != null) onChanged(picked.hour * 60 + picked.minute);
    },
  );
}

/// Minutes with quick choices and fine steps of five.
class DurationField extends StatelessWidget {
  const DurationField({
    super.key,
    required this.minutes,
    required this.onChanged,
    this.max = 12 * 60,
  });

  static const _choices = [25, 45, 60, 90, 120];

  final int minutes;
  final ValueChanged<int> onChanged;
  final int max;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      IconButton.outlined(
        tooltip: '5 minutes less',
        onPressed: minutes > 5 ? () => onChanged(minutes - 5) : null,
        icon: const Icon(Icons.remove_rounded, size: 18),
      ),
      SizedBox(
        width: 66,
        child: Text(
          Fmt.minutes(minutes),
          textAlign: TextAlign.center,
          style: context.text.titleSmall,
        ),
      ),
      IconButton.outlined(
        tooltip: '5 minutes more',
        onPressed: minutes < max ? () => onChanged(minutes + 5) : null,
        icon: const Icon(Icons.add_rounded, size: 18),
      ),
      const SizedBox(width: 2),
      for (final choice in _choices)
        ChoiceChip(
          label: Text(Fmt.minutes(choice)),
          selected: minutes == choice,
          onSelected: (_) => onChanged(choice),
        ),
    ],
  );
}

/// Picks one of the active targets, or none.
class TargetField extends StatelessWidget {
  const TargetField({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final current = store.targets[value];
    final options = [
      ...store.activeTargets,
      if (current != null && current.isDone) current,
    ];
    return DropdownButtonFormField<String?>(
      initialValue: current?.id,
      isExpanded: true,
      items: [
        const DropdownMenuItem(child: Text('No target')),
        for (final t in options)
          DropdownMenuItem(
            value: t.id,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 5,
                  backgroundColor: labelColor(t.colorIndex),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(t.title, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class ColorField extends StatelessWidget {
  const ColorField({super.key, required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    children: [
      for (final (i, color) in labelColors.indexed)
        Semantics(
          button: true,
          selected: i == index,
          label: 'Colour ${i + 1}',
          child: InkResponse(
            radius: 20,
            onTap: () => onChanged(i),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(
                radius: 13,
                backgroundColor: color,
                child: i == index
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
    ],
  );
}

/// Cancel-free footer: one clear button, full width.
class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: FilledButton(onPressed: onPressed, child: Text(label)),
  );
}
