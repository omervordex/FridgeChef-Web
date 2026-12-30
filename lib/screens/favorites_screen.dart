import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../api/meal_api.dart';
import '../l10n/app_strings.dart';
import '../models/favorite_meal.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/pantry_provider.dart';
import '../services/match_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/foodsjs_availability_badge.dart';
import '../layout/web_page_frame.dart';
import '../widgets/screen_header.dart';
import '../widgets/app_overlays.dart';

enum _FavSort { newest, leastUsed }

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String? _tagFilter;
  String? _collectionFilter;
  _FavSort _sort = _FavSort.newest;

  Future<void> _openFavorite(BuildContext context, String mealId) async {
    final s = AppStrings.read(context);
    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final meal = await MealApi().lookupById(mealId);
      if (!context.mounted) return;
      // Dialog is on the root navigator; pop must use root or the shell
      // branch route is dismissed → black screen.
      Navigator.of(context, rootNavigator: true).pop();

      if (meal == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.recipeNotFound)),
        );
        return;
      }

      final pantry = context.read<PantryProvider>().items;
      final match = MatchService.matchMeal(
        meal: meal,
        pantryNames: pantry.map((e) => e.name).toList(),
        pantryItems: pantry,
      );

      if (!context.mounted) return;
      context.push('/recipe/${meal.id}', extra: match);
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  Future<void> _editTags(
    BuildContext context,
    String mealId,
    List<String> current,
  ) async {
    final s = AppStrings.read(context);
    final controller = TextEditingController(text: current.join(', '));
    final saved = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.tags),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: s.addTag,
            hintText: 'weeknight, spicy',
          ),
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
    final raw = controller.text;
    controller.dispose();
    if (saved != true || !context.mounted) return;
    final tags = raw
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    await context.read<FavoritesProvider>().setTags(mealId, tags);
  }

  Future<void> _createCollection() async {
    final s = AppStrings.read(context);
    final controller = TextEditingController();
    final name = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.newCollection),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: s.collections),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(s.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    await context.read<AppPrefsProvider>().createCollection(name);
  }

  Future<void> _addToCollection(FavoriteMeal item) async {
    final s = AppStrings.read(context);
    final prefs = context.read<AppPrefsProvider>();
    final names = prefs.collectionNames;
    if (names.isEmpty) {
      await _createCollection();
      if (!mounted) return;
    }
    final updated = context.read<AppPrefsProvider>().collectionNames;
    if (updated.isEmpty) return;

    final picked = await showAppModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  s.addToCollection,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              ...updated.map(
                (name) => ListTile(
                  title: Text(name),
                  onTap: () => Navigator.pop(context, name),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(s.newCollection),
                onTap: () => Navigator.pop(context, '__new__'),
              ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    if (picked == '__new__') {
      await _createCollection();
      return;
    }
    await prefs.addToCollection(picked, item.mealId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${item.mealName} → $picked')),
    );
  }

  List<FavoriteMeal> _sorted(
    List<FavoriteMeal> items,
    AppPrefsProvider prefs,
  ) {
    final list = List<FavoriteMeal>.from(items);
    switch (_sort) {
      case _FavSort.newest:
        list.sort((a, b) => b.date.compareTo(a.date));
      case _FavSort.leastUsed:
        list.sort(
          (a, b) => prefs.usageFor(a.mealId).compareTo(prefs.usageFor(b.mealId)),
        );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final favorites = context.watch<FavoritesProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tags = favorites.allTags;
    final collections = prefs.collectionNames;

    var items = _tagFilter == null
        ? favorites.items
        : favorites.items.where((e) => e.tags.contains(_tagFilter)).toList();

    if (_collectionFilter != null) {
      final ids = prefs.collections[_collectionFilter] ?? const <String>[];
      items = items.where((e) => ids.contains(e.mealId)).toList();
    }

    items = _sorted(items, prefs);

    return Scaffold(
      body: WebPageFrame(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: s.favorites,
            subtitle: '${favorites.count}',
            actions: [
              PopupMenuButton<_FavSort>(
                tooltip: s.sortNewest,
                initialValue: _sort,
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _FavSort.newest,
                    child: Text(s.sortNewest),
                  ),
                  PopupMenuItem(
                    value: _FavSort.leastUsed,
                    child: Text(s.sortLeastUsed),
                  ),
                ],
                icon: const Icon(Icons.sort_rounded),
              ),
              IconButton(
                tooltip: s.newCollection,
                onPressed: _createCollection,
                icon: const Icon(Icons.create_new_folder_outlined),
              ),
            ],
            bottom: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (collections.isNotEmpty) ...[
                  Text(
                    s.collections,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          selected: _collectionFilter == null,
                          label: Text(s.allTags),
                          onSelected: (_) =>
                              setState(() => _collectionFilter = null),
                        ),
                        const SizedBox(width: 8),
                        ...collections.map(
                          (name) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: _collectionFilter == name,
                              label: Text(name),
                              onSelected: (_) =>
                                  setState(() => _collectionFilter = name),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (tags.isNotEmpty)
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          selected: _tagFilter == null,
                          label: Text(s.allTags),
                          onSelected: (_) => setState(() => _tagFilter = null),
                        ),
                        const SizedBox(width: 8),
                        ...tags.map(
                          (tag) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: _tagFilter == tag,
                              label: Text(tag),
                              onSelected: (_) =>
                                  setState(() => _tagFilter = tag),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (favorites.isLoading && favorites.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (favorites.error != null && favorites.items.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.wifi_off_rounded,
                    illustration: EmptyIllustrationKind.favorites,
                    title: s.loadRecipesFailed,
                    message: s.userFacingError(favorites.error!),
                  );
                }
                if (items.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.favorite_border_rounded,
                    illustration: EmptyIllustrationKind.favorites,
                    title: s.noFavorites,
                    message: s.noFavoritesHint,
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        WebPageFrame.gridColumns(constraints.maxWidth);
                    return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: columns == 1 ? 1.2 : 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return AppHoverLift(
                      child: Material(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _openFavorite(context, item.mealId),
                        onLongPress: () async {
                          final action = await showAppModalBottomSheet<String>(
                            context: context,
                            showDragHandle: true,
                            builder: (context) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.label_outline),
                                    title: Text(s.tags),
                                    onTap: () =>
                                        Navigator.pop(context, 'tags'),
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.folder_outlined),
                                    title: Text(s.addToCollection),
                                    onTap: () =>
                                        Navigator.pop(context, 'collection'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (!context.mounted) return;
                          if (action == 'tags') {
                            await _editTags(context, item.mealId, item.tags);
                          } else if (action == 'collection') {
                            await _addToCollection(item);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Hero(
                                    tag: 'meal-hero-${item.mealId}',
                                    child: item.image.isEmpty
                                        ? ColoredBox(
                                            color: colorScheme
                                                .surfaceContainerHigh,
                                            child: const Icon(
                                              Icons.restaurant_rounded,
                                            ),
                                          )
                                        : CachedNetworkImage(
                                            imageUrl: item.image,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            memCacheWidth: 480,
                                          ),
                                  ),
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    child: FoodsJsAvailabilityBadge(
                                      mealId: item.mealId,
                                      mealName: item.mealName,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  12,
                                  10,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.mealName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        height: 1.2,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      [
                                        if (prefs.cookCountFor(item.mealId) > 0)
                                          s.cookedTimes(
                                            prefs.cookCountFor(item.mealId),
                                          ),
                                        if (prefs.ratingFor(item.mealId) > 0)
                                          '★' * prefs.ratingFor(item.mealId),
                                        if (item.tags.isEmpty &&
                                            prefs.cookCountFor(item.mealId) ==
                                                0 &&
                                            prefs.ratingFor(item.mealId) == 0)
                                          s.untagged
                                        else if (item.tags.isNotEmpty)
                                          item.tags.take(2).join(' · '),
                                      ].where((e) => e.isNotEmpty).join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: item.tags.isEmpty
                                            ? colorScheme.onSurfaceVariant
                                            : colorScheme.primary,
                                        fontWeight: FontWeight.w600,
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
                    );
                  },
                    );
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
