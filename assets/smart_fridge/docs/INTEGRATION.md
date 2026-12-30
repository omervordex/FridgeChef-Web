# FridgeChef Smart Fridge

Interactive 3D refrigerator for Pantry. Recipe Detail keeps real food photography.

## License

- Model: Grab3D Refrigerator
- Source: https://grab3d.com/models/food/refrigerator/
- License: CC0 1.0 Universal (public domain, no attribution required)
- Local file: `assets/smart_fridge/models/refrigerator.glb`
- Do not hotlink the remote GLB in production.

## Hierarchy

Inspected from the downloaded GLB:

- `refrigerator`
  - `refrigerator_body`
  - `refrigerator_door_freezer` pivot at the right-hand hinge
  - `refrigerator_door_main` pivot at the right-hand hinge

Doors rotate around the vertical Y axis. Positive rotation opens them.

## Runtime

- Flutter Web uses browser-native Three.js.
- The GLB, scene script, and Three.js vendor files are local.
- Ingredient photos/icons are 2D overlays from pantry data.
- If WebGL is unavailable, Pantry shows a 2D shelf fallback.
- The isolated recipe 3D viewer stays on `/recipe-3d-preview` and is not mounted on Recipe Detail.
