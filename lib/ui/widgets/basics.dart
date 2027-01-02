import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';

/// A section title with an optional count and trailing action.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.count, this.trailing});

  final String title;
  final String? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 36),
    child: Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: context.text.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (count != null) ...[const SizedBox(width: 8), Pill(count!)],
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A small rounded label.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color, this.icon});

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // Nudged away from the background, so that any label colour stays legible.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tone = Color.lerp(
      color ?? context.colors.inkSoft,
      isDark ? Colors.white : Colors.black,
      isDark ? 0.4 : 0.34,
    )!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (color ?? tone).withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: tone),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall!.copyWith(color: tone),
            ),
          ),
        ],
      ),
    );
  }
}

/// An icon on a soft tinted square.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color, this.size = 36});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.accent;
    final back = color ?? context.colors.fill;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: back.withValues(alpha: color == null ? 0.22 : 0.13),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.52, color: tone),
    );
  }
}

/// What to show when a list is empty: why, and what to do about it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon, size: 44),
            const SizedBox(height: 10),
            Text(
              title,
              style: context.text.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              message,
              style: context.text.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// A round tick box that pops when it is ticked.
class TickCircle extends StatelessWidget {
  const TickCircle({
    super.key,
    required this.done,
    required this.onTap,
    required this.label,
    this.color,
    this.size = 22,
  });

  final bool done;
  final VoidCallback onTap;

  /// Read by screen readers.
  final String label;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.colors.success;
    return Semantics(
      checked: done,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AnimatedContainer(
            duration: Motion.normal(context),
            curve: Curves.easeOutBack,
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? tone : tone.withValues(alpha: 0),
              border: Border.all(
                color: done ? tone : context.colors.inkSoft,
                width: 1.8,
              ),
            ),
            child: AnimatedScale(
              scale: done ? 1 : 0,
              duration: Motion.normal(context),
              curve: Curves.easeOutBack,
              child: Icon(
                Icons.check_rounded,
                size: size * 0.66,
                color: context.colors.surface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text that gets a line through it once [done].
class DoneText extends StatelessWidget {
  const DoneText(this.text, {super.key, required this.done, this.style});

  final String text;
  final bool done;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => AnimatedDefaultTextStyle(
    duration: Motion.normal(context),
    style: (style ?? context.text.titleSmall!).copyWith(
      color: done ? context.colors.inkSoft : null,
      decoration: done ? TextDecoration.lineThrough : null,
      decorationColor: context.colors.inkSoft,
    ),
    child: Text(text),
  );
}

/// A row of single-choice chips.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final value in values)
        ChoiceChip(
          label: Text(label(value)),
          selected: value == selected,
          onSelected: (_) => onSelected(value),
        ),
    ],
  );
}

/// The Lumora mark, with the name beside it unless [markOnly].
class LumoraLogo extends StatelessWidget {
  const LumoraLogo({
    super.key,
    this.size = 34,
    this.color,
    this.markOnly = false,
  });

  final double size;
  final Color? color;
  final bool markOnly;

  @override
  Widget build(BuildContext context) {
    final mark = Image.asset(
      'assets/branding/logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Lumora',
    );
    if (markOnly) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.3),
        Text(
          'Lumora',
          style: context.text.titleLarge!.copyWith(
            fontSize: size * 0.58,
            color: color,
          ),
        ),
      ],
    );
  }
}
