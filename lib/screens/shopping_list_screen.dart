import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../layout/web_page_frame.dart';
import '../models/shopping_item.dart';
import '../providers/pantry_provider.dart';
import '../providers/shopping_list_provider.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/screen_header.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  static const _aisleOrder = [
    'Vegetable',
    'Fruit',
    'Meat',
    'Dairy',
    'Grain',
    'Spice',
    'Other',
  ];

  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _unitController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    super.dispose();
  }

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
    for (final list in map.values) {
      list.sort((a, b) {
        if (a.checked != b.checked) return a.checked ? 1 : -1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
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

  Future<void> _addManual() async {
    final s = AppStrings.read(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.shoppingNeedName)),
      );
      return;
    }
    final shopping = context.read<ShoppingListProvider>();
    final existing = shopping.items.where(
      (e) =>
          ShoppingListProvider.normalizeName(e.name) ==
          ShoppingListProvider.normalizeName(name),
    );
    final wasChecked = existing.isNotEmpty && existing.first.checked;
    final added = await shopping.addItem(
      name: name,
      quantity: _quantityController.text,
      unit: _unitController.text,
    );
    if (!mounted) return;
    if (added == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.alreadyOnShoppingList)),
      );
      return;
    }
    _nameController.clear();
    _quantityController.clear();
    _unitController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(wasChecked ? s.restoredToShopping : s.addedNamed(name)),
      ),
    );
  }

  Future<void> _toggleItem(ShoppingItem item) async {
    await context.read<ShoppingListProvider>().toggle(item.id);
  }

  Future<void> _removeItem(ShoppingItem item) async {
    final s = AppStrings.read(context);
    await context.read<ShoppingListProvider>().remove(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.removedFromShopping)),
    );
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
    final nameList = names.toList();
    for (final name in nameList) {
      final match = shopping.items.where(
        (e) =>
            ShoppingListProvider.normalizeName(e.name) ==
            ShoppingListProvider.normalizeName(name),
      );
      final qty = match.isEmpty || match.first.quantityLabel.isEmpty
          ? '1'
          : match.first.quantityLabel;
      final ok = await pantry.add(
        name: name,
        category: _categoryFor(name),
        quantity: qty,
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
        final qty = item.quantityLabel;
        buf.writeln(
          qty.isEmpty ? '  $mark ${item.name}' : '  $mark ${item.name} · $qty',
        );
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
    final width = MediaQuery.sizeOf(context).width;
    final desktop = AppBreakpoints.useDesktopShell(width);
    final grouped = _grouped(shopping.items);
    final sections = grouped.entries.toList();
    final remaining = shopping.uncheckedCount;
    final purchased = shopping.checkedCount;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final mobileBottomPad = desktop ? 32.0 : 96 + bottomSafe;
    final pagePad = desktop ? 28.0 : AppSpacing.page;

    return Scaffold(
      body: WebPageFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: s.shoppingListTitle,
              subtitle: s.shoppingHint,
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
              actions: [
                if (shopping.items.isNotEmpty)
                  IconButton(
                    tooltip: s.shareShopping,
                    onPressed: () => _shareList(context),
                    icon: const Icon(Icons.ios_share_rounded),
                  ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: (value) {
                    if (value == 'move' && shopping.unchecked.isNotEmpty) {
                      _moveItems(
                        context,
                        names: shopping.unchecked.map((e) => e.name),
                        idsToRemove: shopping.unchecked.map((e) => e.id),
                      );
                    }
                    if (value == 'clear' && purchased > 0) {
                      context.read<ShoppingListProvider>().clearChecked();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'move',
                      enabled: shopping.unchecked.isNotEmpty,
                      child: Text(s.moveAllToPantry),
                    ),
                    PopupMenuItem(
                      value: 'clear',
                      enabled: purchased > 0,
                      child: Text(s.clearChecked),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pagePad, 0, pagePad, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (shopping.items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _CountChip(label: s.shoppingRemaining(remaining)),
                          _CountChip(label: s.shoppingPurchased(purchased)),
                        ],
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      return _AddItemBar(
                        nameController: _nameController,
                        quantityController: _quantityController,
                        unitController: _unitController,
                        nameLabel: s.shoppingItemName,
                        quantityLabel: s.quantity,
                        unitLabel: s.shoppingUnit,
                        addLabel: s.addShoppingItem,
                        compact: constraints.maxWidth < 640,
                        onAdd: _addManual,
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: !shopping.ready
                  ? const Center(child: CircularProgressIndicator())
                  : shopping.items.isEmpty
                  ? AppEmptyState(
                      icon: Icons.shopping_bag_outlined,
                      illustration: EmptyIllustrationKind.shopping,
                      title: s.shoppingEmpty,
                      message: s.shoppingHint,
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final innerWidth = constraints.maxWidth - pagePad * 2;
                        final twoCol = innerWidth >= 820;
                        return ListView(
                          padding: EdgeInsets.fromLTRB(
                            pagePad,
                            4,
                            pagePad,
                            mobileBottomPad,
                          ),
                          children: [
                            if (twoCol)
                              Wrap(
                                spacing: 16,
                                runSpacing: 16,
                                children: [
                                  for (final section in sections)
                                    SizedBox(
                                      width: (innerWidth - 16) / 2,
                                      child: _AisleSection(
                                        title: s.categoryLabel(section.key),
                                        items: section.value,
                                        onToggle: _toggleItem,
                                        onRemove: _removeItem,
                                        onMoveToPantry: (item) => _moveItems(
                                          context,
                                          names: [item.name],
                                          idsToRemove: [item.id],
                                        ),
                                        moveTooltip: s.moveToPantry,
                                        removeTooltip: s.remove,
                                      ),
                                    ),
                                ],
                              )
                            else
                              for (final section in sections) ...[
                                _AisleSection(
                                  title: s.categoryLabel(section.key),
                                  items: section.value,
                                  onToggle: _toggleItem,
                                  onRemove: _removeItem,
                                  onMoveToPantry: (item) => _moveItems(
                                    context,
                                    names: [item.name],
                                    idsToRemove: [item.id],
                                  ),
                                  moveTooltip: s.moveToPantry,
                                  removeTooltip: s.remove,
                                ),
                                const SizedBox(height: 16),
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

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}

class _AddItemBar extends StatelessWidget {
  const _AddItemBar({
    required this.nameController,
    required this.quantityController,
    required this.unitController,
    required this.nameLabel,
    required this.quantityLabel,
    required this.unitLabel,
    required this.addLabel,
    required this.compact,
    required this.onAdd,
  });

  final TextEditingController nameController;
  final TextEditingController quantityController;
  final TextEditingController unitController;
  final String nameLabel;
  final String quantityLabel;
  final String unitLabel;
  final String addLabel;
  final bool compact;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final nameField = TextField(
      controller: nameController,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: nameLabel,
        isDense: true,
      ),
      onSubmitted: (_) => onAdd(),
    );
    final qtyField = TextField(
      controller: quantityController,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: quantityLabel,
        isDense: true,
      ),
    );
    final unitField = TextField(
      controller: unitController,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        labelText: unitLabel,
        isDense: true,
      ),
      onSubmitted: (_) => onAdd(),
    );
    final addButton = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(addLabel),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nameField,
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: qtyField),
              const SizedBox(width: 8),
              Expanded(child: unitField),
            ],
          ),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: addButton),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: nameField),
        const SizedBox(width: 8),
        SizedBox(width: 96, child: qtyField),
        const SizedBox(width: 8),
        SizedBox(width: 110, child: unitField),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: addButton,
        ),
      ],
    );
  }
}

