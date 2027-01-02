import '../../../core/providers/reminder_provider.dart';
import '../../ui.dart';
import 'mail_setup_form.dart';

/// Connects a mailbox and picks which events send a mail.
class MailSettingsCard extends StatelessWidget {
  const MailSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final reminders = context.watch<ReminderProvider>();
    final mail = store.settings.mail;
    if (!reminders.canMail) {
      return const TitledCard(
        title: 'Mail alerts',
        caption:
            'Browsers cannot send mail by themselves. Use Lumora on '
            'Windows, macOS, Android or iOS for mail alerts.',
        children: [],
      );
    }
    return TitledCard(
      title: 'Mail alerts',
      trailing: Switch(
        value: mail.on,
        onChanged: (on) {
          if (on && !mail.isComplete) {
            showMailSetup(context);
          } else {
            store.updateSettings((s) => s.mail.on = on);
          }
        },
      ),
      caption:
          'Lumora writes to you through your own mailbox, while it is '
          'open. If it was closed, results and the weekly summary follow at the next start.',
      children: [
        Row(
          children: [
            IconBadge(
              mail.isComplete
                  ? Icons.mark_email_read_outlined
                  : Icons.mail_outline_rounded,
              color: mail.isComplete ? context.colors.success : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mail.isComplete ? mail.sendTo : 'No mailbox connected',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall,
                  ),
                  Text(
                    mail.isComplete
                        ? 'Sent with ${mail.provider.label}'
                        : 'Takes about two minutes',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: () => showMailSetup(context),
              child: Text(mail.isComplete ? 'Change' : 'Connect'),
            ),
          ],
        ),
        if (reminders.mailError != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              reminders.mailError!,
              style: context.text.bodySmall!.copyWith(
                color: context.colors.danger,
              ),
            ),
          )
        else if (reminders.lastMailAt case final at?)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Last mail sent at ${Fmt.timeOfDay(at.hour * 60 + at.minute)}.',
              style: context.text.bodySmall,
            ),
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider(),
        ),
        Text('Write to me about', style: context.text.labelMedium),
        for (final alert in MailAlert.values)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: mail.alerts.contains(alert),
            onChanged: (on) => store.updateSettings(
              (s) =>
                  on! ? s.mail.alerts.add(alert) : s.mail.alerts.remove(alert),
            ),
            title: Text(alert.label, style: context.text.titleSmall),
            subtitle: Text(alert.hint, style: context.text.bodySmall),
          ),
      ],
    );
  }
}
