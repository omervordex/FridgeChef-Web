import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/theme_provider.dart';
import '../services/recipe_meta.dart';
import '../widgets/screen_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final s = AppStrings.read(context);
    final auth = context.read<AuthProvider>();
    final controller = TextEditingController(text: auth.displayName);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.editName),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: s.name),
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
      ),
    );

    final name = controller.text;
    controller.dispose();
    if (saved != true || !context.mounted) return;

    final ok = await auth.updateDisplayName(name);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? s.nameUpdated : (auth.error ?? s.failed)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final locale = context.watch<LocaleProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final pantry = context.watch<PantryProvider>();
    final plan = context.watch<MealPlanProvider>();
    final shopping = context.watch<ShoppingListProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final preferenceChips = <String>[
      if (prefs.defaultVegetarian) s.vegetarian,
      if (prefs.defaultArea != 'All') s.areaLabel(prefs.defaultArea),
      for (final a in prefs.defaultExcludeAllergens)
        switch (a) {
          RecipeAllergen.dairy => s.dairyAllergen,
          RecipeAllergen.egg => s.eggAllergen,
          RecipeAllergen.gluten => s.glutenAllergen,
          RecipeAllergen.nut => s.nutAllergen,
          RecipeAllergen.shellfish => s.shellfishAllergen,
          RecipeAllergen.soy => s.soyAllergen,
        },
    ];

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ScreenHeader(
            title: s.profile,
            actions: [
              IconButton(
                tooltip: s.editName,
                onPressed: () => _editName(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
            bottom: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colorScheme.primaryContainer,
                  child: Text(
                    auth.displayName.isNotEmpty
                        ? auth.displayName[0].toUpperCase()
                        : '?',
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.displayName,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        auth.email ?? '',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.yourKitchen,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.favorite_rounded,
                        label: s.favorites,
                        value: '${favorites.count}',
                        onTap: () => context.go('/favorites'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.kitchen_rounded,
                        label: s.pantry,
                        value: '${pantry.count}',
                        onTap: () => context.go('/pantry'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.calendar_month_rounded,
                        label: s.thisWeek,
                        value: '${plan.thisWeekCount}',
                        onTap: () => context.go('/plan'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.shopping_cart_rounded,
                        label: s.shoppingList,
                        value: '${shopping.uncheckedCount}',
                        onTap: () => context.push('/shopping'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${s.recipesOpened}: ${prefs.recipesOpenedCount}',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  s.quickAccess,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.favorite_outline, size: 18),
                      label: Text(s.favorites),
                      onPressed: () => context.go('/favorites'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(s.mealPlan),
                      onPressed: () => context.go('/plan'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.shopping_cart_outlined, size: 18),
                      label: Text(s.shoppingList),
                      onPressed: () => context.push('/shopping'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.kitchen_outlined, size: 18),
                      label: Text(s.pantry),
                      onPressed: () => context.go('/pantry'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.home_outlined, size: 18),
                      label: Text(s.home),
                      onPressed: () => context.go('/home'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.recentlyViewed,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (prefs.recent.isNotEmpty)
                      TextButton(
                        onPressed: () => context.go('/home'),
                        child: Text(s.home),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (prefs.recent.isEmpty)
                  Text(
                    s.noRecentYet,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  SizedBox(
                    height: 104,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: prefs.recent.length.clamp(0, 10),
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final item = prefs.recent[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push('/recipe/${item.mealId}'),
                          child: SizedBox(
                            width: 76,
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: item.image.isEmpty
                                      ? ColoredBox(
                                          color:
                                              colorScheme.surfaceContainerHigh,
                                          child: const SizedBox(
                                            width: 68,
                                            height: 68,
                                            child: Icon(Icons.restaurant),
                                          ),
                                        )
                                      : CachedNetworkImage(
                                          imageUrl: item.image,
                                          width: 68,
                                          height: 68,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 136,
                                        ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.mealName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.collections,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/favorites'),
                      child: Text(s.favorites),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (prefs.collectionNames.isEmpty)
                  Text(
                    s.noCollectionsYet,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final name in prefs.collectionNames)
                        ActionChip(
                          avatar: const Icon(Icons.folder_outlined, size: 18),
                          label: Text(
                            '$name · ${s.collectionCount(prefs.collections[name]?.length ?? 0)}',
                          ),
                          onPressed: () => context.go('/favorites'),
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                Text(
                  s.preferenceSummary,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                if (preferenceChips.isEmpty)
                  Text(
                    s.dietPrefsHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final label in preferenceChips)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(label),
                        ),
                    ],
                  ),
                const SizedBox(height: 20),
                Text(
                  s.defaultCuisine,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.defaultCuisineHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: RecipeProvider.areas.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final area = RecipeProvider.areas[index];
                      final selected = prefs.defaultArea == area;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(s.areaLabel(area)),
                        onSelected: (_) async {
                          await context
                              .read<AppPrefsProvider>()
                              .setDefaultArea(area);
                          if (!context.mounted) return;
                          context.read<RecipeProvider>().setArea(area);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  s.language,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<AppLanguage>(
                  segments: [
                    ButtonSegment(
                      value: AppLanguage.en,
                      label: Text(s.english),
                    ),
                    ButtonSegment(
                      value: AppLanguage.tr,
                      label: Text(s.turkish),
                    ),
                  ],
                  selected: {locale.language},
                  onSelectionChanged: (value) {
                    context.read<LocaleProvider>().setLanguage(value.first);
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  s.theme,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(s.auto),
                      icon: const Icon(Icons.brightness_auto_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(s.light),
                      icon: const Icon(Icons.light_mode_rounded),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(s.dark),
                      icon: const Icon(Icons.dark_mode_rounded),
                    ),
                  ],
                  selected: {theme.mode},
                  onSelectionChanged: (value) {
                    context.read<ThemeProvider>().setMode(value.first);
                  },
                ),
                const SizedBox(height: 28),
                Text(
                  s.cookedHistory,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.cookedTimes(prefs.recipesCookedCount),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                if (prefs.cookedHistory.isEmpty)
                  Text(
                    s.noCookHistory,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  ...prefs.cookedHistory.take(8).map((cook) {
                    final rating = prefs.ratingFor(cook.mealId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: cook.image.isEmpty
                          ? const Icon(Icons.restaurant)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                cook.image,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const Icon(Icons.restaurant),
                              ),
                            ),
                      title: Text(
                        cook.mealName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${cook.cookedAt.day}.${cook.cookedAt.month}.${cook.cookedAt.year}'
                        '${rating > 0 ? ' · ${'★' * rating}' : ''}',
                      ),
                      onTap: () => context.push('/recipe/${cook.mealId}'),
                    );
                  }),
                const SizedBox(height: 28),
                Text(
                  s.notifications,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.notifyExpiry),
                  value: prefs.notifyExpiry,
                  onChanged: (v) =>
                      context.read<AppPrefsProvider>().setNotifyExpiry(v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.notifyPlan),
                  value: prefs.notifyPlan,
                  onChanged: (v) =>
                      context.read<AppPrefsProvider>().setNotifyPlan(v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.notifyLowStock),
                  value: prefs.notifyLowStock,
                  onChanged: (v) =>
                      context.read<AppPrefsProvider>().setNotifyLowStock(v),
                ),
                const SizedBox(height: 20),
                Text(
                  s.dietPrefs,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.dietPrefsHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.vegetarian),
                  value: prefs.defaultVegetarian,
                  onChanged: (v) async {
                    await context
                        .read<AppPrefsProvider>()
                        .setDefaultVegetarian(v);
                    if (!context.mounted) return;
                    final p = context.read<AppPrefsProvider>();
                    context.read<RecipeProvider>().applyDietDefaults(
                          vegetarian: p.defaultVegetarian,
                          allergens: p.defaultExcludeAllergens,
                        );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  s.allergens,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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
                            prefs.defaultExcludeAllergens.contains(entry.$1),
                        label: Text(entry.$2),
                        onSelected: (_) async {
                          await context
                              .read<AppPrefsProvider>()
                              .toggleDefaultAllergen(entry.$1);
                          if (!context.mounted) return;
                          final p = context.read<AppPrefsProvider>();
                          context.read<RecipeProvider>().applyDietDefaults(
                                vegetarian: p.defaultVegetarian,
                                allergens: p.defaultExcludeAllergens,
                              );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 36),
                OutlinedButton.icon(
                  onPressed: () async {
                    final strings = AppStrings.read(context);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(strings.logoutConfirmTitle),
                        content: Text(strings.logoutConfirmBody),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(strings.cancel),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(strings.logout),
                          ),
                        ],
                      ),
                    );
                    if (confirm != true || !context.mounted) return;
                    await context.read<AuthProvider>().logout();
                    if (!context.mounted) return;
                    context.go('/login');
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(s.logout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(height: 6),
              Text(
                value,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
