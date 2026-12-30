import 'package:material_ui/material_ui.dart';

import '../recipe_3d/recipe_3d_catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/recipe_3d_viewer.dart';

/// Isolated prototype screen for the Three.js recipe viewer.
///
/// This route is not part of the main tab navigation. Recipe Detail stays
/// on photography until the viewer is explicitly passed into
/// [RecipeHeroMedia.viewer].
class Recipe3DPreviewScreen extends StatefulWidget {
  const Recipe3DPreviewScreen({
    super.key,
    this.recipeId,
    this.category,
    this.usePlatformView = true,
  });

  final String? recipeId;
  final String? category;
  final bool usePlatformView;

  @override
  State<Recipe3DPreviewScreen> createState() => _Recipe3DPreviewScreenState();
}

class _Recipe3DPreviewScreenState extends State<Recipe3DPreviewScreen> {
  late String _modelId;

  @override
  void initState() {
    super.initState();
    _modelId = Recipe3DCatalog.modelIdForRecipe(
      recipeId: widget.recipeId,
      category: widget.category,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('3D recipe preview'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Recipe3DViewer(
              modelId: _modelId,
              recipeId: widget.recipeId,
              category: widget.category,
              usePlatformView: widget.usePlatformView,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Drag to rotate. Pinch to zoom.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.espressoMuted,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Plated dish'),
                        selected: _modelId == Recipe3DCatalog.platedDish,
                        onSelected: (_) {
                          setState(() => _modelId = Recipe3DCatalog.platedDish);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Bowl meal'),
                        selected: _modelId == Recipe3DCatalog.bowlMeal,
                        onSelected: (_) {
                          setState(() => _modelId = Recipe3DCatalog.bowlMeal);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
