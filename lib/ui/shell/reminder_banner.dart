import '../../core/providers/reminder_provider.dart';
import '../ui.dart';

/// Slides in at the top of the page when a reminder is due.
class ReminderBanner extends StatelessWidget {
  const ReminderBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<ReminderProvider>();
    final message = reminders.current;
    return AnimatedSize(
      duration: Motion.normal(context),
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: AppCard(
                color: Color.alphaBlend(
                  context.accent.withValues(alpha: 0.08),
                  context.colors.surface,
                ),
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(
                  children: [
                    const IconBadge(Icons.notifications_active_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(message.subject, style: context.text.titleSmall),
                          Text(
                            message.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss reminder',
                      onPressed: reminders.dismiss,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
