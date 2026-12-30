import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../models/meal_plan_entry.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../foodsjs/foodsjs_recipe_map.dart';
import '../services/cooking_steps_parser.dart';
import '../services/ingredient_substitutes.dart';
import '../layout/web_page_frame.dart';
import '../theme/app_theme.dart';
import '../widgets/ingredient_image.dart';
import '../widgets/recipe_hero_media.dart';
import '../widgets/app_overlays.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.match});

  final MealMatch match;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with SingleTickerProviderStateMixin {
  final Set<int> _doneSteps = {};
  final Set<String> _selectedIngredients = {};
  static const _baseServings = 2;
  int _servings = _baseServings;
  bool _tracked = false;
  late final AnimationController _entrance;

  MealMatch get match => widget.match;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 640),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (_entrance.status == AnimationStatus.dismissed) {
      _entrance.forward();
    }
    if (_tracked) return;
    _tracked = true;
    final meal = match.meal;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppPrefsProvider>().trackRecipeView(
        mealId: meal.id,
        mealName: meal.name,
        image: meal.thumbnail,
      );
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  String _scaledMeasure(String measure) {
    if (_servings == _baseServings) return measure;
    final factor = _servings / _baseServings;
    return measure.replaceAllMapped(RegExp(r'(\d+(?:[.,]\d+)?)'), (m) {
      final raw = m[1]!.replaceAll(',', '.');
      final n = double.tryParse(raw);
      if (n == null) return m[0]!;
      final scaled = n * factor;
      if ((scaled - scaled.round()).abs() < 0.05) {
        return '${scaled.round()}';
      }
      return scaled.toStringAsFixed(1);
    });
  }

  Future<void> _openVideo() async {
    final s = AppStrings.read(context);
    final url = match.meal.youtubeUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.videoFailed)));
    }
  }

  Future<void> _toggleFavorite() async {
    final s = AppStrings.read(context);
    final favorites = context.read<FavoritesProvider>();
    final wasFavorite = favorites.isFavorite(match.meal.id);
    final ok = await favorites.toggleFavorite(match.meal);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !ok
              ? s.favoriteFailed
              : wasFavorite
              ? s.favoriteRemoved
              : s.favoriteAdded,
        ),
      ),
    );
  }

  Future<void> _shareRecipe() async {
    final meal = match.meal;
    final lines = <String>[
      meal.name,
      if (meal.category.isNotEmpty || meal.area.isNotEmpty)
        [meal.category, meal.area].where((e) => e.isNotEmpty).join(' · '),
      if (meal.youtubeUrl != null) meal.youtubeUrl!,
      'FridgeChef',
    ];
    await SharePlus.instance.share(
      ShareParams(text: lines.join('\n'), subject: meal.name),
    );
  }

  Future<void> _addMissingToShopping() async {
    final s = AppStrings.read(context);
    if (match.missing.isEmpty) return;
    final added = await context.read<ShoppingListProvider>().addNames(
      match.missing,
      fromMealId: match.meal.id,
      fromMealName: match.meal.name,
      measures: ShoppingListProvider.measuresForMeal(
        match.meal,
        match.missing,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added == 0 ? s.alreadyOnShoppingList : s.addedToShopping),
      ),
    );
  }

  Future<void> _addToThisWeek() async {
    final s = AppStrings.read(context);
    final plan = context.read<MealPlanProvider>();
    final days = plan.weekDays;
    if (days.isEmpty) return;
    final now = DateTime.now();
    final day = days.firstWhere(
      (d) => d.year == now.year && d.month == now.month && d.day == now.day,
      orElse: () => days.first,
    );
    await plan.addMeal(meal: match.meal, date: day, slot: MealSlot.dinner);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.addedToMealPlan)));
  }

  Future<void> _addToMealPlan() async {
    final s = AppStrings.read(context);
    final plan = context.read<MealPlanProvider>();
    final days = plan.weekDays;
    var selectedDay = days.firstWhere(
      (d) =>
          d.year == DateTime.now().year &&
          d.month == DateTime.now().month &&
          d.day == DateTime.now().day,
      orElse: () => days.first,
    );
    var selectedSlot = MealSlot.dinner;

    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.addToMealPlan),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.pickDay),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: days.map((day) {
                      final selected = day == selectedDay;
                      return ChoiceChip(
                        selected: selected,
                        label: Text('${day.day}/${day.month}'),
                        onSelected: (_) => setLocal(() => selectedDay = day),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(s.pickSlot),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: MealSlot.values.map((slot) {
                      final label = switch (slot) {
                        MealSlot.breakfast => s.breakfast,
                        MealSlot.lunch => s.lunch,
                        MealSlot.dinner => s.dinner,
                      };
                      return ChoiceChip(
                        selected: selectedSlot == slot,
                        label: Text(label),
                        onSelected: (_) => setLocal(() => selectedSlot = slot),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(s.save),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await plan.addMeal(meal: match.meal, date: selectedDay, slot: selectedSlot);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.addedToMealPlan)));
  }

  void _startCooking() {
    context.push('/cook-mode', extra: match.meal);
  }

  void _open3d() {
    context.push('/recipe/${match.meal.id}/view-3d', extra: match);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final meal = match.meal;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isFavorite = context.watch<FavoritesProvider>().isFavorite(meal.id);
    final heroTag = 'meal-hero-${meal.id}';
    final steps = CookingStepsParser.parse(meal.instructions);
    final substitutes = IngredientSubstitutes.forIngredients([
      ...match.missing,
      ...meal.ingredients.map((e) => e.name),
    ]);
    final description = _recipeDescription(meal);
    final mentionedTimers =
        steps.map((e) => e.timerMinutes).whereType<int>().toSet().toList()
          ..sort();

    final desktop = WebPageFrame.isWide(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: desktop
          ? AppBar(
              title: Text(meal.name),
              leading: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              actions: [
                IconButton(
                  tooltip: isFavorite ? s.removeFavorite : s.addFavorite,
                  onPressed: _toggleFavorite,
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? AppColors.champagne : null,
                  ),
                ),
                IconButton(
                  tooltip: s.shareRecipe,
                  onPressed: _shareRecipe,
                  icon: const Icon(Icons.ios_share_rounded),
                ),
              ],
            )
          : null,
      body: CustomScrollView(
        slivers: [
          if (!desktop)
            SliverAppBar(
              expandedHeight: 380,
              pinned: true,
              stretch: true,
              backgroundColor: colorScheme.surface,
              foregroundColor: colorScheme.onSurface,
              leading: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _RoundAction(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => context.pop(),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.white,
                  ),
                ),
              ),
              actions: [
                _RoundAction(
                  tooltip: isFavorite ? s.removeFavorite : s.addFavorite,
                  onPressed: _toggleFavorite,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      key: ValueKey(isFavorite),
                      color: isFavorite ? AppColors.champagne : AppColors.white,
                    ),
                  ),
                ),
                _RoundAction(
                  tooltip: s.shareRecipe,
                  onPressed: _shareRecipe,
                  child: const Icon(
                    Icons.ios_share_rounded,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: RecipeHeroMedia(
                  imageUrl: meal.thumbnail,
                  heroTag: heroTag,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: WebPageFrame(
              expand: false,
              padding: EdgeInsets.fromLTRB(
                desktop ? 28 : AppSpacing.page,
                AppSpacing.lg,
                desktop ? 28 : AppSpacing.page,
                desktop ? 40 : 120,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (desktop) ...[
                    _DesktopRecipeHero(
                      meal: meal,
                      heroTag: heroTag,
                      description: description,
                      servings: _servings,
                      isFavorite: isFavorite,
                      cookMinutes: mentionedTimers.isEmpty
                          ? null
                          : mentionedTimers.last,
                      onFavorite: _toggleFavorite,
                      onShare: _shareRecipe,
                      onStartCooking: _startCooking,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (!desktop)
                    _Reveal(
                      animation: _entrance,
                      interval: const Interval(0, 0.4, curve: Curves.easeOut),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (meal.category.isNotEmpty || meal.area.isNotEmpty)
                            Text(
                              [meal.category, meal.area]
                                  .where((e) => e.isNotEmpty)
                                  .join('  ·  ')
                                  .toUpperCase(),
                              style: textTheme.labelMedium?.copyWith(
                                color: colorScheme.primary,
                                letterSpacing: 1.1,
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(meal.name, style: textTheme.headlineLarge),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              description,
                              style: textTheme.bodyLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  _Reveal(
                    animation: _entrance,
                    interval: const Interval(0.08, 0.48, curve: Curves.easeOut),
                    child: FoodsJsRecipeMap.supports(meal)
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton.tonalIcon(
                              onPressed: _open3d,
                              icon: const Icon(Icons.view_in_ar_outlined),
                              label: Text(s.viewIn3d),
                            ),
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.view_in_ar_outlined,
                                  size: 18,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    s.threeDUnavailableBody,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  if (!desktop) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _Reveal(
                      animation: _entrance,
                      interval: const Interval(0.1, 0.5, curve: Curves.easeOut),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _toggleFavorite,
                              icon: Icon(
                                isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                              ),
                              label: Text(
                                isFavorite ? s.removeFavorite : s.addFavorite,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _shareRecipe,
                              icon: const Icon(Icons.ios_share_rounded),
                              label: Text(s.shareRecipe),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _Reveal(
                    animation: _entrance,
                    interval: const Interval(0.16, 0.56, curve: Curves.easeOut),
                    child: _InfoStrip(
                      title: s.recipeDetails,
                      items: [
                        _InfoItem(
                          icon: Icons.percent_rounded,
                          label: s.matchPercent(match.matchPercent),
                        ),
                        if (meal.ingredients.isNotEmpty)
                          _InfoItem(
                            icon: Icons.kitchen_outlined,
                            label: s.ingredientCount(meal.ingredients.length),
                          ),
                        if (steps.isNotEmpty)
                          _InfoItem(
                            icon: Icons.format_list_numbered_rounded,
                            label: s.stepCount(steps.length),
                          ),
                        if (meal.category.isNotEmpty)
                          _InfoItem(
                            icon: Icons.restaurant_outlined,
                            label: meal.category,
                          ),
                        if (meal.area.isNotEmpty)
                          _InfoItem(
                            icon: Icons.public_outlined,
                            label: meal.area,
                          ),
                        for (final minutes in mentionedTimers.take(2))
                          _InfoItem(
                            icon: Icons.schedule_rounded,
                            label: s.minutesShort(minutes),
                          ),
                      ],
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final prefs = context.watch<AppPrefsProvider>();
                      final cooks = prefs.cookCountFor(meal.id);
                      final rating = prefs.ratingFor(meal.id);
                      return Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (cooks > 0)
                              Text(
                                s.cookedTimes(cooks),
                                style: textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                Text(s.rateRecipe, style: textTheme.labelLarge),
                                const SizedBox(width: AppSpacing.xs),
                                for (var i = 1; i <= 5; i++)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                    onPressed: () =>
                                        prefs.setRating(meal.id, i),
                                    icon: Icon(
                                      i <= rating
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      color: AppColors.champagne,
                                      size: 24,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _addToThisWeek,
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(s.addToThisWeek),
                      ),
                      OutlinedButton.icon(
                        onPressed: _addToMealPlan,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(s.addToMealPlan),
                      ),
                      OutlinedButton.icon(
                        onPressed: match.missing.isEmpty
                            ? null
                            : _addMissingToShopping,
                        icon: const Icon(Icons.shopping_cart_outlined),
                        label: Text(s.addMissingToShopping),
                      ),
                      if (meal.youtubeUrl != null)
                        OutlinedButton.icon(
                          onPressed: _openVideo,
                          icon: const Icon(Icons.play_circle_outline),
                          label: Text(s.watchVideo),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _Reveal(
                    animation: _entrance,
                    interval: const Interval(0.24, 0.88, curve: Curves.easeOut),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumn = constraints.maxWidth >= 780;
                        final ingredients = _IngredientsSection(
                          strings: s,
                          meal: meal,
                          match: match,
                          servings: _servings,
                          selectedIngredients: _selectedIngredients,
                          scaledMeasure: _scaledMeasure,
                          onMinus: _servings <= 1
                              ? null
                              : () => setState(() => _servings--),
                          onPlus: _servings >= 12
                              ? null
                              : () => setState(() => _servings++),
                          onToggleIngredient: (name) {
                            setState(() {
                              if (_selectedIngredients.contains(name)) {
                                _selectedIngredients.remove(name);
                              } else {
                                _selectedIngredients.add(name);
                              }
                            });
                          },
                        );
                        final substitutesBlock = _SubstitutesSection(
                          strings: s,
                          substitutes: substitutes,
                        );
                        final instructions = _InstructionsSection(
                          strings: s,
                          meal: meal,
                          steps: steps,
                          doneSteps: _doneSteps,
                          onToggleStep: (index, value) {
                            setState(() {
                              if (value) {
                                _doneSteps.add(index);
                              } else {
                                _doneSteps.remove(index);
                              }
                            });
                          },
                        );

                        if (!twoColumn) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ingredients,
                              const SizedBox(height: AppSpacing.xl),
                              substitutesBlock,
                              const SizedBox(height: AppSpacing.xl),
                              instructions,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 46,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ingredients,
                                  const SizedBox(height: AppSpacing.xl),
                                  substitutesBlock,
                                ],
                              ),
                            ),
                            const SizedBox(width: 28),
                            Expanded(flex: 54, child: instructions),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: desktop
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: FilledButton.icon(
                  onPressed: _startCooking,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(s.startCooking),
                ),
              ),
            ),
    );
  }
}

class _IngredientsSection extends StatelessWidget {
  const _IngredientsSection({
    required this.strings,
    required this.meal,
    required this.match,
    required this.servings,
    required this.selectedIngredients,
    required this.scaledMeasure,
    required this.onMinus,
    required this.onPlus,
    required this.onToggleIngredient,
  });

  final AppStrings strings;
  final Meal meal;
  final MealMatch match;
  final int servings;
  final Set<String> selectedIngredients;
  final String Function(String measure) scaledMeasure;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final ValueChanged<String> onToggleIngredient;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(s.ingredients, style: textTheme.headlineSmall),
            ),
            _ServingStepper(
              label: s.servings,
              value: servings,
              onMinus: onMinus,
              onPlus: onPlus,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _MissingBanner(
          missing: match.missing,
          readyLabel: s.pantryReady,
          missingLabel: s.missingIngredientsTitle(match.missing.length),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...meal.ingredients.map((ing) {
          final isMissing = match.missing.any(
            (m) => m.toLowerCase() == ing.name.toLowerCase(),
          );
          final selected = selectedIngredients.contains(ing.name);
          return _IngredientRow(
            name: ing.name,
            measure: scaledMeasure(ing.measure),
            missing: isMissing,
            selected: selected,
            missingLabel: s.missing,
            inPantryLabel: s.inPantry,
            onTap: () => onToggleIngredient(ing.name),
          );
        }),
        if (match.substituted.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${s.substituted}: ${match.substituted.join(', ')}',
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.primary),
          ),
        ],
      ],
    );
  }
}

class _SubstitutesSection extends StatelessWidget {
  const _SubstitutesSection({required this.strings, required this.substitutes});

  final AppStrings strings;
  final Map<String, List<String>> substitutes;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.substitutes, style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          s.substitutesHint,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (substitutes.isEmpty)
          Text(
            s.noSubstitutes,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          ...substitutes.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Material(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: ExpansionTile(
                  title: Text(entry.key),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: entry.value
                          .map((alt) => Chip(label: Text(alt)))
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _InstructionsSection extends StatelessWidget {
  const _InstructionsSection({
    required this.strings,
    required this.meal,
    required this.steps,
    required this.doneSteps,
    required this.onToggleStep,
  });

  final AppStrings strings;
  final Meal meal;
  final List<CookingStep> steps;
  final Set<int> doneSteps;
  final void Function(int index, bool value) onToggleStep;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(s.instructions, style: textTheme.headlineSmall),
            ),
            if (steps.isNotEmpty)
              Text(
                s.stepsDone(doneSteps.length, steps.length),
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
          ],
        ),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: doneSteps.length / steps.length,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...steps.map((step) {
            final done = doneSteps.contains(step.index);
            return _StepTile(
              index: step.index,
              text: step.text,
              timerLabel: step.timerMinutes == null
                  ? null
                  : s.minutesShort(step.timerMinutes!),
              done: done,
              onChanged: (value) => onToggleStep(step.index, value),
            );
          }),
        ] else ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            meal.instructions,
            style: textTheme.bodyLarge?.copyWith(height: 1.55),
          ),
        ],
      ],
    );
  }
}

class _DesktopRecipeHero extends StatelessWidget {
  const _DesktopRecipeHero({
    required this.meal,
    required this.heroTag,
    required this.description,
    required this.servings,
    required this.isFavorite,
    required this.onFavorite,
    required this.onShare,
    required this.onStartCooking,
    this.cookMinutes,
  });

  final Meal meal;
  final String heroTag;
  final String description;
  final int servings;
  final bool isFavorite;
  final int? cookMinutes;
  final VoidCallback onFavorite;
  final VoidCallback onShare;
  final VoidCallback onStartCooking;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 860;
        final image = ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: RecipeHeroMedia(
            imageUrl: meal.thumbnail,
            heroTag: heroTag,
            height: stacked ? 240 : 320,
          ),
        );
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (meal.category.isNotEmpty || meal.area.isNotEmpty)
              Text(
                [
                  meal.category,
                  meal.area,
                ].where((e) => e.isNotEmpty).join('  ·  ').toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  letterSpacing: 1.1,
                ),
              ),
            const SizedBox(height: 8),
            Text(meal.name, style: textTheme.headlineMedium),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                description,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (meal.category.isNotEmpty)
                  _HeroMetaChip(
                    icon: Icons.restaurant_outlined,
                    label: meal.category,
                  ),
                if (meal.area.isNotEmpty)
                  _HeroMetaChip(icon: Icons.public_outlined, label: meal.area),
                if (cookMinutes != null)
                  _HeroMetaChip(
                    icon: Icons.schedule_rounded,
                    label: s.minutesShort(cookMinutes!),
                  ),
                _HeroMetaChip(
                  icon: Icons.people_outline_rounded,
                  label: '${s.servings}: $servings',
                ),
                if (meal.ingredients.isNotEmpty)
                  _HeroMetaChip(
                    icon: Icons.kitchen_outlined,
                    label: s.ingredientCount(meal.ingredients.length),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: onStartCooking,
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(s.startCooking),
                ),
                OutlinedButton.icon(
                  onPressed: onFavorite,
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 18,
                  ),
                  label: Text(isFavorite ? s.removeFavorite : s.addFavorite),
                ),
                OutlinedButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: Text(s.shareRecipe),
                ),
              ],
            ),
          ],
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [image, const SizedBox(height: 20), copy],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 42, child: image),
            const SizedBox(width: 28),
            Expanded(flex: 58, child: copy),
          ],
        );
      },
    );
  }
}

