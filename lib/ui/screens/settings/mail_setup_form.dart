import '../../../core/providers/reminder_provider.dart';
import '../../../core/providers/session_provider.dart';
import '../../ui.dart';
import '../auth/password_field.dart';

/// Asks for the mailbox, then proves it with a test mail.
Future<void> showMailSetup(BuildContext context) => showPanel(
  context,
  title: 'Connect your mailbox',
  child: const _MailSetupForm(),
);

class _MailSetupForm extends StatefulWidget {
  const _MailSetupForm();

  @override
  State<_MailSetupForm> createState() => _MailSetupFormState();
}

class _MailSetupFormState extends State<_MailSetupForm> {
  late final MailSettings _saved = context.read<LearningStore>().settings.mail;
  late MailProvider _provider = _saved.provider;
  late final _host = TextEditingController(text: _saved.host);
  late final _port = TextEditingController(text: '${_saved.port}');
  late final _address = TextEditingController(text: _saved.address);
  late final _password = TextEditingController(text: _saved.password);
  late final _sendTo = TextEditingController(
    text: _saved.sendTo.isEmpty
        ? context.read<SessionProvider>().account?.email
        : _saved.sendTo,
  );
  String? _error;
  bool _busy = false;

  static const _help = {
    MailProvider.gmail:
        'Google Account > Security: switch on 2-Step Verification, then '
        'create an app password at myaccount.google.com/apppasswords.',
    MailProvider.yahoo: 'Yahoo Account > Security > Generate app password.',
    MailProvider.icloud:
        'account.apple.com > Sign-In and Security > App-Specific Passwords.',
    MailProvider.zoho: 'Zoho Account > Security > App Passwords.',
    MailProvider.custom:
        'Ask your mail provider for the SMTP server. Port 465 or 587.',
  };

  @override
  void dispose() {
    for (final c in [_host, _port, _address, _password, _sendTo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final custom = _provider == MailProvider.custom;
    final host = custom ? _host.text.trim() : _provider.host;
    final port = custom ? int.tryParse(_port.text.trim()) : _provider.port;
    final address = _address.text.trim(), sendTo = _sendTo.text.trim();
    // App passwords are shown in groups, the spaces are not part of them.
    final password = custom
        ? _password.text
        : _password.text.replaceAll(' ', '');
    final mail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    final problem = !mail.hasMatch(address) || !mail.hasMatch(sendTo)
        ? 'Enter two valid mail addresses.'
        : password.isEmpty
        ? 'Enter the app password.'
        : host.isEmpty || port == null || port < 1 || port > 65535
        ? 'Enter the server and its port.'
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final store = context.read<LearningStore>();
    final reminders = context.read<ReminderProvider>();
    // Off until the test mail has arrived at the server.
    await store.updateSettings(
      (s) => s.mail
        ..on = false
        ..provider = _provider
        ..host = host
        ..port = port!
        ..address = address
        ..password = password
        ..sendTo = sendTo,
    );
    final works = await reminders.sendTest();
    if (works) await store.updateSettings((s) => s.mail.on = true);
    if (!mounted) return;
    if (works) {
      Navigator.pop(context);
      context.showMessage('Connected. A test mail is on its way to $sendTo.');
      return;
    }
    setState(() {
      _busy = false;
      _error = reminders.mailError ?? 'Another mail is being sent. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Labelled(
        'Mail service',
        child: ChoiceChips(
          values: MailProvider.values,
          selected: _provider,
          label: (p) => p.label,
          onSelected: (p) => setState(() => _provider = p),
        ),
      ),
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.colors.sunken,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.key_rounded, size: 18, color: context.accent),
            const SizedBox(width: 10),
            Expanded(
              child: SelectableText(
                _help[_provider]!,
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
      ),
      if (_provider == MailProvider.custom)
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Labelled(
                'Server',
                child: TextField(
                  controller: _host,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: 'smtp.example.com',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Labelled(
                'Port',
                child: TextField(
                  controller: _port,
                  keyboardType: TextInputType.number,
                ),
              ),
            ),
          ],
        ),
      Labelled(
        'Your mail address',
        child: TextField(
          controller: _address,
          autocorrect: false,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'you@example.com'),
        ),
      ),
      Labelled('App password', child: PasswordField(controller: _password)),
      Labelled(
        'Send alerts to',
        child: TextField(
          controller: _sendTo,
          autocorrect: false,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(errorText: _error, errorMaxLines: 4),
        ),
      ),
      SubmitButton(
        label: _busy ? 'Sending a test mail...' : 'Connect and send a test',
        onPressed: _busy ? null : _submit,
      ),
      const SizedBox(height: 8),
      Text(
        'The password is stored encrypted on this device.',
        textAlign: TextAlign.center,
        style: context.text.labelSmall,
      ),
    ],
  );
}
