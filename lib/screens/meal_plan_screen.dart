import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/meal_api.dart';
import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../layout/web_page_frame.dart';
import '../models/favorite_meal.dart';
import '../models/meal.dart';
import '../models/meal_plan_entry.dart';
import '../providers/favorites_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../services/match_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/screen_header.dart';
import '../widgets/app_overlays.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late DateTime _selected;
  int _weekOffset = 0;
  bool _fabOpen = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
  }

  DateTime get _weekAnchor =>
      DateTime.now().add(Duration(days: _weekOffset * 7));

  List<DateTime> _visibleDays(MealPlanProvider plan) =>
      plan.weekDaysContaining(_weekAnchor);

  void _shiftWeek(int delta) {
    setState(() {
      _weekOffset += delta;
      final days = context.read<MealPlanProvider>().weekDaysContaining(
            _weekAnchor,
          );
      final stillVisible = days.any(
        (d) =>
            d.year == _selected.year &&
            d.month == _selected.month &&
            d.day == _selected.day,
      );
      if (!stillVisible) {
        _selected = days.first;
      }
    });
  }

  void _goToThisWeek() {
    final now = DateTime.now();
    setState(() {
      _weekOffset = 0;
      _selected = DateTime(now.year, now.month, now.day);
    });
  }

  Future<Meal> _mealFromFavorite(FavoriteMeal picked) async {
    try {
      final meal = await MealApi().lookupById(picked.mealId);
      if (meal != null) return meal;
    } catch (_) {}
    return Meal(
      id: picked.mealId,
      name: picked.mealName,
      category: '',
      area: '',
      instructions: '',
      thumbnail: picked.image,
      ingredients: const [],
    );
  }

  Future<void> _addFromFavorites({MealSlot? slot}) async {
    final s = AppStrings.read(context);
    final favoritesProvider = context.read<FavoritesProvider>();
    var waited = 0;
    while (favoritesProvider.isLoading &&
        favoritesProvider.items.isEmpty &&
        waited < 25) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      waited++;
      if (!mounted) return;
    }
    final favorites = favoritesProvider.items;
    if (favorites.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noFavoritesForPlan)),
      );
      return;
    }

    final wide = WebPageFrame.isWide(context);
    final picked = wide
        ? await showAppDialog<FavoriteMeal>(
            context: context,
            builder: (context) => _FavoritePickerDialog(favorites: favorites),
          )
        : await showAppModalBottomSheet<FavoriteMeal>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (context) {
              return SafeArea(
                child: SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.7,
                  child: _FavoritePickerList(favorites: favorites),
                ),
              );
            },
          );

    if (picked == null || !mounted) return;

    var chosenSlot = slot ?? MealSlot.dinner;
    if (slot == null) {
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setLocal) {
              return AlertDialog(
                title: Text(s.addToMealPlan),
                content: Wrap(
                  spacing: 8,
                  children: MealSlot.values.map((value) {
                    return ChoiceChip(
                      selected: chosenSlot == value,
                      label: Text(_slotLabel(s, value)),
                      onSelected: (_) => setLocal(() => chosenSlot = value),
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
    }

    final meal = await _mealFromFavorite(picked);
    if (!mounted) return;
    await context.read<MealPlanProvider>().addMeal(
          meal: meal,
          date: _selected,
          slot: chosenSlot,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.addedToMealPlan)),
    );
  }

  Future<void> _changeSlot(MealPlanEntry entry) async {
    final s = AppStrings.read(context);
    var slot = entry.slot;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.changeMealSlot),
              content: Wrap(
                spacing: 8,
                children: MealSlot.values.map((value) {
                  return ChoiceChip(
                    selected: slot == value,
                    label: Text(_slotLabel(s, value)),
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
    if (confirmed != true || !mounted || slot == entry.slot) return;
    await context.read<MealPlanProvider>().moveEntry(
          id: entry.id,
          toDay: entry.date,
          slot: slot,
        );
  }

  Future<void> _openEntry(MealPlanEntry entry) async {
    final s = AppStrings.read(context);
    showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final meal = await MealApi().lookupById(entry.mealId);
      if (!mounted) return;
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

    showAppDialog<void>(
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
    final n = await context.read<MealPlanProvider>().copyWeekToNext(
          from: _weekAnchor,
        );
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
    final textTheme = Theme.of(context).textTheme;
    final days = _visibleDays(plan);
    final dayEntries = plan.entriesForDay(_selected);
    final width = MediaQuery.sizeOf(context).width;
    final desktop = AppBreakpoints.useDesktopShell(width);
    final weekHasMeals = days.any((d) => plan.entriesForDay(d).isNotEmpty);
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    // Closed FAB is 56px with a 16px scaffold margin; keep a gap so the
    // last card and its actions can scroll fully above it.
    final mobileFabClearance = 56 + 16 + 20 + bottomSafe;

    return Scaffold(
      floatingActionButton: desktop
          ? null
          : Column(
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
                      context.go('/discover');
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
                    child: Icon(
                      _fabOpen ? Icons.close_rounded : Icons.add_rounded,
                    ),
                  ),
                ),
              ],
            ),
      body: WebPageFrame(
        child: Column(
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
                      enabled: weekHasMeals,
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
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                desktop ? 28 : AppSpacing.page,
                0,
                desktop ? 28 : AppSpacing.page,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WeekToolbar(
                    label: s.weekRangeLabel(days.first, days.last),
                    thisWeekLabel: s.thisWeek,
                    previousTooltip: s.previousWeek,
                    nextTooltip: s.nextWeek,
                    showThisWeek: _weekOffset != 0,
                    onPrevious: () => _shiftWeek(-1),
                    onNext: () => _shiftWeek(1),
                    onThisWeek: _goToThisWeek,
                  ),
                  const SizedBox(height: 12),
                  _WeekStrip(
                    days: days,
                    selected: _selected,
                    plan: plan,
                    strings: s,
                    onSelect: (day) => setState(() => _selected = day),
                  ),
                  if (desktop) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _addFromFavorites(),
                          icon: const Icon(Icons.favorite_outline_rounded, size: 18),
                          label: Text(s.addFromFavorites),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.go('/discover'),
                          icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                          label: Text(s.browseRecipes),
                        ),
                        if (plan.entries.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => _buildShoppingFromPlan(),
                            icon: const Icon(
                              Icons.shopping_cart_checkout_rounded,
                              size: 18,
                            ),
                            label: Text(s.generateShoppingFromPlan),
                          ),
                      ],
                    ),
                  ] else if (plan.entries.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        onPressed: () => _buildShoppingFromPlan(),
                        icon: const Icon(Icons.shopping_cart_checkout_rounded),
                        label: Text(s.generateShoppingFromPlan),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                desktop ? 28 : AppSpacing.page,
                4,
                desktop ? 28 : AppSpacing.page,
                8,
              ),
              child: Text(
                s.homeDate(_selected),
                style: textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: desktop ? 0 : mobileFabClearance,
                ),
                child: dayEntries.isEmpty
                    ? AppEmptyState(
                        icon: Icons.calendar_today_outlined,
                        illustration: EmptyIllustrationKind.plan,
                        title: s.planEmptyDay,
                        message: s.planEmptyHint,
                        actionLabel: s.addFromFavorites,
                        onAction: _addFromFavorites,
                      )
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                          desktop ? 28 : AppSpacing.page,
                          4,
                          desktop ? 28 : AppSpacing.page,
                          desktop ? 32 : 16,
                        ),
                        children: [
                          for (final slot in MealSlot.values) ...[
                            _SlotSection(
                              title: _slotLabel(s, slot),
                              entries: dayEntries
                                  .where((e) => e.slot == slot)
                                  .toList(),
                              addLabel: s.addMeal,
                              onAdd: () => _addFromFavorites(slot: slot),
                              onOpen: _openEntry,
                              onRemove: (entry) => context
                                  .read<MealPlanProvider>()
                                  .remove(entry.id),
                              onChangeSlot: _changeSlot,
                              removeTooltip: s.removeFromPlan,
                              changeTooltip: s.changeMealSlot,
                            ),
                            const SizedBox(height: 16),
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekToolbar extends StatelessWidget {
  const _WeekToolbar({
    required this.label,
    required this.thisWeekLabel,
    required this.previousTooltip,
    required this.nextTooltip,
    required this.showThisWeek,
    required this.onPrevious,
    required this.onNext,
    required this.onThisWeek,
  });

  final String label;
  final String thisWeekLabel;
  final String previousTooltip;
  final String nextTooltip;
  final bool showThisWeek;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onThisWeek;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        IconButton(
          tooltip: previousTooltip,
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall,
          ),
        ),
        IconButton(
          tooltip: nextTooltip,
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        if (showThisWeek)
          TextButton(
            onPressed: onThisWeek,
            child: Text(thisWeekLabel),
          ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.days,
    required this.selected,
    required this.plan,
    required this.strings,
    required this.onSelect,
  });

  final List<DateTime> days;
  final DateTime selected;
  final MealPlanProvider plan;
  final AppStrings strings;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final expanded = constraints.maxWidth >= 640;
        final children = [
          for (final day in days)
            _DayChip(
              day: day,
              selected: day.year == selected.year &&
                  day.month == selected.month &&
                  day.day == selected.day,
              count: plan.entriesForDay(day).length,
              label: strings.weekdayShort(day.weekday),
              expanded: expanded,
              onTap: () => onSelect(day),
            ),
        ];

        if (expanded) {
          return Row(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: children[i]),
              ],
            ],
          );
        }

        return SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, index) =>
                SizedBox(width: 68, child: children[index]),
          ),
        );
      },
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.selected,
    required this.count,
    required this.label,
    required this.expanded,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final int count;
  final String label;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;

    return Material(
      color: selected
          ? colorScheme.primary
          : colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: expanded ? 78 : 76,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? colorScheme.primary
                  : isToday
                      ? colorScheme.primary.withValues(alpha: 0.45)
                      : colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: selected
                      ? colorScheme.onPrimary.withValues(alpha: 0.85)
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: textTheme.titleMedium?.copyWith(
                  color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count == 0 ? '—' : '$count',
                style: textTheme.labelSmall?.copyWith(
                  color: selected
                      ? colorScheme.onPrimary.withValues(alpha: 0.8)
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotSection extends StatelessWidget {
  const _SlotSection({
    required this.title,
    required this.entries,
    required this.addLabel,
    required this.onAdd,
    required this.onOpen,
    required this.onRemove,
    required this.onChangeSlot,
    required this.removeTooltip,
    required this.changeTooltip,
  });

  final String title;
  final List<MealPlanEntry> entries;
  final String addLabel;
  final VoidCallback onAdd;
  final ValueChanged<MealPlanEntry> onOpen;
  final ValueChanged<MealPlanEntry> onRemove;
  final ValueChanged<MealPlanEntry> onChangeSlot;
  final String removeTooltip;
  final String changeTooltip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: textTheme.titleSmall),
            ),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(addLabel),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Material(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.of(context).planEmptyDay,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PlanMealCard(
                entry: entry,
                onOpen: () => onOpen(entry),
                onRemove: () => onRemove(entry),
                onChangeSlot: () => onChangeSlot(entry),
                removeTooltip: removeTooltip,
                changeTooltip: changeTooltip,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlanMealCard extends StatelessWidget {
  const _PlanMealCard({
    required this.entry,
    required this.onOpen,
    required this.onRemove,
    required this.onChangeSlot,
    required this.removeTooltip,
    required this.changeTooltip,
  });

  final MealPlanEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onChangeSlot;
  final String removeTooltip;
  final String changeTooltip;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final s = AppStrings.of(context);
    final slotLabel = switch (entry.slot) {
      MealSlot.breakfast => s.breakfast,
      MealSlot.lunch => s.lunch,
      MealSlot.dinner => s.dinner,
    };

    final radius = BorderRadius.circular(AppRadius.md);

    return AppHoverLift(
      child: Material(
      color: colorScheme.surfaceContainerLowest,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 520;
                final image = ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: compact ? 84 : 112,
                    height: compact ? 68 : 84,
                    child: entry.image.isEmpty
                        ? ColoredBox(
                            color: colorScheme.surfaceContainerHigh,
                            child: const Icon(Icons.restaurant_rounded),
                          )
                        : CachedNetworkImage(
                            imageUrl: entry.image,
                            fit: BoxFit.cover,
                            memCacheWidth: 280,
                            placeholder: (_, _) => ColoredBox(
                              color: colorScheme.surfaceContainerHigh,
                            ),
                            errorWidget: (_, _, _) => ColoredBox(
                              color: colorScheme.surfaceContainerHigh,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                  ),
                );
                final title = Text(
                  entry.mealName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                );
                final chip = Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    slotLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
                final actions = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: changeTooltip,
                      onPressed: onChangeSlot,
                      icon: const Icon(Icons.swap_horiz_rounded),
                    ),
                    IconButton(
                      tooltip: removeTooltip,
                      onPressed: onRemove,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                );

                return Row(
                  children: [
                    image,
                    const SizedBox(width: 12),
                    Expanded(
                      child: compact
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                title,
                                const SizedBox(height: 6),
                                chip,
                              ],
                            )
                          : title,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 12),
                      chip,
                    ],
                    actions,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _FavoritePickerDialog extends StatelessWidget {
  const _FavoritePickerDialog({required this.favorites});

  final List<FavoriteMeal> favorites;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: _FavoritePickerList(
          favorites: favorites,
          shrinkWrap: true,
        ),
      ),
    );
  }
}

class _FavoritePickerList extends StatelessWidget {
  const _FavoritePickerList({
    required this.favorites,
    this.shrinkWrap = false,
  });

  final List<FavoriteMeal> favorites;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final list = ListView.separated(
      shrinkWrap: shrinkWrap,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      itemCount: favorites.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = favorites[index];
        return Material(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.pop(context, item),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: SizedBox(
                      width: 72,
                      height: 56,
                      child: item.image.isEmpty
                          ? ColoredBox(
                              color: colorScheme.surfaceContainerHigh,
                              child: const Icon(Icons.restaurant_rounded),
                            )
                          : CachedNetworkImage(
                              imageUrl: item.image,
                              fit: BoxFit.cover,
                              memCacheWidth: 180,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.mealName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    return Column(
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Text(s.pickMealForPlan, style: textTheme.titleMedium),
        ),
        if (shrinkWrap) Flexible(child: list) else Expanded(child: list),
      ],
    );
  }
}
