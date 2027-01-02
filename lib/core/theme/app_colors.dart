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
    this.tint = 0.1,
  });

  /// Links, icons and other small accents on light backgrounds.
  final Color primary;

  /// The same role on dark backgrounds.
  final Color primaryDark;

  /// Buttons and selected items, with [onFill] on top.
  final Color fill, onFill;

  /// Focus borders and chart bars. Progress itself is always green.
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
      tint: 0.3,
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
    required this.highlight,
    required this.panel,
    required this.panelStrong,
    required this.fill,
    required this.onFill,
    required this.mark,
  });

  /// White pages and white cards with a fine cool outline.
  factory LumoraColors.light(AccentPalette accent) => LumoraColors(
    canvas: Colors.white,
    surface: Colors.white,
    sunken: const Color(0xFFEFF0F7),
    line: const Color(0xFFE4E5F0),
    ink: const Color(0xFF1E1B3A),
    inkSoft: const Color(0xFF5D6078),
    success: const Color(0xFF047857),
    partial: const Color(0xFFD97706),
    warning: const Color(0xFFB45309),
    danger: const Color(0xFFBE123C),
    info: const Color(0xFF0369A1),
    highlight: const Color(0xFFF59E0B),
    panel: const Color(0xFFFAFAFF),
    panelStrong: Color.lerp(Colors.white, accent.fill, accent.tint)!,
    fill: accent.fill,
    onFill: accent.onFill,
    mark: accent.mark,
  );

  factory LumoraColors.dark(AccentPalette accent) => LumoraColors(
    canvas: const Color(0xFF12121F),
    surface: const Color(0xFF1C1C2E),
    sunken: const Color(0xFF2A2A40),
    line: const Color(0xFF34344C),
    ink: const Color(0xFFEFEFFA),
    inkSoft: const Color(0xFFA9A9C6),
    success: const Color(0xFF34D399),
    partial: const Color(0xFFFBBF24),
    warning: const Color(0xFFFBBF24),
    danger: const Color(0xFFFB7185),
    info: const Color(0xFF38BDF8),
    highlight: const Color(0xFFFBBF24),
    panel: const Color(0xFF1F1F33),
    panelStrong: Color.lerp(const Color(0xFF1F1F33), accent.primaryDark, 0.16)!,
    fill: accent.primaryDark,
    onFill: const Color(0xFF1B1A3A),
    mark: accent.primaryDark,
  );

  final Color canvas, surface, sunken, line;
  final Color ink, inkSoft;
  final Color success, partial, warning, danger, info;

  /// A small warm accent: the streak, favourites and what is on right now.
  final Color highlight;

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
