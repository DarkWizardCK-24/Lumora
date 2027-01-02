import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'app_card.dart';
import 'basics.dart';
import 'panels.dart';

typedef IntroStep = ({IconData icon, String title, String text});

/// Fills a page that has no content yet: what it is for and how it works.
class Intro extends StatelessWidget {
  const Intro({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.steps,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<IntroStep> steps;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Stacked(
    children: [
      AppCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: EmptyState(
          icon: icon,
          title: title,
          message: message,
          action: action,
          onAction: onAction,
        ),
      ),
      const SectionTitle('How it works'),
      EvenRow(
        children: [
          for (final (i, step) in steps.indexed)
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBadge(step.icon, color: labelColor(i)),
                      const Spacer(),
                      Text(
                        '${i + 1}',
                        style: context.text.headlineSmall!.copyWith(
                          color: context.colors.line,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(step.title, style: context.text.titleSmall),
                  const SizedBox(height: 2),
                  Text(step.text, style: context.text.bodySmall),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}
