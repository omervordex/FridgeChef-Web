import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/recipe_provider.dart';
import '../services/recipe_meta.dart';
import '../layout/web_page_frame.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_card.dart';
import '../foodsjs/foodsjs_recipe_map.dart';
import '../theme/app_motion.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/app_overlays.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/foodsjs_availability_badge.dart';
import '../widgets/ingredient_image.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  int _lastPantryCount = -1;
  String _lastCategory = 'All';
  String _lastArea = 'All';
  late final AnimationController _entrance;

  bool _dietApplied = false;
  bool _areaApplied = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduce(context)) {
      _entrance.value = 1;
      return;
    }
    if (_entrance.status == AnimationStatus.dismissed) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _refreshSuggestions() async {
    final pantry = context.read<PantryProvider>();
    await context.read<RecipeProvider>().loadSuggestions(
          pantry.items.map((e) => e.name).toList(),
          pantryItems: pantry.items,
        );
  }

  void _submitSearch(String value) {
    final pantry = context.read<PantryProvider>();
    context.read<RecipeProvider>().search(
          value,
          pantry.items.map((e) => e.name).toList(),
          pantryItems: pantry.items,
        );
  }

  Future<void> _showFiltersSheet() async {
    final s = AppStrings.read(context);
    await showAppModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final provider = context.watch<RecipeProvider>();
            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.pageCompact + MediaQuery.paddingOf(context).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.filters,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilterChip(
                      selected: provider.almostCookableOnly,
                      label: Text(s.almostCookable),
                      onSelected: (value) {
                        provider.setAlmostCookableOnly(value);
                        setLocal(() {});
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(s.cuisine, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final area in RecipeProvider.areas)
                          ChoiceChip(
                            selected: provider.selectedArea == area,
                            label: Text(s.areaLabel(area)),
                            onSelected: (_) {
                              provider.setArea(area);
                              setLocal(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(s.prepTime, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        for (final entry in [
                          (PrepTimeFilter.any, s.all),
                          (PrepTimeFilter.under30, s.under30min),
                          (PrepTimeFilter.under60, s.under60min),
                          (PrepTimeFilter.over60, s.over60min),
                        ])
                          ChoiceChip(
                            selected: provider.prepFilter == entry.$1,
                            label: Text(entry.$2),
                            onSelected: (_) {
                              provider.setPrepFilter(entry.$1);
                              setLocal(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      s.difficulty,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        ChoiceChip(
                          selected: provider.difficultyFilter == null,
                          label: Text(s.all),
                          onSelected: (_) {
                            provider.setDifficultyFilter(null);
                            setLocal(() {});
                          },
                        ),
                        for (final entry in [
                          (RecipeDifficulty.easy, s.easy),
                          (RecipeDifficulty.medium, s.medium),
                          (RecipeDifficulty.hard, s.hard),
                        ])
                          ChoiceChip(
                            selected: provider.difficultyFilter == entry.$1,
                            label: Text(entry.$2),
                            onSelected: (_) {
                              provider.setDifficultyFilter(entry.$1);
                              setLocal(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilterChip(
                      selected: provider.vegetarianOnly,
                      label: Text(s.vegetarian),
                      onSelected: (v) {
                        provider.setVegetarianOnly(v);
                        setLocal(() {});
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      s.allergens,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final entry in [
                          (RecipeAllergen.dairy, s.dairyAllergen),
                          (RecipeAllergen.egg, s.eggAllergen),
                          (RecipeAllergen.gluten, s.glutenAllergen),
                          (RecipeAllergen.nut, s.nutAllergen),
                          (RecipeAllergen.shellfish, s.shellfishAllergen),
                          (RecipeAllergen.soy, s.soyAllergen),
                        ])
                          FilterChip(
                            selected:
                                provider.excludeAllergens.contains(entry.$1),
                            label: Text(entry.$2),
                            onSelected: (_) {
                              provider.toggleExcludeAllergen(entry.$1);
                              setLocal(() {});
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () {
                            provider.clearAdvancedFilters();
                            provider.setAlmostCookableOnly(false);
                            setLocal(() {});
                          },
                          child: Text(s.clearFilters),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(s.save),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final auth = context.watch<AuthProvider>();
    final pantry = context.watch<PantryProvider>();
    final recipes = context.watch<RecipeProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final topInset = MediaQuery.paddingOf(context).top;
    final now = DateTime.now();
    final wide = WebPageFrame.isWide(context);
    final discoverMode = GoRouterState.of(context).uri.path == '/discover';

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

    final showingSearch = recipes.lastQuery.isNotEmpty;
    final list = showingSearch ? recipes.searchResults : recipes.suggestions;
    final busy = (showingSearch && recipes.isSearching) ||
        (!showingSearch && recipes.isLoading);
    final filterActive = recipes.hasAdvancedFilters ||
        recipes.almostCookableOnly ||
        recipes.selectedArea != 'All';
    final featured = list.isEmpty
        ? null
        : (list.where((e) => e.readyToCook).isNotEmpty
            ? list.firstWhere((e) => e.readyToCook)
            : list.first);
    final recommended = featured == null
        ? list
        : list.where((e) => e.meal.id != featured.meal.id).toList();
    final expiringToday =
        prefs.notifyExpiry ? pantry.expiringToday : const <Ingredient>[];
    final expiring = prefs.notifyExpiry
        ? pantry.expiringSoon.where((e) => !e.isExpiringToday).toList()
        : const <Ingredient>[];
    final expiringCount = {
      ...expiringToday.map((e) => e.id),
      ...expiring.map((e) => e.id),
    }.length;
    final query = recipes.lastQuery.toLowerCase();
    final pantryMatches = showingSearch
        ? pantry.items
            .where((e) => e.name.toLowerCase().contains(query))
            .toList()
        : const <Ingredient>[];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: WebPageFrame(
        child: RefreshIndicator(
        onRefresh: _refreshSuggestions,
        edgeOffset: topInset + 8,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  topInset + AppSpacing.md,
                  AppSpacing.page,
                  0,
                ),
                child: _HomeEntrance(
                  animation: _entrance,
                  interval: const Interval(0, 0.35, curve: Curves.easeOut),
                  child: _HomeHeader(
                    greeting: discoverMode
                        ? s.discoverRecipes
                        : s.greetingForHour(now.hour, auth.displayName),
                    dateLabel: discoverMode ? s.recipeDiscoveryHint : s.homeDate(now),
                    initial: auth.displayName.isNotEmpty
                        ? auth.displayName[0].toUpperCase()
                        : 'C',
                    profileTooltip: s.profile,
                    onProfile: () => context.go('/profile'),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                child: _HomeEntrance(
                  animation: _entrance,
                  interval: const Interval(0.08, 0.42, curve: Curves.easeOut),
                  child: _HomeSearchBar(
                    controller: _searchController,
                    hint: s.searchRecipesAndIngredients,
                    filterTooltip: s.filters,
                    filterActive: filterActive,
                    showClear: recipes.lastQuery.isNotEmpty,
                    onSubmitted: _submitSearch,
                    onClear: () {
                      _searchController.clear();
                      context.read<RecipeProvider>().clearSearch();
                    },
                    onFilter: _showFiltersSheet,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                120,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showingSearch) ...[
                      if (pantryMatches.isNotEmpty) ...[
                        _HomeEntrance(
                          animation: _entrance,
                          interval:
                              const Interval(0.12, 0.5, curve: Curves.easeOut),
                          child: _PantryMatchRow(
                            title: s.pantryMatches,
                            items: pantryMatches,
                            onOpenPantry: () => context.go('/pantry'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      _SectionTitle(title: s.searchResults),
                      const SizedBox(height: AppSpacing.sm),
                      _RecipeResults(
                        busy: busy,
                        error: recipes.error,
                        list: list,
                        emptyTitle: s.noRecipesFound,
                        emptyMessage: s.tryAnotherSearch,
                        retryLabel: s.retry,
                        refreshLabel: s.refresh,
                        loadFailedTitle: s.loadRecipesFailed,
                        onRetry: () => _submitSearch(_searchController.text),
                        grid: wide,
                      ),
                    ] else ...[
                      if (busy && featured == null)
                        const _HeroSkeleton()
                      else if (featured != null)
                        _HomeEntrance(
                          animation: _entrance,
                          interval:
                              const Interval(0.14, 0.55, curve: Curves.easeOut),
                          child: _HeroRecipeCard(
                            match: featured,
                            eyebrow: s.featuredRecipe,
                            actionLabel: s.viewRecipe,
                            matchLabel: s.matchPercent(featured.matchPercent),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      _HomeEntrance(
                        animation: _entrance,
                        interval:
                            const Interval(0.22, 0.62, curve: Curves.easeOut),
                        child: _SmartPantryCard(
                          title: s.smartPantry,
                          countLabel: s.itemsCount(pantry.count),
                          emptyHint: s.pantryEmptyHint,
                          isEmpty: pantry.count == 0,
                          expiringLabel: expiringCount > 0
                              ? s.expiringCount(expiringCount)
                              : s.noExpiringItems,
                          hasExpiring: expiringCount > 0,
                          openLabel: s.openPantry,
                          loading: pantry.isLoading,
                          error: pantry.error,
                          onOpen: () => context.go('/pantry'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (busy ||
                          recipes.error != null ||
                          list.isEmpty ||
                          recommended.isNotEmpty)
                        _HomeEntrance(
                          animation: _entrance,
                          interval:
                              const Interval(0.3, 0.7, curve: Curves.easeOut),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SectionTitle(title: s.recommendedRecipes),
                              const SizedBox(height: AppSpacing.sm),
                              _RecipeResults(
                                busy: busy,
                                error: recipes.error,
                                list: recommended,
                                emptyTitle: s.noSuggestions,
                                emptyMessage: s.changeFilters,
                                retryLabel: s.retry,
                                refreshLabel: s.refresh,
                                loadFailedTitle: s.loadRecipesFailed,
                                onRetry: _refreshSuggestions,
                                horizontal: !wide,
                                grid: wide,
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      _HomeEntrance(
                        animation: _entrance,
                        interval:
                            const Interval(0.34, 0.74, curve: Curves.easeOut),
                        child: _AiAssistantCard(
                          title: s.dishes3d,
                          body: s.dishes3dHint,
                          actionLabel: s.viewAll3dDishes,
                          onTap: () => context.go('/dishes-3d'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _HomeEntrance(
                        animation: _entrance,
                        interval:
                            const Interval(0.38, 0.78, curve: Curves.easeOut),
                        child: _AiAssistantCard(
                          title: s.chatbot,
                          body: s.openChatbotCardHint,
                          actionLabel: s.askAssistant,
                          onTap: () => context.go('/chat'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _HomeEntrance(
                        animation: _entrance,
                        interval:
                            const Interval(0.46, 0.88, curve: Curves.easeOut),
                        child: _CategoryStrip(
                          title: s.popularCategories,
                          selected: recipes.selectedCategory,
                          labelFor: s.categoryLabel,
                          onSelected: (category) {
                            context.read<RecipeProvider>().setCategory(category);
                          },
                        ),
                      ),
                      if (prefs.recent.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xl),
                        _SectionTitle(title: s.recentlyViewed),
                        const SizedBox(height: AppSpacing.sm),
                        _RecentStrip(items: prefs.recent.take(8).toList()),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _HomeEntrance extends StatelessWidget {
  const _HomeEntrance({
    required this.animation,
    required this.interval,
    required this.child,
  });

  final Animation<double> animation;
  final Interval interval;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = animation.drive(CurveTween(curve: interval));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greeting,
    required this.dateLabel,
    required this.initial,
    required this.profileTooltip,
    required this.onProfile,
  });

  final String greeting;
  final String dateLabel;
  final String initial;
  final String profileTooltip;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                greeting,
                style: textTheme.headlineLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Tooltip(
          message: profileTooltip,
          child: InkWell(
            onTap: onProfile,
            customBorder: const CircleBorder(),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: colorScheme.primaryContainer,
              child: Text(
                initial,
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeSearchBar extends StatelessWidget {
  const _HomeSearchBar({
    required this.controller,
    required this.hint,
    required this.filterTooltip,
    required this.filterActive,
    required this.showClear,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
  });

  final TextEditingController controller;
  final String hint;
  final String filterTooltip;
  final bool filterActive;
  final bool showClear;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: colorScheme.surfaceContainerLowest,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: colorScheme.primary,
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showClear)
                IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                ),
              IconButton(
                tooltip: filterTooltip,
                onPressed: onFilter,
                icon: Badge(
                  isLabelVisible: filterActive,
                  child: const Icon(Icons.tune_rounded),
                ),
              ),
            ],
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge,
    );
  }
}

class _HeroRecipeCard extends StatelessWidget {
  const _HeroRecipeCard({
    required this.match,
    required this.eyebrow,
    required this.actionLabel,
    required this.matchLabel,
  });

  final MealMatch match;
  final String eyebrow;
  final String actionLabel;
  final String matchLabel;

  @override
  Widget build(BuildContext context) {
    final meal = match.meal;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final description = _recipeBlurb(meal);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: Material(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/recipe/${meal.id}', extra: match),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 248,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: 'meal-hero-${meal.id}',
                      child: _MealPhoto(
                        url: meal.thumbnail,
                        memCacheWidth: 960,
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x14302820),
                            Color(0x00302820),
                            Color(0xB3302820),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.md,
                      top: AppSpacing.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SoftBadge(
                            label: eyebrow,
                            background: colorScheme.surfaceContainerLowest
                                .withValues(alpha: 0.92),
                            foreground: colorScheme.onSurface,
                          ),
                          if (FoodsJsRecipeMap.supports(meal)) ...[
                            const SizedBox(height: 8),
                            FoodsJsAvailabilityBadge(meal: meal),
                          ],
                        ],
                      ),
                    ),
                    Positioned(
                      right: AppSpacing.md,
                      top: AppSpacing.md,
                      child: _SoftBadge(
                        label: matchLabel,
                        background: match.readyToCook
                            ? colorScheme.secondary
                            : colorScheme.primary,
                        foreground: match.readyToCook
                            ? colorScheme.onSecondary
                            : colorScheme.onPrimary,
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.md,
                      right: AppSpacing.md,
                      bottom: AppSpacing.md,
                      child: Text(
                        meal.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium?.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (description.isNotEmpty)
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: () =>
                          context.push('/recipe/${meal.id}', extra: match),
                      child: Text(actionLabel),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 320,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    );
  }
}

class _SmartPantryCard extends StatelessWidget {
  const _SmartPantryCard({
    required this.title,
    required this.countLabel,
    required this.emptyHint,
    required this.isEmpty,
    required this.expiringLabel,
    required this.hasExpiring,
    required this.openLabel,
    required this.loading,
    required this.error,
    required this.onOpen,
  });

  final String title;
  final String countLabel;
  final String emptyHint;
  final bool isEmpty;
  final String expiringLabel;
  final bool hasExpiring;
  final String openLabel;
  final bool loading;
  final String? error;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: Material(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: loading
                ? const Center(child: AppLoading())
                : Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Icon(
                          Icons.kitchen_outlined,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              error ?? (isEmpty ? emptyHint : countLabel),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              expiringLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: hasExpiring
                                    ? colorScheme.error
                                    : colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        openLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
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

class _RecipeResults extends StatelessWidget {
  const _RecipeResults({
    required this.busy,
    required this.error,
    required this.list,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.retryLabel,
    required this.refreshLabel,
    required this.loadFailedTitle,
    required this.onRetry,
    this.horizontal = false,
    this.grid = false,
  });

  final bool busy;
  final String? error;
  final List<MealMatch> list;
  final String emptyTitle;
  final String emptyMessage;
  final String retryLabel;
  final String refreshLabel;
  final String loadFailedTitle;
  final VoidCallback onRetry;
  final bool horizontal;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return grid || !horizontal
          ? const RecipeSkeletonGrid()
          : const _HorizontalRecipeSkeleton();
    }
    if (error != null && list.isEmpty) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        illustration: EmptyIllustrationKind.recipes,
        title: loadFailedTitle,
        message: AppStrings.of(context).userFacingError(error!),
        actionLabel: retryLabel,
        onAction: onRetry,
      );
    }
    if (list.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        illustration: EmptyIllustrationKind.recipes,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: refreshLabel,
        onAction: onRetry,
      );
    }
    if (grid) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final columns = WebPageFrame.gridColumns(constraints.maxWidth);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: columns == 1 ? 1.2 : 0.78,
            ),
            itemBuilder: (context, index) {
              return AppFadeIn(
                delay: Duration(milliseconds: (index.clamp(0, 5) * 30)),
                child: RecipeCard(match: list[index]),
              );
            },
          );
        },
      );
    }
    if (horizontal) {
      return SizedBox(
        height: 248,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
          itemBuilder: (context, index) {
            return _HorizontalRecipeCard(match: list[index]);
          },
        ),
      );
    }
    return Column(
      children: [
        for (final match in list) ...[
          _HorizontalRecipeCard(match: match, wide: true),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _HorizontalRecipeSkeleton extends StatelessWidget {
  const _HorizontalRecipeSkeleton();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 248,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, _) {
          return Container(
            width: 196,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalRecipeCard extends StatelessWidget {
  const _HorizontalRecipeCard({
    required this.match,
    this.wide = false,
  });

  final MealMatch match;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = match.meal;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppRadius.lg);

    return SizedBox(
      width: wide ? double.infinity : 196,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.card(isDark: isDark),
        ),
        child: Material(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/recipe/${meal.id}', extra: match),
            child: wide
                ? SizedBox(
                    height: 112,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 112,
                          height: 112,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Hero(
                                tag: 'meal-hero-${meal.id}',
                                child: _MealPhoto(
                                  url: meal.thumbnail,
                                  memCacheWidth: 320,
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: FoodsJsAvailabilityBadge(
                                  meal: meal,
                                  compact: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: _RecipeCardCopy(
                              meal: meal,
                              match: match,
                              matchLabel: s.matchPercent(match.matchPercent),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 132,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Hero(
                              tag: 'meal-hero-${meal.id}',
                              child: _MealPhoto(
                                url: meal.thumbnail,
                                memCacheWidth: 420,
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
                              child: _SoftBadge(
                                label: s.matchPercent(match.matchPercent),
                                background: match.readyToCook
                                    ? colorScheme.secondary
                                    : colorScheme.primary,
                                foreground: match.readyToCook
                                    ? colorScheme.onSecondary
                                    : colorScheme.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                          child: _RecipeCardCopy(
                            meal: meal,
                            match: match,
                            matchLabel: s.matchPercent(match.matchPercent),
                            hideMatch: true,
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

class _RecipeCardCopy extends StatelessWidget {
  const _RecipeCardCopy({
    required this.meal,
    required this.match,
    required this.matchLabel,
    this.hideMatch = false,
  });

  final Meal meal;
  final MealMatch match;
  final String matchLabel;
  final bool hideMatch;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final subtitle = [
      if (meal.category.isNotEmpty) meal.category,
      if (meal.area.isNotEmpty) meal.area,
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          meal.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall,
        ),
        const Spacer(),
        if (!hideMatch)
          Text(
            matchLabel,
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.primary,
            ),
          ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _AiAssistantCard extends StatelessWidget {
  const _AiAssistantCard({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.card(isDark: isDark),
      ),
      child: Material(
        color: isDark ? colorScheme.surfaceContainerLow : AppColors.espresso,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  color: isDark ? colorScheme.secondary : AppColors.champagne,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    color: isDark ? colorScheme.onSurface : AppColors.ivory,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? colorScheme.onSurfaceVariant
                        : AppColors.ivory.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  style: AppTheme.champagneButton(context),
                  onPressed: onTap,
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.title,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final String title;
  final String selected;
  final String Function(String) labelFor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final categories = RecipeProvider.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: title),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final category = categories[index];
              return _CategoryCard(
                label: labelFor(category),
                icon: _categoryIcon(category),
                selected: selected == category,
                onTap: () => onSelected(category),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      width: 92,
      child: Material(
        color: selected
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    color: selected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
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

class _PantryMatchRow extends StatelessWidget {
  const _PantryMatchRow({
    required this.title,
    required this.items,
    required this.onOpenPantry,
  });

  final String title;
  final List<Ingredient> items;
  final VoidCallback onOpenPantry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: title),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = items[index];
              return InkWell(
                onTap: onOpenPantry,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  width: 72,
                  child: Column(
                    children: [
                      IngredientImage(name: item.name, size: 52),
                      const SizedBox(height: 4),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecentStrip extends StatelessWidget {
  const _RecentStrip({required this.items});

  final List<RecentRecipe> items;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final item = items[index];
          return InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () => context.push('/recipe/${item.mealId}'),
            child: SizedBox(
              width: 76,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: SizedBox(
                      width: 68,
                      height: 68,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _MealPhoto(url: item.image, memCacheWidth: 160),
                          Positioned(
                            top: 4,
                            left: 4,
                            child: FoodsJsAvailabilityBadge(
                              mealId: item.mealId,
                              mealName: item.mealName,
                              compact: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.mealName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MealPhoto extends StatelessWidget {
  const _MealPhoto({
    required this.url,
    required this.memCacheWidth,
  });

  final String url;
  final int memCacheWidth;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (url.isEmpty) {
      return ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.restaurant_rounded,
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (_, _) => ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: const Center(child: AppLoading(size: 22)),
      ),
      errorWidget: (_, _, _) => ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

String _recipeBlurb(Meal meal) {
  final instructions = meal.instructions.trim();
  if (instructions.isNotEmpty) {
    final sentence = instructions
        .split(RegExp(r'[\n.]+'))
        .map((e) => e.trim())
        .firstWhere((e) => e.length > 24, orElse: () => instructions);
    return sentence;
  }
  return [
    if (meal.category.isNotEmpty) meal.category,
    if (meal.area.isNotEmpty) meal.area,
  ].join(' · ');
}

IconData _categoryIcon(String category) {
  return switch (category) {
    'All' => Icons.grid_view_rounded,
    'Beef' => Icons.restaurant_outlined,
    'Chicken' => Icons.egg_outlined,
    'Dessert' => Icons.cake_outlined,
    'Lamb' => Icons.dinner_dining_outlined,
    'Miscellaneous' => Icons.ramen_dining_outlined,
    'Pasta' => Icons.ramen_dining_outlined,
    'Pork' => Icons.restaurant_outlined,
    'Seafood' => Icons.set_meal_outlined,
    'Side' => Icons.restaurant_menu_outlined,
    'Starter' => Icons.restaurant_menu_outlined,
    'Vegan' => Icons.spa_outlined,
    'Vegetarian' => Icons.eco_outlined,
    'Breakfast' => Icons.free_breakfast_outlined,
    'Goat' => Icons.restaurant_outlined,
    _ => Icons.restaurant_menu_outlined,
  };
}
