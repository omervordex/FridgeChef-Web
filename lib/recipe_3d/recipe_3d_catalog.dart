/// Local GLB catalog for the isolated 3D recipe viewer.
///
/// Models in this catalog are original FridgeChef prototypes. They are not
/// photogrammetry scans of TheMealDB photos, and they are not downloaded
/// from third-party model sites.
class Recipe3DCatalog {
  Recipe3DCatalog._();

  static const String platedDish = 'plated_dish';
  static const String bowlMeal = 'bowl_meal';

  static const Map<String, String> assetById = {
    platedDish: 'assets/recipe_3d/models/plated_dish.glb',
    bowlMeal: 'assets/recipe_3d/models/bowl_meal.glb',
  };

  static const List<String> bundledAssetPaths = [
    'assets/recipe_3d/index.html',
    'assets/recipe_3d/viewer.js',
    'assets/recipe_3d/vendor/three.module.js',
    'assets/recipe_3d/vendor/controls/OrbitControls.js',
    'assets/recipe_3d/vendor/loaders/GLTFLoader.js',
    'assets/recipe_3d/vendor/utils/BufferGeometryUtils.js',
    'assets/recipe_3d/models/plated_dish.glb',
    'assets/recipe_3d/models/bowl_meal.glb',
  ];

  /// Relative URL used by the local viewer page.
  static String viewerModelPath(String modelId) {
    final id = assetById.containsKey(modelId) ? modelId : platedDish;
    return 'models/$id.glb';
  }

  /// Flutter Web serves bundled assets under `assets/<asset-key>`.
  static const String webAssetRoot = 'assets/assets/recipe_3d/';

  static String webAssetUrl(String relativePath) {
    return '$webAssetRoot$relativePath';
  }

  static String webAssetBase() => webAssetRoot;

  static String assetPath(String modelId) {
    return assetById[modelId] ?? assetById[platedDish]!;
  }

  /// Maps a recipe onto one of the bundled prototype models.
  ///
  /// Soup, stew, and breakfast-style dishes use the bowl. Everything else
  /// uses the plated prototype until a dedicated model is added.
  static String modelIdForRecipe({
    String? recipeId,
    String? category,
    String? explicitModelId,
  }) {
    if (explicitModelId != null && assetById.containsKey(explicitModelId)) {
      return explicitModelId;
    }

    final key = (category ?? '').toLowerCase();
    if (key.contains('soup') ||
        key.contains('stew') ||
        key.contains('breakfast') ||
        key.contains('starter') ||
        key.contains('side')) {
      return bowlMeal;
    }

    if (recipeId != null && recipeId.isNotEmpty) {
      return _stableParity(recipeId).isEven ? platedDish : bowlMeal;
    }

    return platedDish;
  }

  /// Deterministic across runs, unlike [String.hashCode].
  static int _stableParity(String value) {
    var hash = 0;
    for (final unit in value.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }
}
