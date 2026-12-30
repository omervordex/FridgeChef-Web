import '../models/meal.dart';

enum RecipeDifficulty { easy, medium, hard }

enum RecipeAllergen { dairy, egg, gluten, nut, shellfish, soy }

/// Heuristic recipe metadata — MealDB does not provide time/calories.
class RecipeMeta {
  const RecipeMeta({
    required this.prepMinutes,
    required this.calories,
    required this.difficulty,
    required this.isVegetarian,
    required this.allergens,
  });

  final int prepMinutes;
  final int calories;
  final RecipeDifficulty difficulty;
  final bool isVegetarian;
  final Set<RecipeAllergen> allergens;

  static const _meatKeywords = {
    'beef',
    'chicken',
    'pork',
    'lamb',
    'goat',
    'bacon',
    'ham',
    'sausage',
    'turkey',
    'duck',
    'veal',
    'steak',
    'mince',
    'meat',
    'fish',
    'salmon',
    'tuna',
    'prawn',
    'shrimp',
    'crab',
    'lobster',
    'anchovy',
    'sardine',
  };

  static const _dairy = {
    'milk',
    'butter',
    'cheese',
    'cream',
    'yogurt',
    'yoghurt',
    'parmesan',
    'mozzarella',
    'cheddar',
    'ghee',
  };

  static const _egg = {'egg', 'eggs', 'mayonnaise'};

  static const _gluten = {
    'flour',
    'bread',
    'pasta',
    'spaghetti',
    'noodle',
    'wheat',
    'breadcrumb',
    'tortilla',
    'pita',
  };

  static const _nut = {
    'almond',
    'walnut',
    'peanut',
    'cashew',
    'pistachio',
    'hazelnut',
    'pecan',
  };

  static const _shellfish = {
    'shrimp',
    'prawn',
    'crab',
    'lobster',
    'mussel',
    'clam',
    'oyster',
    'scallop',
  };

  static const _soy = {'soy', 'soya', 'tofu', 'edamame', 'miso'};

  static RecipeMeta of(Meal meal) {
    final names = meal.ingredients.map((e) => e.name.toLowerCase()).toList();
    final joined = names.join(' ');
    final steps = meal.instructions
        .split(RegExp(r'[\n.]+'))
        .where((e) => e.trim().length > 12)
        .length;
    final count = meal.ingredients.isEmpty ? 6 : meal.ingredients.length;

    final prep = (12 + count * 3 + steps * 2).clamp(15, 90);
    final calories = (180 + count * 45 + (meal.category == 'Dessert' ? 80 : 0))
        .clamp(220, 950);

    final difficulty = count <= 6 && steps <= 5
        ? RecipeDifficulty.easy
        : count >= 12 || steps >= 10
            ? RecipeDifficulty.hard
            : RecipeDifficulty.medium;

    final cat = meal.category.toLowerCase();
    final isVeg = cat == 'vegetarian' ||
        cat == 'vegan' ||
        (!_meatKeywords.any(joined.contains) && cat != 'seafood');

    final allergens = <RecipeAllergen>{};
    if (_dairy.any(joined.contains)) allergens.add(RecipeAllergen.dairy);
    if (_egg.any(joined.contains)) allergens.add(RecipeAllergen.egg);
    if (_gluten.any(joined.contains)) allergens.add(RecipeAllergen.gluten);
    if (_nut.any(joined.contains)) allergens.add(RecipeAllergen.nut);
    if (_shellfish.any(joined.contains)) allergens.add(RecipeAllergen.shellfish);
    if (_soy.any(joined.contains)) allergens.add(RecipeAllergen.soy);

    return RecipeMeta(
      prepMinutes: prep,
      calories: calories,
      difficulty: difficulty,
      isVegetarian: isVeg,
      allergens: allergens,
    );
  }
}
