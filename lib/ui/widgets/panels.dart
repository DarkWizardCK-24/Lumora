import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/motion.dart';
import '../../core/utils/responsive.dart';
import 'app_card.dart';
import 'basics.dart';
import 'progress.dart';

/// A card with a section title on top.
class TitledCard extends StatelessWidget {
  const TitledCard({
    super.key,
    required this.title,
    required this.children,
    this.count,
    this.trailing,
    this.caption,
  });

  final String title;
  final String? count;
  final Widget? trailing;
  final String? caption;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(14, 8, 10, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title, count: count, trailing: trailing),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(caption!, style: context.text.bodySmall),
          ),
        ...children,
      ],
    ),
  );
}

/// Children below each other with an even gap.
class Stacked extends StatelessWidget {
  const Stacked({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) SizedBox(height: gap),
        child,
      ],
    ],
  );
}

/// Children side by side in equal widths, or stacked where that is too tight.
class EvenRow extends StatelessWidget {
  const EvenRow({super.key, required this.children, this.gap = 12});

  static const _minWidth = 165.0;

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < _minWidth * children.length
        ? Stacked(gap: gap, children: children)
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(child: child),
                ],
              ],
            ),
          ),
  );
}

/// A small bar per label, such as a week at a glance.
class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.values,
    required this.labels,
    required this.format,
    this.color,
    this.height = 64,
  });

  final List<int> values;
  final List<String> labels;
  final String Function(int) format;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final top = max(1, values.fold(0, max));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, value) in values.indexed)
          Expanded(
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value == 0 ? '' : format(value),
                    style: context.text.labelSmall!.copyWith(fontSize: 10),
                  ),
                ),
                const SizedBox(height: 3),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: value / top),
                  duration: Motion.slow(context),
                  curve: Motion.curve,
                  builder: (context, v, _) => Container(
                    height: max(4, height * v),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: value == 0
                          ? context.colors.sunken
                          : color ?? context.accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(labels[i], style: context.text.labelSmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A label, a value and a bar, such as time per target.
class BarRow extends StatelessWidget {
  const BarRow({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    this.color,
  });

  final String label;
  final String value;
  final double fraction;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(value, style: context.text.labelMedium),
          ],
        ),
        const SizedBox(height: 4),
        ProgressLine(value: fraction, color: color),
      ],
    ),
  );
}

typedef HeroStat = ({
  IconData icon,
  String label,
  int value,
  String Function(int) format,
  VoidCallback? onTap,
});

/// The dark summary at the top of a page: a ring, a message and three figures.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    super.key,
    required this.progress,
    required this.ringValue,
    required this.ringCaption,
    required this.title,
    required this.message,
    required this.stats,
  });

  final double progress;
  final Widget ringValue;
  final String ringCaption;
  final String title;
  final String message;
  final List<HeroStat> stats;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final ring = ProgressRing(
      value: progress,
      size: compact ? 92 : 108,
      stroke: 10,
      color: context.colors.glow,
      trackColor: Colors.white.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle(
                style: context.text.titleMedium!.copyWith(color: Colors.white),
                child: ringValue,
              ),
              Text(
                ringCaption,
                style: context.text.labelSmall!.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.text.titleLarge!.copyWith(color: Colors.white),
        ),
        const SizedBox(height: 2),
        Text(
          message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodySmall!.copyWith(color: Colors.white70),
        ),
      ],
    );
    final figures = Row(
      children: [
        for (final (i, stat) in stats.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _HeroFigure(stat)),
        ],
      ],
    );
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.colors.deep,
            Color.lerp(
              context.colors.deep,
              Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : context.accent,
              0.3,
            )!,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: compact
          ? Column(
              children: [
                Row(
                  children: [
                    ring,
                    const SizedBox(width: 16),
                    Expanded(child: words),
                  ],
                ),
                const SizedBox(height: 12),
                figures,
              ],
            )
          : Row(
              children: [
                ring,
                const SizedBox(width: 20),
                Expanded(flex: 4, child: words),
                const SizedBox(width: 12),
                Expanded(flex: 6, child: figures),
              ],
            ),
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure(this.stat);

  final HeroStat stat;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: stat.onTap,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(stat.icon, size: 16, color: context.colors.glow),
            const SizedBox(height: 4),
            FittedBox(
              child: CountUp(
                stat.value,
                format: stat.format,
                style: context.text.titleMedium!.copyWith(color: Colors.white),
              ),
            ),
            Text(
              stat.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall!.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ),
    ),
  );
}
