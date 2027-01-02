import '../../ui.dart';

/// The left half of the sign-in page on wide screens.
class WelcomePanel extends StatelessWidget {
  const WelcomePanel({super.key});

  static const _steps = [
    ('Set a target', 'What to learn, and by when.'),
    ('Book the time', 'Put it on a day that suits you.'),
    ('Tick it off', 'Watch the days turn green.'),
  ];

  @override
  Widget build(BuildContext context) {
    final glow = context.colors.glow;
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: context.colors.deep,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LumoraLogo(size: 44, color: Colors.white),
                const SizedBox(height: 34),
                Text(
                  'Learn a little every day.',
                  style: context.text.headlineMedium!.copyWith(
                    color: Colors.white,
                    fontSize: 36,
                  ),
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
                                backgroundColor: glow,
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: context.colors.deep,
                                ),
                              ),
                              if (i < _steps.length - 1)
                                Expanded(
                                  child: Container(
                                    width: 2,
                                    color: glow.withValues(alpha: 0.4),
                                  ),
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
                                  Text(
                                    title,
                                    style: context.text.titleMedium!.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    text,
                                    style: context.text.bodyMedium!.copyWith(
                                      color: Colors.white70,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
