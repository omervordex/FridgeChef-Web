import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../providers/pantry_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';
import '../widgets/smart_fridge_viewer.dart';

/// Live Smart Fridge using [PantryProvider] data.
///
/// The development preview route stays separate and is not used here.
class SmartFridgeScreen extends StatelessWidget {
  const SmartFridgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pantry = context.watch<PantryProvider>();
    final width = MediaQuery.sizeOf(context).width;
    final desktop = AppBreakpoints.useDesktopShell(width);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: s.smartFridge,
            subtitle: s.smartFridgeHint,
            actions: [
              TextButton(
                onPressed: () => context.go('/pantry'),
                child: Text(s.openPantry),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                desktop ? AppSpacing.xl : AppSpacing.page,
                AppSpacing.sm,
                desktop ? AppSpacing.xl : AppSpacing.page,
                AppSpacing.lg,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SmartFridgeViewer(
                    items: pantry.items,
                    isLoading: pantry.isLoading,
                    height: constraints.maxHeight,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
