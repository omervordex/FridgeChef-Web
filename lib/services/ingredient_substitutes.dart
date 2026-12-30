/// Common culinary substitutions for FridgeChef recipes.
class IngredientSubstitutes {
  IngredientSubstitutes._();

  static const Map<String, List<String>> _map = {
    'butter': ['olive oil', 'margarine', 'coconut oil', 'ghee'],
    'milk': ['oat milk', 'almond milk', 'soy milk', 'evaporated milk'],
    'cream': ['milk + butter', 'coconut cream', 'greek yogurt'],
    'egg': ['flax egg', 'chia egg', 'applesauce', 'mashed banana'],
    'eggs': ['flax egg', 'chia egg', 'applesauce'],
    'flour': ['almond flour', 'oat flour', 'gluten-free flour'],
    'sugar': ['honey', 'maple syrup', 'coconut sugar'],
    'honey': ['maple syrup', 'agave', 'sugar'],
    'garlic': ['garlic powder', 'shallot'],
    'onion': ['shallot', 'leek', 'onion powder'],
    'lemon': ['lime', 'vinegar'],
    'lime': ['lemon', 'vinegar'],
    'soy sauce': ['tamari', 'coconut aminos', 'worcestershire'],
    'parmesan': ['pecorino', 'nutritional yeast', 'asiago'],
    'chicken': ['turkey', 'tofu', 'tempeh'],
    'beef': ['lamb', 'mushroom', 'lentils'],
    'rice': ['quinoa', 'couscous', 'cauliflower rice'],
    'pasta': ['zucchini noodles', 'rice noodles', 'spaghetti squash'],
    'tomato': ['passata', 'canned tomatoes', 'tomato paste + water'],
    'breadcrumbs': ['crushed crackers', 'oats', 'almond meal'],
    'yogurt': ['sour cream', 'creme fraiche', 'coconut yogurt'],
    'cheese': ['nutritional yeast', 'vegan cheese'],
    'bacon': ['smoked turkey', 'tempeh bacon', 'mushroom'],
    'wine': ['broth', 'grape juice', 'vinegar + water'],
    'cornstarch': ['flour', 'arrowroot', 'potato starch'],
  };

  static List<String> forIngredient(String name) {
    final key = name.trim().toLowerCase();
    if (_map.containsKey(key)) return List.unmodifiable(_map[key]!);

    for (final entry in _map.entries) {
      if (key.contains(entry.key) || entry.key.contains(key)) {
        return List.unmodifiable(entry.value);
      }
    }
    return const [];
  }

  static Map<String, List<String>> forIngredients(Iterable<String> names) {
    final result = <String, List<String>>{};
    for (final name in names) {
      final subs = forIngredient(name);
      if (subs.isNotEmpty) result[name] = subs;
    }
    return result;
  }
}
