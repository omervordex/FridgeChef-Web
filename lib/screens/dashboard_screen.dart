import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../models/meal.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/recipe_provider.dart';
import '../services/recipe_meta.dart';
import '../theme/app_theme.dart';
import '../theme/app_motion.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/foodsjs_availability_badge.dart';
import 'dishes_3d_screen.dart';

/// Desktop-first kitchen dashboard backed by live providers.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _lastPantryCount = -1;
  String _lastCategory = 'All';
  String _lastArea = 'All';
  bool _dietApplied = false;
  bool _areaApplied = false;
  List<MappedDish> _mappedDishes = const [];
  bool _mappedLoading = true;
  String? _mappedError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMappedDishes());
  }

  Future<void> _loadMappedDishes() async {
    setState(() {
      _mappedLoading = true;
      _mappedError = null;
    });
    try {
      final pantry = context.read<PantryProvider>();
      final dishes = await loadMappedDishes(
        pantryNames: pantry.items.map((e) => e.name).toList(),
        pantryItems: pantry.items,
        limit: 8,
      );
      if (!mounted) return;
      setState(() {
        _mappedDishes = dishes;
        _mappedLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mappedError = e.toString();
        _mappedLoading = false;
      });
    }
  }

  Future<void> _refreshSuggestions() async {
    final pantry = context.read<PantryProvider>();
    await context.read<RecipeProvider>().loadSuggestions(
          pantry.items.map((e) => e.name).toList(),
          pantryItems: pantry.items,
        );
  }

  int _upcomingMealCount(MealPlanProvider plan) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return plan.entries.where((entry) {
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
      return !day.isBefore(today);
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final auth = context.watch<AuthProvider>();
    final pantry = context.watch<PantryProvider>();
    final recipes = context.watch<RecipeProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final plan = context.watch<MealPlanProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final large = AppBreakpoints.isLargeDesktop(width);
    final tablet = AppBreakpoints.isTablet(width);
    final now = DateTime.now();

    if (prefs.ready && !_dietApplied) {
      _dietApplied = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<RecipeProvider>().applyDietDefaults(
              vegetarian: prefs.defaultVegetarian,
              allergens: prefs.defaultExcludeAllergens,
            );
      });
    }

    if (prefs.ready && !_areaApplied) {
      _areaApplied = true;
      final area = prefs.defaultArea;
      if (area != 'All') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<RecipeProvider>().setArea(area);
        });
      }
    }

    if ((pantry.count != _lastPantryCount ||
            recipes.selectedCategory != _lastCategory ||
            recipes.selectedArea != _lastArea) &&
        !pantry.isLoading) {
      _lastPantryCount = pantry.count;
      _lastCategory = recipes.selectedCategory;
      _lastArea = recipes.selectedArea;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshSuggestions();
      });
    }

    final suggestions = recipes.suggestions;
    final recipeCountLabel =
        recipes.isLoading && suggestions.isEmpty ? '—' : '${suggestions.length}';
    final upcoming = plan.ready ? '${_upcomingMealCount(plan)}' : '—';
    final pagePad = large
        ? 36.0
        : tablet
            ? 24.0
            : 28.0;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: RefreshIndicator(
        onRefresh: _refreshSuggestions,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pagePad, 28, pagePad, 40),
              sliver: SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppFadeIn(
                          child: _WelcomeHeader(
                          greeting: s.greetingForHour(now.hour, auth.displayName),
                          dateLabel: s.homeDate(now),
                          overview: s.kitchenOverviewMessage(
                            pantryCount: pantry.count,
                            recipeCount: suggestions.length,
                            recipesReady: !recipes.isLoading ||
                                suggestions.isNotEmpty,
                          ),
                        ),
                        ),
                        const SizedBox(height: 28),
                        AppFadeIn(
                          delay: const Duration(milliseconds: 40),
                          child: _OverviewGrid(
                          pantryValue: pantry.isLoading && pantry.count == 0
                              ? '—'
                              : '${pantry.count}',
                          recipeValue: recipeCountLabel,
                          favoriteValue: favorites.isLoading &&
                                  favorites.count == 0
                              ? '—'
                              : '${favorites.count}',
                          planValue: upcoming,
                          pantryLabel: s.totalPantryIngredients,
                          recipeLabel: s.availableRecipes,
                          favoriteLabel: s.favoriteRecipes,
                          planLabel: s.upcomingMealPlans,
                          onPantry: () => context.go('/pantry'),
                          onRecipes: () => context.go('/discover'),
                          onFavorites: () => context.go('/favorites'),
                          onPlan: () => context.go('/plan'),
                        ),
                        ),
                        const SizedBox(height: 32),
                        AppFadeIn(
                          delay: const Duration(milliseconds: 80),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        Text(
                          s.kitchenWorkspace,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        _FeatureGrid(
                          pantryTitle: s.pantryManagement,
                          pantryBody: s.pantryManagementHint,
                          recipesTitle: s.recipeDiscovery,
                          recipesBody: s.recipeDiscoveryHint,
                          fridgeTitle: s.dishes3d,
                          fridgeBody: s.dishes3dManagementHint,
                          planTitle: s.mealPlanning,
                          planBody: s.mealPlanningHint,
                        ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),
                        AppFadeIn(
                          delay: const Duration(milliseconds: 110),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.exploreDishes3d,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/dishes-3d'),
                              child: Text(s.viewAll3dDishes),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.exploreDishes3dHint,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 14),
                        _DashboardDishes3dSection(
                          loading: _mappedLoading,
                          error: _mappedError,
                          dishes: _mappedDishes.take(4).toList(),
                          onRetry: _loadMappedDishes,
                        ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),
                        AppFadeIn(
                          delay: const Duration(milliseconds: 140),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.recipeDiscovery,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/discover'),
                              child: Text(s.viewAllRecipes),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DiscoverySection(
                          busy: recipes.isLoading,
                          error: recipes.error,
                          matches: suggestions.take(tablet ? 4 : 6).toList(),
                          onRetry: _refreshSuggestions,
                        ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardDishes3dSection extends StatelessWidget {
  const _DashboardDishes3dSection({
    required this.loading,
    required this.error,
    required this.dishes,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final List<MappedDish> dishes;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (loading) {
      return const SizedBox(
        height: 220,
        child: Center(child: AppLoading()),
      );
    }
    if (error != null) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        title: s.loadRecipesFailed,
        message: s.userFacingError(error!),
        actionLabel: s.retry,
        onAction: onRetry,
      );
    }
    if (dishes.isEmpty) {
      return AppEmptyState(
        icon: Icons.view_in_ar_outlined,
        title: s.no3dDishes,
        message: s.no3dDishesHint,
        actionLabel: s.retry,
        onAction: onRetry,
      );
    }

    return SizedBox(
      height: 280,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dishes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          return SizedBox(
            width: 220,
            child: Dish3dCard(dish: dishes[index], compact: true),
          );
        },
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.greeting,
    required this.dateLabel,
    required this.overview,
  });

  final String greeting;
  final String dateLabel;
  final String overview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          dateLabel,
          style: textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          greeting,
          style: textTheme.headlineLarge?.copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(
            overview,
            style: textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({
    required this.pantryValue,
    required this.recipeValue,
    required this.favoriteValue,
    required this.planValue,
    required this.pantryLabel,
    required this.recipeLabel,
    required this.favoriteLabel,
    required this.planLabel,
    required this.onPantry,
    required this.onRecipes,
    required this.onFavorites,
    required this.onPlan,
  });

  final String pantryValue;
  final String recipeValue;
  final String favoriteValue;
  final String planValue;
  final String pantryLabel;
  final String recipeLabel;
  final String favoriteLabel;
  final String planLabel;
  final VoidCallback onPantry;
  final VoidCallback onRecipes;
  final VoidCallback onFavorites;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980
            ? 4
            : constraints.maxWidth >= 620
                ? 2
                : 1;
        final tiles = [
          _OverviewTile(
            icon: Icons.kitchen_outlined,
            value: pantryValue,
            label: pantryLabel,
            onTap: onPantry,
          ),
          _OverviewTile(
            icon: Icons.menu_book_outlined,
            value: recipeValue,
            label: recipeLabel,
            onTap: onRecipes,
          ),
          _OverviewTile(
            icon: Icons.favorite_border_rounded,
            value: favoriteValue,
            label: favoriteLabel,
            onTap: onFavorites,
          ),
          _OverviewTile(
            icon: Icons.calendar_month_outlined,
            value: planValue,
            label: planLabel,
            onTap: onPlan,
          ),
        ];

        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: columns == 1 ? 3.4 : 1.85,
          children: tiles,
        );
      },
    );
  }
}

