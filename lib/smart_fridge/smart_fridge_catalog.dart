/// Local CC0 refrigerator asset catalog for the Pantry Smart Fridge.
///
/// The GLB is stored in-repo. Production must not hotlink Grab3D or any
/// other remote model host.
class SmartFridgeCatalog {
  SmartFridgeCatalog._();

  static const String modelFile = 'refrigerator.glb';
  static const String license = 'CC0-1.0';
  static const String sourcePage =
      'https://grab3d.com/models/food/refrigerator/';

  static const String assetGlb = 'assets/smart_fridge/models/refrigerator.glb';
  static const String assetScene = 'assets/smart_fridge/fridge_scene.js';

  static const List<String> bundledAssetPaths = [
    'assets/smart_fridge/fridge_scene.js',
    'assets/smart_fridge/models/refrigerator.glb',
    'assets/smart_fridge/docs/LICENSE.txt',
    'assets/smart_fridge/docs/manifest.json',
  ];

  /// Flutter Web serves bundled assets under `assets/<asset-key>`.
  static const String webAssetRoot = 'assets/assets/smart_fridge/';

  static String webAssetUrl(String relativePath) => '$webAssetRoot$relativePath';

  static String webAssetBase() => webAssetRoot;

  static String webModelUrl() => webAssetUrl('models/$modelFile');
}
