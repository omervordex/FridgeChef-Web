import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../models/ingredient.dart';
import '../theme/app_theme.dart';
import 'ingredient_image.dart';

/// 2D pantry shelves used when WebGL is unavailable.
class SmartFridgeFallback extends StatelessWidget {
  const SmartFridgeFallback({
    super.key,
    required this.items,
    this.isLoading = false,
  });

  final List<Ingredient> items;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final visible = items.take(12).toList();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFBF4), AppColors.ivory, AppColors.cream],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.ivoryLine),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.smartFridge,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.espresso,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              s.smartFridgeFallback,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.espressoMuted,
                  ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isLoading && visible.isEmpty
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    )
                  : visible.isEmpty
                  ? Center(
                      child: Text(
                        s.pantryEmptyTitle,
                        style: const TextStyle(color: AppColors.espressoMuted),
                      ),
                    )
                  : GridView.builder(
                      itemCount: visible.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (context, index) {
                        final item = visible[index];
                        final tone = item.isExpired
                            ? AppColors.error
                            : item.isExpiringSoon
                                ? AppColors.champagne
                                : AppColors.sage;
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tone, width: 1.4),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(
                              children: [
                                Expanded(
                                  child: IngredientImage(
                                    name: item.name,
                                    size: 42,
                                  ),
                                ),
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  item.quantity,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.espressoMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
