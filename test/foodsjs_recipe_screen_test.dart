import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:proje1/models/meal.dart';
import 'package:proje1/providers/locale_provider.dart';
import 'package:proje1/screens/foodsjs_recipe_screen.dart';
import 'package:proje1/theme/app_theme.dart';
import 'package:provider/provider.dart';

MealMatch _match({
  required String id,
  required String name,
}) {
  return MealMatch(
    meal: Meal(
      id: id,
      name: name,
      category: 'Seafood',
      area: 'Spanish',
      instructions:
          'Heat the oil in a pan. Cook the rice until the grains are tender. Serve hot.',
      thumbnail: '',
      ingredients: const [],
    ),
    matchPercent: 40,
    matched: const [],
    missing: const [],
  );
}

void main() {
  Future<void> pumpScreen(WidgetTester tester, MealMatch match) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => FoodsJsRecipeScreen(
            match: match,
            usePlatformView: false,
          ),
        ),
        GoRoute(
          path: '/recipe/:id',
          builder: (_, _) => const Scaffold(body: Text('recipe-detail-open')),
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('mapped recipe shows the FoodsJS viewer chrome', (tester) async {
    await pumpScreen(tester, _match(id: '53151', name: 'Paella'));

    expect(find.text('View in 3D'), findsOneWidget);
    expect(find.text('Paella'), findsWidgets);
    expect(find.text('FoodsJS viewer placeholder'), findsOneWidget);
    expect(find.textContaining('FoodsJS visual: Paella'), findsOneWidget);
    expect(find.text('Back to recipe'), findsOneWidget);
  });

  testWidgets('unsupported recipe keeps a graceful 3D fallback', (tester) async {
    await pumpScreen(
      tester,
      _match(id: '52772', name: 'Teriyaki Chicken Casserole'),
    );

    expect(find.text('3D visualization unavailable'), findsOneWidget);
    expect(
      find.text(
        'No suitable FoodsJS dish is mapped for this recipe. The recipe photo stays in place.',
      ),
      findsOneWidget,
    );
    expect(find.text('FoodsJS viewer placeholder'), findsNothing);
  });
}
