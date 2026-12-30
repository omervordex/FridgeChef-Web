import 'package:material_ui/material_ui.dart';

import '../foodsjs/foodsjs_recipe_map.dart';
import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../theme/app_theme.dart';

/// Small 3D availability mark for recipe cards and lists.
///
/// Visibility comes only from [FoodsJsRecipeMap]. Unsupported recipes render
/// nothing, so photography and layout stay unchanged.
class FoodsJsAvailabilityBadge extends StatelessWidget {
  const FoodsJsAvailabilityBadge({
    super.key,
    this.meal,
    this.mealId,
    this.mealName,
    this.category,
    this.compact = false,
  });

  final Meal? meal;
  final String? mealId;
  final String? mealName;
  final String? category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mapping = meal != null
        ? FoodsJsRecipeMap.forMeal(meal!)
        : FoodsJsRecipeMap.forRecipe(
            id: mealId,
            name: mealName,
            category: category,
          );
    if (mapping == null) return const SizedBox.shrink();

    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.espressoNight.withValues(alpha: 0.82)
        : AppColors.ivory.withValues(alpha: 0.94);
    final foreground = isDark ? AppColors.champagneNight : AppColors.espresso;
    final border = isDark
        ? AppColors.champagneNight.withValues(alpha: 0.55)
        : AppColors.champagne.withValues(alpha: 0.7);

    return Semantics(
      label: s.threeDAvailable,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 3 : 4,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: isDark ? 0.28 : 0.12),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.view_in_ar_outlined,
              size: compact ? 11 : 12,
              color: foreground,
            ),
            SizedBox(width: compact ? 3 : 4),
            Text(
              s.threeDBadge,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    fontSize: compact ? 10 : 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
