import '../../ui.dart';

/// The two daily reminders. Mail alerts use the same times.
class ReminderSettings extends StatelessWidget {
  const ReminderSettings({super.key});

  static const _labels = ['Morning', 'Evening'];

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final settings = store.settings;
    final preview = store.buildReminder();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            'Reminders',
            trailing: Switch(
              value: settings.remindersOn,
              onChanged: (on) =>
                  store.updateSettings((s) => s.remindersOn = on),
            ),
          ),
          Text(
            'Twice a day, while Lumora is open, you see what is left for your '
            'goal.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (i, label) in _labels.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Labelled(
                    label,
                    child: TimeField(
                      minutes: settings.reminderTimes[i],
                      onChanged: (m) => store.updateSettings((s) {
                        s.reminderTimes[i] = m;
                        // The new time may still come round today.
                        s.remindersShown.remove('$i');
                      }),
                    ),
                  ),
                ),
              ],
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.colors.sunken,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Preview', style: context.text.labelSmall),
                const SizedBox(height: 4),
                Text(preview.subject, style: context.text.titleSmall),
                Text(preview.body, style: context.text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
