import 'package:flutter/material.dart';
import 'cosmonet_colors.dart';

class CosmonetTextStyles {
  static TextStyle get titleLarge => const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: CosmonetColors.textPrimary,
      );

  static TextStyle get titleMedium => const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: CosmonetColors.textPrimary,
      );

  static TextStyle get bodyLarge => const TextStyle(
        fontSize: 16,
        color: CosmonetColors.textPrimary,
      );

  static TextStyle get bodyMedium => const TextStyle(
        fontSize: 14,
        color: CosmonetColors.textSecondary,
      );

  static TextStyle get labelSmall => const TextStyle(
        fontSize: 12,
        color: CosmonetColors.textSecondary,
      );

  static TextStyle get codeStyle => const TextStyle(
        fontFeatures: [FontFeature.tabularFigures()],
        fontSize: 12,
        color: CosmonetColors.accentCyan,
      );
}
