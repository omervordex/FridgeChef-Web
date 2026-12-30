import 'package:material_ui/material_ui.dart';

/// Ready-to-tap ingredient catalog for FridgeChef pantry.
/// Names are in English to match TheMealDB better.
class CatalogIngredient {
  const CatalogIngredient({
    required this.name,
    required this.category,
    required this.icon,
    this.imageName,
  });

  final String name;
  final String category;
  final IconData icon;

  /// TheMealDB image file name when it differs from [name].
  final String? imageName;

  String get mealDbImageName => imageName ?? name;
}

class IngredientCatalog {
  static const categories = [
    'All',
    'Vegetable',
    'Fruit',
    'Meat',
    'Dairy',
    'Grain',
    'Spice',
    'Other',
  ];

  static const categoryLabels = {
    'All': 'All / Tümü',
    'Vegetable': 'Vegetable / Sebze',
    'Fruit': 'Fruit / Meyve',
    'Meat': 'Meat / Et',
    'Dairy': 'Dairy / Süt',
    'Grain': 'Grain / Tahıl',
    'Spice': 'Spice / Baharat',
    'Other': 'Other / Diğer',
  };

  static const items = <CatalogIngredient>[
    CatalogIngredient(
      name: 'Tomato',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Onion',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Garlic',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Potato',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Carrot',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Bell Pepper',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
      imageName: 'Green Pepper',
    ),
    CatalogIngredient(
      name: 'Lettuce',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Cucumber',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Broccoli',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Spinach',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Mushroom',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Corn',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
      imageName: 'Sweetcorn',
    ),
    CatalogIngredient(
      name: 'Zucchini',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Eggplant',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
      imageName: 'Aubergine',
    ),
    CatalogIngredient(
      name: 'Celery',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Cabbage',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Green Beans',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Peas',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Ginger',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Lemon',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Lime',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Apple',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Banana',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Orange',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Avocado',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Strawberry',
      category: 'Fruit',
      icon: Icons.apple,
      imageName: 'Strawberries',
    ),
    CatalogIngredient(
      name: 'Grapes',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Pineapple',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Mango',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Pear',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Chicken',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Beef',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Lamb',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Pork',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Salmon',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Tuna',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Shrimp',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Turkey',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Bacon',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Cod',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Egg',
      category: 'Dairy',
      icon: Icons.egg_alt_outlined,
    ),
    CatalogIngredient(
      name: 'Milk',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Cheese',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Butter',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Yogurt',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Cream',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Parmesan',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
      imageName: 'Parmesan Cheese',
    ),
    CatalogIngredient(
      name: 'Mozzarella',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
      imageName: 'Mozzarella',
    ),
    CatalogIngredient(
      name: 'Rice',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Pasta',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
      imageName: 'Spaghetti',
    ),
    CatalogIngredient(
      name: 'Flour',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Bread',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Oats',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Couscous',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Tortilla',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
      imageName: 'Flour Tortilla',
    ),
    CatalogIngredient(
      name: 'Salt',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Black Pepper',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Paprika',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Cumin',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Oregano',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Basil',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Cinnamon',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Thyme',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Rosemary',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Curry Powder',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Chili Powder',
      category: 'Spice',
      icon: Icons.spa_outlined,
      imageName: 'Chili Powder',
    ),
    CatalogIngredient(
      name: 'Olive Oil',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Sugar',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Honey',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Soy Sauce',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Vinegar',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Tomato Sauce',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Coconut Milk',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Mayonnaise',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Mustard',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    // Extra pantry staples for richer recipe matching
    CatalogIngredient(
      name: 'Chickpeas',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Lentils',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Tofu',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Quinoa',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Bulgur',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Noodles',
      category: 'Grain',
      icon: Icons.bakery_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Feta',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
      imageName: 'Feta',
    ),
    CatalogIngredient(
      name: 'Sour Cream',
      category: 'Dairy',
      icon: Icons.breakfast_dining_outlined,
    ),
    CatalogIngredient(
      name: 'Kale',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Asparagus',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Cauliflower',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Leek',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Pumpkin',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Sweet Potato',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Red Pepper',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
    ),
    CatalogIngredient(
      name: 'Cherry Tomato',
      category: 'Vegetable',
      icon: Icons.eco_outlined,
      imageName: 'Tomato',
    ),
    CatalogIngredient(
      name: 'Blueberries',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Raspberries',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Peach',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Watermelon',
      category: 'Fruit',
      icon: Icons.apple,
    ),
    CatalogIngredient(
      name: 'Duck',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Minced Beef',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
      imageName: 'Beef',
    ),
    CatalogIngredient(
      name: 'Chicken Thighs',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
      imageName: 'Chicken',
    ),
    CatalogIngredient(
      name: 'Sausages',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Mussels',
      category: 'Meat',
      icon: Icons.set_meal_outlined,
    ),
    CatalogIngredient(
      name: 'Parsley',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Coriander',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Turmeric',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Bay Leaf',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Saffron',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Sesame Seed',
      category: 'Spice',
      icon: Icons.spa_outlined,
    ),
    CatalogIngredient(
      name: 'Fish Sauce',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Worcestershire Sauce',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Tomato Paste',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Vegetable Stock',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Chicken Stock',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Peanut Butter',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
    CatalogIngredient(
      name: 'Maple Syrup',
      category: 'Other',
      icon: Icons.kitchen_outlined,
    ),
  ];

  static List<CatalogIngredient> byCategory(String category) {
    if (category == 'All') return items;
    return items.where((e) => e.category == category).toList();
  }

  static String imageNameFor(String ingredientName) {
    for (final item in items) {
      if (item.name.toLowerCase() == ingredientName.toLowerCase()) {
        return item.mealDbImageName;
      }
    }
    return ingredientName;
  }
}
