import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proje1/layout/desktop_sidebar.dart';
import 'package:proje1/providers/favorites_provider.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/providers/pantry_provider.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:proje1/screens/main_shell.dart';
import 'package:proje1/screens/shopping_list_screen.dart';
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

GoRouter _router() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return MainShell(location: state.uri.path, child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('home-open')),
          ),
          GoRoute(
            path: '/pantry',
            builder: (_, _) => const Scaffold(body: Text('pantry-open')),
          ),
          GoRoute(
            path: '/chat',
            builder: (_, _) => const Scaffold(body: Text('chat-open')),
          ),
          GoRoute(
            path: '/plan',
            builder: (_, _) => const Scaffold(body: Text('plan-open')),
          ),
          GoRoute(
            path: '/favorites',
            builder: (_, _) => const Scaffold(body: Text('favorites-open')),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('profile-open')),
          ),
          GoRoute(
            path: '/discover',
            builder: (_, _) => const Scaffold(body: Text('discover-open')),
          ),
          GoRoute(
            path: '/shopping',
            builder: (_, _) => const ShoppingListScreen(),
          ),
          GoRoute(
            path: '/dishes-3d',
            builder: (_, _) => const Scaffold(body: Text('dishes-3d-open')),
          ),
        ],
      ),
    ],
  );
}

Future<GoRouter> _pumpShell(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String language = 'en',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  SharedPreferences.setMockInitialValues({'app_language': language});
  final router = _router();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ShoppingListProvider(userId: 'test-user'),
        ),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => PantryProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  return router;
}

Future<void> _openMore(WidgetTester tester, {String moreLabel = 'More'}) async {
  await tester.tap(find.text(moreLabel));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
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

  testWidgets('mobile more menu opens shopping list and 3D dishes', (
    tester,
  ) async {
    final router = await _pumpShell(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Pantry'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);

    await _openMore(tester);
    expect(find.text('More kitchen pages'), findsOneWidget);
    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.text('3D Dishes'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Shopping list'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.uri.path, '/shopping');
    expect(find.text('Shopping list'), findsWidgets);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.uri.path, '/home');
    expect(find.text('home-open'), findsOneWidget);

    await _openMore(tester);
    await tester.tap(find.text('3D Dishes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.uri.path, '/dishes-3d');
    expect(find.text('dishes-3d-open'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
  });

  testWidgets('browser back returns from a more destination', (tester) async {
    final router = await _pumpShell(tester);

    await _openMore(tester);
    await tester.tap(find.text('3D Dishes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.uri.path, '/dishes-3d');

    final handled = await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(handled, isTrue);
    expect(router.state.uri.path, '/home');
    expect(find.text('home-open'), findsOneWidget);
  });

  testWidgets('existing phone tabs and profile stay reachable', (tester) async {
    final router = await _pumpShell(tester);

    await tester.tap(find.text('Pantry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(router.state.uri.path, '/pantry');
    expect(find.text('pantry-open'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);

    await tester.tap(find.text('Plan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(router.state.uri.path, '/plan');
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);

    await tester.tap(find.text('Favorites'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(router.state.uri.path, '/favorites');
    expect(find.byIcon(Icons.smart_toy_rounded), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(router.state.uri.path, '/home');
    expect(find.byIcon(Icons.smart_toy_rounded), findsOneWidget);

    await _openMore(tester);
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.uri.path, '/profile');
    expect(find.text('profile-open'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
  });

  testWidgets('chatbot fab stays off shopping and 3D dishes', (tester) async {
    await _pumpShell(tester);
    expect(find.byIcon(Icons.smart_toy_rounded), findsOneWidget);

    await _openMore(tester);
    await tester.tap(find.text('Shopping list'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await _openMore(tester);
    await tester.tap(find.text('3D Dishes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.smart_toy_rounded), findsNothing);
  });

  testWidgets('turkish more menu labels stay readable on a small phone', (
    tester,
  ) async {
    await _pumpShell(
      tester,
      size: const Size(320, 568),
      language: 'tr',
    );

    expect(find.text('Ana sayfa'), findsOneWidget);
    expect(find.text('Mutfak'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Favoriler'), findsOneWidget);
    expect(find.text('Diğer'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _openMore(tester, moreLabel: 'Diğer');
    expect(find.text('Diğer mutfak sayfaları'), findsOneWidget);
    expect(find.text('Alışveriş listesi'), findsOneWidget);
    expect(find.text('3D Yemekler'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('standard phone width keeps the more menu usable', (tester) async {
    await _pumpShell(tester, size: const Size(430, 932));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(DesktopSidebar), findsNothing);
    await _openMore(tester);
    expect(find.text('Shopping list'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet and desktop keep the sidebar destinations', (tester) async {
    await _pumpShell(tester, size: const Size(980, 800));
    expect(find.byType(DesktopSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
    expect(find.byIcon(Icons.view_in_ar_outlined), findsOneWidget);
    expect(find.text('More'), findsNothing);
    expect(tester.takeException(), isNull);

    await _pumpShell(tester, size: const Size(1280, 900));
    expect(find.byType(DesktopSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
    expect(find.byIcon(Icons.view_in_ar_outlined), findsOneWidget);
    expect(find.text('More'), findsNothing);
    expect(tester.takeException(), isNull);

    await _pumpShell(tester, size: const Size(1440, 900));
    expect(find.byType(DesktopSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Shopping list'), findsOneWidget);
    expect(find.text('3D Dishes'), findsOneWidget);
    expect(find.text('Profile and Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
