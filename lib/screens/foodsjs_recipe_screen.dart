import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../foodsjs/foodsjs_recipe_map.dart';
import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/foodsjs_viewer.dart';

/// Recipe-linked FoodsJS viewer for Chrome / Flutter Web.
///
/// Recipe photography stays on Recipe Detail. This screen reuses the
/// isolated FoodsJS viewer and makes the approximate nature of a match clear.
class FoodsJsRecipeScreen extends StatelessWidget {
  const FoodsJsRecipeScreen({
    super.key,
    required this.match,
    this.usePlatformView = true,
  });

  final MealMatch match;
  final bool usePlatformView;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = match.meal;
    final mapping = FoodsJsRecipeMap.forMeal(meal);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(s.viewIn3d),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => _returnToRecipe(context, meal.id),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: mapping == null
          ? AppEmptyState(
              icon: Icons.view_in_ar_outlined,
              title: s.threeDUnavailableTitle,
              message: s.threeDUnavailableBody,
              actionLabel: s.backToRecipe,
              onAction: () => _returnToRecipe(context, meal.id),
            )
          : Column(
              children: [
                Expanded(
                  child: FoodsJsViewer(
                    kind: mapping.kind,
                    usePlatformView: usePlatformView,
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.name,
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _shortDescription(meal),
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          mapping.approximate
                              ? s.threeDApproximate(mapping.dishTitle)
                              : s.threeDVisualMatch(mapping.dishTitle),
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.threeDControlsHint,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _returnToRecipe(context, meal.id),
                            icon: const Icon(Icons.menu_book_outlined),
                            label: Text(s.backToRecipe),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  static void _returnToRecipe(BuildContext context, String mealId) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/recipe/$mealId');
  }

  static String _shortDescription(Meal meal) {
    final instructions = meal.instructions.trim();
    if (instructions.isEmpty) {
      return [
        if (meal.category.isNotEmpty) meal.category,
        if (meal.area.isNotEmpty) meal.area,
      ].join(' · ');
    }
    final sentences = instructions
        .split(RegExp(r'[\n.]+'))
        .map((e) => e.trim())
        .where((e) => e.length > 24)
        .take(2)
        .toList();
    if (sentences.isEmpty) return instructions;
    return sentences.join('. ');
  }
}
