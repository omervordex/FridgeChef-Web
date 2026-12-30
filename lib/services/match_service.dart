import '../models/ingredient.dart';
import '../models/meal.dart';
import 'ingredient_substitutes.dart';
import 'quantity_parser.dart';

class MatchService {
  static const _commonSeasonings = {
    'salt',
    'pepper',
    'black pepper',
    'water',
    'oil',
    'olive oil',
    'sugar',
    'garlic powder',
    'onion powder',
    'butter',
    'flour',
  };

  /// Partial credit when a listed substitute is in the pantry.
  static const substituteWeightFactor = 0.65;

  /// Extra credit when pantry quantity covers the recipe measure.
  static const quantityBonusFactor = 0.15;

  /// Compares pantry ingredients with meal ingredients.
  /// Seasonings weigh less so match % feels fairer for real cooking.
  static MealMatch matchMeal({
    required Meal meal,
    required List<String> pantryNames,
    List<Ingredient>? pantryItems,
  }) {
    return _buildMatch(
      meal: meal,
      pantryNames: pantryNames,
      pantryItems: pantryItems,
    );
  }

  /// Optimized ranking when the user picks specific ingredients to cook with.
  static MealMatch matchMealForSelection({
    required Meal meal,
    required List<String> selectedNames,
  }) {
    final match = _buildMatch(meal: meal, pantryNames: selectedNames);
    final selected = selectedNames
        .map(normalizePublic)
        .where((e) => e.isNotEmpty)
        .toList();

    final selectedUsed = selected.where((selectedName) {
      return meal.ingredients.any(
        (ingredient) =>
            namesMatchPublic(selectedName, normalizePublic(ingredient.name)),
      );
    }).length;

    final missingEssential = match.missing
        .where((name) => !isSeasoningPublic(name))
        .length;

    final selectedCoverage = selected.isEmpty
        ? 0
        : ((selectedUsed / selected.length) * 100).round().clamp(0, 100);

    final readyToCook =
        match.matchPercent >= 100 || missingEssential == 0;

    return MealMatch(
      meal: match.meal,
      matchPercent: match.matchPercent,
      matched: match.matched,
      missing: match.missing,
      substituted: match.substituted,
      selectedUsedCount: selectedUsed,
      selectedTotal: selected.length,
      selectedCoveragePercent: selectedCoverage,
      missingEssentialCount: missingEssential,
      readyToCook: readyToCook,
    );
  }

  /// Best matches first: uses more selected items, higher match %, fewer extras.
  static int compareSelectionMatches(MealMatch a, MealMatch b) {
    if (a.readyToCook != b.readyToCook) {
      return a.readyToCook ? -1 : 1;
    }

    final selectedUsed =
        b.selectedUsedCount.compareTo(a.selectedUsedCount);
    if (selectedUsed != 0) return selectedUsed;

    final selectedCoverage =
        b.selectedCoveragePercent.compareTo(a.selectedCoveragePercent);
    if (selectedCoverage != 0) return selectedCoverage;

    final matchPercent = b.matchPercent.compareTo(a.matchPercent);
    if (matchPercent != 0) return matchPercent;

    final missingEssential =
        a.missingEssentialCount.compareTo(b.missingEssentialCount);
    if (missingEssential != 0) return missingEssential;

    return a.meal.ingredients.length.compareTo(b.meal.ingredients.length);
  }

  static MealMatch _buildMatch({
    required Meal meal,
    required List<String> pantryNames,
    List<Ingredient>? pantryItems,
  }) {
    final pantry = pantryNames
        .map(normalizePublic)
        .where((e) => e.isNotEmpty)
        .toSet();

    final itemsByNorm = <String, Ingredient>{};
    if (pantryItems != null) {
      for (final item in pantryItems) {
        final key = normalizePublic(item.name);
        if (key.isEmpty) continue;
        itemsByNorm.putIfAbsent(key, () => item);
        pantry.add(key);
      }
    }

    final matched = <String>[];
    final missing = <String>[];
    final substituted = <String>[];
    var matchedWeight = 0.0;
    var totalWeight = 0.0;

    for (final ingredient in meal.ingredients) {
      final mealName = normalizePublic(ingredient.name);
      if (mealName.isEmpty) continue;

      final weight = isSeasoningPublic(ingredient.name) ? 0.35 : 1.0;
      totalWeight += weight;

      final direct = pantry.any((p) => namesMatchPublic(p, mealName));
      if (direct) {
        matched.add(ingredient.name);
        var credit = weight;
        final pantryItem = _lookupItem(itemsByNorm, mealName);
        if (pantryItem != null) {
          final coverage = QuantityParser.coverageRatio(
            QuantityParser.parse(pantryItem.quantity),
            QuantityParser.parse(ingredient.measure),
          );
          if (coverage != null && coverage >= 1.0) {
            credit += weight * quantityBonusFactor;
          } else if (coverage != null && coverage < 0.5) {
            credit *= 0.75;
          }
        }
        matchedWeight += credit;
        continue;
      }

      final subHit = _findSubstituteInPantry(mealName, pantry);
      if (subHit != null) {
        matched.add(ingredient.name);
        substituted.add('${ingredient.name} → $subHit');
        matchedWeight += weight * substituteWeightFactor;
        continue;
      }

      missing.add(ingredient.name);
    }

    final percent = totalWeight == 0
        ? 0
        : ((matchedWeight / totalWeight) * 100).round().clamp(0, 100);

    return MealMatch(
      meal: meal,
      matchPercent: percent,
      matched: matched,
      missing: missing,
      substituted: substituted,
    );
  }

  static String? _findSubstituteInPantry(String mealName, Set<String> pantry) {
    final subs = IngredientSubstitutes.forIngredient(mealName);
    for (final sub in subs) {
      final norm = normalizePublic(sub);
      for (final p in pantry) {
        if (namesMatchPublic(p, norm)) return sub;
      }
    }
    return null;
  }

  static Ingredient? _lookupItem(
    Map<String, Ingredient> byNorm,
    String mealName,
  ) {
    for (final entry in byNorm.entries) {
      if (namesMatchPublic(entry.key, mealName)) return entry.value;
    }
    return null;
  }

  static bool namesMatchPublic(String pantry, String mealIngredient) {
    return _namesMatch(pantry, mealIngredient);
  }

  static bool isSeasoningPublic(String name) {
    return _isSeasoning(normalizePublic(name));
  }

  static String normalizePublic(String value) => _normalize(value);

  static bool _namesMatch(String pantry, String mealIngredient) {
    if (pantry == mealIngredient) return true;
    if (mealIngredient.contains(pantry) || pantry.contains(mealIngredient)) {
      return true;
    }

    final pantryTokens =
        pantry.split(RegExp(r'\s+')).where((t) => t.length > 2);
    final mealTokens =
        mealIngredient.split(RegExp(r'\s+')).where((t) => t.length > 2).toSet();
    return pantryTokens.any(mealTokens.contains);
  }

  static bool _isSeasoning(String normalized) {
    if (_commonSeasonings.contains(normalized)) return true;
    return _commonSeasonings.any(
      (s) => normalized.contains(s) || s.contains(normalized),
    );
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }
}
