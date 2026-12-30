import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../api/meal_api.dart';
import '../l10n/app_strings.dart';
import '../models/meal.dart';
import '../providers/auth_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/theme_provider.dart';
import 'auth_redirect.dart';
import '../screens/add_ingredient_screen.dart';
import '../screens/chatbot_screen.dart';
import '../screens/cook_mode_screen.dart';
import '../screens/cook_now_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/home_gate.dart';
import '../screens/home_screen.dart';
import '../screens/dishes_3d_screen.dart';
import '../screens/import_pantry_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/meal_plan_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/pantry_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/foodsjs_preview_screen.dart';
import '../screens/foodsjs_recipe_screen.dart';
import '../screens/recipe_3d_preview_screen.dart';
import '../screens/recipe_detail_screen.dart';
import '../screens/smart_fridge_preview_screen.dart';
import '../screens/register_screen.dart';
import '../screens/scan_ingredient_screen.dart';
import '../screens/shopping_list_screen.dart';
import '../screens/splash_screen.dart';
import '../navigation/app_page_route.dart';
import '../services/match_service.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_motion_widgets.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> shellNavigatorKey = GlobalKey<NavigatorState>();

String _initialLocation() {
  const definedRoute = String.fromEnvironment('START_ROUTE');
  if (definedRoute.isNotEmpty) {
    return definedRoute;
  }
  final platformRoute =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  if (platformRoute.isNotEmpty && platformRoute != '/') {
    return canonicalizeAuthPath(platformRoute);
  }
  return '/splash';
}

Widget _heroAwareIndexedStack(
  BuildContext context,
  StatefulNavigationShell navigationShell,
  List<Widget> children,
) {
  return IndexedStack(
    index: navigationShell.currentIndex,
    children: [
      for (var i = 0; i < children.length; i++)
        Offstage(
          offstage: i != navigationShell.currentIndex,
          child: TickerMode(
            enabled: i == navigationShell.currentIndex,
            child: HeroMode(
              enabled: i == navigationShell.currentIndex,
              child: children[i],
            ),
          ),
        ),
    ],
  );
}

GoRouter createAppRouter({
  AuthProvider? auth,
  String? initialLocation,
}) {
  // Keep browser history in sync with push/pop so Recipe Detail URLs and
  // the browser Back button work on the web.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation ?? _initialLocation(),
    refreshListenable: auth,
    redirect: (context, state) {
      final uri = state.uri;
      if (uri.scheme == 'fridgechef' && uri.host == 'recipe') {
        final id = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.first
            : uri.path.replaceAll('/', '');
        if (id.isNotEmpty) return '/recipe/$id';
      }
      if (uri.scheme == 'fridgechef' && uri.host == 'viewer') {
        return '/recipe-3d-preview';
      }
      if (uri.scheme == 'fridgechef' && uri.host == 'fridge') {
        return '/smart-fridge-preview';
      }
      if (uri.scheme == 'fridgechef' && uri.host == 'foods') {
        return '/foodsjs-preview';
      }

      final authProvider = auth ?? _readAuthProvider(context);
      if (authProvider == null) return null;
      return resolveAuthRedirect(
        authReady: authProvider.isReady,
        loggedIn: authProvider.isLoggedIn,
        uri: state.uri,
      );
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) {
          final loggedIn =
              state.extra as bool? ?? context.read<AuthProvider>().isLoggedIn;
          return appTransitionPage(
            state: state,
            child: OnboardingScreen(isLoggedIn: loggedIn),
          );
        },
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) {
          return MainShell(
            location: canonicalizeAuthUri(state.uri).path,
            child: child,
          );
        },
        routes: [
          StatefulShellRoute(
            builder: (context, state, navigationShell) {
              return navigationShell;
            },
            navigatorContainerBuilder: _heroAwareIndexedStack,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/home', builder: (_, _) => const HomeGate()),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/pantry',
                    builder: (_, _) => const PantryScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/chat',
                    builder: (_, _) => const ChatbotScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/plan',
                    builder: (_, _) => const MealPlanScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/favorites',
                    builder: (_, _) => const FavoritesScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/profile',
                    builder: (_, _) => const ProfileScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/discover',
                    builder: (_, _) => const HomeScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/shopping',
                    builder: (_, _) => const ShoppingListScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/dishes-3d',
                    builder: (_, _) => const Dishes3dScreen(),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/recipe/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id']!;
              final extra = state.extra;
              return appTransitionPage(
                state: state,
                child: extra is MealMatch
                    ? RecipeDetailScreen(match: extra)
                    : _RecipeLoader(mealId: id),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/recipe/:id/view-3d',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra;
          return appTransitionPage(
            state: state,
            child: extra is MealMatch
                ? FoodsJsRecipeScreen(match: extra)
                : _FoodsJsRecipeLoader(mealId: id),
          );
        },
      ),
      GoRoute(
        path: '/cook-mode',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final meal = state.extra;
          return appTransitionPage(
            state: state,
            child: meal is! Meal
                ? const Scaffold(body: Center(child: Text('Missing meal')))
                : CookModeScreen(meal: meal),
          );
        },
      ),
      GoRoute(
        path: '/cook-now',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final names = (state.extra as List<String>?) ?? const <String>[];
          return appTransitionPage(
            state: state,
            child: CookNowScreen(selectedIngredients: names),
          );
        },
      ),
      GoRoute(
        path: '/add-ingredient',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const AddIngredientScreen(),
        ),
      ),
      GoRoute(
        path: '/scan',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const ScanIngredientScreen(),
        ),
      ),
      GoRoute(
        path: '/import-pantry',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const ImportPantryScreen(),
        ),
      ),
      GoRoute(
        path: '/smart-fridge-preview',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: const SmartFridgePreviewScreen(),
        ),
      ),
      GoRoute(
        path: '/recipe-3d-preview',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return appTransitionPage(
            state: state,
            child: extra is Map
                ? Recipe3DPreviewScreen(
                    recipeId: extra['recipeId'] as String?,
                    category: extra['category'] as String?,
                  )
                : Recipe3DPreviewScreen(
                    recipeId: state.uri.queryParameters['recipeId'],
                    category: state.uri.queryParameters['category'],
                  ),
          );
        },
      ),
      GoRoute(
        path: '/foodsjs-preview',
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (context, state) => appTransitionPage(
          state: state,
          child: FoodsJsPreviewScreen(kind: state.uri.queryParameters['kind']),
        ),
      ),
    ],
  );
}

