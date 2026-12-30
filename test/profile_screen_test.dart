import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proje1/providers/app_prefs_provider.dart';
import 'package:proje1/providers/auth_provider.dart';
import 'package:proje1/providers/favorites_provider.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/providers/meal_plan_provider.dart';
import 'package:proje1/providers/pantry_provider.dart';
import 'package:proje1/providers/recipe_provider.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:proje1/providers/theme_provider.dart';
import 'package:proje1/screens/profile_screen.dart';
import 'package:proje1/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFirebasePlatform extends FirebasePlatform {
  final _app = _FakeFirebaseApp();

  @override
  List<FirebaseAppPlatform> get apps => [_app];

  @override
  FirebaseAppPlatform app([String name = defaultFirebaseAppName]) => _app;

  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async {
    return _app;
  }
}

class _FakeFirebaseApp extends FirebaseAppPlatform {
  _FakeFirebaseApp()
      : super(
          defaultFirebaseAppName,
          const FirebaseOptions(
            apiKey: 'test',
            appId: 'test',
            messagingSenderId: 'test',
            projectId: 'test',
          ),
        );
}

class _FakeAuthPlatform extends FirebaseAuthPlatform {
  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseAuthPlatform setInitialValues({
    InternalUserDetails? currentUser,
    String? languageCode,
  }) {
    return this;
  }

  @override
  UserPlatform? get currentUser => null;

  @override
  Stream<UserPlatform?> authStateChanges() => Stream<UserPlatform?>.value(null);
}

Future<void> _pumpProfile(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(
        path: '/profile',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/favorites',
        builder: (_, _) => const Scaffold(body: Text('favorites-open')),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('login-open')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-open')),
      ),
      GoRoute(
        path: '/pantry',
        builder: (_, _) => const Scaffold(body: Text('pantry-open')),
      ),
      GoRoute(
        path: '/plan',
        builder: (_, _) => const Scaffold(body: Text('plan-open')),
      ),
      GoRoute(
        path: '/shopping',
        builder: (_, _) => const Scaffold(body: Text('shopping-open')),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PantryProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => MealPlanProvider()),
        ChangeNotifierProvider(create: (_) => ShoppingListProvider()),
        ChangeNotifierProvider(create: (_) => AppPrefsProvider()),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, theme, locale, _) {
          return MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.mode,
            locale: locale.locale,
            routerConfig: router,
          );
        },
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    FirebasePlatform.instance = _FakeFirebasePlatform();
    FirebaseAuthPlatform.instance = _FakeAuthPlatform();
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'test',
        appId: 'test',
        messagingSenderId: 'test',
        projectId: 'test',
      ),
    );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows account details and grouped settings', (tester) async {
    await _pumpProfile(tester);

    expect(find.text('Profile and Settings'), findsOneWidget);
    expect(find.text('Chef'), findsWidgets);
    expect(find.text('Your kitchen'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('theme and language controls update providers', (tester) async {
    await _pumpProfile(tester);
    final theme = tester
        .element(find.byType(ProfileScreen))
        .read<ThemeProvider>();
    final locale = tester
        .element(find.byType(ProfileScreen))
        .read<LocaleProvider>();

    await tester.tap(find.text('Light'));
    await tester.pump();
    expect(theme.mode, ThemeMode.light);

    await tester.tap(find.text('Türkçe'));
    await tester.pump();
    expect(locale.language, AppLanguage.tr);
    expect(find.text('Profil ve ayarlar'), findsOneWidget);
  });

  testWidgets('account actions open edit and logout dialogs', (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Edit name'));
    await tester.pump();
    expect(find.text('Edit name'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pump();

    await tester.drag(find.byType(ListView).first, const Offset(0, -1800));
    await tester.pump();
    await tester.tap(find.text('Logout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Logout?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('kitchen stats navigate to favorites', (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Favorites').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('favorites-open'), findsOneWidget);
  });

  testWidgets('profile layout stays usable on a mobile viewport', (tester) async {
    await _pumpProfile(tester, size: const Size(390, 844));

    expect(find.text('Profile and Settings'), findsOneWidget);
    expect(find.text('Chef'), findsWidgets);
    await tester.scrollUntilVisible(find.text('English'), 300);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('theme and language persist in SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = ThemeProvider();
    final locale = LocaleProvider();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    await theme.setMode(ThemeMode.light);
    await locale.setLanguage(AppLanguage.tr);

    final reloadedTheme = ThemeProvider();
    final reloadedLocale = LocaleProvider();
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(reloadedTheme.mode, ThemeMode.light);
    expect(reloadedLocale.language, AppLanguage.tr);
  });
}
