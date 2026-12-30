import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../screens/chatbot_screen.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_breakpoints.dart';

/// Collapsible right-hand assistant that reuses the existing Gemini chat.
class DesktopAiPanel extends StatelessWidget {
  const DesktopAiPanel({
    super.key,
    required this.collapsed,
    required this.onToggle,
    required this.compact,
  });

  final bool collapsed;
  final VoidCallback onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final expandedWidth =
        compact ? AppBreakpoints.aiPanelCompact : AppBreakpoints.aiPanel;
    final width = collapsed ? 56.0 : expandedWidth;

    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.medium),
      curve: AppMotion.enter,
      width: width,
      decoration: BoxDecoration(
        color: isDark ? AppColors.espressoCard : AppColors.white,
        border: Border(left: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        left: false,
        child: AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.fast),
          switchInCurve: AppMotion.enter,
          switchOutCurve: AppMotion.exit,
          child: collapsed
              ? _CollapsedAiRail(
                  key: const ValueKey('ai-collapsed'),
                  onToggle: onToggle,
                )
              : _ExpandedAiPanel(
                  key: const ValueKey('ai-expanded'),
                  onToggle: onToggle,
                ),
        ),
      ),
    );
  }
}

class _CollapsedAiRail extends StatelessWidget {
  const _CollapsedAiRail({super.key, required this.onToggle});

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        const SizedBox(height: 16),
        IconButton(
          tooltip: s.expandAssistant,
          onPressed: onToggle,
          icon: const Icon(Icons.keyboard_double_arrow_left_rounded),
        ),
        const SizedBox(height: 8),
        IconButton(
          tooltip: s.chatbot,
          onPressed: () => context.go('/chat'),
          icon: Icon(
            Icons.auto_awesome_outlined,
            color: scheme.primary,
          ),
        ),
      ],
    );
  }
}

class _ExpandedAiPanel extends StatelessWidget {
  const _ExpandedAiPanel({super.key, required this.onToggle});

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_outlined,
                size: 18,
                color: scheme.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.aiAssistant,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: s.openAssistant,
                onPressed: () => context.go('/chat'),
                icon: const Icon(Icons.open_in_full_rounded, size: 18),
              ),
              IconButton(
                tooltip: s.collapseAssistant,
                onPressed: onToggle,
                icon: const Icon(
                  Icons.keyboard_double_arrow_right_rounded,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        const Expanded(
          child: ChatbotScreen(embedded: true),
        ),
      ],
    );
  }
}
