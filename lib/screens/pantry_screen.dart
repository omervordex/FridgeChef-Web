import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/barcode_catalog.dart';
import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../models/ingredient.dart';
import '../providers/app_prefs_provider.dart';
import '../providers/pantry_provider.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/brand_illustrations.dart';
import '../widgets/ingredient_image.dart';
import '../widgets/screen_header.dart';
import '../layout/web_page_frame.dart';
import '../widgets/app_overlays.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  bool _selectionMode = false;
  bool _fabOpen = false;
  final Set<String> _selectedIds = {};
  String _filterCategory = 'All';
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editStock(Ingredient item) async {
    final s = AppStrings.read(context);
    final qtyController = TextEditingController(text: item.quantity);
    DateTime? expiry = item.expiryDate;

    final saved = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.editStock),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: qtyController,
                    decoration: InputDecoration(labelText: s.quantity),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.expiryDate),
                    subtitle: Text(
                      expiry == null
                          ? s.noExpiry
                          : '${expiry!.day}.${expiry!.month}.${expiry!.year}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (expiry != null)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setLocal(() => expiry = null),
                          ),
                        IconButton(
                          icon: const Icon(Icons.event),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: expiry ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 30)),
                              lastDate: DateTime.now()
                                  .add(const Duration(days: 365 * 2)),
                            );
                            if (picked != null) {
                              setLocal(() => expiry = picked);
                            }
                          },
                        ),
                      ],
                    ),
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

    final qty = qtyController.text.trim();
    qtyController.dispose();
    if (saved != true || !mounted) return;

    await context.read<PantryProvider>().update(
          item.copyWith(
            quantity: qty.isEmpty ? '1' : qty,
            expiryDate: expiry,
            clearExpiry: expiry == null,
          ),
        );
  }

  String _expiryLabel(AppStrings s, Ingredient item) {
    final days = item.daysUntilExpiry;
    if (days == null) return s.qtyLine(item.category, item.quantity);
    if (days < 0) {
      return '${s.qtyLine(item.category, item.quantity)} · ${s.expired}';
    }
    return '${s.qtyLine(item.category, item.quantity)} · ${s.expiresInDays(days)}';
  }

  Future<void> _openScanScreen() async {
    await context.push('/scan');
  }

  Future<void> _openAddScreen() async {
    await context.push('/add-ingredient');
  }

  Future<void> _bulkEditQty() async {
    final s = AppStrings.read(context);
    final pantry = context.read<PantryProvider>();
    final items = List<Ingredient>.from(pantry.items);
    if (items.isEmpty) return;

    final controllers = {
      for (final item in items)
        item.id: TextEditingController(text: item.quantity),
    };

    final saved = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(s.bulkEditQty),
          content: SizedBox(
            width: 360,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.name),
                  trailing: SizedBox(
                    width: 88,
                    child: TextField(
                      controller: controllers[item.id],
                      textAlign: TextAlign.end,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.quantity,
                      ),
                    ),
                  ),
                );
              },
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
        );
      },
    );

    final map = {
      for (final e in controllers.entries)
        e.key: e.value.text.trim().isEmpty ? '1' : e.value.text.trim(),
    };
    for (final c in controllers.values) {
      c.dispose();
    }
    if (saved != true || !mounted) return;

    final ok = await context.read<PantryProvider>().updateManyQuantities(map);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '${s.bulkEditQty} ✓' : s.failed)),
    );
  }

  Future<void> _enterBarcode() async {
    final s = AppStrings.read(context);
    final controller = TextEditingController();
    final code = await showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.scanBarcode),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: s.scanBarcode,
            hintText: s.barcodeHint,
          ),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(s.add),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.isEmpty || !mounted) return;

    final hit = BarcodeCatalog.lookup(code);
    if (hit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.barcodeNotFound)),
      );
      return;
    }

    final ok = await context.read<PantryProvider>().add(
          name: hit.$1,
          category: hit.$2,
          quantity: '1',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? '${hit.$1} ✓' : s.failed),
      ),
    );
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelect(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  List<Ingredient> _filtered(List<Ingredient> items) {
    return items.where((item) {
      final categoryOk =
          _filterCategory == 'All' || item.category == _filterCategory;
      final queryOk = _query.isEmpty ||
          item.name.toLowerCase().contains(_query.toLowerCase());
      return categoryOk && queryOk;
    }).toList();
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;

    final s = AppStrings.read(context);
    final confirm = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.deleteSelected),
        content: Text(s.deleteSelectedBody(_selectedIds.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final count = _selectedIds.length;
    final ok = await context.read<PantryProvider>().removeMany(
          _selectedIds.toList(),
        );
    if (!mounted) return;

    _exitSelection();
    final msg = AppStrings.read(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? msg.deletedCount(count) : msg.deleteFailed),
      ),
    );
  }

  Future<void> _clearAll() async {
    final pantry = context.read<PantryProvider>();
    if (pantry.items.isEmpty) return;

    final s = AppStrings.read(context);
    final confirm = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.clearPantry),
        content: Text(s.clearPantryBody(pantry.count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.clearAll),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    final ok = await pantry.clearAll();
    if (!mounted) return;
    _exitSelection();
    final msg = AppStrings.read(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? msg.pantryCleared : msg.failed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pantry = context.watch<PantryProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final visible = _filtered(pantry.items);
    final urgent = prefs.notifyExpiry ? pantry.expiringSoon : const <Ingredient>[];
    final low = prefs.notifyLowStock ? pantry.lowStock : const <Ingredient>[];

    return Scaffold(
      floatingActionButton: _selectionMode
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_fabOpen) ...[
                  FloatingActionButton.extended(
                    heroTag: 'pantryAddAction',
                    onPressed: () {
                      setState(() => _fabOpen = false);
                      _openAddScreen();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(s.add),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'pantryDeleteAction',
                    onPressed: pantry.items.isEmpty
                        ? null
                        : () {
                            setState(() {
                              _fabOpen = false;
                              _selectionMode = true;
                            });
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(s.delete),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'pantryScanAction',
                    onPressed: () {
                      setState(() => _fabOpen = false);
                      _openScanScreen();
                    },
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: Text(s.scanIngredients),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'pantryImportAction',
                    onPressed: () {
                      setState(() => _fabOpen = false);
                      context.push('/import-pantry');
                    },
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(s.importReceipt),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'pantryBarcodeAction',
                    onPressed: () {
                      setState(() => _fabOpen = false);
                      _enterBarcode();
                    },
                    icon: const Icon(Icons.qr_code_rounded),
                    label: Text(s.scanBarcode),
                  ),
                  const SizedBox(height: 10),
                ],
                FloatingActionButton(
                  heroTag: 'pantryMainFab',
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
      bottomNavigationBar: _selectionMode && _selectedIds.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          final pantry = context.read<PantryProvider>();
                          final names = pantry.items
                              .where((e) => _selectedIds.contains(e.id))
                              .map((e) => e.name)
                              .toList();
                          if (names.isEmpty) return;
                          _exitSelection();
                          context.push('/cook-now', extra: names);
                        },
                        icon: const Icon(Icons.restaurant_rounded),
                        label: Text(s.cookWithSelected),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonalIcon(
                      onPressed: _deleteSelected,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(s.deleteN(_selectedIds.length)),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: WebPageFrame(
        child: Column(
        children: [
          ScreenHeader(
            title: _selectionMode
                ? s.selectedCount(_selectedIds.length)
                : s.pantry,
            subtitle: _selectionMode ? null : s.itemsCount(pantry.count),
            actions: [
              if (_selectionMode) ...[
                IconButton(
                  tooltip: s.cancel,
                  onPressed: _exitSelection,
                  icon: const Icon(Icons.close_rounded),
                ),
                IconButton(
                  tooltip: s.selectAll,
                  onPressed: () {
                    setState(() {
                      _selectedIds
                        ..clear()
                        ..addAll(visible.map((e) => e.id));
                    });
                  },
                  icon: const Icon(Icons.select_all_rounded),
                ),
              ] else ...[
                IconButton(
                  tooltip: s.scanIngredients,
                  onPressed: _openScanScreen,
                  icon: const Icon(Icons.document_scanner_outlined),
                ),
                if (pantry.items.isNotEmpty)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'select') {
                        setState(() => _selectionMode = true);
                      }
                      if (value == 'bulk') _bulkEditQty();
                      if (value == 'barcode') _enterBarcode();
                      if (value == 'clear') _clearAll();
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'select', child: Text(s.select)),
                      PopupMenuItem(value: 'bulk', child: Text(s.bulkEditQty)),
                      PopupMenuItem(
                        value: 'barcode',
                        child: Text(s.scanBarcode),
                      ),
                      PopupMenuItem(value: 'clear', child: Text(s.clearAll)),
                    ],
                  ),
              ],
            ],
            bottom: pantry.items.isEmpty
                ? null
                : Column(
                    children: [
                      if (urgent.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${s.expiringSoonBanner}: ${urgent.map((e) => e.name).take(4).join(', ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      if (low.isNotEmpty)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer
                                .withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${s.lowStockBanner}: ${low.map((e) => e.name).take(4).join(', ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: s.searchPantry,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                ),
                        ),
                        onChanged: (value) =>
                            setState(() => _query = value.trim()),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: IngredientCatalog.categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final category =
                                IngredientCatalog.categories[index];
                            return ChoiceChip(
                              selected: _filterCategory == category,
                              label: Text(s.categoryLabel(category)),
                              onSelected: (_) =>
                                  setState(() => _filterCategory = category),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ),
          Expanded(
            child: WebPageFrame(
              child: Builder(
              builder: (context) {
                if (pantry.isLoading && pantry.items.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (pantry.error != null && pantry.items.isEmpty) {
                  return Center(
                    child: Text(s.userFacingError(pantry.error!)),
                  );
                }
                if (pantry.items.isEmpty) {
                  return SingleChildScrollView(
                    child: AppEmptyState(
                      icon: Icons.kitchen_outlined,
                      illustration: EmptyIllustrationKind.pantry,
                      title: s.pantryEmptyTitle,
                      message: s.pantryEmptyBody,
                      actionLabel: s.addIngredients,
                      onAction: _openAddScreen,
                    ),
                  );
                }
                if (visible.isEmpty) {
                  return Center(
                    child: Text(
                      s.noMatches,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 820 ? 2 : 1;
                    Widget tile(int index) {
                      final item = visible[index];
                      final selected = _selectedIds.contains(item.id);
                      final accent = item.isExpired
                          ? colorScheme.error.withValues(alpha: 0.12)
                          : item.isExpiringSoon
                              ? colorScheme.secondary.withValues(alpha: 0.12)
                              : item.isLowStock
                                  ? colorScheme.tertiary.withValues(alpha: 0.12)
                                  : selected
                                      ? colorScheme.primaryContainer
                                          .withValues(alpha: 0.45)
                                      : null;

                      return Material(
                        color: accent,
                        borderRadius: BorderRadius.circular(12),
                        child: ListTile(
                          onLongPress: () {
                            setState(() {
                              _selectionMode = true;
                              _selectedIds.add(item.id);
                            });
                          },
                          onTap: _selectionMode
                              ? () => _toggleSelect(item.id)
                              : () => _editStock(item),
                          leading: _selectionMode
                              ? Checkbox(
                                  value: selected,
                                  onChanged: (_) => _toggleSelect(item.id),
                                )
                              : IngredientImage(name: item.name, size: 42),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(_expiryLabel(s, item)),
                        ),
                      );
                    }

                    if (columns == 1) {
                      return ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          12,
                          4,
                          12,
                          _selectionMode ? 24 : 96,
                        ),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) => tile(index),
                      );
                    }

                    return GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        _selectionMode ? 24 : 96,
                      ),
                      itemCount: visible.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 12,
                        childAspectRatio: 4.6,
                      ),
                      itemBuilder: (context, index) => tile(index),
                    );
                  },
                );
              },
            ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}
