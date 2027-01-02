import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/day_service.dart';
import '../services/target_service.dart';

/// Brand colours of one accent theme.
class AccentPalette {
  const AccentPalette({
    required this.primary,
    required this.primaryDark,
    required this.fill,
    required this.mark,
    this.onFill = Colors.white,
    this.tint = 0.14,
  });

  /// Links, icons and other small accents on light backgrounds.
  final Color primary;

  /// The same role on dark backgrounds.
  final Color primaryDark;

  /// Buttons and selected items, with [onFill] on top.
  final Color fill, onFill;

  /// Progress rings and chart bars.
  final Color mark;

  /// How much of [fill] is mixed into the summary panels.
  final double tint;

  static AccentPalette of(AccentTheme theme) => switch (theme) {
    AccentTheme.amber => const AccentPalette(
      primary: Color(0xFF9A5B00),
      primaryDark: Color(0xFFFFCB66),
      fill: Color(0xFFFFB824),
      onFill: Color(0xFF2B2313),
      mark: Color(0xFFEE9A0C),
      tint: 0.36,
    ),
    AccentTheme.indigo => const AccentPalette(
      primary: Color(0xFF4338CA),
      primaryDark: Color(0xFFA5B4FC),
      fill: Color(0xFF4338CA),
      mark: Color(0xFF6366F1),
    ),
    AccentTheme.purple => const AccentPalette(
      primary: Color(0xFF7E22CE),
      primaryDark: Color(0xFFD8B4FE),
      fill: Color(0xFF7E22CE),
      mark: Color(0xFF9F50E5),
    ),
    AccentTheme.green => const AccentPalette(
      primary: Color(0xFF047857),
      primaryDark: Color(0xFF6EE7B7),
      fill: Color(0xFF047857),
      mark: Color(0xFF10A074),
    ),
  };
}

/// Colours a learner can give to targets and decks.
const labelColors = [
  Color(0xFF4F46E5),
  Color(0xFF9333EA),
  Color(0xFF059669),
  Color(0xFFD97706),
  Color(0xFFDB2777),
  Color(0xFF0284C7),
  Color(0xFFDC2626),
  Color(0xFF0D9488),
];

Color labelColor(int index) => labelColors[index % labelColors.length];

/// Semantic colours that Material's scheme does not have.
@immutable
class LumoraColors extends ThemeExtension<LumoraColors> {
  const LumoraColors({
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.ink,
    required this.inkSoft,
    required this.success,
    required this.partial,
    required this.warning,
    required this.danger,
    required this.info,
    required this.panel,
    required this.panelStrong,
    required this.fill,
    required this.onFill,
    required this.mark,
  });

  /// White pages with cards in warm ivory.
  factory LumoraColors.light(AccentPalette accent) => LumoraColors(
    canvas: Colors.white,
    surface: const Color(0xFFFFFDF6),
    sunken: const Color(0xFFF9F1DD),
    line: const Color(0xFFF1E6CC),
    ink: const Color(0xFF2B2313),
    inkSoft: const Color(0xFF6E6350),
    success: const Color(0xFF047857),
    partial: const Color(0xFF6B8E0B),
    warning: const Color(0xFFC2410C),
    danger: const Color(0xFFBE123C),
    info: const Color(0xFF0369A1),
    panel: const Color(0xFFFFF8E5),
    panelStrong: Color.lerp(const Color(0xFFFFF8E5), accent.fill, accent.tint)!,
    fill: accent.fill,
    onFill: accent.onFill,
    mark: accent.mark,
  );

  factory LumoraColors.dark(AccentPalette accent) => LumoraColors(
    canvas: const Color(0xFF15120B),
    surface: const Color(0xFF1F1B12),
    sunken: const Color(0xFF2E281B),
    line: const Color(0xFF3B3424),
    ink: const Color(0xFFFBF5E6),
    inkSoft: const Color(0xFFB9AD94),
    success: const Color(0xFF34D399),
    partial: const Color(0xFFBEDB5A),
    warning: const Color(0xFFFB923C),
    danger: const Color(0xFFFB7185),
    info: const Color(0xFF38BDF8),
    panel: const Color(0xFF241F14),
    panelStrong: Color.lerp(const Color(0xFF241F14), accent.primaryDark, 0.18)!,
    fill: accent.primaryDark,
    onFill: const Color(0xFF2B2313),
    mark: accent.primaryDark,
  );

  final Color canvas, surface, sunken, line;
  final Color ink, inkSoft;
  final Color success, partial, warning, danger, info;

  /// Ends of the soft gradient behind the menu and the summaries.
  final Color panel, panelStrong;
  final Color fill, onFill, mark;

  @override
  LumoraColors copyWith() => this;

  @override
  LumoraColors lerp(LumoraColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension ThemeContext on BuildContext {
  LumoraColors get colors => Theme.of(this).extension<LumoraColors>()!;
  Color get accent => Theme.of(this).colorScheme.primary;
  TextTheme get text => Theme.of(this).textTheme;

  Color dayColor(DayStatus status) => switch (status) {
    DayStatus.done => colors.success,
    DayStatus.partial => colors.partial,
    DayStatus.missed => colors.danger,
    DayStatus.booked => colors.mark,
    DayStatus.studied => colors.info,
    DayStatus.none => colors.inkSoft,
  };

  Color healthColor(TargetHealth health) => switch (health) {
    TargetHealth.done || TargetHealth.onTrack => colors.success,
    TargetHealth.atRisk => colors.warning,
    TargetHealth.overdue => colors.danger,
    TargetHealth.notStarted => colors.inkSoft,
  };
}
