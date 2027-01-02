import 'package:flutter/services.dart';

import '../../../core/providers/session_provider.dart';
import '../../ui.dart';

/// Shows a new recovery key once. The learner confirms having saved it.
class RecoveryKeyScreen extends StatefulWidget {
  const RecoveryKeyScreen({super.key, required this.recoveryKey});

  final String recoveryKey;

  @override
  State<RecoveryKeyScreen> createState() => _RecoveryKeyScreenState();
}

class _RecoveryKeyScreenState extends State<RecoveryKeyScreen> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: IconBadge(Icons.key_rounded, size: 46),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Save your recovery key',
                    style: context.text.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'It is the only way back in if you forget your password. '
                    'Nobody can send it to you later, so write it down now.',
                    style: context.text.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.sunken,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      widget.recoveryKey,
                      textAlign: TextAlign.center,
                      style: context.text.titleMedium!.copyWith(
                        fontFamily: AppTheme.codeFont,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: widget.recoveryKey),
                      );
                      context.showMessage('Recovery key copied.');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _saved,
                    onChanged: (v) => setState(() => _saved = v!),
                    title: const Text('I saved it somewhere safe'),
                  ),
                  FilledButton(
                    onPressed: _saved
                        ? context.read<SessionProvider>().recoveryKeySaved
                        : null,
                    child: const Text('Open Lumora'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
