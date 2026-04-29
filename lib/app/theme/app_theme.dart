import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF2459D6),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFDCE5FF),
      onPrimaryContainer: Color(0xFF102A66),
      secondary: Color(0xFF4B5563),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFE5E7EB),
      onSecondaryContainer: Color(0xFF111827),
      tertiary: Color(0xFF067647),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFD3F8DF),
      onTertiaryContainer: Color(0xFF054F31),
      error: Color(0xFFB42318),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFEE4E2),
      onErrorContainer: Color(0xFF7A271A),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF111827),
      surfaceContainerHighest: Color(0xFFEEF1F5),
      onSurfaceVariant: Color(0xFF4B5563),
      outline: Color(0xFFD0D5DD),
      outlineVariant: Color(0xFFE5E7EB),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF222832),
      onInverseSurface: Color(0xFFF4F6F8),
      inversePrimary: Color(0xFF8EAAFF),
    );

    return _base(
      colorScheme,
    ).copyWith(scaffoldBackgroundColor: const Color(0xFFF7F8FA));
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF8EAAFF),
      onPrimary: Color(0xFF08245F),
      primaryContainer: Color(0xFF173B8F),
      onPrimaryContainer: Color(0xFFE6ECFF),
      secondary: Color(0xFFAEB6C2),
      onSecondary: Color(0xFF111827),
      secondaryContainer: Color(0xFF394150),
      onSecondaryContainer: Color(0xFFF4F6F8),
      tertiary: Color(0xFF75E0A7),
      onTertiary: Color(0xFF053321),
      tertiaryContainer: Color(0xFF075E45),
      onTertiaryContainer: Color(0xFFD3F8DF),
      error: Color(0xFFFDA29B),
      onError: Color(0xFF7A271A),
      errorContainer: Color(0xFF912018),
      onErrorContainer: Color(0xFFFFDAD6),
      surface: Color(0xFF171B22),
      onSurface: Color(0xFFF4F6F8),
      surfaceContainerHighest: Color(0xFF222832),
      onSurfaceVariant: Color(0xFFC4CBD5),
      outline: Color(0xFF394150),
      outlineVariant: Color(0xFF2F3744),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFF4F6F8),
      onInverseSurface: Color(0xFF171B22),
      inversePrimary: Color(0xFF2459D6),
    );

    return _base(
      colorScheme,
    ).copyWith(scaffoldBackgroundColor: const Color(0xFF101318));
  }

  static ThemeData _base(ColorScheme colorScheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: colorScheme.surface,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    );
  }
}