class _FoodsJsRecipeLoader extends StatefulWidget {
  const _FoodsJsRecipeLoader({required this.mealId});
  final String mealId;

  @override
  State<_FoodsJsRecipeLoader> createState() => _FoodsJsRecipeLoaderState();
}

class _FoodsJsRecipeLoaderState extends State<_FoodsJsRecipeLoader> {
  MealMatch? _match;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final meal = await MealApi().lookupById(widget.mealId);
      if (!mounted) return;
      if (meal == null) {
        setState(() => _error = 'not_found');
        return;
      }
      final pantry = context.read<PantryProvider>().items;
      setState(() {
        _match = MatchService.matchMeal(
          meal: meal,
          pantryNames: pantry.map((e) => e.name).toList(),
          pantryItems: pantry,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppStateSwitcher(
      child: _match != null
          ? FoodsJsRecipeScreen(key: const ValueKey('foods-ready'), match: _match!)
          : Scaffold(
              key: ValueKey(_error ?? 'foods-loading'),
              appBar: AppBar(),
              body: Center(
                child: _error != null
                    ? _RecipeLoadError(error: _error!, onRetry: _load)
                    : const AppLoading(),
              ),
            ),
    );
  }
}

class _RecipeLoader extends StatefulWidget {
  const _RecipeLoader({required this.mealId});
  final String mealId;

  @override
  State<_RecipeLoader> createState() => _RecipeLoaderState();
}

class _RecipeLoaderState extends State<_RecipeLoader> {
  MealMatch? _match;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final meal = await MealApi().lookupById(widget.mealId);
      if (!mounted) return;
      if (meal == null) {
        setState(() => _error = 'not_found');
        return;
      }
      final pantry = context.read<PantryProvider>().items;
      setState(() {
        _match = MatchService.matchMeal(
          meal: meal,
          pantryNames: pantry.map((e) => e.name).toList(),
          pantryItems: pantry,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppStateSwitcher(
      child: _match != null
          ? RecipeDetailScreen(key: const ValueKey('recipe-ready'), match: _match!)
          : Scaffold(
              key: ValueKey(_error ?? 'recipe-loading'),
              appBar: AppBar(),
              body: Center(
                child: _error != null
                    ? _RecipeLoadError(error: _error!, onRetry: _load)
                    : const AppLoading(),
              ),
            ),
    );
  }
}

AuthProvider? _readAuthProvider(BuildContext context) {
  try {
    return Provider.of<AuthProvider>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

class _RecipeLoadError extends StatelessWidget {
  const _RecipeLoadError({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.userFacingError(error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(s.retry),
          ),
        ],
      ),
    );
  }
}

/// Helper used by splash / auth to decide first route after bootstrap.
Future<String> resolveStartLocation({
  required bool loggedIn,
  String? from,
}) async {
  final onboardingDone = await OnboardingStore.isDone();
  if (!onboardingDone) return '/onboarding';
  if (!loggedIn) {
    if (isSafeAuthReturnPath(from)) {
      return loginPathFor(Uri(path: from));
    }
    return '/login';
  }
  if (isSafeAuthReturnPath(from)) return from!;
  return '/home';
}
