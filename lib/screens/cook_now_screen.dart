import 'package:material_ui/material_ui.dart';

import '../api/meal_api.dart';
import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../services/gemini_service.dart';
import '../services/match_service.dart';
import '../widgets/recipe_card.dart';

enum _CookFilter { all, ready, almost }

class CookNowScreen extends StatefulWidget {
  const CookNowScreen({super.key, required this.selectedIngredients});
  final List<String> selectedIngredients;

  @override
  State<CookNowScreen> createState() => _CookNowScreenState();
}

class _CookNowScreenState extends State<CookNowScreen> {
  final _api = MealApi();
  List<MealMatch> _results = [];
  bool _loading = true;
  String? _error;
  String? _aiSuggestion;
  bool _aiLoading = false;
  _CookFilter _filter = _CookFilter.all;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  List<MealMatch> get _visibleResults {
    return switch (_filter) {
      _CookFilter.all => _results,
      _CookFilter.ready => _results.where((m) => m.readyToCook).toList(),
      _CookFilter.almost => _results
          .where(
            (m) => !m.readyToCook && m.missingEssentialCount <= 2,
          )
          .toList(),
    };
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final selected = widget.selectedIngredients
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final hitCounts = <String, int>{};
      for (final name in selected) {
        final list = await _api.filterByIngredient(name);
        for (final meal in list) {
          hitCounts[meal.id] = (hitCounts[meal.id] ?? 0) + 1;
        }
      }

      final rankedIds = hitCounts.entries.toList()
        ..sort((a, b) {
          final hits = b.value.compareTo(a.value);
          if (hits != 0) return hits;
          return a.key.compareTo(b.key);
        });

      final detailed = <Meal>[];
      for (final entry in rankedIds.take(45)) {
        final meal = await _api.lookupById(entry.key);
        if (meal != null) detailed.add(meal);
      }

      final matches = detailed
          .map(
            (meal) => MatchService.matchMealForSelection(
              meal: meal,
              selectedNames: selected,
            ),
          )
          .toList()
        ..sort(MatchService.compareSelectionMatches);

      if (!mounted) return;
      setState(() {
        _results = matches;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _getAiSuggestion() async {
    final s = AppStrings.read(context);
    setState(() => _aiLoading = true);
    try {
      final result = await GeminiService.instance.suggestRecipesFromIngredients(
        widget.selectedIngredients,
        turkish: s.isTr,
      );
      if (!mounted) return;
      setState(() {
        _aiSuggestion = result;
        _aiLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiSuggestion = s.geminiError(e);
        _aiLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleResults;
    final readyCount = _results.where((m) => m.readyToCook).length;
    final almostCount = _results
        .where((m) => !m.readyToCook && m.missingEssentialCount <= 2)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.cookNow),
        actions: [
          IconButton(
            tooltip: s.refresh,
            onPressed: _loading ? null : _loadRecipes,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(s.userFacingError(_error!)))
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.selectedIngredientsTitle,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: widget.selectedIngredients
                                  .map(
                                    (e) => Chip(
                                      label: Text(e),
                                      backgroundColor:
                                          colorScheme.primaryContainer,
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.cookNowHint,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilterChip(
                                  selected: _filter == _CookFilter.all,
                                  label: Text(s.all),
                                  onSelected: (_) =>
                                      setState(() => _filter = _CookFilter.all),
                                ),
                                FilterChip(
                                  selected: _filter == _CookFilter.ready,
                                  label: Text('${s.readyToCook} ($readyCount)'),
                                  onSelected: (_) => setState(
                                    () => _filter = _CookFilter.ready,
                                  ),
                                ),
                                FilterChip(
                                  selected: _filter == _CookFilter.almost,
                                  label: Text('${s.almostCookable} ($almostCount)'),
                                  onSelected: (_) => setState(
                                    () => _filter = _CookFilter.almost,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FilledButton.tonalIcon(
                              onPressed: _aiLoading ? null : _getAiSuggestion,
                              icon: _aiLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.auto_awesome),
                              label: Text(s.aiSuggest),
                            ),
                            if (_aiSuggestion != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer
                                      .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: SelectableText(
                                  _aiSuggestion!,
                                  style: textTheme.bodyMedium?.copyWith(
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            Text(
                              s.matchingRecipes,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.recipesFoundCount(visible.length),
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (visible.isEmpty)
                      SliverFillRemaining(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              s.noRecipesForSelection,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => RecipeCard(
                              match: visible[index],
                              showSelectionStats: true,
                            ),
                            childCount: visible.length,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 0.68,
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}
