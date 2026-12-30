import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/ingredient_catalog.dart';
import '../l10n/app_strings.dart';
import '../providers/pantry_provider.dart';
import '../widgets/ingredient_image.dart';
import '../widgets/app_overlays.dart';

/// Pick ingredients from category filters + tap cards (no typing needed).
class AddIngredientScreen extends StatefulWidget {
  const AddIngredientScreen({super.key});

  @override
  State<AddIngredientScreen> createState() => _AddIngredientScreenState();
}

class _AddIngredientScreenState extends State<AddIngredientScreen> {
  String _category = 'All';
  final Set<String> _selected = {};
  final _searchController = TextEditingController();
  bool _saving = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveSelected() async {
    if (_selected.isEmpty || _saving) return;

    final s = AppStrings.read(context);
    setState(() => _saving = true);
    final pantry = context.read<PantryProvider>();
    var added = 0;

    for (final name in _selected) {
      final catalogItem = IngredientCatalog.items.firstWhere(
        (e) => e.name == name,
      );
      if (pantry.hasIngredient(name)) continue;
      final ok = await pantry.add(
        name: catalogItem.name,
        category: catalogItem.category,
      );
      if (ok) added++;
    }

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0 ? s.addedCount(added) : s.nothingAdded,
        ),
      ),
    );
  }

  Future<void> _addCustom() async {
    final s = AppStrings.read(context);
    final nameController = TextEditingController();
    var category = 'Other';

    final saved = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(s.customIngredient),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: s.name,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(labelText: s.category),
                    items: IngredientCatalog.categories
                        .where((c) => c != 'All')
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(s.categoryLabel(c)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setLocal(() => category = value);
                    },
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
                  child: Text(s.add),
                ),
              ],
            );
          },
        );
      },
    );

    final name = nameController.text.trim();
    nameController.dispose();
    if (saved != true || name.isEmpty || !mounted) return;

    final pantry = context.read<PantryProvider>();
    if (pantry.hasIngredient(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.alreadyInPantry)),
      );
      return;
    }

    final ok = await pantry.add(name: name, category: category);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? s.addedNamed(name) : s.failed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pantry = context.watch<PantryProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final visible = IngredientCatalog.byCategory(_category).where((item) {
      if (_query.isEmpty) return true;
      return item.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.addIngredients),
        actions: [
          IconButton(
            tooltip: s.scanIngredients,
            onPressed: () {
              context.push('/scan');
            },
            icon: const Icon(Icons.document_scanner_outlined),
          ),
          IconButton(
            tooltip: s.customIngredient,
            onPressed: _addCustom,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: s.searchCatalog,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: IngredientCatalog.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = IngredientCatalog.categories[index];
                final selected = category == _category;
                return FilterChip(
                  selected: selected,
                  label: Text(s.categoryLabel(category)),
                  onSelected: (_) => setState(() => _category = category),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.tapToSelect,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Text(
                      s.noMatches,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 160,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      final alreadyIn = pantry.hasIngredient(item.name);
                      final isSelected = _selected.contains(item.name);

                      return Material(
                        color: alreadyIn
                            ? colorScheme.surfaceContainerHighest
                            : isSelected
                                ? colorScheme.primaryContainer
                                : colorScheme.surfaceContainerLowest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.outlineVariant
                                    .withValues(alpha: 0.6),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: alreadyIn
                              ? null
                              : () {
                                  setState(() {
                                    if (isSelected) {
                                      _selected.remove(item.name);
                                    } else {
                                      _selected.add(item.name);
                                    }
                                  });
                                },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Stack(
                                    alignment: Alignment.topRight,
                                    children: [
                                      Center(
                                        child: IngredientImage(
                                          name: item.mealDbImageName,
                                          size: 48,
                                          fallbackIcon: item.icon,
                                        ),
                                      ),
                                      if (alreadyIn || isSelected)
                                        Icon(
                                          Icons.check_circle,
                                          size: 18,
                                          color: colorScheme.primary,
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  item.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                SizedBox(
                                  height: 16,
                                  child: alreadyIn
                                      ? Text(
                                          s.inPantry,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: colorScheme.primary,
                                                fontSize: 10,
                                              ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: _selected.isEmpty || _saving ? null : _saveSelected,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _selected.isEmpty
                        ? s.selectItems
                        : s.addCount(_selected.length),
                  ),
          ),
        ),
      ),
    );
  }
}
