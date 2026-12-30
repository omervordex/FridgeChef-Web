import 'package:flutter/foundation.dart';

import '../api/meal_api.dart';
import '../models/ingredient.dart';
import '../models/meal.dart';
import '../services/match_service.dart';
import '../services/recipe_meta.dart';

enum PrepTimeFilter { any, under30, under60, over60 }

class RecipeProvider extends ChangeNotifier {
  RecipeProvider({MealApi? api}) : _api = api ?? MealApi();

  static const categories = <String>[
    'All',
    'Beef',
    'Chicken',
    'Dessert',
    'Lamb',
    'Miscellaneous',
    'Pasta',
    'Pork',
    'Seafood',
    'Side',
    'Starter',
    'Vegan',
    'Vegetarian',
    'Breakfast',
    'Goat',
  ];

  /// MealDB area values that currently return recipes (order = popularity).
  static const areas = <String>[
    'All',
    'Turkish',
    'Italian',
    'Japanese',
    'United States',
    'Chinese',
    'Thai',
    'Mexican',
    'India',
    'France',
    'British',
    'Spanish',
    'Greek',
    'Moroccan',
    'Vietnamese',
    'Canadian',
    'Jamaican',
    'Polish',
    'Portuguese',
    'Egyptian',
    'Irish',
    'Filipino',
    'Malaysian',
    'Russian',
    'Ukrainian',
    'Tunisian',
    'Croatian',
    'Kenyan',
    'Australian',
    'Netherlands',
    'Norway',
    'Argentina',
    'Algerian',
    'Saudi Arabian',
  ];

  final MealApi _api;

  List<MealMatch> _suggestions = [];
  List<MealMatch> _searchResults = [];
  bool _isLoading = false;
  bool _isSearching = false;
  String? _error;
  String _lastQuery = '';
  String _selectedCategory = 'All';
  String _selectedArea = 'All';
  bool _almostCookableOnly = false;
  PrepTimeFilter _prepFilter = PrepTimeFilter.any;
  RecipeDifficulty? _difficultyFilter;
  bool _vegetarianOnly = false;
  final Set<RecipeAllergen> _excludeAllergens = {};

  /// Diet defaults from profile — always applied (search + suggestions).
  bool _forcedVegetarian = false;
  final Set<RecipeAllergen> _forcedExcludeAllergens = {};

  List<MealMatch> get suggestions => _applyFilters(_suggestions);
  List<MealMatch> get searchResults => _applyFilters(_searchResults);
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String? get error => _error;
  String get lastQuery => _lastQuery;
  String get selectedCategory => _selectedCategory;
  String get selectedArea => _selectedArea;
  bool get almostCookableOnly => _almostCookableOnly;
  PrepTimeFilter get prepFilter => _prepFilter;
  RecipeDifficulty? get difficultyFilter => _difficultyFilter;
  bool get vegetarianOnly => _vegetarianOnly;
  Set<RecipeAllergen> get excludeAllergens =>
      Set.unmodifiable(_excludeAllergens);

  bool get hasAdvancedFilters =>
      _prepFilter != PrepTimeFilter.any ||
      _difficultyFilter != null ||
      _vegetarianOnly ||
      _excludeAllergens.isNotEmpty ||
      _forcedVegetarian ||
      _forcedExcludeAllergens.isNotEmpty;

