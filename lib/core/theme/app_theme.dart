import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import 'app_colors.dart';

abstract final class AppTheme {
  static const fontFamily = 'Lexend';
  static const codeFont = 'JetBrains Mono';
  static const radius = 18.0;

  static ThemeData light(AccentTheme accent) {
    final palette = AccentPalette.of(accent);
    return _build(Brightness.light, palette, LumoraColors.light(palette));
  }

  static ThemeData dark(AccentTheme accent) {
    final palette = AccentPalette.of(accent);
    return _build(Brightness.dark, palette, LumoraColors.dark(palette));
  }

  static ThemeData _build(
    Brightness brightness,
    AccentPalette palette,
    LumoraColors c,
  ) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? palette.primaryDark : palette.primary;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: isDark ? c.onFill : Colors.white,
          surface: c.surface,
          onSurface: c.ink,
          onSurfaceVariant: c.inkSoft,
          outline: c.line,
          outlineVariant: c.line,
          error: c.danger,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: c.canvas,
      visualDensity: VisualDensity.compact,
      textTheme: _text(c),
      extensions: [c],
      dividerTheme: DividerThemeData(color: c.line, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.fill,
          foregroundColor: c.onFill,
          shape: shape,
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: _style(14, FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape,
          side: BorderSide(color: c.line),
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          textStyle: _style(14, FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape,
          textStyle: _style(14, FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isDark ? c.sunken : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: _style(14, FontWeight.w400, c.inkSoft),
        labelStyle: _style(14, FontWeight.w400, c.inkSoft),
        border: border(c.line),
        enabledBorder: border(c.line),
        focusedBorder: border(c.mark, 2),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.canvas,
        selectedColor: Color.alphaBlend(
          c.fill.withValues(alpha: isDark ? 0.24 : palette.tint + 0.04),
          c.canvas,
        ),
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: _style(13, FontWeight.w500, c.ink),
        showCheckmark: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(color: c.surface, shape: shape),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onFill : c.inkSoft,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.fill : c.sunken,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.fill : null,
        ),
        checkColor: WidgetStatePropertyAll(c.onFill),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: c.inkSoft, width: 1.6),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
        width: 400,
      ),
    );
  }

  static TextStyle _style(
    double size,
    FontWeight weight, [
    Color? color,
    double? height,
  ]) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: 0,
  );

  static TextTheme _text(LumoraColors c) => TextTheme(
    headlineMedium: _style(28, FontWeight.w600, c.ink, 1.2),
    headlineSmall: _style(23, FontWeight.w600, c.ink, 1.25),
    titleLarge: _style(19, FontWeight.w600, c.ink, 1.3),
    titleMedium: _style(16, FontWeight.w600, c.ink, 1.35),
    titleSmall: _style(14, FontWeight.w500, c.ink, 1.35),
    bodyLarge: _style(15, FontWeight.w400, c.ink, 1.5),
    bodyMedium: _style(14, FontWeight.w400, c.ink, 1.45),
    bodySmall: _style(12.5, FontWeight.w400, c.inkSoft, 1.4),
    labelLarge: _style(14, FontWeight.w500, c.ink),
    labelMedium: _style(12, FontWeight.w500, c.inkSoft),
    labelSmall: _style(11, FontWeight.w500, c.inkSoft),
  );
}
