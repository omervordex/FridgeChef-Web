# FridgeChef 3D Recipe Viewer

Isolated Three.js prototype for a later Recipe Detail integration.

## Architecture

- Flutter owns lifecycle, recipe/model selection, loading, and error UI.
- Flutter Web uses a browser-native `HtmlElementView` host and loads `viewer.js` as an ES module.
- iOS and Android keep the isolated `webview_flutter` path.
- Three.js r170, GLTFLoader, and OrbitControls are bundled under `assets/recipe_3d/vendor/`.
- Original GLB prototypes live under `assets/recipe_3d/models/`.
- A loopback HTTP server (`127.0.0.1`) serves those files so iOS WKWebView can load ES modules and GLB assets. `file://` module imports are blocked in WKWebView.
- Flutter Web loads the same files from `/assets/assets/recipe_3d/`.

Recipe Detail is unchanged. Photography remains the default hero.
The Pantry Smart Fridge is a separate Three.js scene and does not use this viewer.

## Open the prototype

From a running app:

```text
/recipe-3d-preview
fridgechef://viewer
flutter run --dart-define=START_ROUTE=/recipe-3d-preview
```

The route is not part of the bottom navigation. Normal launches still start at splash.

## Integrate into Recipe Detail later

Keep the existing `RecipeHeroMedia` photography path. Pass the isolated viewer only when a model should be shown:

```dart
RecipeHeroMedia(
  imageUrl: meal.thumbnail,
  heroTag: heroTag,
  viewer: Recipe3DViewer(
    recipeId: meal.id,
    category: meal.category,
  ),
)
```

Do not remove favorites, meal plan, shopping, YouTube, or missing-ingredient actions.

## Add another 3D model

1. Export a GLB you own or have permission to use. Keep it local.
2. Place it at `assets/recipe_3d/models/<model_id>.glb`.
3. Register it in `Recipe3DCatalog.assetById` and `bundledAssetPaths`.
4. Map recipes in `Recipe3DCatalog.modelIdForRecipe`.
5. Rebuild the app so Flutter copies the new asset.

Do not point the viewer at random public model URLs.

Current prototypes:

- `plated_dish.glb` — original plated meal study
- `bowl_meal.glb` — original bowl meal study

These are authored meshes, not scans of recipe photographs.

## Runtime constraints

- Target 30 FPS on mobile.
- Pixel ratio is capped at 1.5.
- Shadow maps are 1024.
- Rendering pauses when the viewer is offstage, the route is covered, or the app is backgrounded.
- Dispose releases the WebView page, Three.js renderer, geometries, materials, and the loopback server.
- iOS needs local networking ATS. Android needs INTERNET plus cleartext only for localhost.

## Platform notes

- Flutter 3.50 / Dart 3.14 in this repo.
- Flutter Web registers a `dart:ui_web` platform view and talks to `window.FridgeChefViewer`.
- `web/index.html` maps the `three` module specifier to the bundled Three.js r170 file.
- `webview_flutter` uses WKWebView on iOS 13+ and Android WebView. Android min SDK must be at least 24.
- WebGL support still depends on the device GPU and browser/WebView version.
