import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../layout/app_breakpoints.dart';
import '../layout/desktop_ai_panel.dart';
import '../layout/desktop_sidebar.dart';
import '../providers/shopping_list_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion_widgets.dart';
import '../widgets/app_overlays.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  bool? _sidebarExpanded;
  bool _aiCollapsed = false;
  double? _lastWidth;
  String _lastShellPath = '/home';

  /// Phone bottom bar maps to shell branches (chat is FAB-only on phone).
  /// Shopping, 3D Dishes, and Profile live in the More sheet.
  static const _phoneBranches = [
    0,
    1,
    3,
    4,
  ]; // home pantry plan favs

  static const _branchPaths = <String>[
    '/home',
    '/pantry',
    '/chat',
    '/plan',
    '/favorites',
    '/profile',
    '/discover',
    '/shopping',
    '/dishes-3d',
  ];

  static final _recipeDetailPath = RegExp(r'^/recipe/[^/]+$');

  bool get _isRecipeDetail => _recipeDetailPath.hasMatch(widget.location);

  String? _branchPathFor(String location) {
    for (final path in _branchPaths) {
      if (location == path) return path;
    }
    return null;
  }

  String get _selectedPath {
    return _branchPathFor(widget.location) ?? _lastShellPath;
  }

  int get _currentIndex {
    final index = _branchPaths.indexOf(_selectedPath);
    return index < 0 ? 0 : index;
  }

  int get _phoneIndex {
    final i = _phoneBranches.indexOf(_currentIndex);
    if (i >= 0) return i;
    if (_currentIndex == 5 || _currentIndex == 7 || _currentIndex == 8) {
      return 4; // profile, shopping, 3D dishes → More
    }
    if (_currentIndex == 2) return 0; // chat open → keep home selected visually
    return 0;
  }

  Future<void> _openMoreMenu() async {
    final s = AppStrings.read(context);
    final shoppingCount = context.read<ShoppingListProvider>().uncheckedCount;
    final selected = await showAppModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return _MobileMoreSheet(
          strings: s,
          shoppingCount: shoppingCount,
          selectedPath: _selectedPath,
        );
      },
    );
    if (!mounted || selected == null || selected == _selectedPath) return;
    context.push(selected);
  }

  void _goBranch(int index) {
    if (index < 0 || index >= _branchPaths.length) return;
    context.go(_branchPaths[index]);
  }

  void _goPath(String path) {
    final index = _branchPaths.indexOf(path);
    if (index >= 0) {
      _goBranch(index);
      return;
    }
    context.go(path);
  }

  void _syncSidebarForWidth(double width) {
    if (_lastWidth == width) return;
    final previous = _lastWidth;
    _lastWidth = width;
    final nextExpanded =
        previous == null ||
            AppBreakpoints.isLargeDesktop(previous) !=
                AppBreakpoints.isLargeDesktop(width) ||
            AppBreakpoints.isDesktop(previous) !=
                AppBreakpoints.isDesktop(width)
        ? AppBreakpoints.isLargeDesktop(width)
        : _sidebarExpanded;
    if (nextExpanded == _sidebarExpanded && previous != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _sidebarExpanded = nextExpanded);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shellPath = _branchPathFor(widget.location);
    if (shellPath != null) {
      _lastShellPath = shellPath;
    }

    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final index = _currentIndex;
    final shoppingCount = context.watch<ShoppingListProvider>().uncheckedCount;

    // Recipe detail uses its own route transition; tab switches fade the
    // shell body without keeping the previous navigator subtree alive.
    final content = _isRecipeDetail
        ? widget.child
        : AppContentSwitch(
            identity: widget.location,
            child: widget.child,
          );

    if (!AppBreakpoints.useDesktopShell(width)) {
      if (_isRecipeDetail) {
        return content;
      }
      return _MobileShell(
        phoneIndex: _phoneIndex,
        currentIndex: index,
        onGoBranch: _goBranch,
        onOpenMore: _openMoreMenu,
        colorScheme: colorScheme,
        isDark: isDark,
        strings: s,
        shoppingCount: shoppingCount,
        child: content,
      );
    }

    _syncSidebarForWidth(width);
    final expanded = _sidebarExpanded ?? AppBreakpoints.isLargeDesktop(width);
    final showAi = AppBreakpoints.isDesktop(width) && index != 2;
    final compactAi = !AppBreakpoints.isLargeDesktop(width);

    final items = [
      DesktopNavItem(
        path: '/home',
        icon: Icons.space_dashboard_outlined,
        selectedIcon: Icons.space_dashboard_rounded,
        label: s.dashboard,
      ),
      DesktopNavItem(
        path: '/pantry',
        icon: Icons.kitchen_outlined,
        selectedIcon: Icons.kitchen_rounded,
        label: s.myPantry,
      ),
      DesktopNavItem(
        path: '/discover',
        icon: Icons.travel_explore_outlined,
        selectedIcon: Icons.travel_explore,
        label: s.discoverRecipes,
      ),
      DesktopNavItem(
        path: '/favorites',
        icon: Icons.favorite_border_rounded,
        selectedIcon: Icons.favorite_rounded,
        label: s.favorites,
      ),
      DesktopNavItem(
        path: '/plan',
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: s.mealPlanner,
      ),
      DesktopNavItem(
        path: '/shopping',
        icon: Icons.shopping_bag_outlined,
        selectedIcon: Icons.shopping_bag_rounded,
        label: s.shoppingListTitle,
        badgeCount: shoppingCount,
      ),
      DesktopNavItem(
        path: '/dishes-3d',
        icon: Icons.view_in_ar_outlined,
        selectedIcon: Icons.view_in_ar,
        label: s.dishes3d,
      ),
      DesktopNavItem(
        path: '/chat',
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome,
        label: s.aiAssistant,
      ),
      DesktopNavItem(
        path: '/profile',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: s.profileAndSettings,
      ),
    ];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Row(
        children: [
          DesktopSidebar(
            expanded: expanded,
            selectedPath:
                _selectedPath == '/home' && AppBreakpoints.isMobile(width)
                ? '/home'
                : _selectedPath,
            items: items,
            onSelect: _goPath,
            showToggle: AppBreakpoints.isDesktop(width),
            onToggleExpanded: () {
              setState(() => _sidebarExpanded = !expanded);
            },
          ),
          Expanded(child: content),
          if (showAi)
            DesktopAiPanel(
              collapsed: _aiCollapsed,
              compact: compactAi,
              onToggle: () => setState(() => _aiCollapsed = !_aiCollapsed),
            ),
        ],
      ),
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.child,
    required this.phoneIndex,
    required this.currentIndex,
    required this.onGoBranch,
    required this.onOpenMore,
    required this.colorScheme,
    required this.isDark,
    required this.strings,
    required this.shoppingCount,
  });

  final Widget child;
  final int phoneIndex;
  final int currentIndex;
  final ValueChanged<int> onGoBranch;
  final VoidCallback onOpenMore;
  final ColorScheme colorScheme;
  final bool isDark;
  final AppStrings strings;
  final int shoppingCount;

  bool get _hideChatFab =>
      currentIndex == 1 ||
      currentIndex == 2 ||
      currentIndex == 3 ||
      currentIndex == 7 ||
      currentIndex == 8;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return Scaffold(
      body: child,
      floatingActionButton: _hideChatFab
          ? null
          : FloatingActionButton(
              heroTag: 'mainChatbotFab',
              tooltip: s.aiAssistant,
              onPressed: () => onGoBranch(2),
              child: const Icon(Icons.smart_toy_rounded),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          boxShadow: AppShadows.nav(isDark: isDark),
        ),
        child: NavigationBar(
          selectedIndex: phoneIndex,
          backgroundColor: colorScheme.surfaceContainerLowest,
          indicatorColor: colorScheme.primaryContainer,
          onDestinationSelected: (value) {
            if (value == 4) {
              onOpenMore();
              return;
            }
            onGoBranch(_phoneBranchesSafe(value));
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: s.home,
            ),
            NavigationDestination(
              icon: const Icon(Icons.kitchen_outlined),
              selectedIcon: const Icon(Icons.kitchen_rounded),
              label: s.pantry,
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month_rounded),
              label: s.mealPlan,
            ),
            NavigationDestination(
              icon: const Icon(Icons.favorite_border_rounded),
              selectedIcon: const Icon(Icons.favorite_rounded),
              label: s.favorites,
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: shoppingCount > 0,
                label: Text('$shoppingCount'),
                child: const Icon(Icons.more_horiz_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: shoppingCount > 0,
                label: Text('$shoppingCount'),
                child: const Icon(Icons.more_horiz),
              ),
              label: s.more,
            ),
          ],
        ),
      ),
    );
  }

  int _phoneBranchesSafe(int value) {
    const phoneBranches = [0, 1, 3, 4];
    if (value < 0 || value >= phoneBranches.length) return 0;
    return phoneBranches[value];
  }
}