class _HeroMetaChip extends StatelessWidget {
  const _HeroMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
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
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: AppColors.espresso.withValues(alpha: 0.38),
        shape: const CircleBorder(),
        child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: child),
      ),
    );
  }
}

class _InfoItem {
  const _InfoItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.title, required this.items});

  final String title;
  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final item in items)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 16, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(item.label, style: textTheme.labelLarge),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ServingStepper extends StatelessWidget {
  const _ServingStepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_rounded)),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: anim, child: child),
          ),
          child: Text(
            '$label $value',
            key: ValueKey(value),
            style: textTheme.labelLarge,
          ),
        ),
        IconButton(onPressed: onPlus, icon: const Icon(Icons.add_rounded)),
      ],
    );
  }
}

class _MissingBanner extends StatelessWidget {
  const _MissingBanner({
    required this.missing,
    required this.readyLabel,
    required this.missingLabel,
  });

  final List<String> missing;
  final String readyLabel;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ready = missing.isEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: ready
            ? colorScheme.primaryContainer
            : colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ready ? readyLabel : missingLabel, style: textTheme.titleSmall),
          if (!ready) ...[
            const SizedBox(height: 4),
            Text(
              missing.join(', '),
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    required this.name,
    required this.measure,
    required this.missing,
    required this.selected,
    required this.missingLabel,
    required this.inPantryLabel,
    required this.onTap,
  });

  final String name;
  final String measure;
  final bool missing;
  final bool selected;
  final String missingLabel;
  final String inPantryLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 10,
            ),
            child: Row(
              children: [
                IngredientImage(name: name, size: 44),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: textTheme.titleSmall),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text(
                          measure,
                          key: ValueKey(measure),
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    missing
                        ? Icons.remove_circle_outline
                        : Icons.check_circle_outline,
                    key: ValueKey(missing),
                    color: missing ? colorScheme.error : colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    missing ? missingLabel : inPantryLabel,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: missing ? colorScheme.error : colorScheme.primary,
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

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.index,
    required this.text,
    required this.timerLabel,
    required this.done,
    required this.onChanged,
  });

  final int index;
  final String text;
  final String? timerLabel;
  final bool done;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: done
              ? colorScheme.primaryContainer.withValues(alpha: 0.55)
              : colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: InkWell(
          onTap: () => onChanged(!done),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerLow,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$index',
                    style: textTheme.labelLarge?.copyWith(
                      color: done
                          ? colorScheme.onPrimary
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        style: (textTheme.bodyLarge ?? const TextStyle())
                            .copyWith(
                              height: 1.45,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: done
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                            ),
                        child: Text(text),
                      ),
                      if (timerLabel != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          timerLabel!,
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ],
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

String _recipeDescription(Meal meal) {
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
