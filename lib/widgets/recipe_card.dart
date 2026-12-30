import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../services/recipe_meta.dart';
import '../theme/app_theme.dart';
import 'app_empty_state.dart';
import 'app_motion_widgets.dart';
import 'foodsjs_availability_badge.dart';

/// Compact recipe tile designed for a 2-column home grid.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.match,
    this.showSelectionStats = false,
  });

  final MealMatch match;
  final bool showSelectionStats;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = match.meal;
    final meta = RecipeMeta.of(meal);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showStats = showSelectionStats && match.selectedTotal > 0;
    final heroTag = 'meal-hero-${meal.id}';
    final radius = BorderRadius.circular(AppRadius.lg);

    return AppHoverLift(
      child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: Material(
        color: colorScheme.surfaceContainerLowest,
        elevation: 0,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/recipe/${meal.id}', extra: match),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: heroTag,
                      child: meal.thumbnail.isEmpty
                          ? ColoredBox(
                              color: colorScheme.surfaceContainerHighest,
                              child: Icon(
                                Icons.restaurant_rounded,
                                size: 36,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: meal.thumbnail,
                              fit: BoxFit.cover,
                              memCacheWidth: 480,
                              fadeInDuration: const Duration(milliseconds: 180),
                              placeholder: (_, _) => ColoredBox(
                                color: colorScheme.surfaceContainerHighest,
                                child: const Center(
                                  child: AppLoading(size: 22),
                                ),
                              ),
                              errorWidget: (_, _, _) => ColoredBox(
                                color: colorScheme.surfaceContainerHighest,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x33302820),
                            Color(0x00000000),
                            Color(0x66302820),
                          ],
                          stops: [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: FoodsJsAvailabilityBadge(meal: meal),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: match.readyToCook
                              ? colorScheme.secondary
                              : colorScheme.primary,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '${match.matchPercent}%',
                          style: textTheme.labelSmall?.copyWith(
                            color: match.readyToCook
                                ? colorScheme.onSecondary
                                : colorScheme.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Row(
                        children: [
                          _MetaPill(
                            icon: Icons.schedule_rounded,
                            label: s.minutesShort(meta.prepMinutes),
                          ),
                          const SizedBox(width: 6),
                          _MetaPill(
                            icon: Icons.local_fire_department_outlined,
                            label: s.caloriesShort(meta.calories),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const Spacer(),
                      if (showStats)
                        Text(
                          s.selectedUsedCount(
                            match.selectedUsedCount,
                            match.selectedTotal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (showStats) const SizedBox(height: 2),
                      Text(
                        showStats && match.missingEssentialCount > 0
                            ? s.missingEssentialCount(
                                match.missingEssentialCount,
                              )
                            : meal.category.isNotEmpty
                                ? meal.category
                                : (meal.area.isNotEmpty ? meal.area : 'Recipe'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.espresso.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.white),
          const SizedBox(width: 3),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
