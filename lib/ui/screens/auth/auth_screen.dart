import '../../../core/providers/session_provider.dart';
import '../../../core/security/auth_service.dart';
import '../../ui.dart';
import 'password_field.dart';
import 'welcome_panel.dart';

enum _Mode { signIn, create, recover }

/// Sign in, create a local account, or reset a password.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final _session = context.read<SessionProvider>();
  late _Mode _mode = _session.auth.hasAccounts ? _Mode.signIn : _Mode.create;
  final _name = TextEditingController();
  late final _email = TextEditingController(text: _session.auth.onlyEmail);
  final _recovery = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _recovery, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _switchTo(_Mode mode) => setState(() {
    _mode = mode;
    _error = null;
    _password.clear();
  });

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await switch (_mode) {
        _Mode.signIn => _session.signIn(_email.text, _password.text),
        _Mode.create => _session.create(
          _name.text,
          _email.text,
          _password.text,
        ),
        _Mode.recover => _session.recover(
          _email.text,
          _recovery.text,
          _password.text,
        ),
      };
    } on AuthException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('Opening the account failed: $e');
      error =
          'Your data could not be opened. Close other Lumora windows and '
          'try again.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: AnimatedSize(
            duration: Motion.normal(context),
            curve: Motion.curve,
            child: _form(context, showLogo: !wide),
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  const Expanded(child: WelcomePanel()),
                  Expanded(child: form),
                ],
              )
            : form,
      ),
    );
  }

  Widget _form(BuildContext context, {required bool showLogo}) {
    final (title, message, button) = switch (_mode) {
      _Mode.signIn => (
        'Welcome back',
        'Unlock your learning space.',
        'Sign in',
      ),
      _Mode.create => (
        'Create your space',
        'It lives on this device only. No internet needed.',
        'Create account',
      ),
      _Mode.recover => (
        'Reset your password',
        'Use the recovery key you saved when you signed up.',
        'Set new password',
      ),
    };
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showLogo) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: LumoraLogo(size: 42),
            ),
            const SizedBox(height: 26),
          ],
          Text(title, style: context.text.headlineMedium),
          const SizedBox(height: 4),
          Text(message, style: context.text.bodySmall),
          const SizedBox(height: 20),
          if (_mode == _Mode.create)
            Labelled(
              'Your name',
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
              ),
            ),
          Labelled(
            'Email',
            child: TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              textInputAction: TextInputAction.next,
            ),
          ),
          if (_mode == _Mode.recover)
            Labelled(
              'Recovery key',
              child: TextField(
                controller: _recovery,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'XXXX-XXXX-XXXX-XXXX-XXXX-XXXX',
                ),
              ),
            ),
          Labelled(
            _mode == _Mode.signIn
                ? 'Password'
                : 'Password (${AuthService.minPasswordLength} or more characters)',
            child: PasswordField(
              controller: _password,
              error: _error,
              onSubmitted: _submit,
            ),
          ),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(button),
          ),
          const SizedBox(height: 10),
          if (_mode == _Mode.signIn)
            TextButton(
              onPressed: () => _switchTo(_Mode.recover),
              child: const Text('Forgot your password?'),
            ),
          TextButton(
            onPressed: () =>
                _switchTo(_mode == _Mode.signIn ? _Mode.create : _Mode.signIn),
            child: Text(
              _mode == _Mode.signIn
                  ? 'Create a new account'
                  : 'I already have an account',
            ),
          ),
        ],
      ),
    );
  }
}