class _MobileMoreSheet extends StatelessWidget {
  const _MobileMoreSheet({
    required this.strings,
    required this.shoppingCount,
    required this.selectedPath,
  });

  final AppStrings strings;
  final int shoppingCount;
  final String selectedPath;

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                s.moreDestinations,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _MoreDestinationTile(
              icon: Icons.shopping_bag_outlined,
              selectedIcon: Icons.shopping_bag_rounded,
              label: s.shoppingListTitle,
              selected: selectedPath == '/shopping',
              badgeCount: shoppingCount,
              onTap: () => Navigator.pop(context, '/shopping'),
            ),
            _MoreDestinationTile(
              icon: Icons.view_in_ar_outlined,
              selectedIcon: Icons.view_in_ar,
              label: s.dishes3d,
              selected: selectedPath == '/dishes-3d',
              onTap: () => Navigator.pop(context, '/dishes-3d'),
            ),
            _MoreDestinationTile(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: s.profile,
              selected: selectedPath == '/profile',
              onTap: () => Navigator.pop(context, '/profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreDestinationTile extends StatelessWidget {
  const _MoreDestinationTile({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(
        selected ? selectedIcon : icon,
        color: selected ? scheme.primary : scheme.onSurfaceVariant,
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? scheme.primary : scheme.onSurface,
        ),
      ),
      trailing: badgeCount > 0
          ? Badge(label: Text('$badgeCount'))
          : const Icon(Icons.chevron_right_rounded),
      selected: selected,
      onTap: onTap,
    );
  }
}
