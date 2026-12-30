import '../models/ingredient.dart';
import '../models/meal.dart';
import 'ingredient_substitutes.dart';
import 'match_service.dart';
import 'quantity_parser.dart';

class ConsumeLine {
  const ConsumeLine({
    required this.recipeName,
    required this.measure,
    this.pantryItem,
    this.newQuantity,
    this.usedSubstitute = false,
    this.insufficient = false,
  });

  final String recipeName;
  final String measure;
  final Ingredient? pantryItem;
  final String? newQuantity;
  final bool usedSubstitute;
  final bool insufficient;

  bool get deducted => pantryItem != null && newQuantity != null;
}

class CookConsumeResult {
  const CookConsumeResult({
    required this.lines,
    required this.missingForShopping,
    required this.idToQty,
  });

  final List<ConsumeLine> lines;
  final List<String> missingForShopping;
  final Map<String, String> idToQty;

  int get deductedCount => lines.where((e) => e.deducted).length;
}

/// Computes pantry stock deductions after finishing a recipe.
class PantryConsumeService {
  PantryConsumeService._();

  static CookConsumeResult plan({
    required Meal meal,
    required List<Ingredient> pantry,
  }) {
    final lines = <ConsumeLine>[];
    final shopping = <String>{};
    final idToQty = <String, String>{};
    final usedPantryIds = <String>{};

    for (final ingredient in meal.ingredients) {
      final name = ingredient.name.trim();
      if (name.isEmpty) continue;
      if (MatchService.isSeasoningPublic(name)) {
        // Soft-skip staples: still try to deduct if present, never shop.
        final hit = _findPantry(pantry, name, usedPantryIds);
        if (hit != null) {
          final needed = QuantityParser.parse(ingredient.measure);
          final next = QuantityParser.deduct(hit.quantity, needed);
          idToQty[hit.id] = next;
          usedPantryIds.add(hit.id);
          lines.add(
            ConsumeLine(
              recipeName: name,
              measure: ingredient.measure,
              pantryItem: hit,
              newQuantity: next,
            ),
          );
        } else {
          lines.add(
            ConsumeLine(recipeName: name, measure: ingredient.measure),
          );
        }
        continue;
      }

      var hit = _findPantry(pantry, name, usedPantryIds);
      var usedSub = false;

      if (hit == null) {
        final subs = IngredientSubstitutes.forIngredient(name);
        for (final sub in subs) {
          hit = _findPantry(pantry, sub, usedPantryIds);
          if (hit != null) {
            usedSub = true;
            break;
          }
        }
      }

      if (hit == null) {
        shopping.add(name);
        lines.add(
          ConsumeLine(recipeName: name, measure: ingredient.measure),
        );
        continue;
      }

      final needed = QuantityParser.parse(ingredient.measure);
      final have = QuantityParser.parse(hit.quantity);
      final coverage = QuantityParser.coverageRatio(have, needed);
      final insufficient = coverage != null && coverage < 1.0;

      final next = QuantityParser.deduct(hit.quantity, needed);
      idToQty[hit.id] = next;
      usedPantryIds.add(hit.id);

      if (insufficient) {
        shopping.add(name);
      }

      lines.add(
        ConsumeLine(
          recipeName: name,
          measure: ingredient.measure,
          pantryItem: hit,
          newQuantity: next,
          usedSubstitute: usedSub,
          insufficient: insufficient,
        ),
      );
    }

    return CookConsumeResult(
      lines: lines,
      missingForShopping: shopping.toList(),
      idToQty: idToQty,
    );
  }

  static Ingredient? _findPantry(
    List<Ingredient> pantry,
    String name,
    Set<String> usedIds,
  ) {
    final target = MatchService.normalizePublic(name);
    for (final item in pantry) {
      if (usedIds.contains(item.id)) continue;
      if (MatchService.namesMatchPublic(
        MatchService.normalizePublic(item.name),
        target,
      )) {
        return item;
      }
    }
    return null;
  }
}