class _AisleSection extends StatelessWidget {
  const _AisleSection({
    required this.title,
    required this.items,
    required this.onToggle,
    required this.onRemove,
    required this.onMoveToPantry,
    required this.moveTooltip,
    required this.removeTooltip,
  });

  final String title;
  final List<ShoppingItem> items;
  final ValueChanged<ShoppingItem> onToggle;
  final ValueChanged<ShoppingItem> onRemove;
  final ValueChanged<ShoppingItem> onMoveToPantry;
  final String moveTooltip;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ShoppingRow(
              item: item,
              onToggle: () => onToggle(item),
              onRemove: () => onRemove(item),
              onMoveToPantry: () => onMoveToPantry(item),
              moveTooltip: moveTooltip,
              removeTooltip: removeTooltip,
            ),
          ),
      ],
    );
  }
}

class _ShoppingRow extends StatelessWidget {
  const _ShoppingRow({
    required this.item,
    required this.onToggle,
    required this.onRemove,
    required this.onMoveToPantry,
    required this.moveTooltip,
    required this.removeTooltip,
  });

  final ShoppingItem item;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final VoidCallback onMoveToPantry;
  final String moveTooltip;
  final String removeTooltip;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final qty = item.quantityLabel;
    final radius = BorderRadius.circular(AppRadius.md);

    return Material(
      color: colorScheme.surfaceContainerLowest,
      borderRadius: radius,
      child: InkWell(
        onTap: onToggle,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 4, 6),
            child: Row(
              children: [
                Checkbox(
                  value: item.checked,
                  onChanged: (_) => onToggle(),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: AppMotion.duration(context, AppMotion.fast),
                        curve: AppMotion.enter,
                        style: (textTheme.titleSmall ?? const TextStyle()).copyWith(
                          decoration: item.checked
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: item.checked
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                        ),
                        child: Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (qty.isNotEmpty || item.fromMealName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (qty.isNotEmpty) qty,
                            if (item.fromMealName != null) item.fromMealName!,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!item.checked)
                  IconButton(
                    tooltip: moveTooltip,
                    onPressed: onMoveToPantry,
                    icon: const Icon(Icons.kitchen_outlined),
                  ),
                IconButton(
                  tooltip: removeTooltip,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
