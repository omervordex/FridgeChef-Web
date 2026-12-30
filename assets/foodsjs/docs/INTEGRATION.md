# FridgeChef FoodsJS prototype

Isolated Chrome / Flutter Web prototype for procedural 3D food.

## Why this is separate

- Existing recipe and Smart Fridge viewers use bundled Three.js r170.
- FoodsJS requires Three.js r185 to r187.
- This prototype vendors Three.js 0.185.1 under `assets/foodsjs/vendor/`.
- `web/index.html` keeps the global `three` mapping on r170 and adds an import-map scope so only FoodsJS modules resolve r185.

Recipe Detail, recipe photography, `/recipe-3d-preview`, and Smart Fridge stay unchanged.

## Official package

- Repository: https://github.com/maxliebscher/FoodsJS
- Vendored commit: `769162811d023a8e332c3f7b5580fd43b840a6a2`
- License: MIT, copyright Max Liebscher and FoodsJS contributors
- Entry used here: `foodsjs/webgl` with `THREE.WebGLRenderer`

The published `foodsjs-0.3.0.tgz` release does not include the WebGL entry. The official GitHub source does, and that is the path used by this prototype.

## Open the prototype

```text
/foodsjs-preview
flutter run -d chrome --dart-define=START_ROUTE=/foodsjs-preview
```

The route is not part of the bottom navigation.
