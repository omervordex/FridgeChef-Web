import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../api/meal_api.dart';
import '../models/meal.dart';
import '../providers/auth_provider.dart';
import '../providers/pantry_provider.dart';
import '../providers/theme_provider.dart';
import '../screens/add_ingredient_screen.dart';
import '../screens/chatbot_screen.dart';
import '../screens/cook_mode_screen.dart';
import '../screens/cook_now_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/home_screen.dart';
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
import '../services/match_service.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

String _initialLocation() {
  const definedRoute = String.fromEnvironment('START_ROUTE');
  if (definedRoute.isNotEmpty) {
    return definedRoute;
  }
  final platformRoute =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  if (platformRoute.isNotEmpty && platformRoute != '/') {
    return platformRoute;
  }
  return '/splash';
}

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: _initialLocation(),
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
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) {
          final loggedIn = state.extra as bool? ??
              context.read<AuthProvider>().isLoggedIn;
          return OnboardingScreen(isLoggedIn: loggedIn);
        },
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
              ),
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
        ],
      ),
      GoRoute(
        path: '/recipe/:id/view-3d',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra;
          if (extra is MealMatch) {
            return FoodsJsRecipeScreen(match: extra);
          }
          return _FoodsJsRecipeLoader(mealId: id);
        },
      ),
      GoRoute(
        path: '/recipe/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra;
          if (extra is MealMatch) {
            return RecipeDetailScreen(match: extra);
          }
          return _RecipeLoader(mealId: id);
        },
      ),
      GoRoute(
        path: '/shopping',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const ShoppingListScreen(),
      ),
      GoRoute(
        path: '/cook-mode',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final meal = state.extra;
          if (meal is! Meal) {
            return const Scaffold(
              body: Center(child: Text('Missing meal')),
            );
          }
          return CookModeScreen(meal: meal);
        },
      ),
      GoRoute(
        path: '/cook-now',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final names = (state.extra as List<String>?) ?? const <String>[];
          return CookNowScreen(selectedIngredients: names);
        },
      ),
      GoRoute(
        path: '/add-ingredient',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AddIngredientScreen(),
      ),
      GoRoute(
        path: '/scan',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const ScanIngredientScreen(),
      ),
      GoRoute(
        path: '/import-pantry',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const ImportPantryScreen(),
      ),
      GoRoute(
        path: '/smart-fridge-preview',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SmartFridgePreviewScreen(),
      ),
      GoRoute(
        path: '/recipe-3d-preview',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is Map) {
            return Recipe3DPreviewScreen(
              recipeId: extra['recipeId'] as String?,
              category: extra['category'] as String?,
            );
          }
          return Recipe3DPreviewScreen(
            recipeId: state.uri.queryParameters['recipeId'],
            category: state.uri.queryParameters['category'],
          );
        },
      ),
      GoRoute(
        path: '/foodsjs-preview',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          return FoodsJsPreviewScreen(
            kind: state.uri.queryParameters['kind'],
          );
        },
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
    if (_match != null) return FoodsJsRecipeScreen(match: _match!);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: _error != null
            ? Text(_error!)
            : const CircularProgressIndicator(),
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
    if (_match != null) return RecipeDetailScreen(match: _match!);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: _error != null
            ? Text(_error!)
            : const CircularProgressIndicator(),
      ),
    );
  }
}

/// Helper used by splash / auth to decide first route after bootstrap.
Future<String> resolveStartLocation({
  required bool loggedIn,
}) async {
  final onboardingDone = await OnboardingStore.isDone();
  if (!onboardingDone) return '/onboarding';
  if (!loggedIn) return '/login';
  return '/home';
}
