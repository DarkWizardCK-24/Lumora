import '../../../core/providers/session_provider.dart';
import '../../ui.dart';
import 'account_flow.dart';
import 'mail_settings_card.dart';
import 'reminder_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final settings = store.settings;
    final session = context.read<SessionProvider>();
    final account = session.account;
    return AppPage(
      title: 'Settings',
      maxWidth: 1100,
      children: [
        TwoColumns(
          mainFlex: 1,
          sideFlex: 1,
          main: Stacked(
            children: [
              AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: context.colors.fill,
                      child: Text(
                        (account?.name ?? '?').characters.first.toUpperCase(),
                        style: context.text.titleMedium!.copyWith(
                          color: context.colors.onFill,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account?.name ?? '',
                            style: context.text.titleSmall,
                          ),
                          Text(
                            account?.email ?? '',
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: session.signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle('Daily goal'),
                    DurationField(
                      minutes: settings.dailyGoalMinutes,
                      onChanged: (m) =>
                          store.updateSettings((s) => s.dailyGoalMinutes = m),
                    ),
                  ],
                ),
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle('Look'),
                    Labelled(
                      'Colour theme',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final a in AccentTheme.values)
                            ChoiceChip(
                              avatar: CircleAvatar(
                                backgroundColor: AccentPalette.of(a).fill,
                              ),
                              label: Text(a.label),
                              selected: a == settings.accent,
                              onSelected: (_) =>
                                  store.updateSettings((s) => s.accent = a),
                            ),
                        ],
                      ),
                    ),
                    Labelled(
                      'Brightness',
                      child: ChoiceChips(
                        values: AppearanceMode.values,
                        selected: settings.appearance,
                        label: (m) => switch (m) {
                          AppearanceMode.system => 'Same as device',
                          AppearanceMode.light => 'Light',
                          AppearanceMode.dark => 'Dark',
                        },
                        onSelected: (m) =>
                            store.updateSettings((s) => s.appearance = m),
                      ),
                    ),
                  ],
                ),
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle('Privacy and account'),
                    Text(
                      'Your data is encrypted with your password and stays on this '
                      'device. Lumora has no server and no cloud copy. It only '
                      'goes online to send mail alerts, if you switch them on.',
                      style: context.text.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => showPasswordForm(context),
                          icon: const Icon(Icons.key_rounded, size: 16),
                          label: const Text('Change password'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.colors.danger,
                          ),
                          onPressed: () => showDeleteAccountForm(context),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 16,
                          ),
                          label: const Text('Delete account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          side: const Stacked(
            children: [ReminderSettings(), MailSettingsCard()],
          ),
        ),
      ],
    );
  }
}
