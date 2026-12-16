import 'package:flutter/material.dart';
import '../colors/app_colors.dart';

/// [seed] recolours the whole app; [amoled] swaps the dark theme's greys for true black.
ThemeData buildTheme(Brightness b, {Color seed = Palette.brand, bool amoled = false}) {
  final dark = b == Brightness.dark;
  final black = dark && amoled;
  final surface = black ? const Color(0xFF0A0A0A) : (dark ? const Color(0xFF111827) : Palette.surface);
  final background = black ? Colors.black : (dark ? const Color(0xFF0B1220) : Palette.bg);
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: b, surface: surface)
      .copyWith(primary: dark ? _darkPrimary(seed) : seed, secondary: Palette.brandBlue);
  final border = black ? const Color(0xFF1F1F1F) : (dark ? const Color(0xFF263244) : Palette.border);
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    dividerTheme: DividerThemeData(color: border, space: 1),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: dark ? 0 : 3,
      shadowColor: const Color(0xFF3B3FB5).withValues(alpha: 0.13),
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg), side: BorderSide(color: border.withValues(alpha: 0.6))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Palette.brand.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: Palette.brand.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)),
    ),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: const Color(0xFF14192E), borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: black ? const Color(0xFF111111) : (dark ? const Color(0xFF16202F) : const Color(0xFFF8FAFC)),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm), borderSide: BorderSide(color: border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm), borderSide: BorderSide(color: border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm), borderSide: BorderSide(color: scheme.primary, width: 1.6)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 46),
        elevation: 0,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 46),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
      ),
    ),
    chipTheme: ChipThemeData(
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: border),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: 0.16),
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
    }),
    textTheme: Typography.blackMountainView.apply(
      fontFamily: 'Manrope',
      bodyColor: dark ? const Color(0xFFE2E8F0) : Palette.ink,
      displayColor: dark ? const Color(0xFFE2E8F0) : Palette.ink,
    ),
  );
}

/// Brightens a seed for dark surfaces. The default brand keeps its hand-picked cyan.
Color _darkPrimary(Color seed) {
  if (seed == Palette.brand) return const Color(0xFF818CF8);
  final hsl = HSLColor.fromColor(seed);
  return hsl.withLightness(hsl.lightness.clamp(0.62, 0.75)).withSaturation((hsl.saturation * 0.95).clamp(0.0, 1.0)).toColor();
}
