class MealIngredient {
  const MealIngredient({required this.name, required this.measure});

  final String name;
  final String measure;
}

class Meal {
  const Meal({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    required this.instructions,
    required this.thumbnail,
    required this.ingredients,
    this.youtubeUrl,
  });

  final String id;
  final String name;
  final String category;
  final String area;
  final String instructions;
  final String thumbnail;
  final List<MealIngredient> ingredients;
  final String? youtubeUrl;

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <MealIngredient>[];
    for (var i = 1; i <= 20; i++) {
      final name = (json['strIngredient$i'] as String?)?.trim() ?? '';
      final measure = (json['strMeasure$i'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      ingredients.add(MealIngredient(name: name, measure: measure));
    }

    final youtube = (json['strYoutube'] as String?)?.trim();

    return Meal(
      id: json['idMeal'] as String? ?? '',
      name: json['strMeal'] as String? ?? '',
      category: json['strCategory'] as String? ?? '',
      area: (json['strArea'] as String?)?.trim().isNotEmpty == true
          ? json['strArea'] as String
          : ((json['strCountry'] as String?) ?? ''),
      instructions: json['strInstructions'] as String? ?? '',
      thumbnail: json['strMealThumb'] as String? ?? '',
      ingredients: ingredients,
      youtubeUrl: (youtube == null || youtube.isEmpty) ? null : youtube,
    );
  }

  /// Lightweight list item from filter/search summary JSON.
  factory Meal.summaryFromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['idMeal'] as String? ?? '',
      name: json['strMeal'] as String? ?? '',
      category: '',
      area: (json['strArea'] as String?) ?? '',
      instructions: '',
      thumbnail: json['strMealThumb'] as String? ?? '',
      ingredients: const [],
      youtubeUrl: null,
    );
  }
}

class MealMatch {
  const MealMatch({
    required this.meal,
    required this.matchPercent,
    required this.matched,
    required this.missing,
    this.substituted = const [],
    this.selectedUsedCount = 0,
    this.selectedTotal = 0,
    this.selectedCoveragePercent = 0,
    this.missingEssentialCount = 0,
    this.readyToCook = false,
  });

  final Meal meal;
  final int matchPercent;
  final List<String> matched;
  final List<String> missing;

  /// Recipe ingredients covered via a pantry substitute (e.g. "milk → oat milk").
  final List<String> substituted;

  /// How many user-selected ingredients appear in this recipe.
  final int selectedUsedCount;
  final int selectedTotal;

  /// % of selected ingredients used by the recipe.
  final int selectedCoveragePercent;

  /// Missing ingredients excluding common seasonings/water/oil.
  final int missingEssentialCount;

  /// Recipe is fully cookable or only needs pantry staples.
  final bool readyToCook;
}