class _OverviewTile extends StatefulWidget {
  const _OverviewTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  State<_OverviewTile> createState() => _OverviewTileState();
}

class _OverviewTileState extends State<_OverviewTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: _hovered ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant,
          ),
          boxShadow: _hovered ? AppShadows.card(isDark: isDark) : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(widget.icon, size: 20, color: scheme.primary),
                  const Spacer(),
                  Text(
                    widget.value,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({
    required this.pantryTitle,
    required this.pantryBody,
    required this.recipesTitle,
    required this.recipesBody,
    required this.fridgeTitle,
    required this.fridgeBody,
    required this.planTitle,
    required this.planBody,
  });

  final String pantryTitle;
  final String pantryBody;
  final String recipesTitle;
  final String recipesBody;
  final String fridgeTitle;
  final String fridgeBody;
  final String planTitle;
  final String planBody;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: columns == 4
              ? 0.92
              : columns == 2
                  ? 1.35
                  : 2.4,
          children: [
            _FeatureCard(
              icon: Icons.kitchen_outlined,
              title: pantryTitle,
              body: pantryBody,
              onTap: () => context.go('/pantry'),
            ),
            _FeatureCard(
              icon: Icons.travel_explore_outlined,
              title: recipesTitle,
              body: recipesBody,
              onTap: () => context.go('/discover'),
            ),
            _FeatureCard(
              icon: Icons.view_in_ar_outlined,
              title: fridgeTitle,
              body: fridgeBody,
              onTap: () => context.go('/dishes-3d'),
            ),
            _FeatureCard(
              icon: Icons.calendar_month_outlined,
              title: planTitle,
              body: planBody,
              onTap: () => context.go('/plan'),
            ),
          ],
        );
      },
    );
  }
}

