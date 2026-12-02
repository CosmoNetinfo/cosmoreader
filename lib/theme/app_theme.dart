import 'package:flutter/material.dart';
import 'cosmonet_colors.dart';
import 'text_styles.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CosmonetColors.bgPrimary,
      colorScheme: const ColorScheme.dark(
        primary: CosmonetColors.accentBlue,
        secondary: CosmonetColors.accentPurple,
        surface: CosmonetColors.bgSecondary,
        error: CosmonetColors.error,
        onPrimary: CosmonetColors.onAccent,
        onSecondary: Colors.white,
        onSurface: CosmonetColors.textPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CosmonetColors.bgElevated,
        foregroundColor: CosmonetColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: CosmonetColors.bgSecondary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: CosmonetColors.divider),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CosmonetColors.accentBlue,
          foregroundColor: CosmonetColors.onAccent,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: CosmonetColors.textSecondary)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CosmonetColors.bgSecondary,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: CosmonetColors.divider)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: CosmonetColors.divider)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: CosmonetColors.accentBlue, width: 2)),
      ),
      dividerTheme: const DividerThemeData(
        color: CosmonetColors.divider,
        thickness: 1,
        space: 1,
      ),
      textTheme: TextTheme(
        titleLarge: CosmonetTextStyles.titleLarge,
        titleMedium: CosmonetTextStyles.titleMedium,
        bodyLarge: CosmonetTextStyles.bodyLarge,
        bodyMedium: CosmonetTextStyles.bodyMedium,
        labelSmall: CosmonetTextStyles.labelSmall,
      ),
    );
  }
}
