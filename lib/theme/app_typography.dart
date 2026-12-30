import 'package:flutter/material.dart' as material;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// DM Sans for UI copy. Fraunces for editorial headings.
/// Both families come from the existing `google_fonts` dependency.
class AppTypography {
  AppTypography._();

  static TextTheme textTheme({
    required TextTheme base,
    required Color displayColor,
    required Color bodyColor,
  }) {
    final materialBase = _toMaterialTextTheme(base);
    final ui = _fromMaterialTextTheme(GoogleFonts.dmSansTextTheme(materialBase));
    final editorial =
        _fromMaterialTextTheme(GoogleFonts.frauncesTextTheme(materialBase));

    TextStyle editorialStyle(
      TextStyle? source, {
      required double size,
      required FontWeight weight,
      required double height,
      required double letterSpacing,
    }) {
      return (source ?? const TextStyle()).copyWith(
        fontFamily: editorial.displayLarge?.fontFamily,
        fontFamilyFallback: editorial.displayLarge?.fontFamilyFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: displayColor,
      );
    }

    TextStyle uiStyle(
      TextStyle? source, {
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
      double letterSpacing = 0,
    }) {
      return (source ?? const TextStyle()).copyWith(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? bodyColor,
      );
    }

    return ui.copyWith(
      displayLarge: editorialStyle(
        editorial.displayLarge,
        size: 40,
        weight: FontWeight.w500,
        height: 1.12,
        letterSpacing: -0.8,
      ),
      displayMedium: editorialStyle(
        editorial.displayMedium,
        size: 34,
        weight: FontWeight.w500,
        height: 1.14,
        letterSpacing: -0.6,
      ),
      displaySmall: editorialStyle(
        editorial.displaySmall,
        size: 28,
        weight: FontWeight.w500,
        height: 1.16,
        letterSpacing: -0.4,
      ),
      headlineLarge: editorialStyle(
        editorial.headlineLarge,
        size: 26,
        weight: FontWeight.w500,
        height: 1.2,
        letterSpacing: -0.4,
      ),
      headlineMedium: editorialStyle(
        editorial.headlineMedium,
        size: 22,
        weight: FontWeight.w500,
        height: 1.22,
        letterSpacing: -0.3,
      ),
      headlineSmall: editorialStyle(
        editorial.headlineSmall,
        size: 20,
        weight: FontWeight.w500,
        height: 1.24,
        letterSpacing: -0.2,
      ),
      titleLarge: uiStyle(
        ui.titleLarge,
        size: 18,
        weight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.2,
      ),
      titleMedium: uiStyle(
        ui.titleMedium,
        size: 16,
        weight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.1,
      ),
      titleSmall: uiStyle(
        ui.titleSmall,
        size: 14,
        weight: FontWeight.w600,
        height: 1.3,
      ),
      bodyLarge: uiStyle(
        ui.bodyLarge,
        size: 16,
        weight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: uiStyle(
        ui.bodyMedium,
        size: 15,
        weight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: uiStyle(
        ui.bodySmall,
        size: 13,
        weight: FontWeight.w400,
        height: 1.4,
        color: bodyColor,
      ),
      labelLarge: uiStyle(
        ui.labelLarge,
        size: 14,
        weight: FontWeight.w600,
        height: 1.2,
      ),
      labelMedium: uiStyle(
        ui.labelMedium,
        size: 12,
        weight: FontWeight.w600,
        height: 1.2,
      ),
      labelSmall: uiStyle(
        ui.labelSmall,
        size: 11,
        weight: FontWeight.w600,
        height: 1.2,
      ),
    );
  }

  static material.TextTheme _toMaterialTextTheme(TextTheme theme) {
    return material.TextTheme(
      displayLarge: theme.displayLarge,
      displayMedium: theme.displayMedium,
      displaySmall: theme.displaySmall,
      headlineLarge: theme.headlineLarge,
      headlineMedium: theme.headlineMedium,
      headlineSmall: theme.headlineSmall,
      titleLarge: theme.titleLarge,
      titleMedium: theme.titleMedium,
      titleSmall: theme.titleSmall,
      bodyLarge: theme.bodyLarge,
      bodyMedium: theme.bodyMedium,
      bodySmall: theme.bodySmall,
      labelLarge: theme.labelLarge,
      labelMedium: theme.labelMedium,
      labelSmall: theme.labelSmall,
    );
  }

  static TextTheme _fromMaterialTextTheme(material.TextTheme theme) {
    return TextTheme(
      displayLarge: theme.displayLarge,
      displayMedium: theme.displayMedium,
      displaySmall: theme.displaySmall,
      headlineLarge: theme.headlineLarge,
      headlineMedium: theme.headlineMedium,
      headlineSmall: theme.headlineSmall,
      titleLarge: theme.titleLarge,
      titleMedium: theme.titleMedium,
      titleSmall: theme.titleSmall,
      bodyLarge: theme.bodyLarge,
      bodyMedium: theme.bodyMedium,
      bodySmall: theme.bodySmall,
      labelLarge: theme.labelLarge,
      labelMedium: theme.labelMedium,
      labelSmall: theme.labelSmall,
    );
  }
}