  List<MealMatch> _applyFilters(List<MealMatch> source) {
    var list = source;
    if (_selectedCategory != 'All') {
      list = list
          .where(
            (m) =>
                m.meal.category.toLowerCase() ==
                _selectedCategory.toLowerCase(),
          )
          .toList();
    }
    if (_selectedArea != 'All') {
      list = list
          .where(
            (m) =>
                m.meal.area.toLowerCase() == _selectedArea.toLowerCase(),
          )
          .toList();
    }
    if (_almostCookableOnly) {
      list = list
          .where((m) => m.missing.length <= 2 || m.matchPercent >= 70)
          .toList();
    }

    final vegetarian =
        _vegetarianOnly || _forcedVegetarian;
    final exclude = {..._excludeAllergens, ..._forcedExcludeAllergens};

    if (_prepFilter != PrepTimeFilter.any ||
        _difficultyFilter != null ||
        vegetarian ||
        exclude.isNotEmpty) {
      list = list.where((m) {
        final meta = RecipeMeta.of(m.meal);
        switch (_prepFilter) {
          case PrepTimeFilter.under30:
            if (meta.prepMinutes > 30) return false;
          case PrepTimeFilter.under60:
            if (meta.prepMinutes > 60) return false;
          case PrepTimeFilter.over60:
            if (meta.prepMinutes <= 60) return false;
          case PrepTimeFilter.any:
            break;
        }
        if (_difficultyFilter != null &&
            meta.difficulty != _difficultyFilter) {
          return false;
        }
        if (vegetarian && !meta.isVegetarian) return false;
        if (exclude.any(meta.allergens.contains)) return false;
        return true;
      }).toList();
    }
    return List.unmodifiable(list);
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setArea(String area) {
    if (_selectedArea == area) return;
    _selectedArea = area;
    notifyListeners();
  }

  void setAlmostCookableOnly(bool value) {
    if (_almostCookableOnly == value) return;
    _almostCookableOnly = value;
    notifyListeners();
  }

  void setPrepFilter(PrepTimeFilter value) {
    if (_prepFilter == value) return;
    _prepFilter = value;
    notifyListeners();
  }

  void setDifficultyFilter(RecipeDifficulty? value) {
    if (_difficultyFilter == value) return;
    _difficultyFilter = value;
    notifyListeners();
  }

  void setVegetarianOnly(bool value) {
    if (_vegetarianOnly == value) return;
    _vegetarianOnly = value;
    notifyListeners();
  }

  void toggleExcludeAllergen(RecipeAllergen allergen) {
    if (_excludeAllergens.contains(allergen)) {
      _excludeAllergens.remove(allergen);
    } else {
      _excludeAllergens.add(allergen);
    }
    notifyListeners();
  }

  void applyDietDefaults({
    required bool vegetarian,
    required Set<RecipeAllergen> allergens,
  }) {
    _vegetarianOnly = vegetarian;
    _excludeAllergens
      ..clear()
      ..addAll(allergens);
    _forcedVegetarian = vegetarian;
    _forcedExcludeAllergens
      ..clear()
      ..addAll(allergens);
    notifyListeners();
  }

  void clearAdvancedFilters() {
    _prepFilter = PrepTimeFilter.any;
    _difficultyFilter = null;
    // Keep forced diet/allergen prefs; only clear temporary UI toggles.
    _vegetarianOnly = _forcedVegetarian;
    _excludeAllergens
      ..clear()
      ..addAll(_forcedExcludeAllergens);
    notifyListeners();
  }

  static const _browseCategories = <String>[
    'Chicken',
    'Beef',
    'Pasta',
    'Seafood',
    'Vegetarian',
    'Breakfast',
    'Dessert',
    'Lamb',
    'Pork',
    'Side',
    'Starter',
    'Vegan',
  ];

  Future<void> loadSuggestions(
    List<String> pantryNames, {
    List<Ingredient>? pantryItems,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final names = pantryNames.where((e) => e.trim().isNotEmpty).toList();
      final detailed = <Meal>[];
      final seen = <String>{};

      void addUnique(Iterable<Meal> meals) {
        for (final meal in meals) {
          if (meal.id.isEmpty || seen.contains(meal.id)) continue;
          seen.add(meal.id);
          detailed.add(meal);
        }
      }

      final hasCategory = _selectedCategory != 'All';
      final hasArea = _selectedArea != 'All';

      if (hasArea && names.isEmpty) {
        final summaries = await _api.filterByArea(_selectedArea);
        addUnique(await _api.lookupMany(
          summaries.map((e) => e.id),
          limit: 28,
        ));
      } else if (hasCategory && names.isEmpty) {
        final summaries = await _api.filterByCategory(_selectedCategory);
        addUnique(await _api.lookupMany(
          summaries.map((e) => e.id),
          limit: 24,
        ));
      } else if (names.isEmpty) {
        // Rich browse feed: several categories + a few letters (full meals).
        final categoryLists = await Future.wait(
          _browseCategories.take(8).map(_api.filterByCategory),
        );
        final browseIds = <String>[];
        for (final list in categoryLists) {
          for (final meal in list.take(4)) {
            browseIds.add(meal.id);
          }
        }
        addUnique(await _api.lookupMany(browseIds, limit: 28));

        if (detailed.length < 18) {
          final letterMeals = await Future.wait([
            _api.searchByFirstLetter('c'),
            _api.searchByFirstLetter('b'),
            _api.searchByFirstLetter('a'),
          ]);
          for (final batch in letterMeals) {
            addUnique(batch.take(8));
          }
        }

        if (detailed.length < 12) {
          final randoms = await Future.wait(
            List.generate(8, (_) => _api.getRandomMeal()),
          );
          addUnique(randoms.whereType<Meal>());
        }
      } else {
        final ids = <String>[];
        final ingredientLists = await Future.wait(
          names.take(6).map(_api.filterByIngredient),
        );
        for (final list in ingredientLists) {
          for (final meal in list.take(10)) {
            ids.add(meal.id);
          }
        }

        addUnique(await _api.lookupMany(ids, limit: 28));

        if (detailed.isEmpty) {
          final searched = await _api.searchByName(names.first);
          addUnique(searched.take(16));
        }
      }

      if (hasCategory && names.isNotEmpty) {
        final summaries = await _api.filterByCategory(_selectedCategory);
        final extra = await _api.lookupMany(
          summaries
              .where((s) => !seen.contains(s.id))
              .map((e) => e.id),
          limit: 16,
        );
        addUnique(extra);
      }

      if (hasArea && names.isNotEmpty) {
        final summaries = await _api.filterByArea(_selectedArea);
        final extra = await _api.lookupMany(
          summaries
              .where((s) => !seen.contains(s.id))
              .map((e) => e.id),
          limit: 16,
        );
        addUnique(extra);
      }

      final matches = detailed
          .map(
            (meal) => MatchService.matchMeal(
              meal: meal,
              pantryNames: names,
              pantryItems: pantryItems,
            ),
          )
          .toList()
        ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent));

      _suggestions = matches;
    } catch (e) {
      _error = e.toString();
      _suggestions = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> search(
    String query,
    List<String> pantryNames, {
    List<Ingredient>? pantryItems,
  }) async {
    _lastQuery = query.trim();
    if (_lastQuery.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isSearching = true;
    _error = null;
    notifyListeners();

    try {
      final meals = await _api.searchByName(_lastQuery);
      _searchResults = meals
          .map(
            (meal) => MatchService.matchMeal(
              meal: meal,
              pantryNames: pantryNames,
              pantryItems: pantryItems,
            ),
          )
          .toList()
        ..sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    } catch (e) {
      _error = e.toString();
      _searchResults = [];
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _lastQuery = '';
    _searchResults = [];
    notifyListeners();
  }
}
