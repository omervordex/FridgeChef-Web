import 'package:flutter_test/flutter_test.dart';
import 'package:proje1/recipe_3d/recipe_3d_catalog.dart';

void main() {
  test('explicit model ids resolve to bundled GLB paths', () {
    expect(
      Recipe3DCatalog.viewerModelPath(Recipe3DCatalog.bowlMeal),
      'models/bowl_meal.glb',
    );
    expect(
      Recipe3DCatalog.assetPath('missing'),
      'assets/recipe_3d/models/plated_dish.glb',
    );
  });

  test('soup recipes map to the bowl prototype', () {
    expect(
      Recipe3DCatalog.modelIdForRecipe(category: 'Soup'),
      Recipe3DCatalog.bowlMeal,
    );
    expect(
      Recipe3DCatalog.modelIdForRecipe(category: 'Beef'),
      Recipe3DCatalog.platedDish,
    );
  });

  test('flutter web asset urls stay on the local recipe_3d bundle', () {
    expect(
      Recipe3DCatalog.webAssetUrl('viewer.js'),
      'assets/assets/recipe_3d/viewer.js',
    );
    expect(
      Recipe3DCatalog.webAssetUrl(Recipe3DCatalog.viewerModelPath('bowl_meal')),
      'assets/assets/recipe_3d/models/bowl_meal.glb',
    );
  });

  test('recipe id mapping stays stable across calls', () {
    final first = Recipe3DCatalog.modelIdForRecipe(recipeId: '52772');
    final second = Recipe3DCatalog.modelIdForRecipe(recipeId: '52772');
    expect(first, second);
    expect(
      {Recipe3DCatalog.platedDish, Recipe3DCatalog.bowlMeal},
      contains(first),
    );
  });
}
