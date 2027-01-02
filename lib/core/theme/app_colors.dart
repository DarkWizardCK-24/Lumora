import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/day_service.dart';
import '../services/target_service.dart';

/// Brand colours of one accent theme.
class AccentPalette {
  const AccentPalette({
    required this.primary,
    required this.primaryDark,
    required this.deep,
    required this.glow,
  });

  /// Buttons and highlights on light backgrounds.
  final Color primary;

  /// The same role on dark backgrounds.
  final Color primaryDark;

  /// Sidebar and hero background.
  final Color deep;

  /// Progress arcs on top of [deep].
  final Color glow;

  static AccentPalette of(AccentTheme theme) => switch (theme) {
    AccentTheme.indigo => const AccentPalette(
      primary: Color(0xFF4338CA),
      primaryDark: Color(0xFFA5B4FC),
      deep: Color(0xFF272367),
      glow: Color(0xFF5EEAB5),
    ),
    AccentTheme.purple => const AccentPalette(
      primary: Color(0xFF7E22CE),
      primaryDark: Color(0xFFD8B4FE),
      deep: Color(0xFF421A66),
      glow: Color(0xFFFFC857),
    ),
    AccentTheme.green => const AccentPalette(
      primary: Color(0xFF047857),
      primaryDark: Color(0xFF6EE7B7),
      deep: Color(0xFF0C4337),
      glow: Color(0xFFFFD166),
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
    required this.warning,
    required this.danger,
    required this.info,
    required this.deep,
    required this.glow,
  });

  factory LumoraColors.light(AccentPalette accent) => LumoraColors(
    canvas: const Color(0xFFF5F5FB),
    surface: Colors.white,
    sunken: const Color(0xFFEEEEF7),
    line: const Color(0xFFE0E0EE),
    ink: const Color(0xFF1B1A3A),
    inkSoft: const Color(0xFF5D5C7A),
    success: const Color(0xFF047857),
    warning: const Color(0xFFB45309),
    danger: const Color(0xFFBE123C),
    info: const Color(0xFF0369A1),
    deep: accent.deep,
    glow: accent.glow,
  );

  factory LumoraColors.dark(AccentPalette accent) => LumoraColors(
    canvas: const Color(0xFF12121F),
    surface: const Color(0xFF1C1C2E),
    sunken: const Color(0xFF27273C),
    line: const Color(0xFF34344C),
    ink: const Color(0xFFEFEFFA),
    inkSoft: const Color(0xFFA9A9C6),
    success: const Color(0xFF34D399),
    warning: const Color(0xFFFBBF24),
    danger: const Color(0xFFFB7185),
    info: const Color(0xFF38BDF8),
    deep: accent.deep,
    glow: accent.glow,
  );

  final Color canvas, surface, sunken, line;
  final Color ink, inkSoft;
  final Color success, warning, danger, info;
  final Color deep, glow;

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
    DayStatus.partial => colors.warning,
    DayStatus.missed => colors.danger,
    DayStatus.booked => accent,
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
