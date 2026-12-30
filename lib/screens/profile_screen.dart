import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../layout/web_page_frame.dart';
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
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';
import '../widgets/app_overlays.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final s = AppStrings.read(context);
    final auth = context.read<AuthProvider>();
    final controller = TextEditingController(text: auth.displayName);

    final saved = await showAppDialog<bool>(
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
        content: Text(
          ok
              ? s.nameUpdated
              : s.authError(auth.errorCause ?? auth.error ?? s.failed),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final strings = AppStrings.read(context);
    final confirm = await showAppDialog<bool>(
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
    final width = MediaQuery.sizeOf(context).width;
    final desktop = AppBreakpoints.useDesktopShell(width);
    final pagePad = desktop ? 28.0 : AppSpacing.page;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final bottomPad = desktop ? 28.0 : 96 + bottomSafe;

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
      body: WebPageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: s.profileAndSettings,
              subtitle: s.profileSettingsHint,
              actions: [
                IconButton(
                  tooltip: s.editName,
                  onPressed: () => _editName(context),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 860;
                  final identity = _IdentityCard(
                    name: auth.displayName,
                    email: auth.email ?? '',
                    editLabel: s.editName,
                    onEdit: () => _editName(context),
                  );
                  final kitchen = _KitchenCard(
                    title: s.yourKitchen,
                    openedLabel: '${s.recipesOpened}: ${prefs.recipesOpenedCount}',
                    stats: [
                      _StatSpec(
                        icon: Icons.favorite_rounded,
                        label: s.favorites,
                        value: '${favorites.count}',
                        onTap: () => context.go('/favorites'),
                      ),
                      _StatSpec(
                        icon: Icons.kitchen_rounded,
                        label: s.pantry,
                        value: '${pantry.count}',
                        onTap: () => context.go('/pantry'),
                      ),
                      _StatSpec(
                        icon: Icons.calendar_month_rounded,
                        label: s.thisWeek,
                        value: '${plan.thisWeekCount}',
                        onTap: () => context.go('/plan'),
                      ),
                      _StatSpec(
                        icon: Icons.shopping_cart_rounded,
                        label: s.shoppingList,
                        value: '${shopping.uncheckedCount}',
                        onTap: () => context.push('/shopping'),
                      ),
                    ],
                    quickAccessLabel: s.quickAccess,
                    quickAccess: [
                      _QuickLink(
                        icon: Icons.favorite_outline,
                        label: s.favorites,
                        onTap: () => context.go('/favorites'),
                      ),
                      _QuickLink(
                        icon: Icons.calendar_month_outlined,
                        label: s.mealPlan,
                        onTap: () => context.go('/plan'),
                      ),
                      _QuickLink(
                        icon: Icons.shopping_cart_outlined,
                        label: s.shoppingList,
                        onTap: () => context.push('/shopping'),
                      ),
                      _QuickLink(
                        icon: Icons.kitchen_outlined,
                        label: s.pantry,
                        onTap: () => context.go('/pantry'),
                      ),
                      _QuickLink(
                        icon: Icons.home_outlined,
                        label: s.home,
                        onTap: () => context.go('/home'),
                      ),
                    ],
                  );
                  final activity = _ActivityCard(
                    recentTitle: s.recentlyViewed,
                    recentEmpty: s.noRecentYet,
                    recent: prefs.recent.take(10).toList(),
                    collectionsTitle: s.collections,
                    collectionsEmpty: s.noCollectionsYet,
                    collections: [
                      for (final name in prefs.collectionNames)
                        (
                          name,
                          s.collectionCount(prefs.collections[name]?.length ?? 0),
                        ),
                    ],
                    cookedTitle: s.cookedHistory,
                    cookedCount: s.cookedTimes(prefs.recipesCookedCount),
                    cookedEmpty: s.noCookHistory,
                    cooked: prefs.cookedHistory.take(8).toList(),
                    ratingFor: prefs.ratingFor,
                    onOpenRecipe: (id) => context.push('/recipe/$id'),
                    onOpenFavorites: () => context.go('/favorites'),
                    favoritesLabel: s.favorites,
                  );
                  final settings = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SettingsCard(
                        title: s.appearance,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _FieldLabel(s.language),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  selected: locale.language == AppLanguage.en,
                                  label: Text(s.english),
                                  onSelected: (_) => context
                                      .read<LocaleProvider>()
                                      .setLanguage(AppLanguage.en),
                                ),
                                ChoiceChip(
                                  selected: locale.language == AppLanguage.tr,
                                  label: Text(s.turkish),
                                  onSelected: (_) => context
                                      .read<LocaleProvider>()
                                      .setLanguage(AppLanguage.tr),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _FieldLabel(s.theme),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  avatar: const Icon(
                                    Icons.brightness_auto_rounded,
                                    size: 16,
                                  ),
                                  selected: theme.mode == ThemeMode.system,
                                  label: Text(s.auto),
                                  onSelected: (_) => context
                                      .read<ThemeProvider>()
                                      .setMode(ThemeMode.system),
                                ),
                                ChoiceChip(
                                  avatar: const Icon(
                                    Icons.light_mode_rounded,
                                    size: 16,
                                  ),
                                  selected: theme.mode == ThemeMode.light,
                                  label: Text(s.light),
                                  onSelected: (_) => context
                                      .read<ThemeProvider>()
                                      .setMode(ThemeMode.light),
                                ),
                                ChoiceChip(
                                  avatar: const Icon(
                                    Icons.dark_mode_rounded,
                                    size: 16,
                                  ),
                                  selected: theme.mode == ThemeMode.dark,
                                  label: Text(s.dark),
                                  onSelected: (_) => context
                                      .read<ThemeProvider>()
                                      .setMode(ThemeMode.dark),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SettingsCard(
                        title: s.dietPrefs,
                        subtitle: s.dietPrefsHint,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _FieldLabel(s.preferenceSummary),
                            const SizedBox(height: 8),
                            if (preferenceChips.isEmpty)
                              Text(
                                s.dietPrefsHint,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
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
                            const SizedBox(height: 16),
                            _FieldLabel(s.defaultCuisine),
                            const SizedBox(height: 4),
                            Text(
                              s.defaultCuisineHint,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final area in RecipeProvider.areas)
                                  ChoiceChip(
                                    selected: prefs.defaultArea == area,
                                    label: Text(s.areaLabel(area)),
                                    onSelected: (_) async {
                                      await context
                                          .read<AppPrefsProvider>()
                                          .setDefaultArea(area);
                                      if (!context.mounted) return;
                                      context.read<RecipeProvider>().setArea(area);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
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
                            _FieldLabel(s.allergens),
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
                                    selected: prefs.defaultExcludeAllergens
                                        .contains(entry.$1),
                                    label: Text(entry.$2),
                                    onSelected: (_) async {
                                      await context
                                          .read<AppPrefsProvider>()
                                          .toggleDefaultAllergen(entry.$1);
                                      if (!context.mounted) return;
                                      final p = context.read<AppPrefsProvider>();
                                      context
                                          .read<RecipeProvider>()
                                          .applyDietDefaults(
                                            vegetarian: p.defaultVegetarian,
                                            allergens: p.defaultExcludeAllergens,
                                          );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SettingsCard(
                        title: s.notifications,
                        child: Column(
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(s.notifyExpiry),
                              value: prefs.notifyExpiry,
                              onChanged: (v) => context
                                  .read<AppPrefsProvider>()
                                  .setNotifyExpiry(v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(s.notifyPlan),
                              value: prefs.notifyPlan,
                              onChanged: (v) => context
                                  .read<AppPrefsProvider>()
                                  .setNotifyPlan(v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(s.notifyLowStock),
                              value: prefs.notifyLowStock,
                              onChanged: (v) => context
                                  .read<AppPrefsProvider>()
                                  .setNotifyLowStock(v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () => _logout(context),
                          icon: const Icon(Icons.logout_rounded),
                          label: Text(s.logout),
                        ),
                      ),
                    ],
                  );

                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      pagePad,
                      4,
                      pagePad,
                      bottomPad,
                    ),
                    children: [
                      identity,
                      const SizedBox(height: 12),
                      kitchen,
                      const SizedBox(height: 12),
                      if (twoCol)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: activity),
                            const SizedBox(width: 12),
                            Expanded(child: settings),
                          ],
                        )
                      else ...[
                        activity,
                        const SizedBox(height: 12),
                        settings,
                      ],
                    ],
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

class _StatSpec {
  const _StatSpec({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
}

class _QuickLink {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.name,
    required this.email,
    required this.editLabel,
    required this.onEdit,
  });

  final String name;
  final String email;
  final String editLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return _SurfaceCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: colorScheme.primaryContainer,
            child: Text(
              initial,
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
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(editLabel),
          ),
        ],
      ),
    );
  }
}

class _KitchenCard extends StatelessWidget {
  const _KitchenCard({
    required this.title,
    required this.openedLabel,
    required this.stats,
    required this.quickAccessLabel,
    required this.quickAccess,
  });

  final String title;
  final String openedLabel;
  final List<_StatSpec> stats;
  final String quickAccessLabel;
  final List<_QuickLink> quickAccess;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleSmall),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 640 ? 4 : 2;
              final gap = 8.0;
              final tileWidth =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final stat in stats)
                    SizedBox(
                      width: tileWidth,
                      child: _StatTile(spec: stat),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            openedLabel,
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            quickAccessLabel,
            style: textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final link in quickAccess)
                ActionChip(
                  avatar: Icon(link.icon, size: 16),
                  label: Text(link.label),
                  onPressed: link.onTap,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.recentTitle,
    required this.recentEmpty,
    required this.recent,
    required this.collectionsTitle,
    required this.collectionsEmpty,
    required this.collections,
    required this.cookedTitle,
    required this.cookedCount,
    required this.cookedEmpty,
    required this.cooked,
    required this.ratingFor,
    required this.onOpenRecipe,
    required this.onOpenFavorites,
    required this.favoritesLabel,
  });

  final String recentTitle;
  final String recentEmpty;
  final List<RecentRecipe> recent;
  final String collectionsTitle;
  final String collectionsEmpty;
  final List<(String, String)> collections;
  final String cookedTitle;
  final String cookedCount;
  final String cookedEmpty;
  final List<CookedRecipe> cooked;
  final int Function(String mealId) ratingFor;
  final ValueChanged<String> onOpenRecipe;
  final VoidCallback onOpenFavorites;
  final String favoritesLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(recentTitle, style: textTheme.titleSmall),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            Text(
              recentEmpty,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            )
          else
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recent.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = recent[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    onTap: () => onOpenRecipe(item.mealId),
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: item.image.isEmpty
                                ? ColoredBox(
                                    color: colorScheme.surfaceContainerHigh,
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
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(collectionsTitle, style: textTheme.titleSmall),
              ),
              TextButton(
                onPressed: onOpenFavorites,
                child: Text(favoritesLabel),
              ),
            ],
          ),
          if (collections.isEmpty)
            Text(
              collectionsEmpty,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final collection in collections)
                  ActionChip(
                    avatar: const Icon(Icons.folder_outlined, size: 16),
                    label: Text('${collection.$1} · ${collection.$2}'),
                    onPressed: onOpenFavorites,
                  ),
              ],
            ),
          const SizedBox(height: 18),
          Text(cookedTitle, style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            cookedCount,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (cooked.isEmpty)
            Text(
              cookedEmpty,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            )
          else
            ...cooked.map((cook) {
              final rating = ratingFor(cook.mealId);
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
                onTap: () => onOpenRecipe(cook.mealId),
              );
            }),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: textTheme.titleSmall),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: child,
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.spec});

  final _StatSpec spec;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.sm);

    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: spec.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            children: [
              Icon(spec.icon, size: 18, color: colorScheme.primary),
              const SizedBox(height: 6),
              Text(
                spec.value,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                spec.label,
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
