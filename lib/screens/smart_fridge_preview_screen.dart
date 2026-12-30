import 'package:material_ui/material_ui.dart';

import '../smart_fridge/smart_fridge_preview_data.dart';
import '../theme/app_theme.dart';
import '../widgets/smart_fridge_viewer.dart';

/// Isolated Chrome prototype route for the Pantry Smart Fridge.
///
/// Sample rows here are development-only. The Pantry tab uses live
/// [PantryProvider] data instead.
class SmartFridgePreviewScreen extends StatelessWidget {
  const SmartFridgePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = SmartFridgePreviewData.sampleItems();
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Smart Fridge preview'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SmartFridgeViewer(
              items: items,
              height: MediaQuery.sizeOf(context).height * 0.72,
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Text(
              'Development preview with sample ingredients. Pantry uses live data.',
            ),
          ),
        ],
      ),
    );
  }
}