class _FeatureCard extends StatefulWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        transform: Matrix4.translationValues(
          0,
          _hovered && !AppMotion.reduce(context) ? -2 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: _hovered
                ? AppColors.champagne.withValues(alpha: 0.7)
                : scheme.outlineVariant,
          ),
          boxShadow: _hovered ? AppShadows.card(isDark: isDark) : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(widget.icon, color: scheme.primary, size: 20),
                  ),
                  const Spacer(),
                  Text(widget.title, style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    widget.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoverySection extends StatelessWidget {
  const _DiscoverySection({
    required this.busy,
    required this.error,
    required this.matches,
    required this.onRetry,
  });

  final bool busy;
  final String? error;
  final List<MealMatch> matches;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    if (busy && matches.isEmpty) {
      return const _DiscoverySkeleton();
    }
    if (error != null && matches.isEmpty) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        title: s.loadRecipesFailed,
        message: s.userFacingError(error!),
        actionLabel: s.retry,
        onAction: onRetry,
      );
    }
    if (matches.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: s.noSuggestions,
        message: s.changeFilters,
        actionLabel: s.refresh,
        onAction: onRetry,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980
            ? 3
            : constraints.maxWidth >= 640
                ? 2
                : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: matches.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: columns == 1 ? 1.35 : 0.82,
          ),
          itemBuilder: (context, index) {
            return _DashboardRecipeCard(match: matches[index]);
          },
        );
      },
    );
  }
}

class _DiscoverySkeleton extends StatelessWidget {
  const _DiscoverySkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: columns * 2,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (_, _) {
            return DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardRecipeCard extends StatefulWidget {
  const _DashboardRecipeCard({required this.match});

  final MealMatch match;

  @override
  State<_DashboardRecipeCard> createState() => _DashboardRecipeCardState();
}

class _DashboardRecipeCardState extends State<_DashboardRecipeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = widget.match.meal;
    final meta = RecipeMeta.of(meal);
    final favorites = context.watch<FavoritesProvider>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final saved = favorites.isFavorite(meal.id);
    final subtitle = [
      if (meal.category.isNotEmpty) meal.category,
      if (meal.area.isNotEmpty) meal.area,
      s.minutesShort(meta.prepMinutes),
    ].join(' · ');

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: _hovered && !AppMotion.reduce(context)
              ? AppShadows.card(isDark: isDark)
              : null,
        ),
        child: Material(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                context.push('/recipe/${meal.id}', extra: widget.match),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _RecipePhoto(url: meal.thumbnail),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x14302820),
                              Color(0x00302820),
                              Color(0x66302820),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: FoodsJsAvailabilityBadge(meal: meal),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: scheme.surfaceContainerLowest
                              .withValues(alpha: 0.92),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: saved ? s.favorites : s.addToFavorites,
                            onPressed: () {
                              context
                                  .read<FavoritesProvider>()
                                  .toggleFavorite(meal);
                            },
                            icon: Icon(
                              saved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: saved ? scheme.error : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meal.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall,
                        ),
                        const Spacer(),
                        Text(
                          s.matchPercent(widget.match.matchPercent),
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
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

class _RecipePhoto extends StatelessWidget {
  const _RecipePhoto({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (url.isEmpty) {
      return ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Icon(
          Icons.restaurant_rounded,
          color: scheme.onSurfaceVariant,
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: 720,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (_, _) => ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: const Center(child: AppLoading(size: 22)),
      ),
      errorWidget: (_, _, _) => ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}
