import '../api/meal_api.dart';
import '../data/ingredient_catalog.dart';
import '../models/ingredient.dart';

/// Display-only snapshot of pantry rows for the Smart Fridge scene.
///
/// Three.js never writes pantry data. Quantity, expiry, and identity always
/// come from [PantryProvider] through this mapper.
class SmartFridgePayload {
  SmartFridgePayload._();

  static Map<String, dynamic> fromIngredient(Ingredient item) {
    return {
      'id': item.id,
      'name': item.name,
      'quantity': item.quantity,
      'category': item.category,
      'imageUrl': MealApi.ingredientImageUrl(
        IngredientCatalog.imageNameFor(item.name),
      ),
      'expired': item.isExpired,
      'expiringSoon': item.isExpiringSoon,
      'daysUntilExpiry': item.daysUntilExpiry,
    };
  }

  static List<Map<String, dynamic>> fromItems(List<Ingredient> items) {
    return [for (final item in items) fromIngredient(item)];
  }

  static String fingerprint(Ingredient item) {
    return [
      item.id,
      item.name,
      item.quantity,
      item.category,
      item.expiryDate?.toIso8601String() ?? '',
      item.isExpired,
      item.isExpiringSoon,
    ].join('|');
  }
}
