import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../models/shopping_item.dart';
import '../providers/pantry_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/brand_illustrations.dart';

class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  static const _aisleOrder = [
    'Vegetable',
    'Fruit',
    'Meat',
    'Dairy',
    'Grain',
    'Spice',
    'Other',
  ];

  String _categoryFor(String name) {
    final match = IngredientCatalog.items.where(
      (e) => e.name.toLowerCase() == name.trim().toLowerCase(),
    );
    if (match.isEmpty) return 'Other';
    return match.first.category;
  }

  Map<String, List<ShoppingItem>> _grouped(List<ShoppingItem> items) {
    final map = <String, List<ShoppingItem>>{};
    for (final item in items) {
      final cat = _categoryFor(item.name);
      map.putIfAbsent(cat, () => []).add(item);
    }
    final ordered = <String, List<ShoppingItem>>{};
    for (final key in _aisleOrder) {
      if (map.containsKey(key)) ordered[key] = map[key]!;
    }
    for (final entry in map.entries) {
      ordered.putIfAbsent(entry.key, () => entry.value);
    }
    return ordered;
  }

  Future<void> _moveItems(
    BuildContext context, {
    required Iterable<String> names,
    required Iterable<String> idsToRemove,
  }) async {
    final s = AppStrings.read(context);
    final pantry = context.read<PantryProvider>();
    final shopping = context.read<ShoppingListProvider>();
    var moved = 0;
    for (final name in names) {
      final ok = await pantry.add(
        name: name,
        category: _categoryFor(name),
        quantity: '1',
      );
      if (ok) moved++;
    }
    for (final id in idsToRemove) {
      await shopping.remove(id);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.movedToPantryCount(moved))),
    );
  }

  Future<void> _shareList(BuildContext context) async {
    final s = AppStrings.read(context);
    final shopping = context.read<ShoppingListProvider>();
    if (shopping.items.isEmpty) return;
    final grouped = _grouped(shopping.items);
    final buf = StringBuffer(
      s.isTr ? 'FridgeChef alışveriş listesi\n' : 'FridgeChef shopping list\n',
    );
    for (final entry in grouped.entries) {
      buf.writeln('\n${s.categoryLabel(entry.key)}');
      for (final item in entry.value) {
        final mark = item.checked ? '✓' : '○';
        buf.writeln('  $mark ${item.name}');
      }
    }
    await SharePlus.instance.share(
      ShareParams(text: buf.toString(), subject: s.shareShopping),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final shopping = context.watch<ShoppingListProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final topInset = MediaQuery.paddingOf(context).top;
    final unchecked = shopping.unchecked;
    final grouped = _grouped(shopping.items);
    final sections = grouped.entries.toList();

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(8, topInset + 8, 12, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.secondary.withValues(alpha: 0.16),
                  colorScheme.surface,
                ],
              ),
            ),
            child: Row(
              children: [
                if (Navigator.of(context).canPop())
                  const BackButton()
                else
                  const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.shoppingListTitle,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                if (shopping.items.isNotEmpty)
                  IconButton(
                    tooltip: s.shareShopping,
                    onPressed: () => _shareList(context),
                    icon: const Icon(Icons.ios_share_rounded),
                  ),
                if (unchecked.isNotEmpty)
                  TextButton(
                    onPressed: () => _moveItems(
                      context,
                      names: unchecked.map((e) => e.name),
                      idsToRemove: unchecked.map((e) => e.id),
                    ),
                    child: Text(s.moveAllToPantry),
                  ),
                if (shopping.items.any((e) => e.checked))
                  TextButton(
                    onPressed: () =>
                        context.read<ShoppingListProvider>().clearChecked(),
                    child: Text(s.clearChecked),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shopping.items.isEmpty
                ? AppEmptyState(
                    icon: Icons.shopping_bag_outlined,
                    illustration: EmptyIllustrationKind.shopping,
                    title: s.shoppingEmpty,
                    message: s.shoppingEmptySections,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: sections.length,
                    itemBuilder: (context, sectionIndex) {
                      final section = sections[sectionIndex];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              top: sectionIndex == 0 ? 4 : 16,
                              bottom: 8,
                            ),
                            child: Text(
                              '${s.storeSection}: ${s.categoryLabel(section.key)}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                              ),
                            ),
                          ),
                          ...section.value.map((item) {
                            return Card(
                              margin: const EdgeInsets.only(bottom: 6),
                              child: CheckboxListTile(
                                value: item.checked,
                                onChanged: (_) => context
                                    .read<ShoppingListProvider>()
                                    .toggle(item.id),
                                title: Text(
                                  item.name,
                                  style: TextStyle(
                                    decoration: item.checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: item.checked
                                        ? colorScheme.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                                subtitle: item.fromMealName == null
                                    ? null
                                    : Text(item.fromMealName!),
                                secondary: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (!item.checked)
                                      IconButton(
                                        tooltip: s.moveToPantry,
                                        icon: Icon(
                                          Icons.kitchen_outlined,
                                          color: colorScheme.primary,
                                        ),
                                        onPressed: () => _moveItems(
                                          context,
                                          names: [item.name],
                                          idsToRemove: [item.id],
                                        ),
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () => context
                                          .read<ShoppingListProvider>()
                                          .remove(item.id),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
