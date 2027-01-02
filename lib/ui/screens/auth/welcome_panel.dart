import '../../ui.dart';

/// The left half of the sign-in page on wide screens.
class WelcomePanel extends StatelessWidget {
  const WelcomePanel({super.key});

  static const _steps = [
    ('Set a target', 'What to learn, and the finish date.'),
    ('Cover a topic a day', 'With notes, code and a checklist.'),
    ('Tick it off', 'Watch the days turn green.'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.panel, c.panelStrong],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: c.line),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LumoraLogo(size: 44),
                const SizedBox(height: 34),
                Text(
                  'Learn a little every day.',
                  style: context.text.headlineMedium!.copyWith(fontSize: 38),
                ),
                const SizedBox(height: 26),
                for (final (i, (title, text)) in _steps.indexed)
                  Appear(
                    index: i * 3,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: c.success,
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: c.surface,
                                ),
                              ),
                              if (i < _steps.length - 1)
                                Expanded(
                                  child: Container(width: 2, color: c.success),
                                ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: context.text.titleMedium),
                                  Text(text, style: context.text.bodyMedium),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
