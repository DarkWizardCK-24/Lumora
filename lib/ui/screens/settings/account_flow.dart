import '../../../core/providers/session_provider.dart';
import '../../../core/security/auth_service.dart';
import '../../ui.dart';
import '../auth/password_field.dart';

Future<void> showPasswordForm(BuildContext context) => showPanel(
  context,
  title: 'Change password',
  child: _SecretForm(
    fields: const ['Current password', 'New password'],
    button: 'Change password',
    onSubmit: (session, values) =>
        session.auth.changePassword(session.account!, values[0], values[1]),
    done: 'Password changed.',
  ),
);

Future<void> showDeleteAccountForm(BuildContext context) => showPanel(
  context,
  title: 'Delete account',
  child: _SecretForm(
    intro:
        'This erases every target, note and file of this account from this '
        'device. It cannot be undone.',
    fields: const ['Password'],
    button: 'Delete everything',
    danger: true,
    onSubmit: (session, values) => session.deleteAccount(values[0]),
  ),
);

/// Asks for one or more passwords and runs an account action.
class _SecretForm extends StatefulWidget {
  const _SecretForm({
    required this.fields,
    required this.button,
    required this.onSubmit,
    this.intro,
    this.done,
    this.danger = false,
  });

  final List<String> fields;
  final String button;
  final Future<void> Function(SessionProvider, List<String>) onSubmit;
  final String? intro;
  final String? done;
  final bool danger;

  @override
  State<_SecretForm> createState() => _SecretFormState();
}

class _SecretFormState extends State<_SecretForm> {
  late final _inputs = [for (final _ in widget.fields) TextEditingController()];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _inputs) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.onSubmit(context.read<SessionProvider>(), [
        for (final c in _inputs) c.text,
      ]);
      if (mounted) navigator.pop();
      if (widget.done != null) {
        messenger.showSnackBar(SnackBar(content: Text(widget.done!)));
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.intro != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(widget.intro!, style: context.text.bodyMedium),
        ),
      for (final (i, label) in widget.fields.indexed)
        Labelled(
          label,
          child: PasswordField(
            controller: _inputs[i],
            error: i == widget.fields.length - 1 ? _error : null,
          ),
        ),
      FilledButton(
        style: widget.danger
            ? FilledButton.styleFrom(
                backgroundColor: context.colors.danger,
                foregroundColor: context.colors.surface,
              )
            : null,
        onPressed: _busy ? null : _submit,
        child: Text(_busy ? 'One moment...' : widget.button),
      ),
    ],
  );
}
