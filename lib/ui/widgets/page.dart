import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/nav_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import 'appear.dart';

/// The frame of every page: title, actions and scrolling content.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.children,
    this.maxWidth = 1240,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final gutter = context.isCompact ? 14.0 : 24.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 32),
          children: [
            PageHeader(title: title, subtitle: subtitle, actions: actions),
            const SizedBox(height: 14),
            for (final (i, child) in children.indexed)
              Appear(index: i, child: child),
          ],
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavProvider>();
    final showBack =
        nav.canGoBack && (nav.detailId != null || _isNestedOnPhone(context));
    return Row(
      children: [
        if (showBack)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              tooltip: 'Back',
              onPressed: nav.back,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.isCompact
                    ? context.text.headlineSmall
                    : context.text.headlineMedium,
              ),
              if (subtitle != null)
                Text(subtitle!, style: context.text.bodySmall),
            ],
          ),
        ),
        for (final action in actions)
          Padding(padding: const EdgeInsets.only(left: 8), child: action),
      ],
    );
  }

  bool _isNestedOnPhone(BuildContext context) {
    const tabs = {
      AppSection.today,
      AppSection.calendar,
      AppSection.tasks,
      AppSection.targets,
      AppSection.more,
    };
    return context.isCompact &&
        !tabs.contains(context.read<NavProvider>().section);
  }
}

/// The main action of a page: a labelled button, icon only on phones.
class PrimaryAction extends StatelessWidget {
  const PrimaryAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => context.isCompact
      ? IconButton.filled(
          tooltip: label,
          style: IconButton.styleFrom(
            backgroundColor: context.colors.fill,
            foregroundColor: context.colors.onFill,
          ),
          onPressed: onPressed,
          icon: Icon(icon),
        )
      : FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          label: Text(label),
        );
}

/// Two columns when there is room, otherwise one below the other.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.main,
    required this.side,
    this.mainFlex = 3,
    this.sideFlex = 2,
    this.breakpoint = 820,
  });

  final Widget main;
  final Widget side;
  final int mainFlex, sideFlex;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < breakpoint
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [main, const SizedBox(height: 14), side],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: mainFlex, child: main),
              const SizedBox(width: 14),
              Expanded(flex: sideFlex, child: side),
            ],
          ),
  );
}

/// Equal-width tiles, as many per row as fit at [minWidth].
class TileGrid extends StatelessWidget {
  const TileGrid({
    super.key,
    required this.children,
    this.minWidth = 280,
    this.gap = 12,
  });

  final List<Widget> children;
  final double minWidth;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final perRow = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        4,
      );
      // Rounded down so that the tiles of a full row never wrap.
      final width = ((box.maxWidth - gap * (perRow - 1)) / perRow)
          .floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (i, child) in children.indexed)
            SizedBox(
              width: width,
              child: Appear(index: i, child: child),
            ),
        ],
      );
    },
  );
}
