import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'app_empty_state.dart';

/// Hero media surface for recipe detail.
///
/// Photography is the current source of truth. A future Three.js / WebView
/// food viewer can be supplied through [viewer] without changing recipe
/// actions, hero tags, or the surrounding detail layout.
class RecipeHeroMedia extends StatelessWidget {
  const RecipeHeroMedia({
    super.key,
    required this.imageUrl,
    required this.heroTag,
    this.viewer,
    this.height = 380,
  });

  final String imageUrl;
  final String heroTag;

  /// Optional future 3D viewer. When null, the food photograph is shown.
  final Widget? viewer;
  final double height;

  /// Reserved integration point for a later 3D food viewer.
  static const supportsModelViewer = true;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Hero(
            tag: heroTag,
            child: viewer ??
                _RecipePhotograph(
                  imageUrl: imageUrl,
                  fallbackColor: colorScheme.surfaceContainerHighest,
                ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66302820),
                  Color(0x00302820),
                  Color(0xCC302820),
                ],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipePhotograph extends StatelessWidget {
  const _RecipePhotograph({
    required this.imageUrl,
    required this.fallbackColor,
  });

  final String imageUrl;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return ColoredBox(
        color: fallbackColor,
        child: const Icon(Icons.restaurant_rounded, size: 64),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      memCacheWidth: 1200,
      fadeInDuration: const Duration(milliseconds: 220),
      placeholder: (_, _) => ColoredBox(
        color: fallbackColor,
        child: const Center(child: AppLoading()),
      ),
      errorWidget: (_, _, _) => ColoredBox(
        color: fallbackColor,
        child: const Icon(Icons.broken_image_outlined, size: 48),
      ),
    );
  }
}
