import '../models/ingredient.dart';

/// Development-only sample rows for `/smart-fridge-preview`.
///
/// The normal Pantry screen never uses this list.
class SmartFridgePreviewData {
  SmartFridgePreviewData._();

  static List<Ingredient> sampleItems() {
    final today = DateTime.now();
    return [
      const Ingredient(
        id: 'preview-milk',
        name: 'Milk',
        category: 'Dairy',
        quantity: '1 L',
      ),
      Ingredient(
        id: 'preview-tomato',
        name: 'Tomato',
        category: 'Vegetable',
        quantity: '4',
        expiryDate: today.add(const Duration(days: 2)),
      ),
      const Ingredient(
        id: 'preview-chicken',
        name: 'Chicken',
        category: 'Meat',
        quantity: '500 g',
      ),
      Ingredient(
        id: 'preview-lemon',
        name: 'Lemon',
        category: 'Fruit',
        quantity: '2',
        expiryDate: today.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
