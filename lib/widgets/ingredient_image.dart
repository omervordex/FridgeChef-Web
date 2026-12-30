import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../api/meal_api.dart';
import '../data/ingredient_catalog.dart';
import '../theme/app_theme.dart';
import 'app_empty_state.dart';

class IngredientImage extends StatelessWidget {
  const IngredientImage({
    super.key,
    required this.name,
    this.size = 48,
    this.fallbackIcon = Icons.kitchen_outlined,
  });

  final String name;
  final double size;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final imageName = IngredientCatalog.imageNameFor(name);
    final url = MealApi.ingredientImageUrl(imageName, small: true);
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholder: (_, _) => SizedBox(
          width: size,
          height: size,
          child: Center(
            child: AppLoading(size: size * 0.35, strokeWidth: 2),
          ),
        ),
        errorWidget: (_, _, _) => Icon(
          fallbackIcon,
          size: size * 0.55,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
