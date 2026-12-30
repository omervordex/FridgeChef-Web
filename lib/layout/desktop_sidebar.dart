import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_breakpoints.dart';

class DesktopNavItem {
  const DesktopNavItem({
    required this.path,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badgeCount = 0,
  });

  final String path;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badgeCount;
}

/// Persistent kitchen navigation for tablet and desktop.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.expanded,
    required this.selectedPath,
    required this.items,
    required this.onSelect,
    required this.onToggleExpanded,
    this.showToggle = true,
  });

  final bool expanded;
  final String selectedPath;
  final List<DesktopNavItem> items;
  final ValueChanged<String> onSelect;
  final VoidCallback onToggleExpanded;
  final bool showToggle;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width =
        expanded ? AppBreakpoints.sidebarExpanded : AppBreakpoints.sidebarCompact;

    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.medium),
      curve: AppMotion.enter,
      width: width,
      decoration: BoxDecoration(
        color: isDark ? AppColors.espressoCard : AppColors.white,
        border: Border(
          right: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                expanded ? 20 : 16,
                20,
                expanded ? 16 : 16,
                12,
              ),
              child: expanded
                  ? Row(
                      children: [
                        const _BrandMark(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.appName,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                s.tagline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const Center(child: _BrandMark()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Divider(color: scheme.outlineVariant),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _SidebarTile(
                    item: item,
                    expanded: expanded,
                    selected: selectedPath == item.path,
                    onTap: () => onSelect(item.path),
                  );
                },
              ),
            ),
            if (showToggle)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 16),
                child: _SidebarTile(
                  item: DesktopNavItem(
                    path: '_toggle',
                    icon: expanded
                        ? Icons.keyboard_double_arrow_left_rounded
                        : Icons.keyboard_double_arrow_right_rounded,
                    selectedIcon: expanded
                        ? Icons.keyboard_double_arrow_left_rounded
                        : Icons.keyboard_double_arrow_right_rounded,
                    label: expanded ? s.collapseSidebar : s.expandSidebar,
                  ),
                  expanded: expanded,
                  selected: false,
                  onTap: onToggleExpanded,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Image.asset(
        'assets/icons/app_icon.png',
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) {
          return Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              Icons.restaurant_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 20,
            ),
          );
        },
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  const _SidebarTile({
    required this.item,
    required this.expanded,
    required this.selected,
    required this.onTap,
  });

  final DesktopNavItem item;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selected = widget.selected;
    final background = selected
        ? scheme.primaryContainer
        : _hovered
            ? scheme.surfaceContainerLow
            : Colors.transparent;
    final foreground = selected ? scheme.primary : scheme.onSurfaceVariant;

    final tile = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        curve: AppMotion.enter,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.expanded ? 12 : 0,
                vertical: 11,
              ),
              child: widget.expanded
                  ? Row(
                      children: [
                        AnimatedContainer(
                          duration: AppMotion.duration(context, AppMotion.fast),
                          width: 3,
                          height: 18,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? scheme.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Icon(
                          selected
                              ? widget.item.selectedIcon
                              : widget.item.icon,
                          size: 20,
                          color: foreground,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelLarge?.copyWith(
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (widget.item.badgeCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondary,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${widget.item.badgeCount}',
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSecondary,
                              ),
                            ),
                          ),
                      ],
                    )
                  : Center(
                      child: Badge(
                        isLabelVisible: widget.item.badgeCount > 0,
                        label: Text('${widget.item.badgeCount}'),
                        child: Icon(
                          selected
                              ? widget.item.selectedIcon
                              : widget.item.icon,
                          size: 22,
                          color: foreground,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );

    if (widget.expanded) return tile;
    return Tooltip(message: widget.item.label, child: tile);
  }
}
