import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../providers/shopping_list_provider.dart';
import '../theme/app_theme.dart';
import 'package:provider/provider.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  /// Phone bottom bar maps to shell branches (chat is FAB-only on phone).
  static const _phoneBranches = [0, 1, 3, 4, 5]; // home pantry plan favs profile

  int get _phoneIndex {
    final branch = navigationShell.currentIndex;
    final i = _phoneBranches.indexOf(branch);
    if (i >= 0) return i;
    if (branch == 2) return 0; // chat open → keep home selected visually
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final index = navigationShell.currentIndex;
    final shoppingCount =
        context.watch<ShoppingListProvider>().uncheckedCount;

    final railDestinations = [
      (Icons.home_outlined, Icons.home_rounded, s.home),
      (Icons.kitchen_outlined, Icons.kitchen_rounded, s.pantry),
      (Icons.smart_toy_outlined, Icons.smart_toy_rounded, s.chatbotShort),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, s.mealPlan),
      (Icons.favorite_border_rounded, Icons.favorite_rounded, s.favorites),
      (Icons.person_outline_rounded, Icons.person_rounded, s.profile),
    ];

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _goBranch,
              extended: MediaQuery.sizeOf(context).width >= 1100,
              backgroundColor: colorScheme.surfaceContainerLowest,
              indicatorColor: colorScheme.primaryContainer,
              labelType: MediaQuery.sizeOf(context).width >= 1100
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(bottom: 12, top: 8),
                child: Icon(
                  Icons.restaurant_rounded,
                  color: colorScheme.primary,
                ),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: IconButton(
                      tooltip: s.shoppingList,
                      onPressed: () => context.push('/shopping'),
                      icon: Badge(
                        isLabelVisible: shoppingCount > 0,
                        label: Text('$shoppingCount'),
                        child: const Icon(Icons.shopping_cart_outlined),
                      ),
                    ),
                  ),
                ),
              ),
              destinations: [
                for (final d in railDestinations)
                  NavigationRailDestination(
                    icon: Icon(d.$1),
                    selectedIcon: Icon(d.$2),
                    label: Text(d.$3),
                  ),
              ],
            ),
            VerticalDivider(
              width: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      floatingActionButton: index == 1 || index == 2 || index == 3
          ? null
          : FloatingActionButton(
              heroTag: 'mainChatbotFab',
              onPressed: () => _goBranch(2),
              child: const Icon(Icons.smart_toy_rounded),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          boxShadow: AppShadows.nav(isDark: isDark),
        ),
        child: NavigationBar(
          selectedIndex: _phoneIndex,
          backgroundColor: colorScheme.surfaceContainerLowest,
          indicatorColor: colorScheme.primaryContainer,
          onDestinationSelected: (value) => _goBranch(_phoneBranches[value]),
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
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: s.profile,
            ),
          ],
        ),
      ),
    );
  }
}
