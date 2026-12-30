import 'dart:convert';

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
import 'package:proje1/router/app_router.dart';
import 'package:proje1/router/auth_redirect.dart';
import 'package:proje1/services/auth_service.dart';
import 'package:proje1/services/desktop_auth_service.dart';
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

  @override
  Future<void> signOut() async {}
}

Map<String, Object> _signedInPrefs() {
  return {
    'onboarding_done': true,
    'fridgechef_desktop_auth_v1': jsonEncode({
      'uid': 'user-1',
      'email': 'chef@example.com',
      'displayName': 'Chef',
      'idToken': 'token',
      'refreshToken': 'refresh',
      'tokenExpiryMs': DateTime.now()
          .add(const Duration(days: 1))
          .millisecondsSinceEpoch,
      'projectId': 'test',
    }),
  };
}

Future<AuthProvider> _authProvider({required bool signedIn}) async {
  SharedPreferences.setMockInitialValues(
    signedIn ? _signedInPrefs() : {'onboarding_done': true},
  );
  final service = AuthService(desktopAuth: DesktopAuthBackend());
  await service.ensureInitialized();
  return AuthProvider(authService: service);
}

Future<void> _pumpRouter(
  WidgetTester tester, {
  required AuthProvider auth,
  required GoRouter router,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => PantryProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => RecipeProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => MealPlanProvider()),
        ChangeNotifierProvider(create: (_) => ShoppingListProvider()),
        ChangeNotifierProvider(create: (_) => AppPrefsProvider()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });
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

  group('resolveAuthRedirect', () {
    test('holds protected routes on splash until auth is ready', () {
      expect(
        resolveAuthRedirect(
          authReady: false,
          loggedIn: false,
          uri: Uri.parse('/home'),
        ),
        '/splash?from=%2Fhome',
      );
      expect(
        resolveAuthRedirect(
          authReady: false,
          loggedIn: false,
          uri: Uri.parse('/pantry'),
        ),
        '/splash?from=%2Fpantry',
      );
    });

    test('keeps splash and onboarding during auth initialization', () {
      expect(
        resolveAuthRedirect(
          authReady: false,
          loggedIn: false,
          uri: Uri.parse('/splash'),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          authReady: false,
          loggedIn: false,
          uri: Uri.parse('/onboarding'),
        ),
        isNull,
      );
    });

    test('sends signed-out users from protected routes to login', () {
      for (final path in ['/home', '/pantry', '/shopping', '/plan', '/profile']) {
        expect(
          resolveAuthRedirect(
            authReady: true,
            loggedIn: false,
            uri: Uri.parse(path),
          ),
          '/login?from=${Uri.encodeQueryComponent(path)}',
        );
      }
    });

    test('treats browser hash URLs as the protected in-app path', () {
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: false,
          uri: Uri.parse('/#/home'),
        ),
        '/login?from=%2Fhome',
      );
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: false,
          uri: Uri(path: '/', fragment: '/pantry'),
        ),
        '/login?from=%2Fpantry',
      );
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: false,
          uri: Uri.parse('http://localhost:62474/#/profile'),
        ),
        '/login?from=%2Fprofile',
      );
    });

    test('keeps signed-out users on login and register', () {
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: false,
          uri: Uri.parse('/login'),
        ),
        isNull,
      );
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: false,
          uri: Uri.parse('/register'),
        ),
        isNull,
      );
    });

    test('sends signed-in users away from login and register', () {
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: true,
          uri: Uri.parse('/login'),
        ),
        '/home',
      );
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: true,
          uri: Uri.parse('/register'),
        ),
        '/home',
      );
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: true,
          uri: Uri.parse('/login?from=%2Fpantry'),
        ),
        '/pantry',
      );
    });

    test('lets signed-in users open protected routes', () {
      expect(
        resolveAuthRedirect(
          authReady: true,
          loggedIn: true,
          uri: Uri.parse('/home'),
        ),
        isNull,
      );
    });

    test('rejects unsafe return paths', () {
      expect(isSafeAuthReturnPath('https://evil.example'), isFalse);
      expect(isSafeAuthReturnPath('//evil.example'), isFalse);
      expect(isSafeAuthReturnPath('/login'), isFalse);
      expect(isSafeAuthReturnPath('/shopping'), isTrue);
    });
  });

  group('router auth guards', () {
    testWidgets('unauthenticated users cannot open protected routes',
        (tester) async {
      final auth = await _authProvider(signedIn: false);
      addTearDown(auth.dispose);
      expect(auth.isReady, isTrue);
      expect(auth.isLoggedIn, isFalse);

      for (final path in ['/home', '/pantry', '/shopping', '/plan']) {
        final router = createAppRouter(auth: auth, initialLocation: path);
        addTearDown(router.dispose);
        await _pumpRouter(tester, auth: auth, router: router);
        expect(router.state.uri.path, '/login', reason: path);
      }
    });

    testWidgets('authenticated users can open home', (tester) async {
      final auth = await _authProvider(signedIn: true);
      addTearDown(auth.dispose);
      expect(auth.isLoggedIn, isTrue);

      final router = createAppRouter(auth: auth, initialLocation: '/home');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/home');
    });

    testWidgets('authenticated users cannot stay on login or register',
        (tester) async {
      final auth = await _authProvider(signedIn: true);
      addTearDown(auth.dispose);
      expect(auth.isLoggedIn, isTrue);

      var router = createAppRouter(auth: auth, initialLocation: '/login');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/home');

      router = createAppRouter(auth: auth, initialLocation: '/register');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/home');
    });

    testWidgets('logout blocks protected routes after refresh', (tester) async {
      final auth = await _authProvider(signedIn: true);
      addTearDown(auth.dispose);

      var router = createAppRouter(auth: auth, initialLocation: '/home');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/home');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(router.state.uri.path, '/login');

      router = createAppRouter(auth: auth, initialLocation: '/home');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/login');
    });

    testWidgets('logout immediately blocks direct navigation to home',
        (tester) async {
      final auth = await _authProvider(signedIn: true);
      addTearDown(auth.dispose);

      final router = createAppRouter(auth: auth, initialLocation: '/home');
      addTearDown(router.dispose);
      await _pumpRouter(tester, auth: auth, router: router);
      expect(router.state.uri.path, '/home');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);

      router.go('/home');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(router.state.uri.path, '/login');

      router.go('/pantry');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(router.state.uri.path, '/login');

      router.go('/profile');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(router.state.uri.path, '/login');
    });

    testWidgets('unauthenticated home refresh lands on the login screen',
        (tester) async {
      final auth = await _authProvider(signedIn: false);
      addTearDown(auth.dispose);
      final router = createAppRouter(auth: auth, initialLocation: '/home');
      addTearDown(router.dispose);

      await _pumpRouter(tester, auth: auth, router: router);

      expect(router.state.uri.path, '/login');
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
