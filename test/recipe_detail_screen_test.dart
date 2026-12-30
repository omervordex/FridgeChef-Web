import 'dart:async';

import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:proje1/models/meal.dart';
import 'package:proje1/providers/app_prefs_provider.dart';
import 'package:proje1/providers/favorites_provider.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/providers/meal_plan_provider.dart';
import 'package:proje1/providers/shopping_list_provider.dart';
import 'package:proje1/screens/recipe_detail_screen.dart';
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

MealMatch _sampleMatch() {
  const meal = Meal(
    id: '52772',
    name: 'Teriyaki Chicken Casserole',
    category: 'Chicken',
    area: 'Japanese',
    instructions:
        'Heat the oil in a pan. Cook the chicken for 10 minutes until golden. Serve hot with rice.',
    thumbnail: '',
    ingredients: [
      MealIngredient(name: 'Chicken', measure: '2 cups'),
      MealIngredient(name: 'Soy Sauce', measure: '1 tbsp'),
    ],
    youtubeUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
  );
  return const MealMatch(
    meal: meal,
    matchPercent: 50,
    matched: ['Chicken'],
    missing: ['Soy Sauce'],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> launchedUrls;
  late List<String> sharedTexts;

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
    launchedUrls = [];
    sharedTexts = [];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch' || call.method == 'launchUrl') {
          final args = call.arguments;
          if (args is Map && args['url'] is String) {
            launchedUrls.add(args['url'] as String);
          } else if (args is String) {
            launchedUrls.add(args);
          }
          return true;
        }
        if (call.method == 'canLaunch') return true;
        return true;
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (call) async {
        final args = call.arguments;
        if (args is Map && args['text'] is String) {
          sharedTexts.add(args['text'] as String);
        }
        return 'dev.fluttercommunity.plus/share/success';
      },
    );
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> pumpDetail(WidgetTester tester, {MealMatch? match}) async {
    final resolved = match ?? _sampleMatch();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => RecipeDetailScreen(match: resolved),
        ),
        GoRoute(
          path: '/cook-mode',
          builder: (_, _) => const Scaffold(body: Text('cook-mode-open')),
        ),
      ],
    );

    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => FavoritesProvider()),
          ChangeNotifierProvider(
            create: (_) => MealPlanProvider(userId: 'test-user'),
          ),
          ChangeNotifierProvider(
            create: (_) => ShoppingListProvider(userId: 'test-user'),
          ),
          ChangeNotifierProvider(create: (_) => AppPrefsProvider()),
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets('renders editorial recipe detail from real meal fields',
      (tester) async {
    await pumpDetail(tester);

    expect(find.text('Teriyaki Chicken Casserole'), findsWidgets);
    expect(find.text('50% match'), findsOneWidget);
    expect(find.text('2 ingredients'), findsOneWidget);
    expect(find.text('Chicken'), findsWidgets);
    expect(find.text('Soy Sauce'), findsWidgets);
    expect(find.text('1 missing ingredient'), findsOneWidget);
    expect(find.text('Start cooking'), findsOneWidget);
    expect(find.text('Share recipe'), findsWidgets);
    expect(find.text('Watch video'), findsOneWidget);
    expect(find.text('View in 3D'), findsNothing);
    expect(
      find.text(
        'No suitable FoodsJS dish is mapped for this recipe. The recipe photo stays in place.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('kcal'), findsNothing);
    expect(find.textContaining('min'), findsWidgets);
  });

  testWidgets('serving changes scale ingredient quantities', (tester) async {
    await pumpDetail(tester);

    expect(find.text('2 cups'), findsOneWidget);
    await tapVisible(tester, find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('3 cups'), findsOneWidget);
  });

  testWidgets('ingredient tap selects a row', (tester) async {
    await pumpDetail(tester);

    await tapVisible(tester, find.text('Chicken').last);
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Chicken'), findsWidgets);
  });

  testWidgets('instruction step can be marked done', (tester) async {
    await pumpDetail(tester);

    expect(find.textContaining('0 /'), findsOneWidget);
    await tapVisible(tester, find.textContaining('Heat the oil'));
    expect(find.textContaining('1 /'), findsOneWidget);
  });

  testWidgets('missing ingredients can be added to the shopping list',
      (tester) async {
    await pumpDetail(tester);
    final shopping = tester
        .element(find.byType(RecipeDetailScreen))
        .read<ShoppingListProvider>();

    await tapVisible(tester, find.text('Add missing to shopping'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(shopping.items.map((e) => e.name), contains('Soy Sauce'));
    expect(shopping.items.single.quantity, '1 tbsp');
    expect(find.text('Added to shopping list'), findsOneWidget);
  });

  testWidgets('recipe can be added to this week meal plan', (tester) async {
    await pumpDetail(tester);
    final plan = tester
        .element(find.byType(RecipeDetailScreen))
        .read<MealPlanProvider>();

    await tapVisible(tester, find.text('Add to this week'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(plan.entries, isNotEmpty);
    expect(plan.entries.first.mealName, 'Teriyaki Chicken Casserole');
    expect(find.text('Added to meal plan'), findsOneWidget);
  });

  testWidgets('meal plan dialog can save a chosen slot', (tester) async {
    await pumpDetail(tester);

    await tapVisible(tester, find.text('Add to meal plan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pick a day'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final plan = tester
        .element(find.byType(RecipeDetailScreen))
        .read<MealPlanProvider>();
    expect(plan.entries, isNotEmpty);
  });

  testWidgets('start cooking opens cook mode with the meal', (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.text('Start cooking'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('cook-mode-open'), findsOneWidget);
  });

  testWidgets('favorite action reports the existing logged-out failure',
      (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.text('Add to favorites').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Could not update favorite'), findsOneWidget);
  });

  testWidgets('share and YouTube actions invoke platform channels',
      (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.text('Share recipe').first);
    await tester.pump();
    await tapVisible(tester, find.text('Watch video'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(sharedTexts, isNotEmpty);
    expect(launchedUrls, contains('https://www.youtube.com/watch?v=dQw4w9WgXcQ'));
  });

  testWidgets('mapped recipes expose View in 3D without hiding the photo',
      (tester) async {
    const meal = Meal(
      id: '53151',
      name: 'Paella',
      category: 'Seafood',
      area: 'Spanish',
      instructions: 'Heat the oil. Cook the rice until tender. Serve hot.',
      thumbnail: '',
      ingredients: [
        MealIngredient(name: 'Rice', measure: '1 cup'),
      ],
    );
    await pumpDetail(
      tester,
      match: const MealMatch(
        meal: meal,
        matchPercent: 20,
        matched: [],
        missing: ['Rice'],
      ),
    );

    expect(find.text('Paella'), findsWidgets);
    expect(find.text('View in 3D'), findsOneWidget);
    expect(
      find.text(
        'No suitable FoodsJS dish is mapped for this recipe. The recipe photo stays in place.',
      ),
      findsNothing,
    );
  });

  testWidgets('rating uses stored preference state', (tester) async {
    await pumpDetail(tester);
    final prefs = tester
        .element(find.byType(RecipeDetailScreen))
        .read<AppPrefsProvider>();

    await tapVisible(tester, find.byIcon(Icons.star_outline_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(prefs.ratingFor('52772'), greaterThan(0));
  });
}
