import '../core/mail/mail_sender.dart';
import '../core/providers/reminder_provider.dart';
import '../core/providers/session_provider.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/auth/recovery_key_screen.dart';
import 'shell/app_shell.dart';
import 'ui.dart';

class LumoraApp extends StatelessWidget {
  LumoraApp({super.key, required this.session, MailSender? mailSender})
    : mailSender = mailSender ?? createMailSender();

  final SessionProvider session;
  final MailSender? mailSender;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: session,
    child: Consumer<SessionProvider>(
      builder: (context, session, _) {
        final store = session.store;
        if (store == null) {
          return _app(AppSettings(), const AuthScreen(), key: 'signed-out');
        }
        final recoveryKey = session.pendingRecoveryKey;
        if (recoveryKey != null) {
          return _app(
            store.settings,
            RecoveryKeyScreen(recoveryKey: recoveryKey),
            key: 'recovery',
          );
        }
        // Above the app's navigator, so that dialogs can use them too.
        return MultiProvider(
          key: ValueKey(session.account!.id),
          providers: [
            ChangeNotifierProvider.value(value: store),
            ChangeNotifierProvider(create: (_) => NavProvider()),
            ChangeNotifierProvider(
              create: (_) => ReminderProvider(store, mailSender: mailSender),
            ),
          ],
          child: Consumer<LearningStore>(
            builder: (_, store, shell) =>
                _app(store.settings, shell!, key: 'signed-in'),
            child: const AppShell(),
          ),
        );
      },
    ),
  );

  Widget _app(AppSettings settings, Widget home, {required String key}) =>
      MaterialApp(
        key: ValueKey(key),
        title: 'Lumora',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(settings.accent),
        darkTheme: AppTheme.dark(settings.accent),
        themeMode: switch (settings.appearance) {
          AppearanceMode.system => ThemeMode.system,
          AppearanceMode.light => ThemeMode.light,
          AppearanceMode.dark => ThemeMode.dark,
        },
        home: home,
      );
}
