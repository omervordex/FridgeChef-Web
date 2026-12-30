import 'package:material_ui/material_ui.dart';

import '../foodsjs/foodsjs_catalog.dart';
import '../theme/app_theme.dart';
import '../widgets/foodsjs_viewer.dart';

/// Isolated prototype screen for the FoodsJS dish viewer.
///
/// This route is not part of the main tab navigation. Recipe Detail,
/// photography, `/recipe-3d-preview`, and Smart Fridge stay unchanged.
class FoodsJsPreviewScreen extends StatefulWidget {
  const FoodsJsPreviewScreen({
    super.key,
    this.kind,
    this.usePlatformView = true,
  });

  final String? kind;
  final bool usePlatformView;

  @override
  State<FoodsJsPreviewScreen> createState() => _FoodsJsPreviewScreenState();
}

class _FoodsJsPreviewScreenState extends State<FoodsJsPreviewScreen> {
  late String _kind;

  @override
  void initState() {
    super.initState();
    _kind = FoodsJsCatalog.dishFor(widget.kind).kind;
  }

  @override
  Widget build(BuildContext context) {
    final dish = FoodsJsCatalog.dishFor(_kind);
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('FoodsJS preview'),
      ),
      body: Column(
        children: [
          Expanded(
            child: FoodsJsViewer(
              kind: _kind,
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
                    dish.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.espresso,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dish.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.espressoMuted,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Drag to rotate. Scroll to zoom.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.espressoMuted,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in FoodsJsCatalog.dishes)
                        ChoiceChip(
                          label: Text(option.title),
                          selected: _kind == option.kind,
                          onSelected: (_) {
                            setState(() => _kind = option.kind);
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
