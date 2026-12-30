import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/meal_api.dart';
import '../l10n/app_strings.dart';
import '../models/favorite_meal.dart';
import '../models/meal.dart';
import '../models/meal_plan_entry.dart';
import '../providers/favorites_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../services/match_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/screen_header.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late DateTime _selected;
  bool _fabOpen = false;

  static const _dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
  }

  Future<void> _addFromFavorites() async {
    final s = AppStrings.read(context);
    final favorites = context.read<FavoritesProvider>().items;
    if (favorites.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noFavoritesForPlan)),
      );
      return;
    }

    final picked = await showModalBottomSheet<FavoriteMeal>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  s.pickMealForPlan,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: favorites.length,
                  itemBuilder: (context, index) {
                    final item = favorites[index];
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: item.image.isEmpty
                            ? const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(Icons.restaurant),
                              )
                            : CachedNetworkImage(
                                imageUrl: item.image,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                              ),
                      ),
                      title: Text(item.mealName),
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked == null || !mounted) return;

    var slot = MealSlot.dinner;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.addToMealPlan),
              content: Wrap(
                spacing: 8,
                children: MealSlot.values.map((value) {
                  final label = _slotLabel(s, value);
                  return ChoiceChip(
                    selected: slot == value,
                    label: Text(label),
                    onSelected: (_) => setLocal(() => slot = value),
                  );
                }).toList(),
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

    await context.read<MealPlanProvider>().addMeal(
          meal: Meal(
            id: picked.mealId,
            name: picked.mealName,
            category: '',
            area: '',
            instructions: '',
            thumbnail: picked.image,
            ingredients: const [],
          ),
          date: _selected,
          slot: slot,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.addedToMealPlan)),
    );
  }

  Future<void> _openEntry(MealPlanEntry entry) async {
    final s = AppStrings.read(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final meal = await MealApi().lookupById(entry.mealId);
      if (!mounted) return;
      // Dialog is on the root navigator; pop must use root or the shell
      // branch route is dismissed → black screen.
      Navigator.of(context, rootNavigator: true).pop();
      if (meal == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.recipeNotFound)),
        );
        return;
      }
      final pantryItems = context.read<PantryProvider>().items;
      final match = MatchService.matchMeal(
        meal: meal,
        pantryNames: pantryItems.map((e) => e.name).toList(),
        pantryItems: pantryItems,
      );
      if (!mounted) return;
      context.push('/recipe/${meal.id}', extra: match);
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  Future<void> _buildShoppingFromPlan({bool todayOnly = false}) async {
    final s = AppStrings.read(context);
    final plan = context.read<MealPlanProvider>();
    final pantryItems = context.read<PantryProvider>().items;
    final pantryNames = pantryItems.map((e) => e.name).toList();
    final shopping = context.read<ShoppingListProvider>();
    final api = MealApi();

    final ids = todayOnly
        ? plan.entriesForDay(_selected).map((e) => e.mealId).toSet()
        : plan.plannedMealIds();

    if (ids.isEmpty) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final missing = <String>{};
      for (final id in ids) {
        final meal = await api.lookupById(id);
        if (meal == null) continue;
        final match = MatchService.matchMeal(
          meal: meal,
          pantryNames: pantryNames,
          pantryItems: pantryItems,
        );
        missing.addAll(match.missing);
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      if (missing.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.noMissingFromPlan)),
        );
        return;
      }
      await shopping.addNames(missing);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.missingFromPlan(missing.length))),
      );
      context.push('/shopping');
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.errorMessage(e))),
      );
    }
  }

  String _slotLabel(AppStrings s, MealSlot slot) {
    return switch (slot) {
      MealSlot.breakfast => s.breakfast,
      MealSlot.lunch => s.lunch,
      MealSlot.dinner => s.dinner,
    };
  }

  Future<void> _copyWeek() async {
    final s = AppStrings.read(context);
    final n = await context.read<MealPlanProvider>().copyWeekToNext();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.copiedMeals(n))),
    );
  }

  Future<void> _sharePlan() async {
    final s = AppStrings.read(context);
    final text = context.read<MealPlanProvider>().shareText(turkish: s.isTr);
    await SharePlus.instance.share(ShareParams(text: text, subject: s.sharePlan));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final plan = context.watch<MealPlanProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final days = plan.weekDays;
    final dayEntries = plan.entriesForDay(_selected);

    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_fabOpen) ...[
            FloatingActionButton.extended(
              heroTag: 'planShop',
              onPressed: plan.entries.isEmpty
                  ? null
                  : () {
                      setState(() => _fabOpen = false);
                      _buildShoppingFromPlan();
                    },
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text(s.addMissingOneTap),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.extended(
              heroTag: 'planFav',
              onPressed: () {
                setState(() => _fabOpen = false);
                _addFromFavorites();
              },
              icon: const Icon(Icons.favorite_outline_rounded),
              label: Text(s.addFromFavorites),
            ),
            const SizedBox(height: 10),
            FloatingActionButton.extended(
              heroTag: 'planBrowse',
              onPressed: () {
                setState(() => _fabOpen = false);
                context.go('/home');
              },
              icon: const Icon(Icons.restaurant_menu_rounded),
              label: Text(s.browseRecipes),
            ),
            const SizedBox(height: 10),
          ],
          FloatingActionButton(
            heroTag: 'planMain',
            onPressed: () => setState(() => _fabOpen = !_fabOpen),
            child: AnimatedRotation(
              duration: const Duration(milliseconds: 200),
              turns: _fabOpen ? 0.125 : 0,
              child: Icon(_fabOpen ? Icons.close_rounded : Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: s.mealPlanTitle,
            subtitle: s.planEmptyHint,
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (value) {
                  if (value == 'shopping') context.push('/shopping');
                  if (value == 'generate' && plan.entries.isNotEmpty) {
                    _buildShoppingFromPlan();
                  }
                  if (value == 'copy') _copyWeek();
                  if (value == 'share') _sharePlan();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'shopping',
                    child: Text(s.shoppingList),
                  ),
                  PopupMenuItem(
                    value: 'generate',
                    enabled: plan.entries.isNotEmpty,
                    child: Text(s.generateShoppingFromPlan),
                  ),
                  PopupMenuItem(
                    value: 'copy',
                    enabled: plan.entries.isNotEmpty,
                    child: Text(s.copyNextWeek),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    enabled: plan.entries.isNotEmpty,
                    child: Text(s.sharePlan),
                  ),
                ],
              ),
            ],
            bottom: SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final day = days[index];
                  final selected = day.year == _selected.year &&
                      day.month == _selected.month &&
                      day.day == _selected.day;
                  final count = plan.entriesForDay(day).length;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _selected = day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 52,
                      decoration: BoxDecoration(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? colorScheme.primary
                              : colorScheme.outlineVariant
                                  .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _dayShort[day.weekday - 1],
                            style: textTheme.labelSmall?.copyWith(
                              color: selected
                                  ? colorScheme.onPrimary
                                      .withValues(alpha: 0.85)
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${day.day}',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurface,
                            ),
                          ),
                          if (count > 0)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: selected
                                    ? colorScheme.onPrimary
                                    : colorScheme.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (plan.entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _buildShoppingFromPlan(),
                icon: const Icon(Icons.shopping_cart_checkout_rounded),
                label: Text(s.generateShoppingFromPlan),
              ),
            ),
          Expanded(
            child: dayEntries.isEmpty
                ? AppEmptyState(
                    icon: Icons.calendar_today_outlined,
                    illustration: EmptyIllustrationKind.plan,
                    title: s.planEmptyDay,
                    message: s.planEmptyHint,
                    actionLabel: s.addFromFavorites,
                    onAction: _addFromFavorites,
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: dayEntries.length,
                    onReorderItem: (oldIndex, newIndex) {
                      context.read<MealPlanProvider>().reorderDay(
                            _selected,
                            oldIndex,
                            newIndex,
                          );
                    },
                    itemBuilder: (context, index) {
                      final entry = dayEntries[index];
                      return ListTile(
                        key: ValueKey(entry.id),
                        onTap: () => _openEntry(entry),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: entry.image.isEmpty
                              ? ColoredBox(
                                  color: colorScheme.surfaceContainerHigh,
                                  child: const SizedBox(
                                    width: 52,
                                    height: 52,
                                    child: Icon(Icons.restaurant),
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: entry.image,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 104,
                                ),
                        ),
                        title: Text(
                          entry.mealName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(_slotLabel(s, entry.slot)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ReorderableDragStartListener(
                              index: index,
                              child: const Icon(Icons.drag_handle_rounded),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => context
                                  .read<MealPlanProvider>()
                                  .remove(entry.id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
