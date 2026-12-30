import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../api/meal_api.dart';
import '../foodsjs/foodsjs_recipe_map.dart';
import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../layout/web_page_frame.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../providers/pantry_provider.dart';
import '../services/match_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/foodsjs_availability_badge.dart';
import '../widgets/screen_header.dart';

class MappedDish {
  const MappedDish({
    required this.meal,
    required this.match,
    required this.mapping,
  });

  final Meal meal;
  final MealMatch match;
  final FoodsJsRecipeMapping mapping;
}

Future<List<MappedDish>> loadMappedDishes({
  required List<String> pantryNames,
  required List<Ingredient> pantryItems,
  int? limit,
}) async {
  final ids = FoodsJsRecipeMap.mappedMealIds;
  final meals = await MealApi().lookupMany(
    ids,
    limit: limit ?? ids.length,
  );
  final dishes = <MappedDish>[];
  for (final meal in meals) {
    final mapping = FoodsJsRecipeMap.forMeal(meal);
    if (mapping == null) continue;
    dishes.add(
      MappedDish(
        meal: meal,
        mapping: mapping,
        match: MatchService.matchMeal(
          meal: meal,
          pantryNames: pantryNames,
          pantryItems: pantryItems,
        ),
      ),
    );
  }
  return dishes;
}

/// Dedicated FoodsJS catalog. Models load only after a dish is opened.
class Dishes3dScreen extends StatefulWidget {
  const Dishes3dScreen({super.key});

  @override
  State<Dishes3dScreen> createState() => _Dishes3dScreenState();
}

class _Dishes3dScreenState extends State<Dishes3dScreen> {
  List<MappedDish> _dishes = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pantry = context.read<PantryProvider>();
      final dishes = await loadMappedDishes(
        pantryNames: pantry.items.map((e) => e.name).toList(),
        pantryItems: pantry.items,
      );
      if (!mounted) return;
      setState(() {
        _dishes = dishes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final desktop = AppBreakpoints.useDesktopShell(width);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final mobileBottomPad = desktop ? 32.0 : 24 + bottomSafe;

    return Scaffold(
      body: WebPageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: s.dishes3d,
              subtitle: s.dishes3dHint,
              leading: desktop
                  ? null
                  : IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: AppLoading())
                  : _error != null
                      ? AppEmptyState(
                          icon: Icons.wifi_off_rounded,
                          title: s.loadRecipesFailed,
                          message: s.userFacingError(_error!),
                          actionLabel: s.retry,
                          onAction: _load,
                        )
                      : _dishes.isEmpty
                          ? AppEmptyState(
                              icon: Icons.view_in_ar_outlined,
                              title: s.no3dDishes,
                              message: s.no3dDishesHint,
                              actionLabel: s.retry,
                              onAction: _load,
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final columns =
                                    WebPageFrame.gridColumns(constraints.maxWidth);
                                return GridView.builder(
                                  padding: EdgeInsets.fromLTRB(
                                    24,
                                    8,
                                    24,
                                    mobileBottomPad,
                                  ),
                                  itemCount: _dishes.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 16,
                                    crossAxisSpacing: 16,
                                    childAspectRatio: columns == 1 ? 1.15 : 0.78,
                                  ),
                                  itemBuilder: (context, index) {
                                    return Dish3dCard(dish: _dishes[index]);
                                  },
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

class Dish3dCard extends StatelessWidget {
  const Dish3dCard({super.key, required this.dish, this.compact = false});

  final MappedDish dish;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = dish.meal;
    final mapping = dish.mapping;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppHoverLift(
      child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: Material(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/recipe/${meal.id}', extra: dish.match),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: compact ? 5 : 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    meal.thumbnail.isEmpty
                        ? ColoredBox(
                            color: scheme.surfaceContainerHighest,
                            child: const Icon(Icons.restaurant_rounded),
                          )
                        : CachedNetworkImage(
                            imageUrl: meal.thumbnail,
                            fit: BoxFit.cover,
                            memCacheWidth: 640,
                          ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: FoodsJsAvailabilityBadge(meal: meal),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: compact ? 5 : 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mapping.approximate
                            ? s.approximate3dMatch
                            : s.exact3dMatch,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(
                            '/recipe/${meal.id}/view-3d',
                            extra: dish.match,
                          ),
                          icon: const Icon(Icons.view_in_ar_outlined, size: 18),
                          label: Text(s.viewIn3d),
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
