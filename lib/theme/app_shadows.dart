import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Soft kitchen shadows. One elevation is enough for cards and sheets.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> card({required bool isDark}) {
    return [
      BoxShadow(
        color: (isDark ? Colors.black : AppColors.espresso).withValues(
          alpha: isDark ? 0.28 : 0.06,
        ),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ];
  }

  static List<BoxShadow> nav({required bool isDark}) {
    return [
      BoxShadow(
        color: (isDark ? Colors.black : AppColors.espresso).withValues(
          alpha: isDark ? 0.32 : 0.05,
        ),
        blurRadius: 18,
        offset: const Offset(0, -4),
      ),
    ];
  }
}
